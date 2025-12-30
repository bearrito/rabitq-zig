# RaBitQ Query Specification Changes

## ADDED Requirements

### Requirement: computePopCount Unit Testing
The system SHALL provide unit tests for the hardware popcount function that validate bit counting across various patterns.

#### Scenario: All zeros
- **WHEN** computing popcount of all-zero bit array
- **THEN** returns count of 0

#### Scenario: All ones single chunk
- **WHEN** computing popcount of 0xFFFFFFFFFFFFFFFF
- **THEN** returns count of 64

#### Scenario: Single bit per chunk
- **WHEN** computing popcount across multiple chunks with one bit each
- **THEN** returns correct total count

#### Scenario: Alternating bit pattern
- **WHEN** computing popcount of 0xAAAAAAAAAAAAAAAA (alternating 1010...)
- **THEN** returns count of 32

#### Scenario: Multi-chunk known count
- **WHEN** computing popcount across multiple chunks with known patterns
- **THEN** returns sum of all 1-bits across all chunks

### Requirement: computeDotProductBitwise Unit Testing
The system SHALL provide unit tests for bitwise dot product computation that validate bit extraction, sign conversion, and accumulation.

#### Scenario: All positive signs
- **WHEN** all bits are 1 (positive signs)
- **THEN** dot product equals sum of q_bar values

#### Scenario: All negative signs
- **WHEN** all bits are 0 (negative signs)
- **THEN** dot product equals negative sum of q_bar values

#### Scenario: Alternating signs
- **WHEN** bits alternate between 0 and 1
- **THEN** dot product reflects alternating positive/negative contributions

#### Scenario: Known values
- **WHEN** using known q_bar values and known bit pattern
- **THEN** dot product matches hand-calculated expected result

#### Scenario: Multi-chunk computation
- **WHEN** computing across multiple 64-bit chunks
- **THEN** correctly extracts bits from all chunks and accumulates

### Requirement: quantizeQuery Edge Case Testing
The system SHALL provide unit tests for query quantization that validate edge cases including sparse vectors, near-zero values, and boundary conditions.

#### Scenario: Sparse vector quantization
- **WHEN** quantizing vector with mostly zero values
- **THEN** handles sparse input correctly with valid quantization

#### Scenario: Near-zero value quantization
- **WHEN** quantizing values close to zero (e.g., ±0.001)
- **THEN** computes small width and produces valid quantized values in range [0, 2^B-1]

#### Scenario: Identical value quantization
- **WHEN** all input values are identical
- **THEN** width is zero and all q_bar values default to 0

#### Scenario: B=8 quantization levels
- **WHEN** using 8-bit quantization (256 levels)
- **THEN** all quantized values are in range [0, 255]

### Requirement: estimateDistance Unit Testing
The system SHALL provide unit tests for distance estimation that validate the RaBitQ formula with controlled inputs.

#### Scenario: Close versus far vector
- **WHEN** estimating distance to vectors with known bit patterns (one matching query, one opposite)
- **THEN** matching pattern produces smaller distance than opposite pattern

#### Scenario: Identical quantized values
- **WHEN** two vectors have identical bit patterns
- **THEN** estimated distances are approximately equal

#### Scenario: Orthogonal bit patterns
- **WHEN** vectors have orthogonal bit patterns
- **THEN** both produce positive non-zero distances

#### Scenario: Controlled QuantizedData construction
- **WHEN** manually constructing QuantizedData for testing
- **THEN** can set specific bit patterns, corrective factors, and query parameters for precise validation

### Requirement: Unit Test Infrastructure
The system SHALL provide infrastructure for unit testing helper functions with proper organization and cleanup.

#### Scenario: Test organization
- **WHEN** adding unit tests
- **THEN** tests are grouped by function with descriptive names

#### Scenario: Memory cleanup
- **WHEN** running unit tests
- **THEN** all allocated memory is properly freed

#### Scenario: Test execution time
- **WHEN** running all unit tests
- **THEN** total execution time is under 2 seconds
