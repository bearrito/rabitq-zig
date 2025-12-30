# rabitq-quantization Specification

## Purpose
TBD - created by archiving change add-rabitq-quantization. Update Purpose after archive.
## Requirements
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
The system SHALL provide a structure to store quantized vectors with corrective factors, centroid, projection matrix, AND bit-packed hypercube representation.

**Reason**: Bit-packed storage reduces memory by 97% (32x) and enables hardware-accelerated query operations
**Migration**: **BREAKING** - Replace hypercube_vectors Matrix with hypercube_bits []u64 array; existing QuantizedData incompatible

#### Scenario: Structure contents
- **WHEN** QuantizedData is created
- **THEN** it contains hypercube_bits ([]u64), bits_per_vector, corrective_1, corrective_2, centroid, projection, and dimension

#### Scenario: Bit-packed hypercube storage
- **WHEN** QuantizedData is created
- **THEN** hypercube is stored as bit array with N × ⌈d/64⌉ u64 values

#### Scenario: Bits per vector tracking
- **WHEN** QuantizedData is created
- **THEN** bits_per_vector field stores ⌈d/64⌉ for efficient indexing

#### Scenario: Memory management
- **WHEN** deinit() is called
- **THEN** hypercube_bits array is freed (instead of Matrix)

#### Scenario: Bit encoding convention
- **WHEN** bits are stored
- **THEN** 1 bit represents positive value (+1/√d) and 0 bit represents negative value (-1/√d)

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

### Requirement: Full Pipeline Fusion
The system SHALL provide a unified function that computes hypercube as floats for corrective_2 calculation, then packs to bits for storage.

**Reason**: Bit packing after corrective_2 computation maintains accuracy while minimizing memory
**Migration**: Add bit packing step after corrective_2 calculation

#### Scenario: Temporary float hypercube
- **WHEN** quantization processes a vector
- **THEN** temporary float hypercube (±1/√d) is allocated

#### Scenario: Corrective factor computation
- **WHEN** temporary float hypercube is computed
- **THEN** it is used to calculate corrective_2 via dot product

#### Scenario: Bit packing
- **WHEN** corrective_2 is computed
- **THEN** float hypercube is packed to bits (1 bit per value)

#### Scenario: Temporary cleanup
- **WHEN** bits are packed
- **THEN** temporary float hypercube is immediately freed

#### Scenario: Bit pattern storage
- **WHEN** packing completes
- **THEN** bits are stored in QuantizedData hypercube_bits array

