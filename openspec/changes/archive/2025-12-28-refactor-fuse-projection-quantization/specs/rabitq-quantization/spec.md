# RaBitQ Quantization Specification Changes

## ADDED Requirements

### Requirement: Fused Projection and Quantization
The system SHALL provide a fused function that projects normalized vectors and quantizes them in a single pass without intermediate storage.

#### Scenario: Single-pass processing
- **WHEN** normalized vectors and projection matrix are provided
- **THEN** projection dot products and quantization occur in same loop iteration

#### Scenario: No intermediate matrix allocation
- **WHEN** fused projection-quantization is performed
- **THEN** no intermediate rotated_vectors Matrix is allocated

#### Scenario: Memory savings
- **WHEN** fused operation completes
- **THEN** memory usage is N×(D+d) instead of N×(D+2d)

#### Scenario: Equivalent output
- **WHEN** fused function is used
- **THEN** hypercube and corrective_2 outputs match unfused version

#### Scenario: SIMD optimization in projection
- **WHEN** input dimension is power-of-2 >= 8
- **THEN** projection dot products use SIMD operations

#### Scenario: Cache locality improvement
- **WHEN** processing each vector
- **THEN** all operations (project, quantize, accumulate) complete before next vector

## MODIFIED Requirements

### Requirement: Complete Quantization Pipeline
The system SHALL provide an integrated function that accepts normalized vectors and projection matrix directly, fusing projection with quantization.

**Reason**: Eliminates intermediate rotated_vectors storage, saves 33-50% memory
**Migration**: Pass normalized vectors and projection matrix separately instead of PreprocessedData

#### Scenario: Direct vector input
- **WHEN** quantizeVectors is called
- **THEN** it accepts Matrix of normalized vectors (N×D)

#### Scenario: Projection matrix parameter
- **WHEN** quantizeVectors is called
- **THEN** it accepts projection Matrix (D×d) as separate parameter

#### Scenario: Corrective factor input
- **WHEN** quantizeVectors is called
- **THEN** it accepts corrective_1 array from preprocessing

#### Scenario: Fused processing
- **WHEN** quantization is performed
- **THEN** projection and quantization occur in single pass

### Requirement: Modular Function Design
The system SHALL provide separate functions for each quantization step AND a fused projection-quantization function.

**Reason**: Maintain testability while enabling fusion optimization
**Migration**: Use projectAndQuantize for fused operation, keep helpers for testing

#### Scenario: Binary and hypercube helper unchanged
- **WHEN** binarizeAndMapToHypercube is used
- **THEN** it operates independently with same behavior

#### Scenario: Dot product helper unchanged
- **WHEN** dotProduct is used
- **THEN** it operates independently with same behavior

#### Scenario: Fused function available
- **WHEN** projectAndQuantize is called
- **THEN** it performs projection and quantization in single pass

#### Scenario: Independent testability
- **WHEN** testing quantization logic
- **THEN** helper functions can be tested independently of fusion
