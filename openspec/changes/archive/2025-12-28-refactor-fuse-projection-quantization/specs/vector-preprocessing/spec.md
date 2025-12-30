# Vector Preprocessing Specification Changes

## REMOVED Requirements

### Requirement: Orthogonal Projection Application
**Reason**: Projection is fused with quantization in rabitq-quantization module
**Migration**: Use fused projectAndQuantize in quantization step

## MODIFIED Requirements

### Requirement: PreprocessedData Structure
The system SHALL provide a simplified structure containing only centroid and first corrective factors.

**Reason**: Eliminates rotated_vectors intermediate storage
**Migration**: Pass normalized vectors directly to quantization

#### Scenario: Centroid storage
- **WHEN** PreprocessedData is created
- **THEN** it contains centroid array for query processing

#### Scenario: First corrective factors
- **WHEN** PreprocessedData is created
- **THEN** it contains corrective_factors (||v-centroid||) for each vector

#### Scenario: No rotated vectors
- **WHEN** PreprocessedData is created
- **THEN** it does not contain rotated_vectors Matrix

#### Scenario: Memory cleanup
- **WHEN** deinit() is called
- **THEN** only centroid and corrective_factors are freed

### Requirement: Complete Preprocessing Pipeline
The system SHALL preprocess vectors through centroid and normalization only, without projection.

**Reason**: Projection moved to quantization step for fusion
**Migration**: Pipeline stops at normalization; projection happens during quantization

#### Scenario: Centroid computation
- **WHEN** preprocessVectors is called
- **THEN** dataset centroid is computed

#### Scenario: Mean-centering and normalization
- **WHEN** preprocessVectors is called
- **THEN** vectors are mean-centered and normalized in-place

#### Scenario: No projection step
- **WHEN** preprocessVectors completes
- **THEN** vectors remain in original dimension D (not projected to d)

#### Scenario: Output for quantization
- **WHEN** preprocessVectors returns
- **THEN** normalized vectors in original Matrix can be passed to quantization

#### Scenario: Centroid preservation
- **WHEN** preprocessing completes
- **THEN** centroid is available for query vector processing
