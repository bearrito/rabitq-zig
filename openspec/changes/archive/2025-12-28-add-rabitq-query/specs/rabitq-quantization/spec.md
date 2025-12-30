# RaBitQ Quantization Specification Changes

## MODIFIED Requirements

### Requirement: QuantizedData Structure
The system SHALL provide a structure to store quantized vectors with corrective factors, centroid, AND projection matrix.

**Reason**: Query processing requires the projection matrix used during quantization
**Migration**: QuantizedData now includes projection field; update quantizeVectorsFromRaw to accept and store it

#### Scenario: Structure contents
- **WHEN** QuantizedData is created
- **THEN** it contains hypercube_vectors, corrective_1, corrective_2, centroid, projection, and dimension

#### Scenario: Projection matrix storage
- **WHEN** QuantizedData is created
- **THEN** projection Matrix (D × d) is stored for query processing

#### Scenario: Memory management
- **WHEN** deinit() is called
- **THEN** all allocated memory (Matrix, arrays, centroid, and projection) is freed

#### Scenario: Dimension tracking
- **WHEN** QuantizedData is created
- **THEN** dimension value equals the vector dimension d

### Requirement: Full Pipeline Fusion
The system SHALL provide a unified function that accepts projection matrix and stores it in output.

**Reason**: Query needs access to projection matrix
**Migration**: Pass projection matrix to quantizeVectorsFromRaw; it will be stored in QuantizedData

#### Scenario: Projection matrix input
- **WHEN** quantizeVectorsFromRaw is called
- **THEN** it accepts projection matrix as parameter

#### Scenario: Projection matrix storage
- **WHEN** quantization completes
- **THEN** projection matrix is stored in QuantizedData for queries

#### Scenario: Projection matrix not modified
- **WHEN** projection is stored
- **THEN** it remains unchanged (read-only reference)
