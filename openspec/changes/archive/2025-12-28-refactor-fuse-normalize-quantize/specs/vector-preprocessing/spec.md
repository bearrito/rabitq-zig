# Vector Preprocessing Specification Changes

## REMOVED Requirements

### Requirement: Mean-Centering and Normalization
**Reason**: Fused into quantization pipeline for memory efficiency
**Migration**: Use quantizeVectorsFromRaw which performs these operations internally

### Requirement: Complete Preprocessing Pipeline
**Reason**: No separate preprocessing step needed, integrated into quantization
**Migration**: Call quantizeVectorsFromRaw directly instead of preprocessVectors + quantizeVectors

### Requirement: PreprocessedData Structure
**Reason**: No intermediate storage needed with fused pipeline
**Migration**: Centroid now stored in QuantizedData structure

## MODIFIED Requirements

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
