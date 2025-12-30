# rabitq-query Specification

## Purpose
Vector query capability for RaBitQ quantized datasets using asymmetric distance estimation.

## ADDED Requirements

### Requirement: Query Preprocessing
The system SHALL preprocess query vectors through centering, normalization, and projection.

#### Scenario: Query centering
- **WHEN** a raw query vector is provided
- **THEN** the dataset centroid is subtracted from it

#### Scenario: Query normalization
- **WHEN** query is centered
- **THEN** it is normalized to unit length and norm is stored

#### Scenario: Query projection
- **WHEN** query is normalized
- **THEN** it is projected using P^T (transpose of quantization projection)

#### Scenario: SIMD optimization
- **WHEN** dimensions are power-of-2 >= 8
- **THEN** SIMD operations are used for preprocessing steps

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
The system SHALL estimate Euclidean distance using RaBitQ approximation with corrective factors.

#### Scenario: Population count
- **WHEN** estimating distance to a vector
- **THEN** count of positive values in hypercube is computed

#### Scenario: Dot product computation
- **WHEN** estimating inner product
- **THEN** dot product of q_bar and hypercube vector is computed

#### Scenario: Four-term estimation
- **WHEN** computing inner product estimate
- **THEN** four terms are computed: (2*width/√d)*dot, (2*lower/√d)*pop, (width*sum/√d), √d*lower

#### Scenario: Corrective factor division
- **WHEN** terms are computed
- **THEN** result is divided by corrective_2 for refinement

#### Scenario: Final distance
- **WHEN** inner product is estimated
- **THEN** Euclidean distance is computed using corrective_1, query norm, and estimated inner product

#### Scenario: Distance clamping
- **WHEN** distance squared is computed
- **THEN** negative values are clamped to zero before sqrt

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
The system SHALL provide efficient query processing with O(N*d + k*log(k)) complexity.

#### Scenario: Linear scan complexity
- **WHEN** processing N vectors
- **THEN** time complexity is O(N*d) for distance computation

#### Scenario: Top-k complexity
- **WHEN** selecting k results
- **THEN** heap operations add O((N-k)*log(k)) complexity

#### Scenario: Memory efficiency
- **WHEN** query is processed
- **THEN** temporary allocations are O(D + d + k)
