# Change: Fuse Projection and Quantization Operations

## Why
Currently, the preprocessing pipeline generates an intermediate `rotated_vectors` Matrix (N×d floats) that is only used for quantization. This wastes memory (~33% for d=64, D=128) and requires an extra memory pass. Fusing projection with quantization eliminates this intermediate storage while maintaining code modularity.

## What Changes
- Modify `rabitq-quantization` capability to accept normalized vectors directly
- Add fused function that projects and quantizes in single pass
- Eliminate `PreprocessedData.rotated_vectors` Matrix
- Keep `PreprocessedData.centroid` for query processing
- Maintain individual isolated functions for testing
- Update memory ownership model

### Specific Changes
1. **New Data Structure**: Simplified `PreprocessedData`
   - Remove: `rotated_vectors` Matrix
   - Keep: `centroid`, `corrective_factors` (corrective_1)

2. **New Function**: `projectAndQuantize()`
   - Input: normalized vectors (N×D), projection matrix (D×d)
   - Output: hypercube vectors (N×d), corrective_2 factors
   - Fuses: projection dot products + binarization + hypercube mapping + corrective_2 computation

3. **Updated Pipeline**: `quantizeVectors()` signature change
   - Old: Takes `PreprocessedData` with rotated_vectors
   - New: Takes normalized vectors directly + projection matrix

4. **Maintain Isolation**: Keep existing modular functions
   - `binarizeAndMapToHypercube()` - unchanged
   - `dotProduct()` - unchanged
   - New: `projectAndQuantize()` - combines projection + quantization

## Impact
- **Affected specs**: `rabitq-quantization` (modified), `vector-preprocessing` (modified)
- **Affected code**: 
  - `src/rabitq_quantization.zig` - new fused function
  - `src/vector_preprocessing.zig` - remove `applyOrthogonalProjection`, simplify PreprocessedData
- **Performance**: Same O(N*D*d) complexity, better cache locality
- **Memory savings**: 
  - Eliminate N×d Matrix allocation (~520 KB for 1000 vectors, d=128)
  - For SIFT-1M (d=128): saves ~130 MB
  - For d=64, D=128: saves 33% intermediate storage

## Trade-offs
- **Pro**: Significant memory savings (33-50%)
- **Pro**: Better cache locality (single pass)
- **Pro**: Fewer allocations
- **Con**: Slightly more complex fusion logic
- **Con**: Cannot inspect intermediate rotated_vectors (acceptable per requirements)
- **Neutral**: Keep centroid for query processing (required)
