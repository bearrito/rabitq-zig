const std = @import("std");
const Allocator = std.mem.Allocator;
const Random = std.Random;

/// Errors that can occur during matrix operations
pub const MatrixError = error{
    /// Dimensions are zero, negative, or not powers of 2
    InvalidDimensions,
    /// Memory allocation failed
    OutOfMemory,
};

/// Matrix structure for storing orthogonal projection matrices
/// Dimensions must be powers of 2 for optimal SIMD performance
pub const Matrix = struct {
    allocator: Allocator,
    rows: usize,
    cols: usize,
    data: []f32, // row-major storage

    /// Initialize a matrix with given dimensions (does not populate data)
    pub fn init(allocator: Allocator, rows: usize, cols: usize) MatrixError!Matrix {
        const data = try allocator.alloc(f32, rows * cols);
        return Matrix{
            .allocator = allocator,
            .rows = rows,
            .cols = cols,
            .data = data,
        };
    }

    /// Free all memory associated with this matrix
    pub fn deinit(self: *Matrix) void {
        self.allocator.free(self.data);
    }

    /// Get element at (row, col)
    pub fn get(self: *const Matrix, row: usize, col: usize) f32 {
        return self.data[row * self.cols + col];
    }

    /// Set element at (row, col)
    pub fn set(self: *Matrix, row: usize, col: usize, value: f32) void {
        self.data[row * self.cols + col] = value;
    }
};

/// Check if a number is a power of 2
pub fn isPowerOfTwo(n: usize) bool {
    return n > 0 and (n & (n - 1)) == 0;
}

/// Generate random Gaussian (normal) distributed number using Box-Muller transform
fn randomGaussian(rand: Random) f32 {
    const uniform1 = rand.float(f32);
    const uniform2 = rand.float(f32);

    const mag = @sqrt(-2.0 * @log(uniform1));
    const angle = 2.0 * std.math.pi * uniform2;

    return mag * @cos(angle);
}

/// Compute dot product of two vectors using SIMD when possible
fn dotProduct(a: []const f32, b: []const f32) f32 {
    std.debug.assert(a.len == b.len);

    var sum: f32 = 0.0;
    const len = a.len;

    // Use SIMD for power-of-2 lengths >= 8
    // Note: All power-of-2 values >= 8 are divisible by 8, so no remainder
    if (isPowerOfTwo(len) and len >= 8) {
        const VecSize = 8;
        const Vec = @Vector(VecSize, f32);

        var i: usize = 0;
        var vec_sum = @as(Vec, @splat(0.0));

        while (i + VecSize <= len) : (i += VecSize) {
            const vec_a: Vec = a[i..][0..VecSize].*;
            const vec_b: Vec = b[i..][0..VecSize].*;
            vec_sum += vec_a * vec_b;
        }

        // Reduce vector sum using horizontal add intrinsic
        sum = @reduce(.Add, vec_sum);
    } else {
        // Fallback scalar implementation
        for (a, b) |ai, bi| {
            sum += ai * bi;
        }
    }

    return sum;
}

/// Compute Euclidean norm of a vector using SIMD when possible
fn vectorNorm(v: []const f32) f32 {
    const sum_sq = dotProduct(v, v);
    return @sqrt(sum_sq);
}

/// Normalize a vector in-place using SIMD when possible
fn normalizeVector(v: []f32) void {
    const norm = vectorNorm(v);
    if (norm > 0.0) {
        const len = v.len;

        // Use SIMD for power-of-2 lengths >= 8
        // Note: All power-of-2 values >= 8 are divisible by 8, so no remainder
        if (isPowerOfTwo(len) and len >= 8) {
            const VecSize = 8;
            const Vec = @Vector(VecSize, f32);
            const norm_vec: Vec = @splat(norm);

            var i: usize = 0;
            while (i + VecSize <= len) : (i += VecSize) {
                const vec: Vec = v[i..][0..VecSize].*;
                const result = vec / norm_vec;
                v[i..][0..VecSize].* = result;
            }
        } else {
            // Fallback scalar implementation
            for (v) |*vi| {
                vi.* /= norm;
            }
        }
    }
}

/// Subtract projection of `b` from `a`: a = a - dot(a,b) * b
/// Uses SIMD operations when possible
fn subtractProjection(a: []f32, b: []const f32) void {
    std.debug.assert(a.len == b.len);

    const dot = dotProduct(a, b);
    const len = a.len;

    // Use SIMD for power-of-2 lengths >= 8
    // Note: All power-of-2 values >= 8 are divisible by 8, so no remainder
    if (isPowerOfTwo(len) and len >= 8) {
        const VecSize = 8;
        const Vec = @Vector(VecSize, f32);
        const dot_vec: Vec = @splat(dot);

        var i: usize = 0;
        while (i + VecSize <= len) : (i += VecSize) {
            const vec_a: Vec = a[i..][0..VecSize].*;
            const vec_b: Vec = b[i..][0..VecSize].*;
            const result = vec_a - dot_vec * vec_b;
            a[i..][0..VecSize].* = result;
        }
    } else {
        // Fallback scalar implementation
        for (a, b) |*ai, bi| {
            ai.* -= dot * bi;
        }
    }
}

/// Modified Gram-Schmidt orthogonalization (operates on columns)
/// More numerically stable than classical Gram-Schmidt
fn modifiedGramSchmidt(matrix: *Matrix) void {
    const rows = matrix.rows;
    const cols = matrix.cols;

    var col: usize = 0;
    while (col < cols) : (col += 1) {
        // Get pointer to current column
        var current_col = matrix.allocator.alloc(f32, rows) catch unreachable;
        defer matrix.allocator.free(current_col);

        var row: usize = 0;
        while (row < rows) : (row += 1) {
            current_col[row] = matrix.get(row, col);
        }

        // Orthogonalize against previous columns
        var prev_col: usize = 0;
        while (prev_col < col) : (prev_col += 1) {
            var prev_col_data = matrix.allocator.alloc(f32, rows) catch unreachable;
            defer matrix.allocator.free(prev_col_data);

            row = 0;
            while (row < rows) : (row += 1) {
                prev_col_data[row] = matrix.get(row, prev_col);
            }

            subtractProjection(current_col, prev_col_data);
        }

        // Normalize current column
        normalizeVector(current_col);

        // Write back to matrix
        row = 0;
        while (row < rows) : (row += 1) {
            matrix.set(row, col, current_col[row]);
        }
    }
}

/// Create a random orthogonal rotation matrix (D × D)
///
/// Generates a D × D orthogonal matrix for RaBitQ codebook rotation per paper specification.
/// Uses QR decomposition via Modified Gram-Schmidt on a random Gaussian matrix.
///
/// Parameters:
///   - allocator: Memory allocator for matrix data
///   - D: Matrix dimension (must be power of 2, produces D × D matrix)
///   - seed: Random seed for reproducible generation
///
/// Returns:
///   - D × D orthogonal matrix where P^T P = I
///   - MatrixError.InvalidDimensions if D is not power of 2
///   - MatrixError.OutOfMemory if allocation fails
///
/// Performance: O(D^3) time, O(D^2) space
/// SIMD optimized for power-of-2 dimensions
///
/// Example:
/// ```
/// var rotation = try createRandomOrthogonalRotation(allocator, 128, 42);
/// defer rotation.deinit();
/// ```
pub fn createRandomOrthogonalRotation(
    allocator: Allocator,
    D: usize,
    seed: u64,
) MatrixError!Matrix {
    // Validate dimension
    if (D == 0) {
        return MatrixError.InvalidDimensions;
    }

    if (!isPowerOfTwo(D)) {
        std.debug.print("Error: Dimension must be power of 2. Got D={}\n", .{D});
        return MatrixError.InvalidDimensions;
    }

    // Initialize D × D matrix
    var matrix = try Matrix.init(allocator, D, D);
    errdefer matrix.deinit();

    // Create seeded RNG
    var prng = std.Random.DefaultPrng.init(seed);
    const rand = prng.random();

    // Fill with random Gaussian values
    for (matrix.data) |*value| {
        value.* = randomGaussian(rand);
    }

    // Apply Modified Gram-Schmidt to get orthonormal columns
    // For square matrix, orthonormal columns → orthogonal matrix
    modifiedGramSchmidt(&matrix);

    return matrix;
}

// Tests
test "isPowerOfTwo" {
    try std.testing.expect(isPowerOfTwo(1));
    try std.testing.expect(isPowerOfTwo(2));
    try std.testing.expect(isPowerOfTwo(4));
    try std.testing.expect(isPowerOfTwo(8));
    try std.testing.expect(isPowerOfTwo(128));
    try std.testing.expect(isPowerOfTwo(1024));

    try std.testing.expect(!isPowerOfTwo(0));
    try std.testing.expect(!isPowerOfTwo(3));
    try std.testing.expect(!isPowerOfTwo(100));
    try std.testing.expect(!isPowerOfTwo(768));
}

test "Matrix init and deinit" {
    var matrix = try Matrix.init(std.testing.allocator, 4, 4);
    defer matrix.deinit();

    try std.testing.expectEqual(@as(usize, 4), matrix.rows);
    try std.testing.expectEqual(@as(usize, 4), matrix.cols);
    try std.testing.expectEqual(@as(usize, 16), matrix.data.len);
}

test "Matrix get and set" {
    var matrix = try Matrix.init(std.testing.allocator, 2, 2);
    defer matrix.deinit();

    matrix.set(0, 0, 1.0);
    matrix.set(0, 1, 2.0);
    matrix.set(1, 0, 3.0);
    matrix.set(1, 1, 4.0);

    try std.testing.expectEqual(@as(f32, 1.0), matrix.get(0, 0));
    try std.testing.expectEqual(@as(f32, 2.0), matrix.get(0, 1));
    try std.testing.expectEqual(@as(f32, 3.0), matrix.get(1, 0));
    try std.testing.expectEqual(@as(f32, 4.0), matrix.get(1, 1));
}

test "createRandomOrthogonalRotation - invalid dimension zero" {
    const result = createRandomOrthogonalRotation(std.testing.allocator, 0, 42);
    try std.testing.expectError(MatrixError.InvalidDimensions, result);
}

test "createRandomOrthogonalRotation - invalid dimension non-power-of-2" {
    const result = createRandomOrthogonalRotation(std.testing.allocator, 100, 42);
    try std.testing.expectError(MatrixError.InvalidDimensions, result);
}

test "createRandomOrthogonalRotation - valid power-of-2 dimension" {
    var rotation = try createRandomOrthogonalRotation(std.testing.allocator, 8, 42);
    defer rotation.deinit();

    // Verify square matrix
    try std.testing.expectEqual(@as(usize, 8), rotation.rows);
    try std.testing.expectEqual(@as(usize, 8), rotation.cols);
}

test "createRandomOrthogonalRotation - reproducibility with same seed" {
    var rotation1 = try createRandomOrthogonalRotation(std.testing.allocator, 4, 123);
    defer rotation1.deinit();

    var rotation2 = try createRandomOrthogonalRotation(std.testing.allocator, 4, 123);
    defer rotation2.deinit();

    // Same seed should produce identical matrices
    for (rotation1.data, rotation2.data) |v1, v2| {
        try std.testing.expectEqual(v1, v2);
    }
}

test "createRandomOrthogonalRotation - different seeds produce different matrices" {
    var rotation1 = try createRandomOrthogonalRotation(std.testing.allocator, 4, 123);
    defer rotation1.deinit();

    var rotation2 = try createRandomOrthogonalRotation(std.testing.allocator, 4, 456);
    defer rotation2.deinit();

    var different = false;
    for (rotation1.data, rotation2.data) |v1, v2| {
        if (v1 != v2) {
            different = true;
            break;
        }
    }
    try std.testing.expect(different);
}

test "createRandomOrthogonalRotation - orthogonality property" {
    var rotation = try createRandomOrthogonalRotation(std.testing.allocator, 4, 42);
    defer rotation.deinit();

    // Verify P^T * P = I (rotation matrix property)
    const D = rotation.cols;
    var i: usize = 0;
    while (i < D) : (i += 1) {
        var j: usize = 0;
        while (j < D) : (j += 1) {
            // Compute (P^T * P)[i,j] = dot product of column i and column j
            var col_i = try std.testing.allocator.alloc(f32, rotation.rows);
            defer std.testing.allocator.free(col_i);
            var col_j = try std.testing.allocator.alloc(f32, rotation.rows);
            defer std.testing.allocator.free(col_j);

            var k: usize = 0;
            while (k < rotation.rows) : (k += 1) {
                col_i[k] = rotation.get(k, i);
                col_j[k] = rotation.get(k, j);
            }

            const dot = dotProduct(col_i, col_j);
            const expected: f32 = if (i == j) 1.0 else 0.0;
            const tolerance = 1e-5;

            try std.testing.expectApproxEqAbs(expected, dot, tolerance);
        }
    }
}
