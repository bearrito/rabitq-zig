# Change: Add RaBitQ Binary Quantization

## Why
RaBitQ (Rapid Binary Quantization) requires binary quantization, hypercube mapping, and computation of the second corrective factor. This is the core quantization step that produces the final compressed representation of vectors for efficient similarity search.

## What Changes
- Add a new capability: `rabitq-quantization` for binary quantization and hypercube mapping
- Implement binary quantization (threshold at 0)
- Implement hypercube mapping (±1/√d representation)
- Compute second corrective factor via dot product
- Create `QuantizedData` structure to store results
- Design modular functions for each step
- SIMD optimizations for hypercube mapping and dot products
- Standalone tests for each function

## Impact
- **Affected specs**: `rabitq-quantization` (new capability)
- **Affected code**: New module `src/rabitq_quantization.zig`, uses `PreprocessedData` from vector-preprocessing
- **Dependencies**: Existing preprocessing module, Matrix operations
- **Performance**: 
  - Binary quantization: O(N*d)
  - Hypercube mapping: O(N*d) with SIMD
  - Dot products: O(N*d) with SIMD optimization
  - Overall: O(N*d) linear time
- **Storage**: Each vector requires d float32 values + 2 float32 scalars
