# Change: Add RaBitQ Vector Query

## Why
Currently, we can quantize vectors but have no way to query them. RaBitQ query enables efficient approximate nearest neighbor search using asymmetric distance estimation - query vectors use higher precision (4-bit or 8-bit) while dataset remains binary, providing better accuracy at negligible query cost.

## What Changes
- Add vector query capability with asymmetric quantization (B-bit query vs 1-bit data)
- Implement RaBitQ distance estimation algorithm with corrective factors
- Add projection matrix storage to QuantizedData for query processing
- Provide top-k nearest neighbor search API
- Support configurable query precision (4-bit or 8-bit) via comptime parameter

### Specific Changes

1. **Update QuantizedData**: Add projection matrix field
2. **New QueryResult Structure**: Store (index, distance) pairs
3. **New Query Functions**:
   - `queryTopK()` - Find k nearest neighbors with asymmetric quantization
   - Helper functions for query preprocessing, quantization, distance estimation
4. **Algorithm Implementation**:
   - Query preprocessing: center, normalize, project
   - Asymmetric B-bit quantization of query
   - Distance estimation using corrective factors
   - Top-k selection with min-heap

## Impact
- **Affected specs**: `rabitq-quantization` (modified), `rabitq-query` (new capability)
- **Affected code**:
  - `src/rabitq_quantization.zig` - add QuantizedData.projection field
  - `src/rabitq_query.zig` - new file with query implementation
- **Performance**: Query time O(N*d + k*log(k)) for N vectors, d dimensions, k results
- **Memory**: Minimal overhead (projection matrix already needed, QueryResult array for k items)
- **API**: New public query functions for similarity search

## Trade-offs
- **Pro**: Enables actual search functionality (core use case)
- **Pro**: Asymmetric quantization provides better accuracy than symmetric
- **Pro**: Comptime B parameter allows flexibility (4-bit vs 8-bit)
- **Pro**: Corrective factors improve distance estimation quality
- **Con**: Adds complexity to QuantizedData structure (projection matrix storage)
- **Con**: Query requires multiple passes through dataset (could optimize with indexing later)
- **Neutral**: Top-k selection adds O(k*log(k)) overhead (unavoidable, minimal for typical k values)
