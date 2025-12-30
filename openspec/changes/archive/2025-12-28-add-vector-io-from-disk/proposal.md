# Change: Add Vector I/O from Disk

## Why
To work with real-world vector datasets for RaBitQ quantization, we need the ability to load vectors from disk. Benchmark datasets (SIFT, GIST, etc.) are commonly distributed in binary formats like fvecs, and loading them efficiently is essential for testing and evaluation of quantization algorithms.

## What Changes
- Add a new capability: `vector-io` for reading vector datasets from disk
- Implement fvecs format reader (SIFT-1M and similar datasets)
- Support loading N vectors (user-specified count or all vectors)
- Validate dimension consistency across all vectors in file
- Return loaded vectors as Matrix structure (compatible with existing matrix-operations)
- Design with extensibility for future formats (bvecs, ivecs, HDF5)

## Impact
- **Affected specs**: `vector-io` (new capability)
- **Affected code**: New module `src/vector_io.zig`, integration with `Matrix` from `src/matrix.zig`
- **Dependencies**: Zig standard library (file I/O, binary parsing)
- **Performance**: Sequential file reading, O(N*D) where N=vectors, D=dimensions
- **Compatibility**: Works with existing Matrix power-of-2 constraint (SIFT is 128-dimensional)
