# Change: Add Vector Preprocessing Pipeline

## Why
RaBitQ quantization requires preprocessing vectors before quantization: computing dataset centroid, mean-centering, normalizing, and applying orthogonal projection. This preprocessing is essential for the quantization algorithm to work correctly and efficiently.

## What Changes
- Add a new capability: `vector-preprocessing` for vector preprocessing operations
- Implement modular functions for each preprocessing step:
  - Compute dataset centroid
  - Mean-center and normalize vectors (extract corrective factors)
  - Apply orthogonal projection (P^-1 via transpose)
- Create `PreprocessedData` structure to store results
- Design for memory efficiency (in-place operations where possible)
- SIMD optimizations for vector operations
- Standalone tests for each function (no giant monolithic tests)

## Impact
- **Affected specs**: `vector-preprocessing` (new capability)
- **Affected code**: New module `src/vector_preprocessing.zig`, uses `Matrix` from matrix-operations
- **Dependencies**: Existing Matrix and vector_io modules, Zig stdlib
- **Performance**: 
  - Centroid: O(N*D)
  - Mean-center + normalize: O(N*D)
  - Projection: O(N*D*d) where d = projected dimension
  - SIMD optimized for power-of-2 dimensions
- **Memory**: In-place operations minimize allocations
