# vector-preprocessing Specification

## Purpose
TBD - created by archiving change add-vector-preprocessing. Update Purpose after archive.
## Requirements
### Requirement: Centroid Computation
The system SHALL compute the centroid as a standalone helper function that can be called internally by quantization.

**Reason**: Centroid computation remains as reusable helper
**Migration**: No change - function signature and behavior unchanged

#### Scenario: Computation correctness
- **WHEN** vectors are provided
- **THEN** centroid equals arithmetic mean of all vectors

#### Scenario: SIMD optimization
- **WHEN** dimensions are power-of-2 >= 8
- **THEN** SIMD operations are used for summation

#### Scenario: Used internally
- **WHEN** quantizeVectorsFromRaw is called
- **THEN** it calls computeCentroid internally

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
The system SHALL provide centroid computation as an independently testable function.

**Reason**: Maintain testability while removing other preprocessing functions
**Migration**: computeCentroid remains available for testing

#### Scenario: Independent testing
- **WHEN** computeCentroid is tested
- **THEN** it can be verified without running full quantization

#### Scenario: Helper function availability
- **WHEN** centroid is needed
- **THEN** computeCentroid function is available for reuse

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

