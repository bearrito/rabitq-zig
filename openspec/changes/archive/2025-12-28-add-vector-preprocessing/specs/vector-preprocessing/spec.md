# Vector Preprocessing Specification

## ADDED Requirements

### Requirement: Centroid Computation
The system SHALL compute the centroid (mean vector) of a dataset of vectors.

#### Scenario: Compute centroid of known vectors
- **WHEN** given a Matrix with vectors [[1.0, 2.0], [3.0, 4.0]]
- **THEN** the centroid is [2.0, 3.0]

#### Scenario: Single vector dataset
- **WHEN** given a Matrix with a single vector
- **THEN** the centroid equals that vector

#### Scenario: Zero vectors
- **WHEN** given a Matrix with all zero vectors
- **THEN** the centroid is a zero vector

#### Scenario: SIMD optimization for power-of-2 dimensions
- **WHEN** dimension is power-of-2 and >= 8
- **THEN** SIMD operations are used for computation

### Requirement: Mean-Centering and Normalization
The system SHALL mean-center vectors by subtracting the centroid and normalize them to unit length while extracting corrective factors.

#### Scenario: Mean-centering correctness
- **WHEN** vectors are mean-centered with a given centroid
- **THEN** each vector has the centroid subtracted from it

#### Scenario: Corrective factor extraction
- **WHEN** vectors are normalized
- **THEN** the norm of each residual vector (d_corrective) is stored

#### Scenario: Unit normalization
- **WHEN** vectors are normalized
- **THEN** each resulting vector has unit length (||v|| ≈ 1.0)

#### Scenario: In-place modification
- **WHEN** mean-centering and normalizing
- **THEN** the input Matrix is modified in-place

#### Scenario: Zero norm handling
- **WHEN** a vector has zero norm after mean-centering
- **THEN** the vector is left as zero (no division by zero)

### Requirement: Orthogonal Projection Application
The system SHALL apply an orthogonal projection matrix to vectors using matrix transpose for inversion.

#### Scenario: Identity projection
- **WHEN** projection matrix is identity (P = I)
- **THEN** output vectors equal input vectors

#### Scenario: Dimension transformation
- **WHEN** applying projection from D dimensions to d dimensions
- **THEN** output Matrix has shape (N, d)

#### Scenario: Orthogonal property usage
- **WHEN** projection matrix is orthogonal
- **THEN** P^-1 is computed as P^T (transpose)

#### Scenario: Matrix multiplication correctness
- **WHEN** applying projection P^T to vectors
- **THEN** result is P^T * v for each vector v

### Requirement: Complete Preprocessing Pipeline
The system SHALL provide an integrated preprocessing function that computes centroid, mean-centers, normalizes, and applies projection in sequence.

#### Scenario: Complete pipeline execution
- **WHEN** preprocessVectors is called with vectors and projection
- **THEN** all steps are executed in order: centroid → mean-center → normalize → project

#### Scenario: Output structure
- **WHEN** preprocessing completes successfully
- **THEN** PreprocessedData contains rotated_vectors, corrective_factors, and centroid

#### Scenario: Memory management
- **WHEN** PreprocessedData.deinit() is called
- **THEN** all allocated memory is freed

#### Scenario: SIFT-sized vectors
- **WHEN** preprocessing 128-dimensional SIFT vectors
- **THEN** the system handles them correctly with SIMD optimizations

### Requirement: PreprocessedData Structure
The system SHALL provide a structure to hold preprocessing results with proper memory management.

#### Scenario: Structure contents
- **WHEN** PreprocessedData is created
- **THEN** it contains rotated_vectors Matrix, corrective_factors array, and centroid array

#### Scenario: Memory cleanup
- **WHEN** deinit() is called
- **THEN** rotated_vectors Matrix, corrective_factors, and centroid are all freed

#### Scenario: Allocator tracking
- **WHEN** PreprocessedData is created
- **THEN** the allocator is stored for later cleanup

### Requirement: SIMD Optimization
The system SHALL use SIMD operations for vector computations when dimensions are powers of 2.

#### Scenario: Vector subtraction with SIMD
- **WHEN** performing mean-centering with power-of-2 dimensions >= 8
- **THEN** SIMD @Vector operations are used

#### Scenario: Dot product with SIMD
- **WHEN** computing vector norms with power-of-2 dimensions >= 8
- **THEN** SIMD dot product from matrix.zig is used

#### Scenario: Scalar operations fallback
- **WHEN** dimensions are not power-of-2 or < 8
- **THEN** scalar fallback operations are used

### Requirement: Modular Function Design
The system SHALL provide separate functions for each preprocessing step to enable independent testing and composition.

#### Scenario: Independent centroid computation
- **WHEN** computeCentroid is called
- **THEN** it operates independently without requiring other preprocessing steps

#### Scenario: Independent mean-centering
- **WHEN** meanCenterAndNormalize is called with a centroid
- **THEN** it operates independently on the provided Matrix

#### Scenario: Independent projection
- **WHEN** applyOrthogonalProjection is called
- **THEN** it operates independently on normalized vectors

#### Scenario: Composable functions
- **WHEN** functions are called in sequence manually
- **THEN** they produce the same result as preprocessVectors

### Requirement: Error Handling
The system SHALL handle errors gracefully and clean up resources on failure.

#### Scenario: Memory allocation failure
- **WHEN** memory allocation fails during preprocessing
- **THEN** an OutOfMemory error is returned

#### Scenario: Resource cleanup on error
- **WHEN** an error occurs mid-preprocessing
- **THEN** all previously allocated resources are freed (errdefer)

#### Scenario: Dimension mismatch detection
- **WHEN** projection matrix dimensions don't match vector dimensions
- **THEN** an appropriate error is returned
