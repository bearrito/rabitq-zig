# Matrix Operations Specification Changes

## REMOVED Requirements

### Requirement: Random Orthogonal Projection Matrix Generation
**Reason**: Function name and semantics were misleading. Paper uses "rotation" not "projection".
**Migration**: Replace with `createRandomOrthogonalRotation(allocator, D, seed)` which enforces D × D.

## ADDED Requirements

### Requirement: Random Orthogonal Rotation Matrix Generation
The system SHALL provide a function to generate random D × D orthogonal matrices for RaBitQ codebook rotation.

#### Scenario: Create rotation matrix
- **WHEN** creating rotation matrix with dimension D and seed
- **THEN** returns D × D matrix

#### Scenario: Enforce square matrix
- **WHEN** creating rotation matrix
- **THEN** matrix.rows equals matrix.cols equals D

#### Scenario: Verify orthogonality
- **WHEN** creating rotation matrix P
- **THEN** P^T × P equals identity matrix (within tolerance 1e-5)

#### Scenario: Deterministic generation
- **WHEN** creating rotation matrix with same seed twice
- **THEN** both matrices are identical

#### Scenario: Uniform sampling
- **WHEN** creating rotation matrix
- **THEN** matrix is uniformly sampled from SO(D) rotation group

### Requirement: Rotation Matrix Properties
The system SHALL ensure rotation matrices satisfy orthogonal matrix properties per RaBitQ paper specification.

#### Scenario: Inverse equals transpose
- **WHEN** rotation matrix P is created
- **THEN** P^(-1) equals P^T

#### Scenario: Inner product preservation
- **WHEN** rotation matrix P transforms vectors a and b
- **THEN** ⟨Pa, Pb⟩ equals ⟨a, b⟩

#### Scenario: Norm preservation
- **WHEN** rotation matrix P transforms vector v
- **THEN** ||Pv|| equals ||v||

### Requirement: Rotation Matrix Validation
The system SHALL provide tests to verify rotation matrix correctness.

#### Scenario: Square matrix test
- **WHEN** testing rotation matrix
- **THEN** verifies rows equal cols

#### Scenario: Orthogonality test
- **WHEN** testing rotation matrix
- **THEN** computes P^T × P and verifies equals identity

#### Scenario: Determinism test
- **WHEN** testing rotation matrix
- **THEN** verifies same seed produces same matrix
