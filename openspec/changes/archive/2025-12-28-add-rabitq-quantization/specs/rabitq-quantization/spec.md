# RaBitQ Quantization Specification

## ADDED Requirements

### Requirement: Binary Quantization
The system SHALL quantize floating-point vectors to binary representation using threshold at zero.

#### Scenario: Positive values map to 1
- **WHEN** a vector element is positive (> 0)
- **THEN** it is quantized to binary 1

#### Scenario: Negative values map to 0
- **WHEN** a vector element is negative (< 0)
- **THEN** it is quantized to binary 0

#### Scenario: Zero maps to 1
- **WHEN** a vector element is exactly 0.0
- **THEN** it is quantized to binary 1 (>= threshold)

#### Scenario: Mixed values
- **WHEN** a vector contains mixed positive and negative values
- **THEN** each element is independently quantized

### Requirement: Hypercube Mapping
The system SHALL map binary vectors to hypercube vertices using scaled ±1/√d representation.

#### Scenario: Scale factor computation
- **WHEN** mapping to d-dimensional hypercube
- **THEN** scale factor is computed as 1/√d

#### Scenario: Binary 1 maps to positive scale
- **WHEN** binary value is 1
- **THEN** hypercube value is +1/√d

#### Scenario: Binary 0 maps to negative scale
- **WHEN** binary value is 0
- **THEN** hypercube value is -1/√d

#### Scenario: Unit norm preservation
- **WHEN** vector is mapped to hypercube
- **THEN** resulting vector has unit L2 norm

#### Scenario: Hypercube vertices
- **WHEN** vectors are mapped
- **THEN** all values are exactly ±1/√d (vertices of unit hypercube)

### Requirement: Second Corrective Factor Computation
The system SHALL compute the second corrective factor as the dot product of original and quantized vectors.

#### Scenario: Dot product computation
- **WHEN** computing second corrective factor
- **THEN** it equals dot(p_rotated, p_hypercube)

#### Scenario: Known vector pairs
- **WHEN** vectors with known values are provided
- **THEN** dot product matches expected mathematical result

#### Scenario: Orthogonal vectors
- **WHEN** original and quantized vectors are orthogonal
- **THEN** second corrective factor is approximately 0

#### Scenario: Parallel vectors
- **WHEN** quantization preserves direction
- **THEN** second corrective factor is close to original norm

### Requirement: QuantizedData Structure
The system SHALL provide a structure to store quantized vectors with both corrective factors.

#### Scenario: Structure contents
- **WHEN** QuantizedData is created
- **THEN** it contains hypercube_vectors Matrix, corrective_1 array, corrective_2 array, and dimension

#### Scenario: Memory management
- **WHEN** deinit() is called
- **THEN** all allocated memory (Matrix and arrays) is freed

#### Scenario: Dimension tracking
- **WHEN** QuantizedData is created
- **THEN** dimension value equals the vector dimension d

### Requirement: Complete Quantization Pipeline
The system SHALL provide an integrated function that processes PreprocessedData into QuantizedData.

#### Scenario: Pipeline execution
- **WHEN** quantizeVectors is called with PreprocessedData
- **THEN** all vectors are binarized, mapped to hypercube, and second corrective factors computed

#### Scenario: Output structure
- **WHEN** quantization completes
- **THEN** QuantizedData contains N hypercube vectors and N corrective factor pairs

#### Scenario: First corrective factor transfer
- **WHEN** quantization is performed
- **THEN** first corrective factors are transferred from PreprocessedData

#### Scenario: Second corrective factor generation
- **WHEN** quantization is performed
- **THEN** second corrective factors are newly computed for each vector

### Requirement: SIMD Optimization
The system SHALL use SIMD operations for hypercube mapping and dot products when dimensions are powers of 2.

#### Scenario: SIMD hypercube mapping
- **WHEN** dimension is power-of-2 and >= 8
- **THEN** SIMD @select operations are used for conditional mapping

#### Scenario: SIMD dot product
- **WHEN** computing second corrective factors with power-of-2 dimensions >= 8
- **THEN** SIMD multiplication and reduction are used

#### Scenario: Scalar fallback
- **WHEN** dimensions are not power-of-2 or < 8
- **THEN** scalar operations are used

#### Scenario: SIMD correctness
- **WHEN** SIMD operations are used
- **THEN** results match scalar implementation exactly

### Requirement: Modular Function Design
The system SHALL provide separate functions for each quantization step to enable independent testing.

#### Scenario: Independent binary quantization
- **WHEN** binary quantization function is called
- **THEN** it operates independently on a single vector

#### Scenario: Independent hypercube mapping
- **WHEN** hypercube mapping function is called
- **THEN** it operates independently given binary values and scale

#### Scenario: Independent corrective factor
- **WHEN** corrective factor function is called
- **THEN** it operates independently given original and quantized vectors

#### Scenario: Composable functions
- **WHEN** functions are called in sequence manually
- **THEN** they produce the same result as quantizeVectors pipeline

### Requirement: Error Handling
The system SHALL handle errors gracefully and clean up resources on failure.

#### Scenario: Memory allocation failure
- **WHEN** memory allocation fails during quantization
- **THEN** an OutOfMemory error is returned

#### Scenario: Resource cleanup on error
- **WHEN** an error occurs mid-quantization
- **THEN** all previously allocated resources are freed (errdefer)

#### Scenario: Invalid input detection
- **WHEN** PreprocessedData has invalid dimensions
- **THEN** appropriate error is returned before processing

### Requirement: Integration with Preprocessing
The system SHALL seamlessly integrate with the vector preprocessing pipeline.

#### Scenario: PreprocessedData consumption
- **WHEN** quantizeVectors is called
- **THEN** it accepts PreprocessedData structure as input

#### Scenario: Dimension consistency
- **WHEN** processing vectors from PreprocessedData
- **THEN** all vectors have the same dimension d

#### Scenario: Corrective factor chaining
- **WHEN** quantization is performed
- **THEN** first corrective factors from preprocessing are preserved

### Requirement: Mathematical Correctness
The system SHALL implement the RaBitQ algorithm correctly according to its mathematical definition.

#### Scenario: Threshold invariance
- **WHEN** threshold is at zero
- **THEN** sign of input determines binary output

#### Scenario: Scale factor accuracy
- **WHEN** scale factor is computed
- **THEN** it equals 1/√d to floating-point precision

#### Scenario: Hypercube property
- **WHEN** vectors are on hypercube
- **THEN** each element is exactly ±1/√d

#### Scenario: Dot product accuracy
- **WHEN** dot product is computed
- **THEN** result is accurate to floating-point precision
