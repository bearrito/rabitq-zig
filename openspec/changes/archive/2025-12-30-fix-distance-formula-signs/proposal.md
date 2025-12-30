# Fix: Distance Formula Signs in estimateDistance

## Why
The inner product estimation formula in `estimateDistance` (src/rabitq_query.zig) had incorrect signs for term3 and term4, causing incorrect distance estimates during k-NN queries. This was discovered when the "isolated vectors in different orthants" test failed to correctly identify the nearest neighbor.

## What Changes
- **Fixed formula signs** in `estimateDistance` function (line ~248 of src/rabitq_query.zig)
- Changed: `(term1 + term2 + term3 - term4)` → `(term1 + term2 - term3 - term4)`
- Per RaBitQ paper specification (Section 5.5 of rabitq_query_quantization_detailed.pdf), both term3 and term4 should be subtracted

The four-term formula for inner product estimation:
```
⟨q_norm, v̄⟩ ≈ (2Δ/√d)·dot_term + (2·lower/√d)·pop_count - (Δ/√d)·Σm[i] - √d·lower
                \_________/       \_______________/      \____________/   \______/
                   term1                term2                term3        term4
```

## Impact
- Affected specs: rabitq-query
- Affected code: src/rabitq_query.zig line 248
- Test results: All 46 tests now pass (previously 45/46)
- Correctness: Orthogonal vector test now correctly identifies vector 3 as closest match (distance 3.68 vs 14.24 for others)
- Documentation: Created distance_computation_analysis.md with complete call/data flow analysis

## Migration
No migration needed - this is a bug fix that corrects incorrect behavior. All existing code using the query API will automatically get correct results.
