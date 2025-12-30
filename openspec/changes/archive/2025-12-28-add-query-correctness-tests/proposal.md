# Change: Add Comprehensive Query Correctness Tests

## Why
Current query tests only verify that k results are returned and sorted by distance. They do NOT validate that the returned vectors are actually the k-nearest neighbors. This gap means query correctness is unverified, risking incorrect results in production.

## What Changes
Add comprehensive test suite that validates k-nearest neighbor correctness across three scenarios:
1. **SIFT-like synthetic vectors** - Real-world high-dimensional data patterns
2. **Isolated vectors** - Extreme cases with orthogonal/distant vectors
3. **Voronoi cell clustering** - Clustered data with known nearest neighbors

### Specific Changes

1. **Helper Functions** (in src/rabitq_query.zig):
   - `generateRandomVector()` - Seeded random vector generation
   - `perturbVector()` - Add Gaussian noise to centroid
   - `computeGroundTruth()` - Brute force exact k-NN
   - `euclideanDistance()` - Ground truth distance computation

2. **Test 1: SIFT-Like Synthetic**:
   ```zig
   test "queryTopK - SIFT-like synthetic vectors" {
       // 100 random 128D vectors
       // Quantize with projection 128D → 64D
       // Query with synthetic vector
       // Compare k-NN results against brute force ground truth
       // Verify approximate distance estimates
   }
   ```

3. **Test 2: Isolated Vectors**:
   ```zig
   test "queryTopK - isolated vectors" {
       // 10 vectors in different orthants
       // Vector 0: [10, 0, 0, ...]
       // Vector 1: [0, 10, 0, ...]
       // Query close to Vector 3
       // Assert: Vector 3 is rank-1
   }
   ```

4. **Test 3: Voronoi Cell Clustering**:
   ```zig
   test "queryTopK - voronoi cell clustering" {
       // 64 centroids (far apart in 128D)
       // 32 perturbed vectors per centroid
       // Total: 64 × 32 = 2048 vectors
       // Query from each voronoi cell
       // Assert: top-32 from same cluster
   }
   ```

## Impact
- **Affected specs**: `rabitq-query` (added requirement)
- **Affected code**: 
  - `src/rabitq_query.zig` - add helper functions and tests (~300-400 lines)
- **Test coverage**: 
  - Validates k-nearest correctness (currently missing)
  - Tests SIFT-like workloads (128D → 64D)
  - Tests edge cases (isolated, clustered data)
- **Quality**: Ensures query correctness before production deployment

## Trade-offs
- **Pro**: Validates fundamental correctness (k-nearest guarantee)
- **Pro**: Tests realistic SIFT-like scenarios
- **Pro**: Comprehensive edge case coverage
- **Pro**: Catches regression bugs in query logic
- **Con**: Tests may be slower (~1-2 seconds for 2048 vectors)
- **Con**: Adds ~400 lines of test code
- **Mitigation**: Tests run only during development, not in production
