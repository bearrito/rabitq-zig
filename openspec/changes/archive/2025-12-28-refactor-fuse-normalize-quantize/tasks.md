# Implementation Tasks

## 1. Update QuantizedData Structure
- [x] 1.1 Add centroid field to QuantizedData
- [x] 1.2 Update deinit() to free centroid
- [x] 1.3 Update documentation

## 2. Implement Fused quantizeVectorsFromRaw Function
- [x] 2.1 Create function signature accepting raw vectors
- [x] 2.2 Call computeCentroid() internally
- [x] 2.3 Implement fused normalization loop
- [x] 2.4 Fuse: mean-center, normalize, project, quantize in single pass
- [x] 2.5 Use SIMD optimization
- [x] 2.6 Document fusion algorithm

## 3. Remove Obsolete Preprocessing Functions
- [x] 3.1 Remove meanCenterAndNormalize() function
- [x] 3.2 Remove preprocessVectors() function
- [x] 3.3 Remove PreprocessedData structure
- [x] 3.4 Remove related tests

## 4. Keep Modular Helper Functions
- [x] 4.1 Keep computeCentroid() unchanged
- [x] 4.2 Keep binarizeAndMapToHypercube() unchanged
- [x] 4.3 Keep dotProduct() unchanged
- [x] 4.4 Ensure helpers remain testable independently

## 5. Update quantizeVectors Wrapper (Optional)
- [x] 5.1 Decide if keeping old quantizeVectors() as compatibility wrapper
- [x] 5.2 Or fully replace with quantizeVectorsFromRaw()
- [x] 5.3 Update documentation

## 6. Testing: Fused Function
- [x] 6.1 Test quantizeVectorsFromRaw with known values
- [x] 6.2 Verify centroid computation
- [x] 6.3 Verify normalization correctness
- [x] 6.4 Verify hypercube output
- [x] 6.5 Verify corrective factors
- [x] 6.6 Test SIMD path (power-of-2 dimensions)

## 7. Testing: Integration
- [x] 7.1 Test complete pipeline from raw vectors
- [x] 7.2 Verify memory savings (no intermediate Matrix)
- [x] 7.3 Test with SIFT-sized vectors (128D→64D)
- [x] 7.4 Verify centroid available in output

## 8. Testing: Equivalence
- [x] 8.1 Compare fused output with old multi-pass approach
- [x] 8.2 Verify mathematical equivalence
- [x] 8.3 Ensure all tests pass
- [x] 8.4 Verify no memory leaks

## 9. Performance Validation
- [x] 9.1 Verify no performance regression
- [x] 9.2 Measure memory savings (before/after)
- [x] 9.3 Confirm cache locality improvement
- [x] 9.4 Document performance characteristics

## 10. Documentation Updates
- [x] 10.1 Update rabitq_quantization.zig module docs
- [x] 10.2 Update vector_preprocessing.zig module docs
- [x] 10.3 Update QuantizedData documentation
- [x] 10.4 Document fusion rationale
- [x] 10.5 Add usage examples for new API
