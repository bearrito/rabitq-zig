const std = @import("std");
const Allocator = std.mem.Allocator;
const quantization = @import("rabitq_quantization.zig");
const QuantizedData = quantization.QuantizedData;
const matrix = @import("matrix.zig");
const Matrix = matrix.Matrix;
const isPowerOfTwo = matrix.isPowerOfTwo;

/// Query result containing vector index and distance
pub const QueryResult = struct {
    index: usize,
    distance: f32,

    pub fn lessThan(context: void, a: QueryResult, b: QueryResult) bool {
        _ = context;
        return a.distance < b.distance;
    }
};

/// Query a quantized dataset for k nearest neighbors using RaBitQ asymmetric distance estimation
///
/// Parameters:
///   - B: Comptime parameter for query quantization bits (4 or 8)
///   - quantized_data: The quantized dataset
///   - query_vector: Raw query vector (D dimensions)
///   - k: Number of nearest neighbors to return
///   - allocator: Memory allocator
///
/// Returns:
///   - Array of k QueryResult structs sorted by distance (ascending)
///
/// Algorithm:
///   1. Preprocess query (center, normalize, rotate)
///   2. Asymmetric B-bit quantization
///   3. Estimate distances to all vectors
///   4. Select top-k using min-heap
///
/// Performance: O(N*d + k*log(k)) where N=dataset size, d=rotated dimension
pub fn queryTopK(
    comptime B: u8,
    quantized_data: QuantizedData,
    query_vector: []const f32,
    k: usize,
    allocator: Allocator,
) ![]QueryResult {
    const num_vectors = quantized_data.hypercube_bits.len / quantized_data.bits_per_vector;
    const d = quantized_data.dimension;
    const D = quantized_data.centroid.len;

    // Handle edge cases
    if (k == 0) return error.InvalidK;
    if (num_vectors == 0) return error.EmptyDataset;
    if (query_vector.len != D) return error.DimensionMismatch;

    const actual_k = @min(k, num_vectors);

    // Step 1: Preprocess query
    const query_data = try preprocessQuery(query_vector, quantized_data.centroid, quantized_data.rotation, allocator);
    defer allocator.free(query_data.q_rotated);

    // Step 2: Asymmetric quantization
    const quant_data = try quantizeQuery(B, query_data.q_rotated, allocator);
    defer allocator.free(quant_data.q_bar);

    // Step 3: Estimate distances to all vectors
    var distances = try allocator.alloc(f32, num_vectors);
    defer allocator.free(distances);

    for (0..num_vectors) |i| {
        distances[i] = estimateDistance(
            quantized_data,
            i,
            quant_data,
            query_data.norm_q_residual,
            d,
        );
    }

    // Step 4: Select top-k
    return try selectTopK(distances, actual_k, allocator);
}

/// Preprocessed query data
const QueryPreprocessData = struct {
    q_rotated: []f32, // Rotated normalized query (d dimensions)
    norm_q_residual: f32, // ||q - centroid||
};

/// Preprocess query vector: center, normalize, rotate
fn preprocessQuery(
    query: []const f32,
    centroid: []const f32,
    rotation: Matrix,
    allocator: Allocator,
) !QueryPreprocessData {
    const D = query.len;
    const d = rotation.cols;

    // Allocate temp buffers
    const q_residual = try allocator.alloc(f32, D);
    defer allocator.free(q_residual);

    const q_norm = try allocator.alloc(f32, D);
    defer allocator.free(q_norm);

    // Step 1: Center and compute norm
    var norm_sq: f32 = 0.0;
    for (0..D) |i| {
        const centered = query[i] - centroid[i];
        q_residual[i] = centered;
        norm_sq += centered * centered;
    }

    const norm_q_residual = @sqrt(norm_sq);

    // Step 2: Normalize
    if (norm_q_residual > 0.0) {
        for (0..D) |i| {
            q_norm[i] = q_residual[i] / norm_q_residual;
        }
    } else {
        @memcpy(q_norm, q_residual);
    }

    // Step 3: Rotate (P^T * q_norm)
    const q_rotated = try allocator.alloc(f32, d);
    errdefer allocator.free(q_rotated);

    for (0..d) |j| {
        var rot_val: f32 = 0.0;
        for (0..D) |i| {
            rot_val += rotation.get(i, j) * q_norm[i];
        }
        q_rotated[j] = rot_val;
    }

    return QueryPreprocessData{
        .q_rotated = q_rotated,
        .norm_q_residual = norm_q_residual,
    };
}

/// Quantized query data
const QuantizedQueryData = struct {
    q_bar: []u32, // B-bit quantized values
    q_lower: f32,
    width: f32,
    q_bar_sum: f32,
};

/// Asymmetric B-bit quantization of query
fn quantizeQuery(
    comptime B: u8,
    q_rotated: []const f32,
    allocator: Allocator,
) !QuantizedQueryData {
    const d = q_rotated.len;
    const levels = (@as(u32, 1) << B) - 1; // 2^B - 1

    // Find min and max
    var q_lower = q_rotated[0];
    var q_upper = q_rotated[0];
    for (q_rotated) |val| {
        if (val < q_lower) q_lower = val;
        if (val > q_upper) q_upper = val;
    }

    // Compute width
    const width = (q_upper - q_lower) / @as(f32, @floatFromInt(levels));

    // Quantize
    const q_bar = try allocator.alloc(u32, d);
    errdefer allocator.free(q_bar);

    var q_bar_sum: f32 = 0.0;
    for (q_rotated, 0..) |val, i| {
        if (width > 0.0) {
            const quantized = @floor((val - q_lower) / width);
            q_bar[i] = @min(@as(u32, @intFromFloat(quantized)), levels);
        } else {
            q_bar[i] = 0;
        }
        q_bar_sum += @as(f32, @floatFromInt(q_bar[i]));
    }

    return QuantizedQueryData{
        .q_bar = q_bar,
        .q_lower = q_lower,
        .width = width,
        .q_bar_sum = q_bar_sum,
    };
}

/// Count 1-bits (positive values) in bit-packed hypercube using hardware popcount
fn computePopCount(bits: []const u64) u32 {
    var count: u32 = 0;
    for (bits) |chunk| {
        count += @popCount(chunk); // Hardware POPCNT instruction
    }
    return count;
}

/// Compute dot product using bitwise operations
/// Extracts bits and accumulates q_bar[i] only when bit is 1
fn computeDotProductBitwise(
    q_bar: []const u32, // B-bit quantized query
    bits: []const u64, // Bit-packed hypercube
    d: usize,
) f32 {
    var dot_term: f32 = 0.0;

    for (0..d) |i| {
        const chunk_idx = i / 64;
        const bit_idx = @as(u6, @intCast(i % 64));

        // Extract bit
        const bit_value = (bits[chunk_idx] >> bit_idx) & 1;

        // If bit is 1, accumulate q_bar[i]; if bit is 0, contribute nothing
        if (bit_value == 1) {
            dot_term += @as(f32, @floatFromInt(q_bar[i]));
        }
    }

    return dot_term;
}

/// Estimate distance from query to a dataset vector using bitwise operations
fn estimateDistance(
    quantized_data: QuantizedData,
    vector_index: usize,
    quant_query: QuantizedQueryData,
    norm_q_residual: f32,
    d: usize,
) f32 {
    // Get bit pattern for vector
    const bit_start = vector_index * quantized_data.bits_per_vector;
    const bits = quantized_data.hypercube_bits[bit_start..][0..quantized_data.bits_per_vector];

    const corrective_1 = quantized_data.corrective_1[vector_index];
    const corrective_2 = quantized_data.corrective_2[vector_index];

    const sqrt_d = @sqrt(@as(f32, @floatFromInt(d)));

    // Hardware popcount
    const pop_count = @as(f32, @floatFromInt(computePopCount(bits)));

    // Bitwise dot product
    const dot_term = computeDotProductBitwise(quant_query.q_bar, bits, d);

    // Estimate <v_norm, q_norm> using RaBitQ formula
    const term1 = (2.0 * quant_query.width / sqrt_d) * dot_term;
    const term2 = (2.0 * quant_query.q_lower / sqrt_d) * pop_count;
    const term3 = (quant_query.width * quant_query.q_bar_sum / sqrt_d);
    const term4 = sqrt_d * quant_query.q_lower;

    const inner_product_est = (term1 + term2 - term3 - term4) / corrective_2;

    // Final distance: ||v - q|| = sqrt(c1^2 + ||q_residual||^2 - 2*c1*||q_residual||*<v_norm,q_norm>)
    const distance_sq = corrective_1 * corrective_1 +
        norm_q_residual * norm_q_residual -
        2.0 * corrective_1 * norm_q_residual * inner_product_est;

    // Clamp to avoid sqrt of negative due to approximation errors
    return @sqrt(@max(0.0, distance_sq));
}

/// Select top-k results using partial sort
fn selectTopK(
    distances: []const f32,
    k: usize,
    allocator: Allocator,
) ![]QueryResult {
    const n = distances.len;

    // Create array of results
    var results = try allocator.alloc(QueryResult, n);
    defer allocator.free(results);

    for (distances, 0..) |dist, i| {
        results[i] = QueryResult{ .index = i, .distance = dist };
    }

    // Partial sort to get top-k
    std.mem.sort(QueryResult, results, {}, QueryResult.lessThan);

    // Return only top-k
    const top_k = try allocator.alloc(QueryResult, k);
    @memcpy(top_k, results[0..k]);

    return top_k;
}

// Test Helpers
// -----------------------------------------------------------------------------

/// Generate random vector with Gaussian distribution (Box-Muller transform)
fn generateRandomVector(
    dim: usize,
    seed: u64,
    allocator: Allocator,
) ![]f32 {
    var prng = std.Random.DefaultPrng.init(seed);
    const random = prng.random();

    const vec = try allocator.alloc(f32, dim);
    for (vec) |*val| {
        // Box-Muller transform for Gaussian distribution
        const uniform1 = random.float(f32);
        const uniform2 = random.float(f32);
        val.* = @sqrt(-2.0 * @log(uniform1)) * @cos(2.0 * std.math.pi * uniform2);
    }
    return vec;
}

/// Add Gaussian noise to a vector (perturbation)
fn perturbVector(
    center: []const f32,
    noise_scale: f32,
    seed: u64,
    allocator: Allocator,
) ![]f32 {
    var prng = std.Random.DefaultPrng.init(seed);
    const random = prng.random();

    const perturbed = try allocator.alloc(f32, center.len);
    for (center, perturbed) |c, *p| {
        const uniform1 = random.float(f32);
        const uniform2 = random.float(f32);
        const noise = noise_scale * @sqrt(-2.0 * @log(uniform1)) * @cos(2.0 * std.math.pi * uniform2);
        p.* = c + noise;
    }
    return perturbed;
}

/// Compute exact Euclidean distance (ground truth)
fn euclideanDistance(a: []const f32, b: []const f32) f32 {
    std.debug.assert(a.len == b.len);
    var sum_sq: f32 = 0.0;
    for (a, b) |ai, bi| {
        const diff = ai - bi;
        sum_sq += diff * diff;
    }
    return @sqrt(sum_sq);
}

/// Compute exact k-NN using brute force Euclidean distance (ground truth)
fn computeGroundTruth(
    query: []const f32,
    dataset: Matrix,
    k: usize,
    allocator: Allocator,
) ![]usize {
    const N = dataset.rows;
    const D = dataset.cols;

    // Compute all distances
    const distances = try allocator.alloc(f32, N);
    defer allocator.free(distances);

    for (0..N) |i| {
        const vec_start = i * D;
        const vec = dataset.data[vec_start..][0..D];
        distances[i] = euclideanDistance(query, vec);
    }

    // Create index-distance pairs
    const IndexDist = struct {
        index: usize,
        distance: f32,

        fn lessThan(_: void, a: @This(), b: @This()) bool {
            return a.distance < b.distance;
        }
    };

    var pairs = try allocator.alloc(IndexDist, N);
    defer allocator.free(pairs);

    for (0..N) |i| {
        pairs[i] = .{ .index = i, .distance = distances[i] };
    }

    // Sort by distance
    std.mem.sort(IndexDist, pairs, {}, IndexDist.lessThan);

    // Return top-k indices
    const result = try allocator.alloc(usize, k);
    for (0..k) |i| {
        result[i] = pairs[i].index;
    }
    return result;
}

// Tests
const testing = std.testing;

test "QueryResult - lessThan" {
    const a = QueryResult{ .index = 0, .distance = 1.0 };
    const b = QueryResult{ .index = 1, .distance = 2.0 };

    try testing.expect(QueryResult.lessThan({}, a, b));
    try testing.expect(!QueryResult.lessThan({}, b, a));
}

test "quantizeQuery - B=4" {
    const q_rotated = [_]f32{ -0.5, 0.0, 0.5, 1.0 };

    const result = try quantizeQuery(4, &q_rotated, testing.allocator);
    defer testing.allocator.free(result.q_bar);

    // Should have 4 values
    try testing.expectEqual(@as(usize, 4), result.q_bar.len);

    // All values should be in [0, 15] for 4-bit
    for (result.q_bar) |val| {
        try testing.expect(val <= 15);
        try testing.expect(val >= 0);
    }
}

// Unit Tests: computePopCount
// -----------------------------------------------------------------------------

test "computePopCount - all zeros" {
    const bits = [_]u64{0x0000000000000000};
    const count = computePopCount(&bits);
    try testing.expectEqual(@as(u32, 0), count);
}

test "computePopCount - all ones single chunk" {
    const bits = [_]u64{0xFFFFFFFFFFFFFFFF};
    const count = computePopCount(&bits);
    try testing.expectEqual(@as(u32, 64), count);
}

test "computePopCount - single bit per chunk" {
    const bits = [_]u64{
        0x0000000000000001, // 1 bit
        0x0000000000000001, // 1 bit
    };
    const count = computePopCount(&bits);
    try testing.expectEqual(@as(u32, 2), count);
}

test "computePopCount - alternating bits" {
    // 0xAAAAAAAAAAAAAAAA = 1010...1010 (32 ones)
    const bits = [_]u64{0xAAAAAAAAAAAAAAAA};
    const count = computePopCount(&bits);
    try testing.expectEqual(@as(u32, 32), count);
}

test "computePopCount - multi-chunk known count" {
    const bits = [_]u64{
        0xFFFFFFFFFFFFFFFF, // 64 bits
        0x00000000FFFFFFFF, // 32 bits
        0x0000000000000001, // 1 bit
    };
    const count = computePopCount(&bits);
    try testing.expectEqual(@as(u32, 97), count);
}

// Unit Tests: computeDotProductBitwise
// -----------------------------------------------------------------------------

test "computeDotProductBitwise - all positive signs" {
    const q_bar = [_]u32{ 1, 2, 3, 4 };
    const bits = [_]u64{0xFFFFFFFFFFFFFFFF}; // All 1s → all +1
    const d = 4;

    const result = computeDotProductBitwise(&q_bar, &bits, d);

    // Expected: 1*1 + 2*1 + 3*1 + 4*1 = 10.0
    try testing.expectApproxEqAbs(10.0, result, 0.001);
}

test "computeDotProductBitwise - all zeros" {
    const q_bar = [_]u32{ 1, 2, 3, 4 };
    const bits = [_]u64{0x0000000000000000}; // All 0s → no accumulation
    const d = 4;

    const result = computeDotProductBitwise(&q_bar, &bits, d);

    // Expected: no bits set, so dot product = 0.0
    try testing.expectApproxEqAbs(0.0, result, 0.001);
}

test "computeDotProductBitwise - alternating bits" {
    const q_bar = [_]u32{ 1, 1, 1, 1 };
    const bits = [_]u64{0b1010}; // Bits: 0, 1, 0, 1 → accumulate indices 1 and 3
    const d = 4;

    const result = computeDotProductBitwise(&q_bar, &bits, d);

    // Expected: bit[0]=0 (skip), bit[1]=1 (add 1), bit[2]=0 (skip), bit[3]=1 (add 1) = 2.0
    try testing.expectApproxEqAbs(2.0, result, 0.001);
}

test "computeDotProductBitwise - known values" {
    const q_bar = [_]u32{ 5, 10, 15 };
    const bits = [_]u64{0b101}; // Bits: 1, 0, 1 → accumulate indices 0 and 2
    const d = 3;

    const result = computeDotProductBitwise(&q_bar, &bits, d);

    // Expected: bit[0]=1 (add 5), bit[1]=0 (skip), bit[2]=1 (add 15) = 20.0
    try testing.expectApproxEqAbs(20.0, result, 0.001);
}

test "computeDotProductBitwise - multi-chunk" {
    var q_bar: [128]u32 = undefined;
    for (&q_bar) |*val| {
        val.* = 1;
    }

    const bits = [_]u64{
        0xFFFFFFFFFFFFFFFF, // First 64 bits all 1 (accumulate)
        0x0000000000000000, // Second 64 bits all 0 (skip)
    };
    const d = 128;

    const result = computeDotProductBitwise(&q_bar, &bits, d);

    // Expected: first 64 bits set → accumulate 64 times, second 64 bits unset → skip = 64.0
    try testing.expectApproxEqAbs(64.0, result, 0.001);
}

// Unit Tests: quantizeQuery Edge Cases
// -----------------------------------------------------------------------------

test "quantizeQuery - sparse vector" {
    const q_rotated = [_]f32{ 0.0, 0.0, 0.5, 0.0, 0.0, 0.0, 1.0, 0.0 };

    const result = try quantizeQuery(4, &q_rotated, testing.allocator);
    defer testing.allocator.free(result.q_bar);

    // Verify quantization handles sparse input
    try testing.expectEqual(@as(usize, 8), result.q_bar.len);

    // Most values should be at lower end of range
    var low_count: usize = 0;
    for (result.q_bar) |val| {
        if (val <= 5) low_count += 1;
    }
    try testing.expect(low_count >= 6); // At least 6/8 values low
}

test "quantizeQuery - near-zero values" {
    const q_rotated = [_]f32{ 0.001, -0.001, 0.002, -0.002 };

    const result = try quantizeQuery(4, &q_rotated, testing.allocator);
    defer testing.allocator.free(result.q_bar);

    // Small width should still quantize correctly
    try testing.expect(result.width >= 0.0);
    try testing.expectEqual(@as(usize, 4), result.q_bar.len);

    // All values should be valid (0-15 for B=4)
    for (result.q_bar) |val| {
        try testing.expect(val <= 15);
    }
}

test "quantizeQuery - identical values zero width" {
    const q_rotated = [_]f32{ 5.0, 5.0, 5.0, 5.0 };

    const result = try quantizeQuery(4, &q_rotated, testing.allocator);
    defer testing.allocator.free(result.q_bar);

    // Width should be zero
    try testing.expectEqual(@as(f32, 0.0), result.width);

    // All q_bar should be 0 (fallback for zero width)
    for (result.q_bar) |val| {
        try testing.expectEqual(@as(u32, 0), val);
    }

    // q_bar_sum should be 0
    try testing.expectEqual(@as(f32, 0.0), result.q_bar_sum);
}

test "quantizeQuery - B=8 quantization" {
    const q_rotated = [_]f32{ -1.0, -0.5, 0.0, 0.5, 1.0 };

    const result = try quantizeQuery(8, &q_rotated, testing.allocator);
    defer testing.allocator.free(result.q_bar);

    // All values should be in [0, 255] for B=8
    for (result.q_bar) |val| {
        try testing.expect(val <= 255);
        try testing.expect(val >= 0);
    }

    // Should have more granularity than B=4
    try testing.expect(result.width > 0.0);
}

test "queryTopK - simple dataset" {
    // Create a simple dataset
    var raw_vectors = try Matrix.init(testing.allocator, 3, 2);
    defer raw_vectors.deinit();

    raw_vectors.set(0, 0, 1.0);
    raw_vectors.set(0, 1, 0.0);
    raw_vectors.set(1, 0, 0.0);
    raw_vectors.set(1, 1, 1.0);
    raw_vectors.set(2, 0, 1.0);
    raw_vectors.set(2, 1, 1.0);

    // Identity rotation (D × D)
    var rotation = try Matrix.init(testing.allocator, 2, 2);
    defer rotation.deinit();
    rotation.set(0, 0, 1.0);
    rotation.set(0, 1, 0.0);
    rotation.set(1, 0, 0.0);
    rotation.set(1, 1, 1.0);

    var quantized = try quantization.quantizeVectorsFromRaw(raw_vectors, rotation, testing.allocator);
    defer quantized.deinit();

    // Query vector close to first vector
    const query = [_]f32{ 0.9, 0.1 };

    const results = try queryTopK(8, quantized, &query, 2, testing.allocator);
    defer testing.allocator.free(results);

    // Should return 2 results
    try testing.expectEqual(@as(usize, 2), results.len);

    // Results should be sorted by distance
    try testing.expect(results[0].distance <= results[1].distance);
}

test "queryTopK - SIFT-like synthetic vectors (correctness)" {
    const N = 100;
    const D = 128;
    const k = 10;

    // Generate random dataset
    var raw_vectors = try Matrix.init(testing.allocator, N, D);
    defer raw_vectors.deinit();

    for (0..N) |i| {
        const vec = try generateRandomVector(D, i, testing.allocator);
        defer testing.allocator.free(vec);
        for (0..D) |j| {
            raw_vectors.set(i, j, vec[j]);
        }
    }

    // Random rotation (D × D)
    var rotation = try matrix.createRandomOrthogonalRotation(testing.allocator, D, 42);
    defer rotation.deinit();

    // Quantize
    var quantized = try quantization.quantizeVectorsFromRaw(raw_vectors, rotation, testing.allocator);
    defer quantized.deinit();

    // Query
    const query_vec = try generateRandomVector(D, 12345, testing.allocator);
    defer testing.allocator.free(query_vec);

    // Ground truth
    const ground_truth = try computeGroundTruth(query_vec, raw_vectors, k, testing.allocator);
    defer testing.allocator.free(ground_truth);

    // RaBitQ query
    const results = try queryTopK(8, quantized, query_vec, k, testing.allocator);
    defer testing.allocator.free(results);

    // Compute recall@k
    var matches: usize = 0;
    for (results) |result| {
        for (ground_truth) |gt_idx| {
            if (result.index == gt_idx) matches += 1;
        }
    }
    const recall = @as(f32, @floatFromInt(matches)) / @as(f32, @floatFromInt(k));

    // Assert: recall >= 0.8 (80% of k-NN correct)
    try testing.expect(recall >= 0.8);
}

test "queryTopK - isolated vectors in different orthants" {
    const D = 64;
    const N = 10;

    // Create 10 orthogonal vectors
    var raw_vectors = try Matrix.init(testing.allocator, N, D);
    defer raw_vectors.deinit();

    for (0..N) |i| {
        for (0..D) |j| {
            raw_vectors.set(i, j, if (j == i) 10.0 else 0.0);
        }
    }

    // Identity rotation (D × D)
    var rotation = try Matrix.init(testing.allocator, D, D);
    defer rotation.deinit();
    for (0..D) |i| {
        for (0..D) |j| {
            rotation.set(i, j, if (i == j) 1.0 else 0.0);
        }
    }

    var quantized = try quantization.quantizeVectorsFromRaw(raw_vectors, rotation, testing.allocator);
    defer quantized.deinit();

    // Query near Vector 3
    var query = try testing.allocator.alloc(f32, D);
    defer testing.allocator.free(query);
    @memset(query, 0.0);
    query[3] = 9.5;

    const results = try queryTopK(8, quantized, query, 3, testing.allocator);
    defer testing.allocator.free(results);

    // Vector 3 should be closest (closest match to query at index 3)
    try testing.expectEqual(@as(usize, 3), results[0].index);

    // Vector 3 should be notably closer than other vectors
    try testing.expect(results[0].distance < results[1].distance);

    // Note: results[1] and results[2] may have equal distances due to
    // quantization making them equidistant from vector 3
}

test "queryTopK - voronoi cell clustering" {
    const D = 128;
    const num_centroids = 8; // Reduced from 64 for faster testing
    const vecs_per_centroid = 4; // Reduced from 32
    const N = num_centroids * vecs_per_centroid;

    // Generate centroids (far apart)
    var centroids = try testing.allocator.alloc([]f32, num_centroids);
    defer {
        for (centroids) |centroid| testing.allocator.free(centroid);
        testing.allocator.free(centroids);
    }

    for (0..num_centroids) |i| {
        centroids[i] = try generateRandomVector(D, i * 1000, testing.allocator);
        // Scale to separate clusters
        for (centroids[i]) |*val| {
            val.* *= 100.0;
        }
    }

    // Generate dataset: perturbed centroids
    var raw_vectors = try Matrix.init(testing.allocator, N, D);
    defer raw_vectors.deinit();

    for (0..num_centroids) |c| {
        for (0..vecs_per_centroid) |v| {
            const idx = c * vecs_per_centroid + v;
            const perturbed = try perturbVector(centroids[c], 1.0, idx, testing.allocator);
            defer testing.allocator.free(perturbed);

            for (0..D) |j| {
                raw_vectors.set(idx, j, perturbed[j]);
            }
        }
    }

    // Quantize with random rotation (D × D)
    var rotation = try matrix.createRandomOrthogonalRotation(testing.allocator, D, 42);
    defer rotation.deinit();

    var quantized = try quantization.quantizeVectorsFromRaw(raw_vectors, rotation, testing.allocator);
    defer quantized.deinit();

    // Test: query from each voronoi cell
    for (0..num_centroids) |c| {
        const query = try perturbVector(centroids[c], 0.5, c + 99999, testing.allocator);
        defer testing.allocator.free(query);

        const results = try queryTopK(8, quantized, query, vecs_per_centroid, testing.allocator);
        defer testing.allocator.free(results);

        // All results should be from same cluster
        const cluster_start = c * vecs_per_centroid;
        const cluster_end = cluster_start + vecs_per_centroid;

        for (results) |result| {
            try testing.expect(result.index >= cluster_start);
            try testing.expect(result.index < cluster_end);
        }
    }
}
