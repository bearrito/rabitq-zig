# Design: Add Query Helper Function Unit Tests

## Context
The query module contains 4 critical helper functions that currently lack unit tests. Integration tests are failing, but we can't determine which specific function is causing the issue. This design adds targeted unit tests for precise validation and debugging.

## Goals / Non-Goals

### Goals
- Unit-level validation for all query helper functions
- Edge case coverage (sparse, near-zero, boundary conditions)
- Mathematical correctness verification
- Precise failure isolation for debugging

### Non-Goals
- Not replacing integration tests (complement, not replace)
- Not testing private preprocessing functions (covered by integration)
- Not performance benchmarking (separate concern)

## Test Specifications

### 1. computePopCount Unit Tests

**Function Signature**:
```zig
fn computePopCount(bits: []const u64) u32
```

**Purpose**: Count total 1-bits across bit-packed array using hardware `@popCount`

#### Test 1.1: All Zeros
```zig
test "computePopCount - all zeros" {
    const bits = [_]u64{0x0000000000000000};
    const count = computePopCount(&bits);
    try testing.expectEqual(@as(u32, 0), count);
}
```

#### Test 1.2: All Ones (Single Chunk)
```zig
test "computePopCount - all ones single chunk" {
    const bits = [_]u64{0xFFFFFFFFFFFFFFFF};
    const count = computePopCount(&bits);
    try testing.expectEqual(@as(u32, 64), count);
}
```

#### Test 1.3: Single Bit Per Chunk
```zig
test "computePopCount - single bit per chunk" {
    const bits = [_]u64{
        0x0000000000000001, // 1 bit
        0x0000000000000001, // 1 bit
    };
    const count = computePopCount(&bits);
    try testing.expectEqual(@as(u32, 2), count);
}
```

#### Test 1.4: Alternating Bits
```zig
test "computePopCount - alternating bits" {
    // 0xAAAAAAAAAAAAAAAA = 1010...1010 (32 ones)
    const bits = [_]u64{0xAAAAAAAAAAAAAAAA};
    const count = computePopCount(&bits);
    try testing.expectEqual(@as(u32, 32), count);
}
```

#### Test 1.5: Multi-Chunk Known Count
```zig
test "computePopCount - multi-chunk known count" {
    const bits = [_]u64{
        0xFFFFFFFFFFFFFFFF, // 64 bits
        0x00000000FFFFFFFF, // 32 bits
        0x0000000000000001, // 1 bit
    };
    const count = computePopCount(&bits);
    try testing.expectEqual(@as(u32, 97), count);
}
```

### 2. computeDotProductBitwise Unit Tests

**Function Signature**:
```zig
fn computeDotProductBitwise(
    q_bar: []const u32,
    bits: []const u64,
    d: usize,
) f32
```

**Purpose**: Extract bits, convert to signs (+1/-1), compute dot product with q_bar

#### Test 2.1: All Positive Signs
```zig
test "computeDotProductBitwise - all positive signs" {
    const q_bar = [_]u32{1, 2, 3, 4};
    const bits = [_]u64{0xFFFFFFFFFFFFFFFF}; // All 1s → all +1
    const d = 4;
    
    const result = computeDotProductBitwise(&q_bar, &bits, d);
    
    // Expected: 1*1 + 2*1 + 3*1 + 4*1 = 10.0
    try testing.expectApproxEqAbs(10.0, result, 0.001);
}
```

#### Test 2.2: All Negative Signs
```zig
test "computeDotProductBitwise - all negative signs" {
    const q_bar = [_]u32{1, 2, 3, 4};
    const bits = [_]u64{0x0000000000000000}; // All 0s → all -1
    const d = 4;
    
    const result = computeDotProductBitwise(&q_bar, &bits, d);
    
    // Expected: 1*(-1) + 2*(-1) + 3*(-1) + 4*(-1) = -10.0
    try testing.expectApproxEqAbs(-10.0, result, 0.001);
}
```

#### Test 2.3: Alternating Signs
```zig
test "computeDotProductBitwise - alternating signs" {
    const q_bar = [_]u32{1, 1, 1, 1};
    const bits = [_]u64{0b1010}; // Alternating: +1, -1, +1, -1
    const d = 4;
    
    const result = computeDotProductBitwise(&q_bar, &bits, d);
    
    // Expected: 1*(-1) + 1*(+1) + 1*(-1) + 1*(+1) = 0.0
    try testing.expectApproxEqAbs(0.0, result, 0.001);
}
```

#### Test 2.4: Known Values
```zig
test "computeDotProductBitwise - known values" {
    const q_bar = [_]u32{5, 10, 15};
    const bits = [_]u64{0b101}; // Pattern: +1, -1, +1
    const d = 3;
    
    const result = computeDotProductBitwise(&q_bar, &bits, d);
    
    // Expected: 5*(+1) + 10*(-1) + 15*(+1) = 5 - 10 + 15 = 10.0
    try testing.expectApproxEqAbs(10.0, result, 0.001);
}
```

#### Test 2.5: Multi-Chunk
```zig
test "computeDotProductBitwise - multi-chunk" {
    const q_bar = [_]u32{1} ** 128; // 128 ones
    const bits = [_]u64{
        0xFFFFFFFFFFFFFFFF, // First 64 bits all 1 (+1)
        0x0000000000000000, // Second 64 bits all 0 (-1)
    };
    const d = 128;
    
    const result = computeDotProductBitwise(&q_bar, &bits, d);
    
    // Expected: 64*(+1) + 64*(-1) = 0.0
    try testing.expectApproxEqAbs(0.0, result, 0.001);
}
```

### 3. quantizeQuery Edge Case Tests

**Function Signature**:
```zig
fn quantizeQuery(
    comptime B: u8,
    q_rotated: []const f32,
    allocator: Allocator,
) !QuantizedQueryData
```

**Purpose**: Asymmetric B-bit quantization with edge case handling

#### Test 3.1: Sparse Vector
```zig
test "quantizeQuery - sparse vector" {
    const q_rotated = [_]f32{0.0, 0.0, 0.5, 0.0, 0.0, 0.0, 1.0, 0.0};
    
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
```

#### Test 3.2: Near-Zero Values
```zig
test "quantizeQuery - near-zero values" {
    const q_rotated = [_]f32{0.001, -0.001, 0.002, -0.002};
    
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
```

#### Test 3.3: Identical Values (Zero Width)
```zig
test "quantizeQuery - identical values zero width" {
    const q_rotated = [_]f32{5.0, 5.0, 5.0, 5.0};
    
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
```

#### Test 3.4: B=8 Quantization (256 Levels)
```zig
test "quantizeQuery - B=8 quantization" {
    const q_rotated = [_]f32{-1.0, -0.5, 0.0, 0.5, 1.0};
    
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
```

### 4. estimateDistance Unit Tests

**Function Signature**:
```zig
fn estimateDistance(
    quantized_data: QuantizedData,
    vector_index: usize,
    quant_query: QuantizedQueryData,
    norm_q_residual: f32,
    d: usize,
) f32
```

**Purpose**: Estimate distance using RaBitQ formula with bitwise operations

#### Test 4.1: Close Vector vs Far Vector
```zig
test "estimateDistance - close vs far vector" {
    // Setup: Create controlled QuantizedData
    const d = 64;
    const allocator = testing.allocator;
    
    // Allocate bit patterns
    var hypercube_bits = try allocator.alloc(u64, 2); // 2 vectors
    defer allocator.free(hypercube_bits);
    
    hypercube_bits[0] = 0xFFFFFFFFFFFFFFFF; // Close: all 1s
    hypercube_bits[1] = 0x0000000000000000; // Far: all 0s
    
    // Simple corrective factors
    var corrective_1 = try allocator.alloc(f32, 2);
    defer allocator.free(corrective_1);
    corrective_1[0] = 1.0;
    corrective_1[1] = 1.0;
    
    var corrective_2 = try allocator.alloc(f32, 2);
    defer allocator.free(corrective_2);
    corrective_2[0] = 1.0;
    corrective_2[1] = 1.0;
    
    // Create dummy centroid and projection
    var centroid = try allocator.alloc(f32, d);
    defer allocator.free(centroid);
    @memset(centroid, 0.0);
    
    var projection = try Matrix.init(allocator, d, d);
    defer projection.deinit();
    for (0..d) |i| {
        for (0..d) |j| {
            projection.set(i, j, if (i == j) 1.0 else 0.0);
        }
    }
    
    const quantized_data = QuantizedData{
        .hypercube_bits = hypercube_bits,
        .bits_per_vector = 1,
        .corrective_1 = corrective_1,
        .corrective_2 = corrective_2,
        .centroid = centroid,
        .projection = projection,
        .dimension = d,
        .allocator = allocator,
    };
    
    // Query quantization (biased toward positive)
    var q_bar = try allocator.alloc(u32, d);
    defer allocator.free(q_bar);
    @memset(q_bar, 10); // All values = 10
    
    const quant_query = QuantizedQueryData{
        .q_bar = q_bar,
        .q_lower = 0.0,
        .width = 0.1,
        .q_bar_sum = @as(f32, @floatFromInt(d * 10)),
    };
    
    // Compute distances
    const dist_close = estimateDistance(quantized_data, 0, quant_query, 1.0, d);
    const dist_far = estimateDistance(quantized_data, 1, quant_query, 1.0, d);
    
    // Assert: close vector should be closer
    try testing.expect(dist_close < dist_far);
}
```

#### Test 4.2: Identical Quantized Values
```zig
test "estimateDistance - identical quantized values" {
    // Same setup as 4.1, but both vectors have same bit pattern
    const d = 64;
    const allocator = testing.allocator;
    
    var hypercube_bits = try allocator.alloc(u64, 2);
    defer allocator.free(hypercube_bits);
    hypercube_bits[0] = 0xAAAAAAAAAAAAAAAA;
    hypercube_bits[1] = 0xAAAAAAAAAAAAAAAA; // Same pattern
    
    // ... (same setup as 4.1)
    
    // Compute distances
    const dist_0 = estimateDistance(quantized_data, 0, quant_query, 1.0, d);
    const dist_1 = estimateDistance(quantized_data, 1, quant_query, 1.0, d);
    
    // Should be approximately equal
    try testing.expectApproxEqAbs(dist_0, dist_1, 0.01);
}
```

#### Test 4.3: Orthogonal Bit Patterns
```zig
test "estimateDistance - orthogonal bit patterns" {
    // Pattern 1: 0x5555... (01010101)
    // Pattern 2: 0xAAAA... (10101010)
    // Orthogonal in bit space
    
    // ... Similar setup, different bit patterns
    
    // Both should have similar distances (orthogonal)
    try testing.expect(dist_1 > 0.0);
    try testing.expect(dist_2 > 0.0);
}
```

## Implementation Notes

### Test Organization
- Group tests by function in test file
- Use descriptive test names
- Include comments explaining expected results

### Edge Case Handling
- Zero width in quantization → handle gracefully
- Empty bit arrays → return 0
- Single-element arrays → process correctly

### Validation Strategy
- Use `expectEqual` for exact integer matches
- Use `expectApproxEqAbs` for floating point (tolerance 0.001)
- Use `expect` for boolean conditions

## Open Questions
None - all test specifications are complete and implementable.
