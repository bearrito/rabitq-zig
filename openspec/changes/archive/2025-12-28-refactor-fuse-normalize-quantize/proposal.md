# Change: Fuse Normalize-Project-Quantize Pipeline

## Why
Currently, the pipeline processes vectors in multiple passes with intermediate storage of normalized vectors (N×D floats). By fusing normalization, projection, and quantization into a single pass, we eliminate this intermediate storage and improve cache locality.

## What Changes
- Add unified `quantizeVectorsFromRaw()` function that processes raw vectors directly to quantized output
- Fuse mean-centering, normalization, projection, and quantization in single pass per vector
- Eliminate `PreprocessedData` structure (no longer needed)
- Remove `meanCenterAndNormalize()` and `preprocessVectors()` functions
- Keep `computeCentroid()` as standalone helper (called internally)
- Update API to accept raw vectors instead of preprocessed data

### Specific Changes
1. **New API**: `quantizeVectorsFromRaw(raw_vectors, projection, allocator)`
   - Input: Raw vectors (N×D), projection matrix (D×d)
   - Output: QuantizedData with centroid stored inside
   - Single function call replaces two-step process

2. **Fused Algorithm**:
   ```
   centroid = computeCentroid(raw_vectors)
   For each vector v:
     temp = (v - centroid) / ||v - centroid||  // Normalize on-the-fly
     Project and quantize temp immediately (no storage)
   ```

3. **Removed Structures**: PreprocessedData (no longer needed without intermediate storage)

4. **Kept Functions**: `computeCentroid()` - remains as testable helper

## Impact
- **Affected specs**: `rabitq-quantization` (modified), `vector-preprocessing` (modified/removed)
- **Affected code**: 
  - `src/rabitq_quantization.zig` - new fused function
  - `src/vector_preprocessing.zig` - remove PreprocessedData, meanCenterAndNormalize, preprocessVectors
- **Memory savings**: 
  - Eliminate N×D normalized vectors storage
  - For SIFT-1M (N=1M, D=128): saves 512 MB
  - For d=64: overall memory is N×(D+d) instead of N×(2D+d) = 33% savings

## Trade-offs
- **Pro**: Massive memory savings (512 MB for SIFT-1M)
- **Pro**: Single-pass processing (better cache locality)
- **Pro**: Simpler API (one function instead of two)
- **Pro**: Fewer allocations and deallocations
- **Con**: Slightly more complex fusion logic
- **Con**: Cannot reuse normalized vectors (acceptable per user requirements)
- **Neutral**: Centroid still computed and stored (required for queries)
