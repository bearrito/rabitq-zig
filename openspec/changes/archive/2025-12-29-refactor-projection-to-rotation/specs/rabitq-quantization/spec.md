# RaBitQ Quantization Specification Changes

## MODIFIED Requirements

### Requirement: Fused Projection and Quantization
The system SHALL provide a fused function that rotates normalized vectors and quantizes them in a single pass without intermediate storage.

#### Scenario: Single-pass processing
- **WHEN** normalized vectors and rotation matrix are provided
- **THEN** rotation dot products and quantization occur in same loop iteration

#### Scenario: No intermediate matrix allocation
- **WHEN** fused rotation-quantization is performed
- **THEN** no intermediate rotated_vectors Matrix is allocated

#### Scenario: Memory savings
- **WHEN** fused operation completes
- **THEN** memory usage is N×(D+D) instead of N×(D+2D)

#### Scenario: Equivalent output
- **WHEN** fused function is used
- **THEN** hypercube and corrective_2 outputs match unfused version

#### Scenario: SIMD optimization in rotation
- **WHEN** input dimension is power-of-2 >= 8
- **THEN** rotation dot products use SIMD operations

#### Scenario: Cache locality improvement
- **WHEN** processing each vector
- **THEN** all operations (rotate, quantize, accumulate) complete before next vector

#### Scenario: D×D rotation matrix
- **WHEN** rotation matrix is provided
- **THEN** it is square (D × D) not rectangular (D × d)

#### Scenario: Dimension preservation
- **WHEN** rotating D-dimensional vectors
- **THEN** output remains D-dimensional (no dimensionality reduction)

#### Scenario: QuantizedData storage
- **WHEN** creating QuantizedData
- **THEN** stores rotation matrix in `.rotation` field with dimension equals D
