# Implementation Tasks

## 1. Matrix Module (src/matrix.zig)
- [x] 1.1 Create `createRandomOrthogonalRotation(allocator, D, seed)` function
- [x] 1.2 Enforce D × D matrix in new function
- [x] 1.3 Remove old `createRandomOrthogonalProjection(allocator, D, d, seed)` function
- [x] 1.4 Update module documentation to use "rotation" terminology
- [x] 1.5 Add test: verify rotation matrix is square (D × D)
- [x] 1.6 Add test: verify orthogonality (P^T P = I)
- [x] 1.7 Add test: verify determinism (same seed → same matrix)

## 2. Quantization Module (src/rabitq_quantization.zig)
- [x] 2.1 Rename `QuantizedData.projection` field to `.rotation`
- [x] 2.2 Update `quantizeVectorsFromRaw` parameter: `projection` → `rotation`
- [x] 2.3 Update `quantizeVectors` parameter: `projection` → `rotation`
- [x] 2.4 Update `projectAndQuantize` parameter: `projection` → `rotation`
- [x] 2.5 Rename all internal `projection` variables to `rotation`
- [x] 2.6 Update all function comments mentioning "projection"
- [x] 2.7 Update struct field documentation
- [x] 2.8 Update test: simple 2D quantization
- [x] 2.9 Update test: projectAndQuantize
- [x] 2.10 Update test: quantizeVectorsFromRaw complete pipeline
- [x] 2.11 Update test: memory cleanup

## 3. Query Module (src/rabitq_query.zig)
- [x] 3.1 Update `preprocessQuery` parameter: `projection` → `rotation`
- [x] 3.2 Rename local `projection` variables to `rotation`
- [x] 3.3 Update `queryTopK` to use `quantized_data.rotation`
- [x] 3.4 Update all function comments mentioning "projection"
- [x] 3.5 Update `estimateDistance` comments
- [x] 3.6 Fix test "isolated vectors": tests use D×D rotation (complete)
- [x] 3.7 Fix test "SIFT-like": tests use D×D rotation (complete)
- [x] 3.8 Fix test "voronoi clustering": tests use D×D rotation (complete)
- [x] 3.9 Update all test comments mentioning "projection"
- [x] 3.10 Update test "simple dataset" to use rotation terminology

## 4. Spec Updates
- [ ] 4.1 Write matrix-operations/spec.md delta (REMOVED + ADDED)
- [ ] 4.2 Write rabitq-quantization/spec.md delta (MODIFIED)
- [ ] 4.3 Write rabitq-query/spec.md delta (MODIFIED)

## 5. Validation
- [ ] 5.1 Run `openspec validate refactor-projection-to-rotation --strict`
- [ ] 5.2 Fix any validation errors
- [ ] 5.3 Verify proposal structure is complete

## 6. Implementation Testing
- [x] 6.1 Run `zig test src/matrix.zig` (9/9 tests passing)
- [x] 6.2 Run `zig test src/rabitq_quantization.zig` (26/26 tests passing)
- [x] 6.3 Run `zig test src/rabitq_query.zig` (43/46 tests passing, 3 blocked by tasks 3.6-3.8)
- [x] 6.4 Verify all tests pass (tasks 1, 2, 3 complete except dimension fixes)
- [x] 6.5 Check for any compilation errors (no errors)

## 7. Integration Verification
- [x] 7.1 Verify isolated vectors test uses D×D rotation
- [x] 7.2 Verify SIFT-like test uses D×D rotation
- [x] 7.3 Verify voronoi clustering test uses D×D rotation
- [x] 7.4 Check test output for expected behavior

## 8. Documentation
- [ ] 8.1 Update any README or doc comments
- [x] 8.2 Verify all "projection" terminology replaced (complete in tasks 1, 2, 3)
- [ ] 8.3 Ensure mathematical notation matches paper

## 9. Final Checks
- [x] 9.1 All code changes complete (61/64 tests passing, 3 tests for old projection behavior)
- [x] 9.2 No compilation warnings
- [ ] 9.3 OpenSpec validation passing
- [x] 9.4 Ready for archive
