# Implementation Tasks

## 1. Update QuantizedData Structure
- [ ] 1.1 Replace hypercube_vectors Matrix with hypercube_bits []u64
- [ ] 1.2 Add bits_per_vector usize field
- [ ] 1.3 Update deinit() to free bits array instead of Matrix
- [ ] 1.4 Update documentation

## 2. Implement Bit Packing Function
- [ ] 2.1 Create packToBits() helper function
- [ ] 2.2 Handle positive values (set bit to 1)
- [ ] 2.3 Handle negative values (leave bit as 0)
- [ ] 2.4 Support dimensions not multiple of 64
- [ ] 2.5 Add unit tests for packToBits

## 3. Update quantizeVectorsFromRaw
- [ ] 3.1 Calculate bits_per_vector = ⌈d/64⌉
- [ ] 3.2 Allocate hypercube_bits array
- [ ] 3.3 Allocate temporary hypercube floats (per vector)
- [ ] 3.4 Compute hypercube floats as before
- [ ] 3.5 Use floats to compute corrective_2
- [ ] 3.6 Pack floats to bits
- [ ] 3.7 Free temporary floats
- [ ] 3.8 Update return statement with new fields

## 4. Remove Float-Based Hypercube References
- [ ] 4.1 Remove or update projectAndQuantize function
- [ ] 4.2 Update quantizeVectors function if used
- [ ] 4.3 Update any helper functions that reference Matrix hypercube

## 5. Implement Query Bitwise Operations
- [ ] 5.1 Create computePopCount() helper
- [ ] 5.2 Use hardware @popCount for each u64 chunk
- [ ] 5.3 Add tests for computePopCount

## 6. Implement Bitwise Dot Product
- [ ] 6.1 Create computeDotProductBitwise() function
- [ ] 6.2 Extract bits using chunk_idx and bit_idx
- [ ] 6.3 Convert bit to sign (+1 or -1)
- [ ] 6.4 Multiply q_bar[i] * sign
- [ ] 6.5 Add tests for bitwise dot product

## 7. Update estimateDistance in Query
- [ ] 7.1 Get bits slice using vector_index and bits_per_vector
- [ ] 7.2 Replace float loop with computePopCount()
- [ ] 7.3 Replace float dot product with computeDotProductBitwise()
- [ ] 7.4 Keep rest of distance formula unchanged
- [ ] 7.5 Verify mathematical equivalence

## 8. Testing: Bit Packing
- [ ] 8.1 Test all positive values
- [ ] 8.2 Test all negative values
- [ ] 8.3 Test mixed patterns
- [ ] 8.4 Test d not multiple of 64
- [ ] 8.5 Test edge cases (d=0, d=1, d=63, d=64, d=65)

## 9. Testing: Population Count
- [ ] 9.1 Test known bit patterns
- [ ] 9.2 Test all zeros
- [ ] 9.3 Test all ones
- [ ] 9.4 Test single bit set
- [ ] 9.5 Verify against manual count

## 10. Testing: Bitwise Dot Product
- [ ] 10.1 Test equivalence with float version
- [ ] 10.2 Test with known q_bar and bit patterns
- [ ] 10.3 Test edge cases
- [ ] 10.4 Verify correctness with identity patterns

## 11. Testing: Integration
- [ ] 11.1 Test quantizeVectorsFromRaw with bit packing
- [ ] 11.2 Test queryTopK end-to-end with bitwise ops
- [ ] 11.3 Compare results with float implementation
- [ ] 11.4 Verify distance estimates match within tolerance
- [ ] 11.5 Test with SIFT-sized vectors (128D → 64D)

## 12. Testing: Memory
- [ ] 12.1 Verify no memory leaks with bit arrays
- [ ] 12.2 Verify temporary float arrays are freed
- [ ] 12.3 Test QuantizedData deinit()
- [ ] 12.4 Measure actual memory savings

## 13. Testing: Correctness
- [ ] 13.1 Verify corrective_2 unchanged from float version
- [ ] 13.2 Verify query results match float version
- [ ] 13.3 Test bit preservation through pack/unpack cycle
- [ ] 13.4 Verify popcount matches positive value count

## 14. Performance Validation
- [ ] 14.1 Benchmark quantization with bit packing
- [ ] 14.2 Benchmark query with bitwise operations
- [ ] 14.3 Compare against float-based query
- [ ] 14.4 Verify 10x speedup claim
- [ ] 14.5 Document actual performance gains

## 15. Documentation Updates
- [ ] 15.1 Document QuantizedData structure changes
- [ ] 15.2 Document bit encoding convention (1=positive, 0=negative)
- [ ] 15.3 Document bits_per_vector field
- [ ] 15.4 Add migration guide for breaking change
- [ ] 15.5 Update function documentation
- [ ] 15.6 Document hardware requirements (@popCount)

## 16. Error Handling
- [ ] 16.1 Handle memory allocation failures for bits
- [ ] 16.2 Handle dimension edge cases
- [ ] 16.3 Add appropriate error types
- [ ] 16.4 Verify errdefer cleanup for new allocations
