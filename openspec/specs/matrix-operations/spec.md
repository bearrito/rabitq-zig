# matrix-operations Specification

## Purpose
TBD - created by archiving change add-random-orthogonal-projection. Update Purpose after archive.
## Requirements
### Requirement: Reproducible Random Generation
The system SHALL support seeded random number generation to ensure reproducible matrix creation across multiple runs.

#### Scenario: Same seed produces identical matrix
- **WHEN** user generates two matrices with the same dimensions and seed value
- **THEN** both matrices SHALL be identical (element-wise equality)

#### Scenario: Different seeds produce different matrices
- **WHEN** user generates two matrices with the same dimensions but different seed values
- **THEN** the matrices SHALL be different (not element-wise equal)

### Requirement: Power-of-2 Dimension Constraint
The system SHALL enforce that both matrix dimensions (m and n) are powers of 2 to enable optimal SIMD performance.

#### Scenario: Valid power-of-2 dimensions
- **WHEN** user requests matrices with power-of-2 dimensions (64, 128, 256, 512, 1024, 2048)
- **THEN** the system successfully creates the matrix

#### Scenario: Common image embedding dimensions
- **WHEN** user requests matrices with dimensions typical for image embeddings (128×128 for SIFT, 256×256 for ResNet features)
- **THEN** the system successfully creates the matrices

#### Scenario: Mixed valid and invalid dimensions
- **WHEN** user requests a 128×100 matrix (only one dimension is power-of-2)
- **THEN** the system returns an InvalidDimensions error

#### Scenario: Dimension validation message
- **WHEN** user receives an InvalidDimensions error for non-power-of-2 dimensions
- **THEN** the error should clearly indicate that dimensions must be powers of 2

### Requirement: Memory Management
The system SHALL use allocator-aware design patterns for all matrix allocations, allowing explicit control over memory management.

#### Scenario: Successful matrix allocation
- **WHEN** user provides a valid allocator and requests matrix creation
- **THEN** the system allocates memory using the provided allocator and returns the matrix

#### Scenario: Allocation failure
- **WHEN** the allocator fails to provide memory during matrix creation
- **THEN** the system returns an OutOfMemory error without leaking resources

#### Scenario: Matrix deallocation
- **WHEN** user calls deinit on a matrix instance
- **THEN** the system SHALL free all associated memory using the original allocator

### Requirement: Numerical Stability
The system SHALL implement the orthogonalization algorithm to maintain numerical stability and minimize floating-point errors for typical embedding dimensions (up to 2048).

#### Scenario: Orthogonality verification for typical dimensions
- **WHEN** user generates matrices with dimensions common in embedding models (64, 128, 256, 512, 1024)
- **THEN** the orthogonality error (||Q^T*Q - I|| or ||Q*Q^T - I||) SHALL be less than 1e-5

#### Scenario: Orthogonality for minimal dimensions
- **WHEN** user generates matrices with minimal power-of-2 dimensions (1×1, 2×2, 4×4)
- **THEN** the resulting matrix SHALL still satisfy orthonormality constraints within tolerance

#### Scenario: SIMD performance benefit
- **WHEN** user generates matrices with power-of-2 dimensions
- **THEN** the system SHALL utilize SIMD operations via @Vector for arithmetic computations

### Requirement: API Design
The system SHALL expose a simple, type-safe API for creating random orthogonal projection matrices.

#### Scenario: API signature
- **WHEN** user calls the creation function
- **THEN** the function SHALL accept an allocator, row count (m), column count (n), and seed value
- **AND** return either a Matrix instance or an error

#### Scenario: Matrix structure access
- **WHEN** user has a valid Matrix instance
- **THEN** the system SHALL provide read access to dimensions (rows, cols) and data (as a slice)

### Requirement: Documentation
The system SHALL provide comprehensive documentation for the matrix generation API including usage examples, computational complexity, and memory requirements.

#### Scenario: API documentation completeness
- **WHEN** developer reads the matrix generation function documentation
- **THEN** it SHALL include descriptions of parameters, return values, error conditions, and computational complexity

#### Scenario: Usage examples
- **WHEN** developer consults the documentation
- **THEN** it SHALL include at least one complete usage example showing creation and cleanup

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

