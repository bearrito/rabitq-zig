# Change: Refactor Projection to Rotation Matrix

## Why
Current codebase uses misleading "projection" terminology for what the RaBitQ paper calls a "random orthogonal matrix" (rotation). This causes semantic confusion and implementation bugs.

**Paper specification (Section 3.1.2)**:
> "let P be a random orthogonal matrix"
> "the transformation simply rotates the codebook because the matrix P is orthogonal"

**Current problems**:
1. Variable names use "projection" throughout codebase
2. Function `createRandomOrthogonalProjection(D, d)` accepts d ≠ D, suggesting dimensionality reduction
3. Tests incorrectly use d < D (e.g., 64D → 32D), causing failures
4. Algorithm requires D × D rotation (P^(-1) = P^T), not D × d projection

**Root cause**: Tests are failing because projection (d < D) creates trailing zeros that get incorrectly quantized, causing multiple bits to be set when only one should be.

## What Changes
Comprehensive refactor to match RaBitQ paper semantics:

### **BREAKING** API Changes
1. **Matrix module**:
   - **REMOVED**: `createRandomOrthogonalProjection(allocator, D, d, seed)`
   - **ADDED**: `createRandomOrthogonalRotation(allocator, D, seed)`
   - Enforce: rotation matrix is square (D × D)

2. **QuantizedData struct**:
   - Rename: `projection: Matrix` → `rotation: Matrix`
   - Clarify: `dimension` refers to D (same as rotation.rows and rotation.cols)

3. **Function signatures**:
   - `quantizeVectorsFromRaw(raw_vectors, projection, allocator)` → `quantizeVectorsFromRaw(raw_vectors, rotation, allocator)`
   - `preprocessQuery(query, centroid, projection, allocator)` → `preprocessQuery(query, centroid, rotation, allocator)`

### Code Changes
- Rename all `projection` variables to `rotation`
- Update all comments and documentation
- Fix test dimensions: d = D (not d < D)
- Add rotation verification tests (P^T P = I)

### Test Fixes
- **isolated vectors test**: Change d = 32 to d = 64
- **SIFT-like test**: Change d = 64 to d = 128  
- **Voronoi test**: Change d = 64 to d = 128
- All tests should use rotation (D × D), not projection (D × d)

## Impact
- **Affected specs**: `matrix-operations`, `rabitq-quantization`, `rabitq-query`
- **Affected code**: All 3 main modules + all integration tests
- **Breaking changes**: Function names, parameter lists, struct fields
- **Benefits**: Correct semantics, passing tests, paper-compliant implementation
- **Trade-offs**: Breaking API (acceptable pre-1.0)
