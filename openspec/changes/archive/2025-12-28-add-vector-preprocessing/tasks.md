# Implementation Tasks

## 1. Module Setup
- [x] 1.1 Create `src/vector_preprocessing.zig` module
- [x] 1.2 Import Matrix, allocator, and math utilities
- [x] 1.3 Define `PreprocessedData` structure
- [x] 1.4 Implement `PreprocessedData.deinit()`

## 2. Centroid Computation
- [x] 2.1 Implement `computeCentroid(Matrix, Allocator)` function
- [x] 2.2 Sum all vectors along each dimension
- [x] 2.3 Divide by number of vectors
- [x] 2.4 Use SIMD for power-of-2 dimensions
- [x] 2.5 Document function with complexity and examples

## 3. Mean-Centering and Normalization
- [x] 3.1 Implement `meanCenterAndNormalize(Matrix, centroid)` function
- [x] 3.2 Subtract centroid from each vector in-place
- [x] 3.3 Compute norm for each vector (d_corrective)
- [x] 3.4 Normalize each vector to unit length
- [x] 3.5 Return array of corrective factors
- [x] 3.6 Use SIMD for vector operations
- [x] 3.7 Document function behavior

## 4. Orthogonal Projection
- [x] 4.1 Implement `applyOrthogonalProjection(Matrix, Matrix, Allocator)` function
- [x] 4.2 Compute P^T (transpose of projection matrix)
- [x] 4.3 Perform matrix multiplication: P^T * vectors
- [x] 4.4 Handle dimension transformations (D → d)
- [x] 4.5 Allocate result matrix
- [x] 4.6 Document orthogonal property usage

## 5. Complete Pipeline
- [x] 5.1 Implement `preprocessVectors(allocator, vectors, projection)` function
- [x] 5.2 Call computeCentroid
- [x] 5.3 Call meanCenterAndNormalize
- [x] 5.4 Call applyOrthogonalProjection
- [x] 5.5 Package results in PreprocessedData structure
- [x] 5.6 Document complete preprocessing flow

## 6. Testing: computeCentroid
- [x] 6.1 Test with known vectors (verify centroid calculation)
- [x] 6.2 Test with single vector (centroid equals vector)
- [x] 6.3 Test with power-of-2 dimensions (SIMD path)
- [x] 6.4 Test with zero vectors

## 7. Testing: meanCenterAndNormalize
- [x] 7.1 Test mean-centering correctness (verify residuals)
- [x] 7.2 Test norm computation (verify d_corrective values)
- [x] 7.3 Test unit normalization (verify ||v_norm|| ≈ 1.0)
- [x] 7.4 Test with known centroid values

## 8. Testing: applyOrthogonalProjection
- [x] 8.1 Test with identity projection (P = I, output = input)
- [x] 8.2 Test dimension transformation (N×D → N×d)
- [x] 8.3 Test with simple orthogonal matrix
- [x] 8.4 Verify orthogonality preservation

## 9. Testing: preprocessVectors Integration
- [x] 9.1 Test complete pipeline with small dataset
- [x] 9.2 Verify output structure (rotated + corrective + centroid)
- [x] 9.3 Test memory cleanup with deinit()
- [x] 9.4 Test with SIFT-sized vectors (128D input)
- [x] 9.5 Test with projection to smaller dimension

## 10. Documentation
- [x] 10.1 Add doc comments to all public functions
- [x] 10.2 Document PreprocessedData structure
- [x] 10.3 Include usage examples
- [x] 10.4 Document memory ownership and cleanup
- [x] 10.5 Note SIMD optimization details
