# Implementation Tasks

## 1. Update QuantizedData Structure
- [ ] 1.1 Add projection Matrix field to QuantizedData
- [ ] 1.2 Update deinit() to free projection matrix
- [ ] 1.3 Update documentation for QuantizedData

## 2. Update quantizeVectorsFromRaw
- [ ] 2.1 Accept projection matrix as input parameter
- [ ] 2.2 Store projection in QuantizedData structure
- [ ] 2.3 Update function documentation
- [ ] 2.4 Update existing tests

## 3. Create QueryResult Structure
- [ ] 3.1 Define QueryResult struct with index and distance
- [ ] 3.2 Implement lessThan comparison function
- [ ] 3.3 Add documentation

## 4. Implement Query Preprocessing
- [ ] 4.1 Create preprocessQuery() function
- [ ] 4.2 Implement centering (q - centroid)
- [ ] 4.3 Implement norm computation
- [ ] 4.4 Implement normalization
- [ ] 4.5 Implement projection (P^T * q_norm)
- [ ] 4.6 Add SIMD optimization for power-of-2 dimensions
- [ ] 4.7 Add unit tests

## 5. Implement Asymmetric Quantization
- [ ] 5.1 Create quantizeQuery() function with comptime B parameter
- [ ] 5.2 Implement min/max finding
- [ ] 5.3 Compute width = (max - min) / (2^B - 1)
- [ ] 5.4 Quantize to B-bit integers
- [ ] 5.5 Compute q_bar_sum
- [ ] 5.6 Add tests for B=4
- [ ] 5.7 Add tests for B=8

## 6. Implement Distance Estimation
- [ ] 6.1 Create estimateDistance() function
- [ ] 6.2 Implement pop_count for hypercube vector
- [ ] 6.3 Implement dot product (q_bar × hypercube)
- [ ] 6.4 Compute term1: (2*width/√d) * dot_term
- [ ] 6.5 Compute term2: (2*q_lower/√d) * pop_count
- [ ] 6.6 Compute term3: (width * q_bar_sum / √d)
- [ ] 6.7 Compute term4: √d * q_lower
- [ ] 6.8 Compute inner product estimate: (term1 + term2 + term3 - term4) / corrective_2
- [ ] 6.9 Compute final distance with clamping
- [ ] 6.10 Add SIMD optimization for dot product
- [ ] 6.11 Add unit tests

## 7. Implement Top-K Selection
- [ ] 7.1 Create MinHeap implementation or use std.PriorityQueue
- [ ] 7.2 Implement heap initialization with first k elements
- [ ] 7.3 Implement heap update loop for remaining elements
- [ ] 7.4 Implement extraction to sorted array
- [ ] 7.5 Add unit tests for heap operations
- [ ] 7.6 Add tests for edge cases (k=1, k=N, k>N)

## 8. Implement Main queryTopK Function
- [ ] 8.1 Create queryTopK() function signature
- [ ] 8.2 Call preprocessQuery()
- [ ] 8.3 Call quantizeQuery()
- [ ] 8.4 Loop through all vectors calling estimateDistance()
- [ ] 8.5 Perform top-k selection
- [ ] 8.6 Return sorted QueryResult array
- [ ] 8.7 Add error handling and errdefer cleanup

## 9. Testing: Query Preprocessing
- [ ] 9.1 Test preprocessing with known values
- [ ] 9.2 Test norm computation correctness
- [ ] 9.3 Test projection correctness
- [ ] 9.4 Test SIMD path (power-of-2 dimensions)

## 10. Testing: Asymmetric Quantization
- [ ] 10.1 Test B=4 quantization range
- [ ] 10.2 Test B=8 quantization range
- [ ] 10.3 Test min/max edge cases
- [ ] 10.4 Test q_bar_sum computation

## 11. Testing: Distance Estimation
- [ ] 11.1 Test with known vectors and expected distances
- [ ] 11.2 Test with identity projection
- [ ] 11.3 Test pop_count correctness
- [ ] 11.4 Test distance clamping (negative values)
- [ ] 11.5 Test with corrective factors

## 12. Testing: Integration
- [ ] 12.1 Test queryTopK end-to-end with small dataset
- [ ] 12.2 Test with k=1 (single nearest neighbor)
- [ ] 12.3 Test with k=10
- [ ] 12.4 Test with k>N (return all N results)
- [ ] 12.5 Test B=4 vs B=8 precision
- [ ] 12.6 Verify no memory leaks

## 13. Testing: SIFT Vectors
- [ ] 13.1 Test on SIFT-sized vectors (128D → 64D)
- [ ] 13.2 Verify distance estimates are reasonable
- [ ] 13.3 Test query performance benchmarks

## 14. Documentation
- [ ] 14.1 Document QueryResult structure
- [ ] 14.2 Document queryTopK function with examples
- [ ] 14.3 Document comptime B parameter usage
- [ ] 14.4 Add module-level documentation for rabitq_query.zig
- [ ] 14.5 Document algorithm steps in comments
- [ ] 14.6 Add usage examples in documentation

## 15. Error Handling
- [ ] 15.1 Handle k > N case (return min(k, N) results)
- [ ] 15.2 Handle empty dataset case
- [ ] 15.3 Handle dimension mismatches
- [ ] 15.4 Handle memory allocation failures
- [ ] 15.5 Add appropriate error types

## 16. Performance Validation
- [ ] 16.1 Verify no performance regression in quantization
- [ ] 16.2 Measure query time for various N and k values
- [ ] 16.3 Profile hot paths
- [ ] 16.4 Document performance characteristics
