const std = @import("std");
const Allocator = std.mem.Allocator;
const matrix = @import("matrix.zig");
const Matrix = matrix.Matrix;
const isPowerOfTwo = matrix.isPowerOfTwo;

/// Compute the centroid (mean vector) of a dataset
///
/// This helper function computes the arithmetic mean across all vectors.
/// Used internally by quantization pipeline.
///
/// Parameters:
///   - vectors: Matrix of N vectors with D dimensions
///   - allocator: Memory allocator for centroid array
///
/// Returns:
///   - Array of D dimensions containing the mean of each dimension
///
/// Performance: O(N*D) time, O(D) space
/// SIMD optimized for power-of-2 dimensions >= 8
pub fn computeCentroid(vectors: Matrix, allocator: Allocator) ![]f32 {
    const dim = vectors.cols;
    const num_vectors = vectors.rows;

    var centroid = try allocator.alloc(f32, dim);
    errdefer allocator.free(centroid);

    // Initialize centroid to zero
    @memset(centroid, 0.0);

    // Sum all vectors
    for (0..num_vectors) |i| {
        const row_start = i * dim;
        const vector = vectors.data[row_start .. row_start + dim];

        // Use SIMD for power-of-2 dimensions >= 8
        if (isPowerOfTwo(dim) and dim >= 8) {
            const VecSize = 8;
            const Vec = @Vector(VecSize, f32);

            var j: usize = 0;
            while (j + VecSize <= dim) : (j += VecSize) {
                const cent_vec: Vec = centroid[j..][0..VecSize].*;
                const vec: Vec = vector[j..][0..VecSize].*;
                const result = cent_vec + vec;
                centroid[j..][0..VecSize].* = result;
            }
        } else {
            // Scalar fallback
            for (vector, 0..) |val, j| {
                centroid[j] += val;
            }
        }
    }

    // Divide by number of vectors to get mean
    const n_f32 = @as(f32, @floatFromInt(num_vectors));
    if (isPowerOfTwo(dim) and dim >= 8) {
        const VecSize = 8;
        const Vec = @Vector(VecSize, f32);
        const n_vec: Vec = @splat(n_f32);

        var j: usize = 0;
        while (j + VecSize <= dim) : (j += VecSize) {
            const cent_vec: Vec = centroid[j..][0..VecSize].*;
            const result = cent_vec / n_vec;
            centroid[j..][0..VecSize].* = result;
        }
    } else {
        for (centroid) |*val| {
            val.* /= n_f32;
        }
    }

    return centroid;
}

// Tests
const testing = std.testing;

test "computeCentroid - known vectors" {
    var vectors = try Matrix.init(testing.allocator, 2, 2);
    defer vectors.deinit();

    // [[1.0, 2.0], [3.0, 4.0]]
    vectors.set(0, 0, 1.0);
    vectors.set(0, 1, 2.0);
    vectors.set(1, 0, 3.0);
    vectors.set(1, 1, 4.0);

    const centroid = try computeCentroid(vectors, testing.allocator);
    defer testing.allocator.free(centroid);

    // Expected: [2.0, 3.0]
    try testing.expectApproxEqAbs(@as(f32, 2.0), centroid[0], 1e-6);
    try testing.expectApproxEqAbs(@as(f32, 3.0), centroid[1], 1e-6);
}

test "computeCentroid - single vector" {
    var vectors = try Matrix.init(testing.allocator, 1, 4);
    defer vectors.deinit();

    vectors.set(0, 0, 1.0);
    vectors.set(0, 1, 2.0);
    vectors.set(0, 2, 3.0);
    vectors.set(0, 3, 4.0);

    const centroid = try computeCentroid(vectors, testing.allocator);
    defer testing.allocator.free(centroid);

    // Centroid should equal the vector
    try testing.expectApproxEqAbs(@as(f32, 1.0), centroid[0], 1e-6);
    try testing.expectApproxEqAbs(@as(f32, 2.0), centroid[1], 1e-6);
    try testing.expectApproxEqAbs(@as(f32, 3.0), centroid[2], 1e-6);
    try testing.expectApproxEqAbs(@as(f32, 4.0), centroid[3], 1e-6);
}

test "computeCentroid - zero vectors" {
    var vectors = try Matrix.init(testing.allocator, 3, 2);
    defer vectors.deinit();

    @memset(vectors.data, 0.0);

    const centroid = try computeCentroid(vectors, testing.allocator);
    defer testing.allocator.free(centroid);

    try testing.expectApproxEqAbs(@as(f32, 0.0), centroid[0], 1e-6);
    try testing.expectApproxEqAbs(@as(f32, 0.0), centroid[1], 1e-6);
}

test "computeCentroid - SIMD path (power-of-2 dimension)" {
    var vectors = try Matrix.init(testing.allocator, 3, 8);
    defer vectors.deinit();

    // Set to simple values for easy verification
    for (0..3) |i| {
        for (0..8) |j| {
            vectors.set(i, j, @floatFromInt(i + 1));
        }
    }

    const centroid = try computeCentroid(vectors, testing.allocator);
    defer testing.allocator.free(centroid);

    // Mean of [1,2,3] = 2
    for (centroid) |val| {
        try testing.expectApproxEqAbs(@as(f32, 2.0), val, 1e-6);
    }
}
