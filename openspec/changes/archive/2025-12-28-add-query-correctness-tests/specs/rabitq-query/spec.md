# RaBitQ Query Specification Changes

## ADDED Requirements

### Requirement: Query Correctness Validation
The system SHALL provide comprehensive tests that validate k-nearest neighbor correctness using ground truth comparison.

#### Scenario: SIFT-like synthetic dataset validation
- **WHEN** testing with 100 random 128D vectors projected to 64D
- **THEN** query returns k-nearest neighbors with recall@k ≥ 0.8

#### Scenario: Ground truth computation
- **WHEN** computing exact k-NN for validation
- **THEN** brute force Euclidean distance is used

#### Scenario: Recall@k metric
- **WHEN** comparing query results to ground truth
- **THEN** recall@k = |returned ∩ ground_truth| / k is computed

#### Scenario: SIFT-like test parameters
- **WHEN** running SIFT-like synthetic test
- **THEN** uses N=100, D=128, d=64, k=10

#### Scenario: Isolated vector validation
- **WHEN** testing with 10 orthogonal vectors
- **THEN** query correctly identifies nearest vector as rank-1

#### Scenario: Isolated vector construction
- **WHEN** creating isolated test vectors
- **THEN** each vector has single non-zero dimension (one-hot pattern)

#### Scenario: Distance monotonicity
- **WHEN** querying isolated vectors
- **THEN** returned distances are strictly increasing

#### Scenario: Voronoi cell clustering
- **WHEN** testing with 64 centroids and 32 vectors per cluster
- **THEN** query from each cell returns all vectors from same cluster

#### Scenario: Voronoi cell parameters
- **WHEN** running voronoi clustering test
- **THEN** uses 64 centroids, 32 vectors each, 128D → 64D

#### Scenario: Cluster query validation
- **WHEN** querying from a voronoi cell
- **THEN** all top-32 results have indices within that cluster range

### Requirement: Test Helper Functions
The system SHALL provide helper functions for generating test data and computing ground truth.

#### Scenario: Random vector generation
- **WHEN** generating random test vectors
- **THEN** Box-Muller transform produces Gaussian distribution

#### Scenario: Deterministic generation
- **WHEN** using same seed for random generation
- **THEN** identical vectors are produced

#### Scenario: Vector perturbation
- **WHEN** adding Gaussian noise to a vector
- **THEN** noise_scale parameter controls standard deviation

#### Scenario: Perturbed reproducibility
- **WHEN** using same seed for perturbation
- **THEN** identical perturbed vectors are produced

#### Scenario: Euclidean distance computation
- **WHEN** computing distance between vectors
- **THEN** exact formula sqrt(sum((a[i]-b[i])^2)) is used

#### Scenario: Ground truth k-NN computation
- **WHEN** computing exact k-nearest neighbors
- **THEN** all N distances are computed and sorted

#### Scenario: Ground truth output
- **WHEN** ground truth is computed
- **THEN** returns array of k indices sorted by distance

### Requirement: Test Performance Characteristics
The system MUST ensure correctness tests complete in reasonable time for development workflows.

#### Scenario: SIFT-like test execution time
- **WHEN** running SIFT-like synthetic test
- **THEN** completes in approximately 200ms

#### Scenario: Isolated vector test execution time
- **WHEN** running isolated vector test
- **THEN** completes in approximately 10ms

#### Scenario: Voronoi clustering test execution time
- **WHEN** running voronoi clustering test
- **THEN** completes in approximately 2-3 seconds

#### Scenario: Total test suite time
- **WHEN** running all three correctness tests
- **THEN** total time is approximately 3-4 seconds

#### Scenario: CI/CD compatibility
- **WHEN** integrating tests into continuous integration
- **THEN** execution time is acceptable for automated testing
