# Implementation Tasks

## 1. Helper Functions - Random Generation
- [ ] 1.1 Implement generateRandomVector() with Box-Muller transform
- [ ] 1.2 Add deterministic seeding (std.rand.DefaultPrng)
- [ ] 1.3 Test generateRandomVector with known seeds
- [ ] 1.4 Verify Gaussian distribution properties

## 2. Helper Functions - Vector Perturbation
- [ ] 2.1 Implement perturbVector() with Gaussian noise
- [ ] 2.2 Add noise_scale parameter
- [ ] 2.3 Test perturbVector maintains approximate distance
- [ ] 2.4 Verify reproducibility with seeds

## 3. Helper Functions - Distance Computation
- [ ] 3.1 Implement euclideanDistance()
- [ ] 3.2 Test with known vector pairs
- [ ] 3.3 Test edge cases (zero vectors, identical vectors)
- [ ] 3.4 Verify mathematical correctness

## 4. Helper Functions - Ground Truth K-NN
- [ ] 4.1 Implement computeGroundTruth()
- [ ] 4.2 Add distance computation for all vectors
- [ ] 4.3 Implement sorting by distance
- [ ] 4.4 Extract top-k indices
- [ ] 4.5 Test with known datasets
- [ ] 4.6 Verify correctness against manual calculation

## 5. Test Infrastructure
- [ ] 5.1 Add test helper section marker in query file
- [ ] 5.2 Document test helper functions
- [ ] 5.3 Add recall@k computation function
- [ ] 5.4 Add test debugging utilities

## 6. Test 1: SIFT-Like Synthetic Vectors
- [ ] 6.1 Generate 100 random 128D vectors
- [ ] 6.2 Create random orthogonal projection (128D → 64D)
- [ ] 6.3 Quantize dataset using quantizeVectorsFromRaw
- [ ] 6.4 Generate random query vector
- [ ] 6.5 Compute ground truth k-NN (brute force)
- [ ] 6.6 Query using queryTopK with B=8
- [ ] 6.7 Compute recall@k
- [ ] 6.8 Assert recall@10 ≥ 0.8
- [ ] 6.9 Add memory cleanup verification

## 7. Test 2: Isolated Vectors
- [ ] 7.1 Create 10 orthogonal vectors (one-hot pattern)
- [ ] 7.2 Create identity-like projection (64D → 32D)
- [ ] 7.3 Quantize isolated vectors
- [ ] 7.4 Create query near Vector 3
- [ ] 7.5 Query for k=3 nearest neighbors
- [ ] 7.6 Assert Vector 3 is rank-1 (closest)
- [ ] 7.7 Assert distance monotonicity
- [ ] 7.8 Add memory cleanup verification

## 8. Test 3: Voronoi Cell Clustering
- [ ] 8.1 Generate 64 centroids (far apart in 128D)
- [ ] 8.2 Scale centroids for separation
- [ ] 8.3 Generate 32 perturbed vectors per centroid
- [ ] 8.4 Create dataset matrix (2048 × 128D)
- [ ] 8.5 Create random orthogonal projection (128D → 64D)
- [ ] 8.6 Quantize full dataset
- [ ] 8.7 Loop: test query from each voronoi cell
- [ ] 8.8 For each cell: create perturbed centroid query
- [ ] 8.9 Query for k=32 nearest neighbors
- [ ] 8.10 Assert all results from same cluster
- [ ] 8.11 Add memory cleanup verification

## 9. Testing: Helper Functions
- [ ] 9.1 Test generateRandomVector - determinism
- [ ] 9.2 Test generateRandomVector - different seeds
- [ ] 9.3 Test perturbVector - noise addition
- [ ] 9.4 Test perturbVector - reproducibility
- [ ] 9.5 Test euclideanDistance - known values
- [ ] 9.6 Test euclideanDistance - properties
- [ ] 9.7 Test computeGroundTruth - correctness
- [ ] 9.8 Test computeGroundTruth - edge cases

## 10. Testing: Recall Computation
- [ ] 10.1 Test recall@k with perfect match (1.0)
- [ ] 10.2 Test recall@k with partial match
- [ ] 10.3 Test recall@k with no match (0.0)
- [ ] 10.4 Verify intersection logic

## 11. Integration Testing
- [ ] 11.1 Run Test 1 and verify passes
- [ ] 11.2 Run Test 2 and verify passes
- [ ] 11.3 Run Test 3 and verify passes
- [ ] 11.4 Measure total test execution time
- [ ] 11.5 Verify memory usage acceptable

## 12. Documentation
- [ ] 12.1 Document generateRandomVector function
- [ ] 12.2 Document perturbVector function
- [ ] 12.3 Document euclideanDistance function
- [ ] 12.4 Document computeGroundTruth function
- [ ] 12.5 Document test scenarios in comments
- [ ] 12.6 Document recall@k metric

## 13. Edge Cases
- [ ] 13.1 Test with k=1 (single nearest)
- [ ] 13.2 Test with k=N (all vectors)
- [ ] 13.3 Test with empty query results
- [ ] 13.4 Test with duplicate vectors in dataset
- [ ] 13.5 Verify error handling

## 14. Performance Validation
- [ ] 14.1 Measure Test 1 execution time (~200ms)
- [ ] 14.2 Measure Test 2 execution time (~10ms)
- [ ] 14.3 Measure Test 3 execution time (~2-3s)
- [ ] 14.4 Document actual test times
- [ ] 14.5 Verify acceptable for CI/CD

## 15. Debugging Support
- [ ] 15.1 Add verbose mode for recall calculation
- [ ] 15.2 Add ground truth vs results comparison printer
- [ ] 15.3 Add distance debugging output
- [ ] 15.4 Document debugging procedures

## 16. Final Validation
- [ ] 16.1 Run full test suite
- [ ] 16.2 Verify all 3 new tests pass
- [ ] 16.3 Verify existing tests still pass
- [ ] 16.4 Check for memory leaks
- [ ] 16.5 Validate OpenSpec proposal
