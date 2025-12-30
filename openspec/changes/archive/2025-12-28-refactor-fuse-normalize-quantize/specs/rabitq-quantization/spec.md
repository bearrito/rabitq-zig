# RaBitQ Quantization Specification Changes

## ADDED Requirements

### Requirement: Full Pipeline Fusion
The system SHALL provide a unified function that processes raw vectors directly to quantized output in a single pass.

#### Scenario: Raw vector input
- **WHEN** quantizeVectorsFromRaw is called with raw vectors
- **THEN** it performs centering, normalization, projection, and quantization in single pass

#### Scenario: No intermediate storage
- **WHEN** fused quantization is performed
- **THEN** no intermediate normalized vectors Matrix is allocated

#### Scenario: Memory savings
- **WHEN** fused operation completes
- **THEN** memory usage is N×(D+d) instead of N×(2D+d)

#### Scenario: Centroid computation
- **WHEN** processing raw vectors
- **THEN** centroid is computed internally using existing helper

#### Scenario: Single function API
- **WHEN** user quantizes vectors
- **THEN** only one function call is needed (not two-step preprocessing then quantization)

## MODIFIED Requirements

### Requirement: QuantizedData Structure
The system SHALL provide a structure to store quantized vectors with corrective factors AND centroid.

**Reason**: Centroid moved to QuantizedData for query processing (no more PreprocessedData)
**Migration**: Access centroid from QuantizedData instead of PreprocessedData

#### Scenario: Structure contents
- **WHEN** QuantizedData is created
- **THEN** it contains hypercube_vectors, corrective_1, corrective_2, centroid, and dimension

#### Scenario: Memory management
- **WHEN** deinit() is called
- **THEN** all allocated memory (Matrix, arrays, and centroid) is freed

#### Scenario: Centroid availability
- **WHEN** QuantizedData is created
- **THEN** centroid is stored for query vector processing

### Requirement: Complete Quantization Pipeline
The system SHALL provide a complete pipeline from raw vectors to quantized output.

**Reason**: Fuses preprocessing into quantization for memory efficiency
**Migration**: Call quantizeVectorsFromRaw instead of preprocess + quantize

#### Scenario: Direct raw vector processing
- **WHEN** quantizeVectorsFromRaw is called
- **THEN** it accepts raw unprocessed vectors

#### Scenario: Automatic centering
- **WHEN** processing vectors
- **THEN** mean-centering is performed automatically

#### Scenario: Automatic normalization
- **WHEN** processing vectors
- **THEN** normalization is performed automatically with corrective_1 computed

#### Scenario: Integrated projection and quantization
- **WHEN** normalized values are computed
- **THEN** they are immediately projected and quantized without storage

### Requirement: Integration with Preprocessing
The system SHALL integrate preprocessing operations directly into quantization without requiring separate preprocessing step.

**Reason**: Eliminates need for separate PreprocessedData structure
**Migration**: Use quantizeVectorsFromRaw instead of preprocessVectors + quantizeVectors

#### Scenario: No PreprocessedData dependency
- **WHEN** quantization is performed
- **THEN** it does not require PreprocessedData structure

#### Scenario: Centroid in output
- **WHEN** quantization completes
- **THEN** centroid is available in QuantizedData for queries

#### Scenario: Single API call
- **WHEN** user wants to quantize vectors
- **THEN** one function call processes raw vectors to quantized output
