## MODIFIED Requirements

### Requirement: RaBitQ Distance Estimation
The system SHALL estimate Euclidean distance using RaBitQ approximation with corrective factors AND hardware-accelerated bitwise operations on bit-packed hypercube, using the correct four-term formula with proper signs.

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

#### Scenario: Four-term formula with correct signs
- **WHEN** computing inner product estimate ⟨q_norm, v̄⟩
- **THEN** uses formula: (2Δ/√d)·dot_term + (2·lower/√d)·pop_count - (Δ/√d)·Σm[i] - √d·lower
- **AND** both term3 (Δ/√d)·Σm[i] and term4 (√d·lower) are SUBTRACTED
- **AND** formula matches RaBitQ paper specification Section 5.5

#### Scenario: Formula term signs
- **WHEN** implementing the four-term formula
- **THEN** term1 and term2 are added (positive)
- **AND** term3 and term4 are subtracted (negative)
- **AND** result is divided by corrective_2 factor

#### Scenario: Mathematical equivalence
- **WHEN** using bitwise operations
- **THEN** results are mathematically equivalent to float-based operations
