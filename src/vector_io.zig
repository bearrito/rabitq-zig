const std = @import("std");
const Allocator = std.mem.Allocator;
const matrix = @import("matrix.zig");
const Matrix = matrix.Matrix;
const isPowerOfTwo = matrix.isPowerOfTwo;

/// Errors that can occur during vector I/O operations
pub const VectorIOError = error{
    /// File not found at specified path
    FileNotFound,
    /// File format is invalid or corrupted
    InvalidFormat,
    /// Dimension values differ between vectors
    DimensionMismatch,
    /// Dimension is not a power of 2
    InvalidDimension,
    /// Unexpected end of file while reading
    UnexpectedEOF,
    /// Memory allocation failed
    OutOfMemory,
};

/// Load vectors from an fvecs format file into a Matrix
///
/// The fvecs format stores vectors as:
/// [dimension: u32][vector_data: f32 × dimension][dimension: u32][vector_data: f32 × dimension]...
///
/// Parameters:
///   - allocator: Memory allocator for Matrix
///   - path: File path to fvecs file
///   - max_vectors: Optional limit on vectors to load (null = load all)
///
/// Returns:
///   - Matrix with rows = number of vectors loaded, cols = dimension
///   - Error if file invalid or dimensions inconsistent
///
/// Performance: O(N*D) where N = vectors, D = dimension
///
/// Example:
/// ```
/// var vectors = try loadVectorsFromFile(allocator, "sift_base.fvecs", 1000);
/// defer vectors.deinit();
/// // vectors is Matrix(1000, 128) for SIFT data
/// ```
pub fn loadVectorsFromFile(
    allocator: Allocator,
    path: []const u8,
    max_vectors: ?usize,
) VectorIOError!Matrix {
    // Open file for reading
    const file = std.fs.cwd().openFile(path, .{}) catch |err| {
        return switch (err) {
            error.FileNotFound => VectorIOError.FileNotFound,
            else => VectorIOError.InvalidFormat,
        };
    };
    defer file.close();

    // Get file size to calculate vector count
    const file_size = file.getEndPos() catch return VectorIOError.InvalidFormat;

    if (file_size < 4) {
        return VectorIOError.InvalidFormat; // Not even enough for dimension
    }

    // Read first dimension to determine vector size
    var dim_bytes: [4]u8 = undefined;
    _ = file.read(&dim_bytes) catch return VectorIOError.InvalidFormat;
    const dimension = std.mem.readInt(u32, &dim_bytes, .little);

    // Validate dimension is power of 2
    if (!isPowerOfTwo(dimension)) {
        std.debug.print("Error: Dimension {} is not a power of 2\n", .{dimension});
        return VectorIOError.InvalidDimension;
    }

    // Calculate bytes per vector: 4 (dimension) + dimension * 4 (f32 values)
    const bytes_per_vector = 4 + dimension * 4;

    // Validate file size is consistent with format
    if (file_size % bytes_per_vector != 0) {
        return VectorIOError.InvalidFormat;
    }

    // Calculate total vector count in file
    const total_vectors = file_size / bytes_per_vector;

    // Determine how many vectors to actually load
    const vectors_to_load = if (max_vectors) |max| @min(max, total_vectors) else total_vectors;

    if (vectors_to_load == 0) {
        return VectorIOError.InvalidFormat; // Empty result
    }

    // Allocate Matrix for all vectors
    var result = Matrix.init(allocator, vectors_to_load, dimension) catch |err| {
        return switch (err) {
            error.OutOfMemory => VectorIOError.OutOfMemory,
            error.InvalidDimensions => VectorIOError.InvalidDimension,
        };
    };
    errdefer result.deinit();

    // Reset file to beginning
    file.seekTo(0) catch return VectorIOError.InvalidFormat;

    // Read vectors one by one
    var vec_index: usize = 0;
    while (vec_index < vectors_to_load) : (vec_index += 1) {
        // Read dimension prefix
        _ = file.read(&dim_bytes) catch return VectorIOError.UnexpectedEOF;
        const vec_dim = std.mem.readInt(u32, &dim_bytes, .little);

        // Validate dimension matches
        if (vec_dim != dimension) {
            std.debug.print("Error: Dimension mismatch at vector {}: expected {}, got {}\n", .{ vec_index, dimension, vec_dim });
            return VectorIOError.DimensionMismatch;
        }

        // Read vector data directly into Matrix row
        const row_start = vec_index * dimension;
        const row_data = result.data[row_start .. row_start + dimension];

        // Read as bytes then interpret as f32 array
        const byte_count = dimension * @sizeOf(f32);
        const bytes_read = file.read(std.mem.sliceAsBytes(row_data)) catch return VectorIOError.UnexpectedEOF;

        if (bytes_read != byte_count) {
            std.debug.print("Error: Unexpected EOF while reading vector {}\n", .{vec_index});
            return VectorIOError.UnexpectedEOF;
        }
    }

    return result;
}

// Tests
test "fvecs format - single vector" {
    const testing = std.testing;

    // Create a test fvecs file with one 4D vector
    const test_file_path = "test_single.fvecs";
    defer std.fs.cwd().deleteFile(test_file_path) catch {};

    // Write test data: dimension=4, vector=[1.0, 2.0, 3.0, 4.0]
    const file = try std.fs.cwd().createFile(test_file_path, .{});
    defer file.close();

    var dim_bytes: [4]u8 = undefined;
    std.mem.writeInt(u32, &dim_bytes, 4, .little);
    try file.writeAll(&dim_bytes);

    const vector_data = [_]f32{ 1.0, 2.0, 3.0, 4.0 };
    try file.writeAll(std.mem.sliceAsBytes(&vector_data));

    // Load and verify
    var result = try loadVectorsFromFile(testing.allocator, test_file_path, null);
    defer result.deinit();

    try testing.expectEqual(@as(usize, 1), result.rows);
    try testing.expectEqual(@as(usize, 4), result.cols);
    try testing.expectEqual(@as(f32, 1.0), result.get(0, 0));
    try testing.expectEqual(@as(f32, 2.0), result.get(0, 1));
    try testing.expectEqual(@as(f32, 3.0), result.get(0, 2));
    try testing.expectEqual(@as(f32, 4.0), result.get(0, 3));
}

test "fvecs format - multiple vectors" {
    const testing = std.testing;

    const test_file_path = "test_multiple.fvecs";
    defer std.fs.cwd().deleteFile(test_file_path) catch {};

    // Write 3 vectors of dimension 2
    const file = try std.fs.cwd().createFile(test_file_path, .{});
    defer file.close();

    var dim_bytes: [4]u8 = undefined;
    std.mem.writeInt(u32, &dim_bytes, 2, .little);

    // Vector 1: [1.0, 2.0]
    try file.writeAll(&dim_bytes);
    try file.writeAll(std.mem.sliceAsBytes(&[_]f32{ 1.0, 2.0 }));

    // Vector 2: [3.0, 4.0]
    try file.writeAll(&dim_bytes);
    try file.writeAll(std.mem.sliceAsBytes(&[_]f32{ 3.0, 4.0 }));

    // Vector 3: [5.0, 6.0]
    try file.writeAll(&dim_bytes);
    try file.writeAll(std.mem.sliceAsBytes(&[_]f32{ 5.0, 6.0 }));

    // Load all vectors
    var result = try loadVectorsFromFile(testing.allocator, test_file_path, null);
    defer result.deinit();

    try testing.expectEqual(@as(usize, 3), result.rows);
    try testing.expectEqual(@as(usize, 2), result.cols);

    // Verify vector 1
    try testing.expectEqual(@as(f32, 1.0), result.get(0, 0));
    try testing.expectEqual(@as(f32, 2.0), result.get(0, 1));

    // Verify vector 2
    try testing.expectEqual(@as(f32, 3.0), result.get(1, 0));
    try testing.expectEqual(@as(f32, 4.0), result.get(1, 1));

    // Verify vector 3
    try testing.expectEqual(@as(f32, 5.0), result.get(2, 0));
    try testing.expectEqual(@as(f32, 6.0), result.get(2, 1));
}

test "fvecs format - load N vectors" {
    const testing = std.testing;

    const test_file_path = "test_limit.fvecs";
    defer std.fs.cwd().deleteFile(test_file_path) catch {};

    // Write 5 vectors but only load 2
    const file = try std.fs.cwd().createFile(test_file_path, .{});
    defer file.close();

    var dim_bytes: [4]u8 = undefined;
    std.mem.writeInt(u32, &dim_bytes, 2, .little);

    var i: usize = 0;
    while (i < 5) : (i += 1) {
        try file.writeAll(&dim_bytes);
        const val = @as(f32, @floatFromInt(i));
        try file.writeAll(std.mem.sliceAsBytes(&[_]f32{ val, val + 0.5 }));
    }

    // Load only 2 vectors
    var result = try loadVectorsFromFile(testing.allocator, test_file_path, 2);
    defer result.deinit();

    try testing.expectEqual(@as(usize, 2), result.rows);
    try testing.expectEqual(@as(usize, 2), result.cols);
}

test "fvecs format - invalid dimension (non-power-of-2)" {
    const testing = std.testing;

    const test_file_path = "test_invalid_dim.fvecs";
    defer std.fs.cwd().deleteFile(test_file_path) catch {};

    const file = try std.fs.cwd().createFile(test_file_path, .{});
    defer file.close();

    // Write dimension = 3 (not power of 2)
    var dim_bytes: [4]u8 = undefined;
    std.mem.writeInt(u32, &dim_bytes, 3, .little);
    try file.writeAll(&dim_bytes);
    try file.writeAll(std.mem.sliceAsBytes(&[_]f32{ 1.0, 2.0, 3.0 }));

    const result = loadVectorsFromFile(testing.allocator, test_file_path, null);
    try testing.expectError(VectorIOError.InvalidDimension, result);
}

test "fvecs format - dimension mismatch" {
    const testing = std.testing;

    const test_file_path = "test_dim_mismatch.fvecs";
    defer std.fs.cwd().deleteFile(test_file_path) catch {};

    const file = try std.fs.cwd().createFile(test_file_path, .{});
    defer file.close();

    // First vector: dimension 4
    var dim_bytes: [4]u8 = undefined;
    std.mem.writeInt(u32, &dim_bytes, 4, .little);
    try file.writeAll(&dim_bytes);
    try file.writeAll(std.mem.sliceAsBytes(&[_]f32{ 1.0, 2.0, 3.0, 4.0 }));

    // Second vector: dimension header says 2 (mismatch!) but we write 4 f32s to keep file size valid
    std.mem.writeInt(u32, &dim_bytes, 2, .little);
    try file.writeAll(&dim_bytes);
    try file.writeAll(std.mem.sliceAsBytes(&[_]f32{ 5.0, 6.0, 7.0, 8.0 }));

    const result = loadVectorsFromFile(testing.allocator, test_file_path, null);
    try testing.expectError(VectorIOError.DimensionMismatch, result);
}

test "fvecs format - file not found" {
    const testing = std.testing;

    const result = loadVectorsFromFile(testing.allocator, "nonexistent.fvecs", null);
    try testing.expectError(VectorIOError.FileNotFound, result);
}

test "fvecs format - SIFT dimension (128)" {
    const testing = std.testing;

    const test_file_path = "test_sift.fvecs";
    defer std.fs.cwd().deleteFile(test_file_path) catch {};

    const file = try std.fs.cwd().createFile(test_file_path, .{});
    defer file.close();

    // Write one 128-dimensional vector (SIFT size)
    var dim_bytes: [4]u8 = undefined;
    std.mem.writeInt(u32, &dim_bytes, 128, .little);
    try file.writeAll(&dim_bytes);

    var vector_data: [128]f32 = undefined;
    for (&vector_data, 0..) |*val, i| {
        val.* = @floatFromInt(i);
    }
    try file.writeAll(std.mem.sliceAsBytes(&vector_data));

    // Load and verify
    var result = try loadVectorsFromFile(testing.allocator, test_file_path, null);
    defer result.deinit();

    try testing.expectEqual(@as(usize, 1), result.rows);
    try testing.expectEqual(@as(usize, 128), result.cols);
    try testing.expectEqual(@as(f32, 0.0), result.get(0, 0));
    try testing.expectEqual(@as(f32, 127.0), result.get(0, 127));
}
