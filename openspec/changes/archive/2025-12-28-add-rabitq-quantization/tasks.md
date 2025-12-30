# Implementation Tasks

## 1. Module Setup
- [x] 1.1 Create `src/rabitq_quantization.zig` module
- [x] 1.2 Import dependencies (Matrix, PreprocessedData, allocator)
- [x] 1.3 Define `QuantizedData` structure
- [x] 1.4 Implement `QuantizedData.deinit()`

## 2. Binary Quantization
- [x] 2.1 Implement `binarizeVector()` function
- [x] 2.2 Threshold at 0 (>= 0 → 1, < 0 → 0)
- [x] 2.3 Handle edge cases (NaN, exact 0)
- [x] 2.4 Document function behavior
- [x] 2.5 Optimize with SIMD comparisons

## 3. Hypercube Mapping
- [x] 3.1 Implement `mapToHypercube()` function
- [x] 3.2 Compute scale factor: 1/sqrt(d)
- [x] 3.3 Map binary to ±scale
- [x] 3.4 Use SIMD for vectorized mapping
- [x] 3.5 Document hypercube properties

## 4. Second Corrective Factor
- [x] 4.1 Implement `computeSecondCorrectiveFactor()` function
- [x] 4.2 Compute dot product of original and hypercube vectors
- [x] 4.3 Use existing SIMD dot product optimization
- [x] 4.4 Document mathematical meaning

## 5. Complete Quantization Pipeline
- [x] 5.1 Implement `quantizeVectors()` function
- [x] 5.2 Process all vectors from PreprocessedData
- [x] 5.3 Allocate QuantizedData structure
- [x] 5.4 Copy first corrective factors from preprocessing
- [x] 5.5 Compute second corrective factors
- [x] 5.6 Package all results

## 6. Testing: Binary Quantization
- [x] 6.1 Test positive values → 1
- [x] 6.2 Test negative values → 0
- [x] 6.3 Test zero value (edge case)
- [x] 6.4 Test mixed values

## 7. Testing: Hypercube Mapping
- [x] 7.1 Test scale factor computation
- [x] 7.2 Test binary [1,1,1,1] → all positive
- [x] 7.3 Test binary [0,0,0,0] → all negative
- [x] 7.4 Test mixed binary values
- [x] 7.5 Verify hypercube vertex properties

## 8. Testing: Second Corrective Factor
- [x] 8.1 Test dot product computation
- [x] 8.2 Test with known vectors and expected result
- [x] 8.3 Test orthogonal vectors (dot = 0)
- [x] 8.4 Test parallel vectors (dot = norm)

## 9. Testing: Complete Pipeline
- [x] 9.1 Test with small dataset (2-3 vectors)
- [x] 9.2 Verify output structure
- [x] 9.3 Test memory cleanup with deinit()
- [x] 9.4 Test with SIFT-sized vectors (128D)
- [x] 9.5 Test integration with PreprocessedData

## 10. SIMD Optimization
- [x] 10.1 Add SIMD path for hypercube mapping
- [x] 10.2 Verify SIMD correctness with tests
- [x] 10.3 Test scalar fallback for non-power-of-2

## 11. Documentation
- [x] 11.1 Add doc comments to all public functions
- [x] 11.2 Document QuantizedData structure fields
- [x] 11.3 Include usage examples
- [x] 11.4 Document RaBitQ algorithm steps
- [x] 11.5 Note performance characteristics
