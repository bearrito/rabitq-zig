# RaBitQ Query Specification Changes

## MODIFIED Requirements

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
