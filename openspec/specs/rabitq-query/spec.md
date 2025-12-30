# rabitq-query Specification

## Purpose
TBD - created by archiving change add-rabitq-query. Update Purpose after archive.
## Requirements
### Requirement: Query Preprocessing
The system SHALL preprocess query vectors through centering, normalization, and rotation.

#### Scenario: Query rotation
- **WHEN** query is normalized
- **THEN** it is rotated using P^T (transpose of rotation matrix, not projection)

#### Scenario: Rotation matrix parameter
- **WHEN** preprocessing query vector
- **THEN** accepts rotation matrix (D × D) as parameter

#### Scenario: Dimension preservation
- **WHEN** preprocessing D-dimensional query
- **THEN** rotation matrix is D × D and output is D-dimensional

#### Scenario: SIMD optimization
- **WHEN** query preprocessing with power-of-2 dimensions >= 8
- **THEN** SIMD is used for centering, norm, normalization, rotation

#### Scenario: Apply inverse transform
- **WHEN** rotating normalized query vector q_norm
- **THEN** computes q_rotated = P^T × q_norm

#### Scenario: QuantizedData access
- **WHEN** querying quantized dataset
- **THEN** accesses quantized_data.rotation field (not .projection)

### Requirement: Asymmetric Query Quantization
The system SHALL quantize query vectors using B-bit precision (4 or 8 bits) for higher accuracy than binary dataset quantization.

#### Scenario: Comptime B parameter
- **WHEN** queryTopK is called
- **THEN** B (4 or 8) is specified as comptime parameter

#### Scenario: Range determination
- **WHEN** query is quantized
- **THEN** min and max values determine quantization range

#### Scenario: Width computation
- **WHEN** range is determined
- **THEN** width = (max - min) / (2^B - 1)

#### Scenario: B-bit quantization
- **WHEN** width is computed
- **THEN** each value is quantized to [0, 2^B-1] range

#### Scenario: Sum computation
- **WHEN** quantization completes
- **THEN** sum of quantized values is computed for distance estimation

### Requirement: RaBitQ Distance Estimation
The system SHALL estimate Euclidean distance using RaBitQ approximation with corrective factors AND hardware-accelerated bitwise operations on bit-packed hypercube, using the correct four-term formula with proper signs.

**Reason**: Bitwise operations provide 10x speedup over float-based operations
**Migration**: Replace float comparisons and multiplications with bitwise operations

#### Scenario: Bit pattern access
- **WHEN** estimating distance to a vector
- **THEN** bit pattern is retrieved using vector_index and bits_per_vector

#### Scenario: Hardware population count
- **WHEN** counting positive values in hypercube
- **THEN** hardware @popCount instruction is used on u64 chunks

#### Scenario: Bitwise dot product computation
- **WHEN** computing dot product with query
- **THEN** bits are extracted and converted to signs (1→+1, 0→-1)

#### Scenario: Bit-to-sign conversion
- **WHEN** processing each dimension
- **THEN** bit value determines sign: 1 bit → +1.0, 0 bit → -1.0

#### Scenario: Four-term formula with correct signs
- **WHEN** computing inner product estimate ⟨q_norm, v̄⟩
- **THEN** uses formula: (2Δ/√d)·dot_term + (2·lower/√d)·pop_count - (Δ/√d)·Σm[i] - √d·lower
- **AND** both term3 (Δ/√d)·Σm[i] and term4 (√d·lower) are SUBTRACTED
- **AND** formula matches RaBitQ paper specification Section 5.5

#### Scenario: Formula term signs
- **WHEN** implementing the four-term formula
- **THEN** term1 and term2 are added (positive)
- **AND** term3 and term4 are subtracted (negative)
- **AND** result is divided by corrective_2 factor

#### Scenario: Mathematical equivalence
- **WHEN** using bitwise operations
- **THEN** results are mathematically equivalent to float-based operations

### Requirement: Top-K Selection
The system SHALL efficiently select k nearest neighbors from N dataset vectors.

#### Scenario: Min-heap usage
- **WHEN** k < N
- **THEN** min-heap of size k is used for efficient top-k selection

#### Scenario: Heap initialization
- **WHEN** top-k selection starts
- **THEN** heap is initialized with first k distances

#### Scenario: Heap updates
- **WHEN** remaining distances are processed
- **THEN** heap is updated only if distance < current max in heap

#### Scenario: Result extraction
- **WHEN** all distances are processed
- **THEN** results are extracted and sorted by distance

#### Scenario: Edge case k >= N
- **WHEN** k >= N
- **THEN** all N results are returned

### Requirement: QueryResult Structure
The system SHALL provide a structure containing vector index and estimated distance.

#### Scenario: Result contents
- **WHEN** QueryResult is created
- **THEN** it contains index (usize) and distance (f32)

#### Scenario: Comparison function
- **WHEN** sorting results
- **THEN** lessThan function compares by distance

#### Scenario: Distance ordering
- **WHEN** results are sorted
- **THEN** smaller distances appear first (nearest neighbors)

### Requirement: Main Query API
The system SHALL provide a single function to query k nearest neighbors with configurable precision.

#### Scenario: Function signature
- **WHEN** queryTopK is called
- **THEN** it accepts comptime B, QuantizedData, query vector, k, and allocator

#### Scenario: Result return
- **WHEN** query completes successfully
- **THEN** it returns array of k QueryResult structs

#### Scenario: Result ordering
- **WHEN** results are returned
- **THEN** they are sorted by distance (ascending)

#### Scenario: Memory cleanup
- **WHEN** error occurs during query
- **THEN** all allocated memory is freed via errdefer

### Requirement: SIMD Optimization for Query
The system SHALL use SIMD operations for query processing when dimensions permit.

#### Scenario: Preprocessing SIMD
- **WHEN** query preprocessing with power-of-2 dimensions >= 8
- **THEN** SIMD is used for centering, norm, normalization, projection

#### Scenario: Distance loop SIMD
- **WHEN** computing distances with power-of-2 dimensions >= 8
- **THEN** SIMD is used for dot products

#### Scenario: Scalar fallback
- **WHEN** dimensions are not power-of-2 or < 8
- **THEN** scalar operations are used

### Requirement: Query Error Handling
The system SHALL handle edge cases and errors gracefully.

#### Scenario: Dimension mismatch
- **WHEN** query vector dimension doesn't match dataset
- **THEN** appropriate error is returned

#### Scenario: Empty dataset
- **WHEN** N = 0
- **THEN** appropriate error or empty result is returned

#### Scenario: Memory allocation failure
- **WHEN** allocation fails during query
- **THEN** OutOfMemory error is returned with cleanup

#### Scenario: Invalid k value
- **WHEN** k = 0
- **THEN** appropriate error is returned

### Requirement: Query Performance
The system SHALL provide efficient query processing with O(N*d + k*log(k)) complexity AND hardware-accelerated bitwise operations.

**Reason**: Hardware acceleration provides 10x speedup for distance computation
**Migration**: Performance improvement is automatic with bit-packed storage

#### Scenario: Hardware popcount performance
- **WHEN** counting positive values
- **THEN** hardware popcount processes 64 bits in ~1 CPU cycle

#### Scenario: Bitwise operation speedup
- **WHEN** computing dot products
- **THEN** bitwise operations are faster than float multiplications

#### Scenario: Memory efficiency improvement
- **WHEN** query accesses hypercube data
- **THEN** smaller memory footprint improves cache locality

#### Scenario: Overall query speedup
- **WHEN** processing SIFT-1M dataset
- **THEN** query time reduces from ~50ms to ~5ms (10x speedup)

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

### Requirement: computePopCount Unit Testing
The system SHALL provide unit tests for the hardware popcount function that validate bit counting across various patterns.

#### Scenario: All zeros
- **WHEN** computing popcount of all-zero bit array
- **THEN** returns count of 0

#### Scenario: All ones single chunk
- **WHEN** computing popcount of 0xFFFFFFFFFFFFFFFF
- **THEN** returns count of 64

#### Scenario: Single bit per chunk
- **WHEN** computing popcount across multiple chunks with one bit each
- **THEN** returns correct total count

#### Scenario: Alternating bit pattern
- **WHEN** computing popcount of 0xAAAAAAAAAAAAAAAA (alternating 1010...)
- **THEN** returns count of 32

#### Scenario: Multi-chunk known count
- **WHEN** computing popcount across multiple chunks with known patterns
- **THEN** returns sum of all 1-bits across all chunks

### Requirement: computeDotProductBitwise Unit Testing
The system SHALL provide unit tests for bitwise dot product computation that validate bit extraction, sign conversion, and accumulation.

#### Scenario: All positive signs
- **WHEN** all bits are 1 (positive signs)
- **THEN** dot product equals sum of q_bar values

#### Scenario: All negative signs
- **WHEN** all bits are 0 (negative signs)
- **THEN** dot product equals negative sum of q_bar values

#### Scenario: Alternating signs
- **WHEN** bits alternate between 0 and 1
- **THEN** dot product reflects alternating positive/negative contributions

#### Scenario: Known values
- **WHEN** using known q_bar values and known bit pattern
- **THEN** dot product matches hand-calculated expected result

#### Scenario: Multi-chunk computation
- **WHEN** computing across multiple 64-bit chunks
- **THEN** correctly extracts bits from all chunks and accumulates

### Requirement: quantizeQuery Edge Case Testing
The system SHALL provide unit tests for query quantization that validate edge cases including sparse vectors, near-zero values, and boundary conditions.

#### Scenario: Sparse vector quantization
- **WHEN** quantizing vector with mostly zero values
- **THEN** handles sparse input correctly with valid quantization

#### Scenario: Near-zero value quantization
- **WHEN** quantizing values close to zero (e.g., ±0.001)
- **THEN** computes small width and produces valid quantized values in range [0, 2^B-1]

#### Scenario: Identical value quantization
- **WHEN** all input values are identical
- **THEN** width is zero and all q_bar values default to 0

#### Scenario: B=8 quantization levels
- **WHEN** using 8-bit quantization (256 levels)
- **THEN** all quantized values are in range [0, 255]

### Requirement: estimateDistance Unit Testing
The system SHALL provide unit tests for distance estimation that validate the RaBitQ formula with controlled inputs.

#### Scenario: Close versus far vector
- **WHEN** estimating distance to vectors with known bit patterns (one matching query, one opposite)
- **THEN** matching pattern produces smaller distance than opposite pattern

#### Scenario: Identical quantized values
- **WHEN** two vectors have identical bit patterns
- **THEN** estimated distances are approximately equal

#### Scenario: Orthogonal bit patterns
- **WHEN** vectors have orthogonal bit patterns
- **THEN** both produce positive non-zero distances

#### Scenario: Controlled QuantizedData construction
- **WHEN** manually constructing QuantizedData for testing
- **THEN** can set specific bit patterns, corrective factors, and query parameters for precise validation

### Requirement: Unit Test Infrastructure
The system SHALL provide infrastructure for unit testing helper functions with proper organization and cleanup.

#### Scenario: Test organization
- **WHEN** adding unit tests
- **THEN** tests are grouped by function with descriptive names

#### Scenario: Memory cleanup
- **WHEN** running unit tests
- **THEN** all allocated memory is properly freed

#### Scenario: Test execution time
- **WHEN** running all unit tests
- **THEN** total execution time is under 2 seconds

