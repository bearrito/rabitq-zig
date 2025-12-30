const std = @import("std");
const Allocator = std.mem.Allocator;
const matrix = @import("matrix.zig");
const Matrix = matrix.Matrix;
const isPowerOfTwo = matrix.isPowerOfTwo;
const preprocessing = @import("vector_preprocessing.zig");

/// Quantized vector data for RaBitQ similarity search
pub const QuantizedData = struct {
    hypercube_bits: []u64, // N × ⌈D/64⌉ u64s (bit-packed ±1/√D values)
    bits_per_vector: usize, // ⌈D/64⌉ (u64s per vector)
    corrective_1: []f32, // N values (||v - centroid||)
    corrective_2: []f32, // N values (dot(v_rotated, v_hypercube))
    centroid: []f32, // D dimensions (for query processing)
    rotation: Matrix, // D × D orthogonal rotation matrix (for query processing)
    dimension: usize, // D (equals rotation.rows and rotation.cols)
    allocator: Allocator,

    pub fn deinit(self: *QuantizedData) void {
        self.allocator.free(self.hypercube_bits);
        self.rotation.deinit();
        self.allocator.free(self.corrective_1);
        self.allocator.free(self.corrective_2);
        self.allocator.free(self.centroid);
    }
};

/// Pack float hypercube values (±scale) to bits
/// Positive values → 1, negative values → 0
fn packToBits(hypercube_floats: []const f32, output_bits: []u64) void {
    // Initialize bits to zero
    @memset(output_bits, 0);

    for (hypercube_floats, 0..) |val, i| {
        const chunk_idx = i / 64; // Which u64
        const bit_idx = @as(u6, @intCast(i % 64)); // Which bit in u64

        if (val > 0.0) {
            // Set bit to 1 for positive
            output_bits[chunk_idx] |= @as(u64, 1) << bit_idx;
        }
        // Negative stays 0 (already initialized)
    }
}

/// Compute dot product of two vectors with SIMD optimization
fn dotProduct(a: []const f32, b: []const f32) f32 {
    std.debug.assert(a.len == b.len);
    const len = a.len;
    var sum: f32 = 0.0;

    // Use SIMD for power-of-2 lengths >= 8
    if (isPowerOfTwo(len) and len >= 8) {
        const VecSize = 8;
        const Vec = @Vector(VecSize, f32);
        var vec_sum = @as(Vec, @splat(0.0));

        var i: usize = 0;
        while (i + VecSize <= len) : (i += VecSize) {
            const vec_a: Vec = a[i..][0..VecSize].*;
            const vec_b: Vec = b[i..][0..VecSize].*;
            vec_sum += vec_a * vec_b;
        }

        sum = @reduce(.Add, vec_sum);
    } else {
        // Scalar fallback
        for (a, b) |ai, bi| {
            sum += ai * bi;
        }
    }

    return sum;
}

/// Fused rotation and quantization operation
///
/// Rotates normalized vectors and quantizes them in a single pass,
/// eliminating intermediate rotated_vectors Matrix storage.
///
/// Parameters:
///   - normalized_vectors: Input vectors (N × D, unit norm)
///   - rotation: Orthogonal rotation matrix (D × D)
///   - allocator: Memory allocator
///
/// Returns:
///   - Struct with hypercube vectors and corrective_2 factors
///
/// Algorithm:
///   For each vector v and output dimension j:
///     1. rot_val = dot(R[:,j], v)           // Rotate
///     2. hypercube[j] = rot_val >= 0 ? +scale : -scale  // Quantize
///     3. corrective_2 += rot_val * hypercube[j]        // Accumulate
///
/// Performance: O(N*D^2) time, better cache locality than unfused
fn projectAndQuantize(
    normalized_vectors: Matrix,
    rotation: Matrix,
    allocator: Allocator,
) !struct { hypercube: Matrix, corrective_2: []f32 } {
    const num_vectors = normalized_vectors.rows;
    const input_dim = normalized_vectors.cols;
    const output_dim = rotation.cols;

    std.debug.assert(rotation.rows == input_dim);

    // Allocate outputs
    var hypercube = try Matrix.init(allocator, num_vectors, output_dim);
    errdefer hypercube.deinit();

    var corrective_2 = try allocator.alloc(f32, num_vectors);
    errdefer allocator.free(corrective_2);

    // Compute scale factor once: 1/√d
    const scale = 1.0 / @sqrt(@as(f32, @floatFromInt(output_dim)));

    // Process each vector
    for (0..num_vectors) |i| {
        const vec_start = i * input_dim;
        const v = normalized_vectors.data[vec_start .. vec_start + input_dim];

        const hyp_start = i * output_dim;
        const h = hypercube.data[hyp_start .. hyp_start + output_dim];

        corrective_2[i] = 0.0;

        // For each output dimension
        for (0..output_dim) |j| {
            // Rotate: compute dot(R[:,j], v)
            var rot_val: f32 = 0.0;

            // SIMD-optimized dot product
            if (isPowerOfTwo(input_dim) and input_dim >= 8) {
                const VecSize = 8;
                const Vec = @Vector(VecSize, f32);
                var vec_sum = @as(Vec, @splat(0.0));

                var k: usize = 0;
                while (k + VecSize <= input_dim) : (k += VecSize) {
                    // Load 8 values from rotation column and input vector
                    var r_vals: [VecSize]f32 = undefined;
                    for (0..VecSize) |idx| {
                        r_vals[idx] = rotation.get(k + idx, j);
                    }
                    const r_vec: Vec = r_vals;
                    const v_vec: Vec = v[k..][0..VecSize].*;

                    // Multiply and accumulate
                    vec_sum += r_vec * v_vec;
                }

                // Reduce vector sum
                rot_val = @reduce(.Add, vec_sum);
            } else {
                // Scalar fallback
                for (0..input_dim) |k| {
                    const r_val = rotation.get(k, j);
                    rot_val += r_val * v[k];
                }
            }

            // Quantize: binarize and map to hypercube
            h[j] = if (rot_val >= 0.0) scale else -scale;

            // Accumulate corrective factor
            corrective_2[i] += rot_val * h[j];
        }
    }

    return .{ .hypercube = hypercube, .corrective_2 = corrective_2 };
}

/// Binarize and map vector to hypercube in one pass
///
/// Combines binary quantization (threshold at 0) with hypercube mapping
/// for efficiency. Uses SIMD when possible.
///
/// Parameters:
///   - input: Original normalized vector
///   - output: Hypercube vertex (±scale values)
///   - scale: 1/√d scale factor
///
/// Binary quantization: input[i] >= 0 → 1, else → 0
/// Hypercube mapping: binary 1 → +scale, binary 0 → -scale
fn binarizeAndMapToHypercube(input: []const f32, output: []f32, scale: f32) void {
    std.debug.assert(input.len == output.len);
    const len = input.len;

    // Use SIMD for power-of-2 lengths >= 8
    if (isPowerOfTwo(len) and len >= 8) {
        const VecSize = 8;
        const Vec = @Vector(VecSize, f32);
        const pos_vec: Vec = @splat(scale);
        const neg_vec: Vec = @splat(-scale);
        const zero_vec: Vec = @splat(0.0);

        var i: usize = 0;
        while (i + VecSize <= len) : (i += VecSize) {
            const vals: Vec = input[i..][0..VecSize].*;
            // Create mask: true where vals >= 0
            const mask = vals >= zero_vec;
            // Select +scale or -scale based on mask
            const result = @select(f32, mask, pos_vec, neg_vec);
            output[i..][0..VecSize].* = result;
        }
    } else {
        // Scalar fallback
        for (input, output) |in_val, *out_val| {
            out_val.* = if (in_val >= 0.0) scale else -scale;
        }
    }
}

/// Quantize raw vectors using complete fused RaBitQ pipeline
///
/// Fuses mean-centering, normalization, rotation, and quantization in a single pass.
/// Eliminates intermediate normalized vector storage.
///
/// Parameters:
///   - raw_vectors: Matrix of raw unprocessed vectors (N × D)
///   - rotation: Orthogonal rotation matrix (D × D)
///   - allocator: Memory allocator for QuantizedData
///
/// Returns:
///   - QuantizedData with hypercube vectors, corrective factors, and centroid
///
/// Algorithm:
///   1. Compute centroid of all vectors
///   For each vector v:
///     2. temp = (v - centroid) / ||v - centroid||  // Normalize on-the-fly
///     3. Rotate and quantize temp immediately (no storage)
///
/// Performance: O(N*D^2) time, SIMD optimized, single-pass processing
///
/// Example:
/// ```
/// var quantized = try quantizeVectorsFromRaw(raw_vectors, rotation, allocator);
/// defer quantized.deinit();
/// // quantized.hypercube_bits contains bit-packed ±1/√D values
/// // quantized.corrective_1 and corrective_2 are ready for search
/// // quantized.centroid available for query processing
/// ```
pub fn quantizeVectorsFromRaw(
    raw_vectors: Matrix,
    rotation: Matrix,
    allocator: Allocator,
) !QuantizedData {
    const num_vectors = raw_vectors.rows;
    const input_dim = raw_vectors.cols;
    const output_dim = rotation.cols;

    std.debug.assert(rotation.rows == input_dim);

    // Step 1: Compute centroid
    const centroid = try preprocessing.computeCentroid(raw_vectors, allocator);
    errdefer allocator.free(centroid);

    // Step 2: Allocate outputs
    const bits_per_vector = (output_dim + 63) / 64; // ⌈d/64⌉
    var hypercube_bits = try allocator.alloc(u64, num_vectors * bits_per_vector);
    errdefer allocator.free(hypercube_bits);

    var corrective_1 = try allocator.alloc(f32, num_vectors);
    errdefer allocator.free(corrective_1);

    var corrective_2 = try allocator.alloc(f32, num_vectors);
    errdefer allocator.free(corrective_2);

    const scale = 1.0 / @sqrt(@as(f32, @floatFromInt(output_dim)));

    // Step 3: Process each vector
    for (0..num_vectors) |i| {
        const raw_start = i * input_dim;
        const raw_vec = raw_vectors.data[raw_start .. raw_start + input_dim];

        // Allocate temp buffers
        const temp_normalized = try allocator.alloc(f32, input_dim);
        defer allocator.free(temp_normalized);

        const temp_hypercube = try allocator.alloc(f32, output_dim);
        defer allocator.free(temp_hypercube);

        // Sub-step 3a: Mean-center and compute norm
        var norm_sq: f32 = 0.0;
        for (0..input_dim) |k| {
            const centered = raw_vec[k] - centroid[k];
            temp_normalized[k] = centered;
            norm_sq += centered * centered;
        }

        // Sub-step 3b: Compute norm (corrective_1)
        const norm = @sqrt(norm_sq);
        corrective_1[i] = norm;

        // Sub-step 3c: Normalize
        if (norm > 0.0) {
            for (0..input_dim) |k| {
                temp_normalized[k] /= norm;
            }
        }

        // Sub-step 3d: Rotate and quantize to temporary hypercube
        corrective_2[i] = 0.0;

        for (0..output_dim) |j| {
            // Rotate: dot(R[:,j], temp_normalized)
            var rot_val: f32 = 0.0;

            if (isPowerOfTwo(input_dim) and input_dim >= 8) {
                const VecSize = 8;
                const Vec = @Vector(VecSize, f32);
                var vec_sum = @as(Vec, @splat(0.0));

                var k: usize = 0;
                while (k + VecSize <= input_dim) : (k += VecSize) {
                    var r_vals: [VecSize]f32 = undefined;
                    for (0..VecSize) |idx| {
                        r_vals[idx] = rotation.get(k + idx, j);
                    }
                    const r_vec: Vec = r_vals;
                    const v_vec: Vec = temp_normalized[k..][0..VecSize].*;
                    vec_sum += r_vec * v_vec;
                }
                rot_val = @reduce(.Add, vec_sum);
            } else {
                for (0..input_dim) |k| {
                    rot_val += rotation.get(k, j) * temp_normalized[k];
                }
            }

            // Quantize to temporary float hypercube
            temp_hypercube[j] = if (rot_val >= 0.0) scale else -scale;

            // Accumulate corrective_2 using float values
            corrective_2[i] += rot_val * temp_hypercube[j];
        }

        // Sub-step 3e: Pack temporary hypercube to bits
        const bit_start = i * bits_per_vector;
        packToBits(temp_hypercube, hypercube_bits[bit_start..][0..bits_per_vector]);
    }

    // Clone rotation matrix for storage
    var rotation_copy = try Matrix.init(allocator, rotation.rows, rotation.cols);
    errdefer rotation_copy.deinit();
    @memcpy(rotation_copy.data, rotation.data);

    return QuantizedData{
        .hypercube_bits = hypercube_bits,
        .bits_per_vector = bits_per_vector,
        .corrective_1 = corrective_1,
        .corrective_2 = corrective_2,
        .centroid = centroid,
        .rotation = rotation_copy,
        .dimension = output_dim,
        .allocator = allocator,
    };
}

/// Quantize normalized vectors using RaBitQ binary quantization with fused rotation
///
/// Fuses rotation and quantization in a single pass, eliminating intermediate storage.
///
/// Parameters:
///   - normalized_vectors: Matrix of unit-norm vectors (N × D)
///   - rotation: Orthogonal rotation matrix (D × D)
///   - corrective_1: First corrective factors from preprocessing (||v-centroid||)
///   - centroid: Dataset centroid (for storage in QuantizedData)
///   - allocator: Memory allocator for QuantizedData
///
/// Returns:
///   - QuantizedData with hypercube vectors and corrective factors
///
/// Performance: O(N*D^2) time, SIMD optimized, better cache locality
pub fn quantizeVectors(
    normalized_vectors: Matrix,
    rotation: Matrix,
    corrective_1: []f32,
    centroid: []f32,
    allocator: Allocator,
) !QuantizedData {
    // Use fused rotation and quantization
    const result = try projectAndQuantize(normalized_vectors, rotation, allocator);
    defer result.hypercube.deinit();

    const num_vectors = normalized_vectors.rows;
    const output_dim = rotation.cols;

    // Pack hypercube to bits
    const bits_per_vector = (output_dim + 63) / 64;
    var hypercube_bits = try allocator.alloc(u64, num_vectors * bits_per_vector);
    errdefer allocator.free(hypercube_bits);

    for (0..num_vectors) |i| {
        const hyp_start = i * output_dim;
        const hyp_vec = result.hypercube.data[hyp_start .. hyp_start + output_dim];
        const bit_start = i * bits_per_vector;
        packToBits(hyp_vec, hypercube_bits[bit_start..][0..bits_per_vector]);
    }

    // Clone rotation matrix for storage
    var rotation_copy = try Matrix.init(allocator, rotation.rows, rotation.cols);
    errdefer rotation_copy.deinit();
    @memcpy(rotation_copy.data, rotation.data);

    return QuantizedData{
        .hypercube_bits = hypercube_bits,
        .bits_per_vector = bits_per_vector,
        .corrective_1 = corrective_1,
        .corrective_2 = result.corrective_2,
        .centroid = centroid,
        .rotation = rotation_copy,
        .dimension = rotation.cols,
        .allocator = allocator,
    };
}

// Tests
const testing = std.testing;

test "binarizeAndMapToHypercube - positive values" {
    const input = [_]f32{ 0.5, 0.3, 0.7, 0.1 };
    var output: [4]f32 = undefined;
    const scale = 0.5; // 1/√4

    binarizeAndMapToHypercube(&input, &output, scale);

    // All positive → all +scale
    for (output) |val| {
        try testing.expectApproxEqAbs(@as(f32, 0.5), val, 1e-6);
    }
}

test "binarizeAndMapToHypercube - negative values" {
    const input = [_]f32{ -0.5, -0.3, -0.7, -0.1 };
    var output: [4]f32 = undefined;
    const scale = 0.5;

    binarizeAndMapToHypercube(&input, &output, scale);

    // All negative → all -scale
    for (output) |val| {
        try testing.expectApproxEqAbs(@as(f32, -0.5), val, 1e-6);
    }
}

test "binarizeAndMapToHypercube - zero edge case" {
    const input = [_]f32{ 0.0, 0.0, 0.0, 0.0 };
    var output: [4]f32 = undefined;
    const scale = 0.5;

    binarizeAndMapToHypercube(&input, &output, scale);

    // Zero >= 0 → maps to +scale
    for (output) |val| {
        try testing.expectApproxEqAbs(@as(f32, 0.5), val, 1e-6);
    }
}

test "binarizeAndMapToHypercube - mixed values" {
    const input = [_]f32{ 0.5, -0.3, 0.7, -0.1 };
    var output: [4]f32 = undefined;
    const scale = 0.5;

    binarizeAndMapToHypercube(&input, &output, scale);

    try testing.expectApproxEqAbs(@as(f32, 0.5), output[0], 1e-6);
    try testing.expectApproxEqAbs(@as(f32, -0.5), output[1], 1e-6);
    try testing.expectApproxEqAbs(@as(f32, 0.5), output[2], 1e-6);
    try testing.expectApproxEqAbs(@as(f32, -0.5), output[3], 1e-6);
}

test "binarizeAndMapToHypercube - SIMD path (8D)" {
    const input = [_]f32{ 0.1, -0.2, 0.3, -0.4, 0.5, -0.6, 0.7, -0.8 };
    var output: [8]f32 = undefined;
    const scale = 1.0 / @sqrt(8.0);

    binarizeAndMapToHypercube(&input, &output, scale);

    // Verify pattern matches signs
    try testing.expect(output[0] > 0);
    try testing.expect(output[1] < 0);
    try testing.expect(output[2] > 0);
    try testing.expect(output[3] < 0);
    try testing.expect(output[4] > 0);
    try testing.expect(output[5] < 0);
    try testing.expect(output[6] > 0);
    try testing.expect(output[7] < 0);

    // Verify absolute values are scale
    for (output) |val| {
        try testing.expectApproxEqAbs(scale, @abs(val), 1e-6);
    }
}

test "hypercube scale factor" {
    const d: f32 = 4.0;
    const scale = 1.0 / @sqrt(d);

    try testing.expectApproxEqAbs(@as(f32, 0.5), scale, 1e-6);
}

test "hypercube unit norm" {
    // Verify that hypercube vectors have unit norm
    var hypercube: [4]f32 = undefined;
    const scale = 0.5; // 1/√4

    // All positive
    @memset(&hypercube, scale);
    var norm: f32 = 0.0;
    for (hypercube) |val| {
        norm += val * val;
    }
    norm = @sqrt(norm);
    try testing.expectApproxEqAbs(@as(f32, 1.0), norm, 1e-6);

    // Mixed
    hypercube = [_]f32{ scale, -scale, scale, -scale };
    norm = 0.0;
    for (hypercube) |val| {
        norm += val * val;
    }
    norm = @sqrt(norm);
    try testing.expectApproxEqAbs(@as(f32, 1.0), norm, 1e-6);
}

test "dotProduct - known values" {
    const a = [_]f32{ 1.0, 2.0, 3.0, 4.0 };
    const b = [_]f32{ 0.5, 0.5, 0.5, 0.5 };

    const result = dotProduct(&a, &b);
    // 1*0.5 + 2*0.5 + 3*0.5 + 4*0.5 = 5.0
    try testing.expectApproxEqAbs(@as(f32, 5.0), result, 1e-6);
}

test "dotProduct - orthogonal vectors" {
    const a = [_]f32{ 1.0, 0.0, 0.0, 0.0 };
    const b = [_]f32{ 0.0, 1.0, 0.0, 0.0 };

    const result = dotProduct(&a, &b);
    try testing.expectApproxEqAbs(@as(f32, 0.0), result, 1e-6);
}

test "dotProduct - SIMD path" {
    const a = [_]f32{ 1.0, 2.0, 3.0, 4.0, 5.0, 6.0, 7.0, 8.0 };
    const b = [_]f32{ 0.1, 0.2, 0.3, 0.4, 0.5, 0.6, 0.7, 0.8 };

    const result = dotProduct(&a, &b);
    // 1*0.1 + 2*0.2 + ... + 8*0.8 = 0.1+0.4+0.9+1.6+2.5+3.6+4.9+6.4 = 20.4
    try testing.expectApproxEqAbs(@as(f32, 20.4), result, 1e-5);
}

test "projectAndQuantize - fused operation" {
    // Create normalized vectors (2 vectors, 4D)
    var normalized = try Matrix.init(testing.allocator, 2, 4);
    defer normalized.deinit();

    // Vector 1: [0.5, -0.3, 0.7, -0.1] (normalized)
    normalized.set(0, 0, 0.5);
    normalized.set(0, 1, -0.3);
    normalized.set(0, 2, 0.7);
    normalized.set(0, 3, -0.1);

    // Vector 2: [-0.4, 0.6, -0.2, 0.8] (normalized)
    normalized.set(1, 0, -0.4);
    normalized.set(1, 1, 0.6);
    normalized.set(1, 2, -0.2);
    normalized.set(1, 3, 0.8);

    // Identity rotation (4D → 4D)
    var rotation = try Matrix.init(testing.allocator, 4, 4);
    defer rotation.deinit();
    for (0..4) |i| {
        for (0..4) |j| {
            rotation.set(i, j, if (i == j) 1.0 else 0.0);
        }
    }

    var result = try projectAndQuantize(normalized, rotation, testing.allocator);
    defer result.hypercube.deinit();
    defer testing.allocator.free(result.corrective_2);

    // Verify hypercube dimensions
    try testing.expectEqual(@as(usize, 2), result.hypercube.rows);
    try testing.expectEqual(@as(usize, 4), result.hypercube.cols);

    // Verify hypercube values are ±0.5 (1/√4)
    const scale = 0.5;
    for (0..2) |i| {
        for (0..4) |j| {
            const val = result.hypercube.get(i, j);
            try testing.expectApproxEqAbs(scale, @abs(val), 1e-6);
        }
    }

    // Verify corrective_2 values exist
    try testing.expectEqual(@as(usize, 2), result.corrective_2.len);
}

test "quantizeVectorsFromRaw - complete fused pipeline" {
    // Create raw vectors (2 vectors, 4D)
    var raw_vectors = try Matrix.init(testing.allocator, 2, 4);
    defer raw_vectors.deinit();

    // Vector 1
    raw_vectors.set(0, 0, 1.0);
    raw_vectors.set(0, 1, 2.0);
    raw_vectors.set(0, 2, 3.0);
    raw_vectors.set(0, 3, 4.0);

    // Vector 2
    raw_vectors.set(1, 0, 5.0);
    raw_vectors.set(1, 1, 6.0);
    raw_vectors.set(1, 2, 7.0);
    raw_vectors.set(1, 3, 8.0);

    // Identity rotation (4D → 4D)
    var rotation = try Matrix.init(testing.allocator, 4, 4);
    defer rotation.deinit();
    for (0..4) |i| {
        for (0..4) |j| {
            rotation.set(i, j, if (i == j) 1.0 else 0.0);
        }
    }

    var quantized = try quantizeVectorsFromRaw(raw_vectors, rotation, testing.allocator);
    defer quantized.deinit();

    // Verify structure
    try testing.expectEqual(@as(usize, 1), quantized.bits_per_vector); // ⌈4/64⌉ = 1
    try testing.expectEqual(@as(usize, 2), quantized.hypercube_bits.len / quantized.bits_per_vector);
    try testing.expectEqual(@as(usize, 4), quantized.dimension);
    try testing.expectEqual(@as(usize, 2), quantized.corrective_1.len);
    try testing.expectEqual(@as(usize, 2), quantized.corrective_2.len);
    try testing.expectEqual(@as(usize, 4), quantized.centroid.len);

    // Verify centroid computed (mean of vectors)
    // Expected centroid: [(1+5)/2, (2+6)/2, (3+7)/2, (4+8)/2] = [3, 4, 5, 6]
    try testing.expectApproxEqAbs(@as(f32, 3.0), quantized.centroid[0], 1e-6);
    try testing.expectApproxEqAbs(@as(f32, 4.0), quantized.centroid[1], 1e-6);
    try testing.expectApproxEqAbs(@as(f32, 5.0), quantized.centroid[2], 1e-6);
    try testing.expectApproxEqAbs(@as(f32, 6.0), quantized.centroid[3], 1e-6);

    // Verify corrective_1 are positive (norms of centered vectors)
    for (quantized.corrective_1) |factor| {
        try testing.expect(factor > 0.0);
    }

    // Verify bits are stored (basic sanity check)
    try testing.expect(quantized.hypercube_bits.len > 0);
}

test "quantizeVectorsFromRaw - memory cleanup" {
    var raw_vectors = try Matrix.init(testing.allocator, 1, 2);
    defer raw_vectors.deinit();
    raw_vectors.set(0, 0, 1.0);
    raw_vectors.set(0, 1, 2.0);

    var rotation = try Matrix.init(testing.allocator, 2, 2);
    defer rotation.deinit();
    rotation.set(0, 0, 1.0);
    rotation.set(0, 1, 0.0);
    rotation.set(1, 0, 0.0);
    rotation.set(1, 1, 1.0);

    var quantized = try quantizeVectorsFromRaw(raw_vectors, rotation, testing.allocator);
    quantized.deinit(); // Should not leak

    // Test passes if no memory leaks detected
}
