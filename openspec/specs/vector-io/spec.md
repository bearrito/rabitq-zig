# vector-io Specification

## Purpose
TBD - created by archiving change add-vector-io-from-disk. Update Purpose after archive.
## Requirements
### Requirement: fvecs File Loading
The system SHALL provide functionality to load vector datasets from fvecs format files into Matrix structures.

#### Scenario: Load all vectors from file
- **WHEN** user calls loadVectorsFromFile with a valid fvecs file and max_vectors = null
- **THEN** the system loads all vectors from the file into a Matrix

#### Scenario: Load N vectors from file
- **WHEN** user calls loadVectorsFromFile with max_vectors = N
- **THEN** the system loads exactly N vectors (or fewer if file contains less)

#### Scenario: File not found
- **WHEN** user provides a path to a non-existent file
- **THEN** the system returns FileNotFound error

### Requirement: Format Validation
The system SHALL validate that input files conform to the fvecs format specification.

#### Scenario: Valid fvecs format
- **WHEN** user loads a properly formatted fvecs file
- **THEN** the system successfully parses dimension and vector data

#### Scenario: Invalid file format
- **WHEN** user attempts to load a file that is not in fvecs format
- **THEN** the system returns InvalidFormat error

#### Scenario: Unexpected end of file
- **WHEN** file ends mid-vector or with incomplete data
- **THEN** the system returns UnexpectedEOF error with vector number

### Requirement: Dimension Validation
The system SHALL validate that vector dimensions are consistent and conform to power-of-2 constraint.

#### Scenario: Power-of-2 dimension
- **WHEN** fvecs file contains vectors with dimension that is power-of-2 (e.g., 128)
- **THEN** the system successfully loads the vectors

#### Scenario: Non-power-of-2 dimension
- **WHEN** fvecs file contains vectors with dimension that is not power-of-2
- **THEN** the system returns InvalidDimension error with clear message

#### Scenario: Dimension consistency check
- **WHEN** all vectors in file have the same dimension
- **THEN** the system loads all vectors successfully

#### Scenario: Dimension mismatch detected
- **WHEN** a vector has different dimension than previous vectors
- **THEN** the system returns DimensionMismatch error with vector index

### Requirement: Matrix Integration
The system SHALL return loaded vectors as a Matrix structure compatible with existing matrix operations.

#### Scenario: Matrix structure creation
- **WHEN** vectors are successfully loaded
- **THEN** the system returns a Matrix with rows = vector_count, cols = dimension

#### Scenario: Matrix memory management
- **WHEN** Matrix is created from loaded vectors
- **THEN** the Matrix uses the provided allocator and supports deinit()

#### Scenario: Row-major storage
- **WHEN** vectors are loaded into Matrix
- **THEN** each vector occupies one row in row-major order

### Requirement: Memory Efficiency
The system SHALL load vectors efficiently with minimal memory overhead.

#### Scenario: Single allocation
- **WHEN** loading N vectors with dimension D
- **THEN** the system makes one Matrix allocation of size N × D

#### Scenario: Sequential file reading
- **WHEN** reading vectors from disk
- **THEN** the system reads sequentially without unnecessary buffering

### Requirement: Error Reporting
The system SHALL provide clear, actionable error messages for all failure modes.

#### Scenario: Error message clarity
- **WHEN** any error occurs during loading
- **THEN** the error message includes specific details (file path, vector index, dimension values)

#### Scenario: Early failure detection
- **WHEN** format or dimension violation is detected
- **THEN** the system fails immediately without loading remaining vectors

### Requirement: API Design
The system SHALL expose a simple, type-safe API for loading vector datasets.

#### Scenario: API signature
- **WHEN** user calls the loading function
- **THEN** it accepts allocator, file path, and optional max_vectors parameter
- **AND** returns either a Matrix or a VectorIOError

#### Scenario: Null handling for max_vectors
- **WHEN** max_vectors is null
- **THEN** the system loads all vectors from file

#### Scenario: Zero vectors requested
- **WHEN** max_vectors is 0
- **THEN** the system returns an empty Matrix or appropriate error

