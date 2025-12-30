# Implementation Tasks

## 1. Update PreprocessedData Structure
- [x] 1.1 Remove `rotated_vectors` Matrix field
- [x] 1.2 Keep `centroid` and `corrective_factors` fields
- [x] 1.3 Update `deinit()` to not free rotated_vectors
- [x] 1.4 Update documentation

## 2. Remove applyOrthogonalProjection Function
- [x] 2.1 Remove `applyOrthogonalProjection()` from vector_preprocessing.zig
- [x] 2.2 Remove related tests
- [x] 2.3 Update `preprocessVectors()` to not call projection

## 3. Implement Fused projectAndQuantize Function
- [x] 3.1 Create `projectAndQuantize()` function signature
- [x] 3.2 Implement projection loop (P^T * v for each vector)
- [x] 3.3 Fuse: compute dot product, binarize, map to hypercube inline
- [x] 3.4 Accumulate corrective_2 in same pass
- [x] 3.5 Use SIMD optimization
- [x] 3.6 Document fusion algorithm

## 4. Update quantizeVectors Signature
- [x] 4.1 Change from `quantizeVectors(PreprocessedData, ...)` 
- [x] 4.2 Change to `quantizeVectors(Matrix normalized, Matrix projection, []f32 corrective_1, ...)`
- [x] 4.3 Update function to call `projectAndQuantize()`
- [x] 4.4 Update documentation

## 5. Maintain Isolated Helper Functions
- [x] 5.1 Keep `binarizeAndMapToHypercube()` unchanged
- [x] 5.2 Keep `dotProduct()` unchanged
- [x] 5.3 Extract projection dot product logic for reuse
- [x] 5.4 Ensure helpers remain testable independently

## 6. Update Integration Pipeline
- [x] 6.1 Update `preprocessVectors()` to return simplified PreprocessedData
- [x] 6.2 Update call sites to pass projection separately
- [x] 6.3 Update main pipeline flow

## 7. Testing: Fused Function
- [x] 7.1 Test projectAndQuantize with known values
- [x] 7.2 Verify hypercube output matches unfused version
- [x] 7.3 Verify corrective_2 matches unfused version
- [x] 7.4 Test with identity projection
- [x] 7.5 Test with dimension reduction (D→d)
- [x] 7.6 Test SIMD path (power-of-2 dimensions)

## 8. Testing: Integration
- [x] 8.1 Test complete pipeline with fused operation
- [x] 8.2 Verify memory savings (no intermediate Matrix)
- [x] 8.3 Test with SIFT-sized vectors (128D→64D)
- [x] 8.4 Verify centroid still available in output

## 9. Update Existing Tests
- [x] 9.1 Update preprocessing tests (remove rotation tests)
- [x] 9.2 Update quantization tests (new signature)
- [x] 9.3 Ensure all tests pass
- [x] 9.4 Verify no memory leaks

## 10. Performance Validation
- [x] 10.1 Verify no performance regression
- [x] 10.2 Measure memory savings (before/after)
- [x] 10.3 Confirm cache locality improvement
- [x] 10.4 Document performance characteristics

## 11. Documentation Updates
- [x] 11.1 Update vector_preprocessing.zig module docs
- [x] 11.2 Update rabitq_quantization.zig module docs
- [x] 11.3 Update PreprocessedData documentation
- [x] 11.4 Document fusion rationale
- [x] 11.5 Add usage examples for new signatures
