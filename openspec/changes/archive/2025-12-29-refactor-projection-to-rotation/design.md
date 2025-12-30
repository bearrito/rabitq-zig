# Design: Refactor Projection to Rotation Matrix

## Context
RaBitQ paper (Section 3.1) specifies using a random orthogonal matrix P for codebook rotation, not projection. Current implementation uses misleading terminology and accepts non-square matrices.

## Goals / Non-Goals

### Goals
- Match RaBitQ paper specification exactly
- Enforce rotation semantics (D × D orthogonal matrix)
- Fix test failures caused by incorrect dimensionality
- Clear, accurate variable naming

### Non-Goals
- Not supporting dimensionality reduction (d < D)
- Not maintaining backward compatibility (breaking change acceptable)
- Not changing quantization algorithm (only fixing matrix semantics)

## Mathematical Specification (from RaBitQ Paper)

### Codebook Construction (Section 3.1.2)

**Base codebook**:
```
C := {±1/√D}^D
```
All 2^D combinations of ±1/√D values.

**Random rotation**:
```
P: random orthogonal matrix (D × D)
P^T P = I  (orthogonality property)
P^(-1) = P^T  (inverse equals transpose)
```

**Rotated codebook**:
```
C_rand := {Px | x ∈ C}
```

### Quantization Algorithm (Section 3.1.3)

For normalized data vector o ∈ ℝ^D:

**Find nearest codebook vector**:
```
x̄ = argmax_{x ∈ C} ⟨o, Px⟩
```

**Inner product invariance** (key property):
```
⟨o, Px⟩ = ⟨P^(-1)o, P^(-1)Px⟩ = ⟨P^T o, x⟩
```

**This only works if P is square (D × D)**! If P were D × d:
- P^T would be d × D
- ⟨P^T o, x⟩ would have dimension mismatch

**Quantization steps**:
1. Compute: P^T o (inverse transform)
2. Store: signs of P^T o as D-bit binary string x̄_b ∈ {0,1}^D
3. Reconstruct: x̄ = (2x̄_b - 1_D)/√D where 1_D is all-ones vector
4. Quantized vector: ō = Px̄

**Binary encoding**:
```
x̄_b[i] = 1  ⟹  x̄[i] = +1/√D
x̄_b[i] = 0  ⟹  x̄[i] = -1/√D
```

## Implementation Requirements

### Matrix Module

**Function**: `createRandomOrthogonalRotation(allocator, D, seed)`

**Requirements**:
- Returns D × D orthogonal matrix
- Orthogonality: P^T P = I (within floating-point tolerance)
- Randomness: Uniformly sampled from rotation group SO(D)
- Deterministic: Same seed produces same matrix

**Verification**:
```zig
// Test orthogonality
const P_T_P = P^T × P
for (0..D) |i| {
    for (0..D) |j| {
        const expected = if (i == j) 1.0 else 0.0;
        expectApproxEqAbs(expected, P_T_P.get(i, j), 1e-6);
    }
}
```

### Quantization Module

**QuantizedData structure**:
```zig
pub const QuantizedData = struct {
    hypercube_bits: []u64,      // N × ⌈D/64⌉ bits
    bits_per_vector: usize,     // ⌈D/64⌉
    corrective_1: []f32,        // N values
    corrective_2: []f32,        // N values
    centroid: []f32,            // D dimensions
    rotation: Matrix,           // D × D orthogonal (was: projection)
    dimension: usize,           // D (equals rotation.rows and rotation.cols)
    allocator: Allocator,
};
```

**Invariants**:
- `rotation.rows == rotation.cols == dimension`
- `bits_per_vector == (dimension + 63) / 64`
- `hypercube_bits.len == num_vectors * bits_per_vector`

**Algorithm flow**:
```
For each vector v:
1. Center: v_centered = v - centroid
2. Normalize: v_norm = v_centered / ||v_centered||
3. Rotate: v_rotated = P^T × v_norm  (inverse transform)
4. Quantize: store signs of v_rotated as D bits
5. Store: corrective factors for distance estimation
```

### Query Module

**preprocessQuery function**:
```zig
fn preprocessQuery(
    query: []const f32,
    centroid: []const f32,
    rotation: Matrix,  // D × D (was: projection)
    allocator: Allocator,
) !QueryPreprocessData
```

**Algorithm**:
```
1. Center: q_centered = query - centroid
2. Compute norm: norm = ||q_centered||
3. Normalize: q_norm = q_centered / norm
4. Rotate: q_rotated = P^T × q_norm
5. Return: q_rotated and norm
```

**Distance estimation**: Uses rotated query against bit-packed dataset.

## Test Specifications

### Rotation Verification Test

```zig
test "createRandomOrthogonalRotation - orthogonality" {
    const D = 64;
    const rotation = try createRandomOrthogonalRotation(allocator, D, 42);
    defer rotation.deinit();
    
    // Verify square
    try testing.expectEqual(D, rotation.rows);
    try testing.expectEqual(D, rotation.cols);
    
    // Verify P^T P = I
    var P_T_P = try matrixMultiply(rotation.transpose(), rotation, allocator);
    defer P_T_P.deinit();
    
    for (0..D) |i| {
        for (0..D) |j| {
            const expected = if (i == j) 1.0 else 0.0;
            try testing.expectApproxEqAbs(expected, P_T_P.get(i, j), 1e-5);
        }
    }
}
```

### Integration Test Fixes

**Isolated vectors** (64D):
- Was: D=64, d=32 (projection) ❌
- Now: D=64, d=64 (rotation) ✅

**SIFT-like** (128D):
- Was: D=128, d=64 (projection) ❌
- Now: D=128, d=128 (rotation) ✅

**Voronoi clustering** (128D):
- Was: D=128, d=64 (projection) ❌
- Now: D=128, d=128 (rotation) ✅

## Migration Strategy

### Phase 1: Matrix Module
1. Create `createRandomOrthogonalRotation(D)` with D × D enforcement
2. Add orthogonality verification test
3. Remove old `createRandomOrthogonalProjection(D, d)` function

### Phase 2: Quantization Module
1. Rename `QuantizedData.projection` → `.rotation`
2. Update `quantizeVectorsFromRaw` parameter name
3. Update all internal variable names
4. Update comments

### Phase 3: Query Module
1. Update `preprocessQuery` parameter name
2. Rename all rotation-related variables
3. Update `estimateDistance` comments

### Phase 4: Tests
1. Fix test dimension parameters (d = D)
2. Update test comments
3. Add rotation verification tests
4. Verify all tests pass

## Validation

**Correctness checks**:
- All rotation matrices are D × D ✓
- Orthogonality: P^T P = I (tolerance 1e-5) ✓
- Tests pass with d = D ✓
- No trailing zeros in quantized data ✓

**Performance**: No change (same matrix operations, just clarified semantics)

## Open Questions
None - paper specification is clear and unambiguous.
