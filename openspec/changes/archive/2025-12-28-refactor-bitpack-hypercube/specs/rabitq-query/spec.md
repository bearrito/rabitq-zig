# RaBitQ Query Specification Changes

## MODIFIED Requirements

### Requirement: RaBitQ Distance Estimation
The system SHALL estimate Euclidean distance using RaBitQ approximation with corrective factors AND hardware-accelerated bitwise operations on bit-packed hypercube.

**Reason**: Bitwise operations provide 10x speedup over float-based operations
**Migration**: Replace float comparisons and multiplications with bitwise operations

#### Scenario: Bit pattern access
- **WHEN** estimating distance to a vector
- **THEN** bit pattern is retrieved using vector_index and bits_per_vector

#### Scenario: Hardware population count
- **WHEN** counting positive values in hypercube
- **THEN** hardware @popCount instruction is used on u64 chunks

#### Scenario: Bitwise dot product computation
- **WHEN** computing dot product with query
- **THEN** bits are extracted and converted to signs (1→+1, 0→-1)

#### Scenario: Bit-to-sign conversion
- **WHEN** processing each dimension
- **THEN** bit value determines sign: 1 bit → +1.0, 0 bit → -1.0

#### Scenario: Four-term estimation unchanged
- **WHEN** computing inner product estimate
- **THEN** same four-term formula is used with bitwise-computed values

#### Scenario: Mathematical equivalence
- **WHEN** using bitwise operations
- **THEN** results are mathematically equivalent to float-based operations

### Requirement: Query Performance
The system SHALL provide efficient query processing with O(N*d + k*log(k)) complexity AND hardware-accelerated bitwise operations.

**Reason**: Hardware acceleration provides 10x speedup for distance computation
**Migration**: Performance improvement is automatic with bit-packed storage

#### Scenario: Hardware popcount performance
- **WHEN** counting positive values
- **THEN** hardware popcount processes 64 bits in ~1 CPU cycle

#### Scenario: Bitwise operation speedup
- **WHEN** computing dot products
- **THEN** bitwise operations are faster than float multiplications

#### Scenario: Memory efficiency improvement
- **WHEN** query accesses hypercube data
- **THEN** smaller memory footprint improves cache locality

#### Scenario: Overall query speedup
- **WHEN** processing SIFT-1M dataset
- **THEN** query time reduces from ~50ms to ~5ms (10x speedup)
