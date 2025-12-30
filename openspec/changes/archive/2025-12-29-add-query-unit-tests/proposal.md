# Change: Add Query Helper Function Unit Tests

## Why
Current test suite has integration tests for queryTopK but lacks unit tests for critical helper functions. When integration tests fail (currently 3 failing), we cannot isolate which specific helper function is broken. Unit tests provide:
- **Precise debugging**: Identify exact function causing failures
- **Mathematical validation**: Verify bitwise operations, quantization, distance formulas
- **Edge case coverage**: Test sparse vectors, near-zero values, boundary conditions
- **Regression protection**: Catch bugs before integration level

## What Changes
Add comprehensive unit tests for 4 critical query helper functions:

1. **computePopCount** (5 tests)
   - Hardware popcount validation
   - All zeros, all ones, alternating patterns
   - Multi-chunk bit arrays

2. **computeDotProductBitwise** (5 tests)
   - Bitwise extraction and sign conversion
   - Known values produce expected dot products
   - Multi-chunk validation

3. **quantizeQuery** (4 edge case tests)
   - Sparse vectors (mostly zeros)
   - Near-zero values (small width)
   - Identical values (zero width)
   - B=8 quantization (256 levels)

4. **estimateDistance** (3 tests)
   - Manually construct QuantizedData
   - Verify close vectors < far vectors
   - Test with controlled bit patterns

**Total**: ~12-15 new unit tests

## Impact
- **Affected specs**: `rabitq-query` (added testing requirement)
- **Affected code**: `src/rabitq_query.zig` (add ~250-350 lines of tests)
- **Test coverage**: Comprehensive unit-level validation for helper functions
- **Debugging**: Can now isolate failures to specific functions

## Trade-offs
- **Pro**: Precise failure isolation (critical for fixing current bugs)
- **Pro**: Edge case coverage prevents future regressions
- **Pro**: Mathematical correctness validated at unit level
- **Pro**: Faster debugging cycles (run specific unit test vs full suite)
- **Con**: Adds test code (~300 lines)
- **Con**: Slightly longer test execution (~1-2 seconds)
- **Mitigation**: Tests are isolated, can run individually during debugging
