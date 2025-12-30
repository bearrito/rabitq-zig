# RaBitQ Quantization Specification Changes

## MODIFIED Requirements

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
