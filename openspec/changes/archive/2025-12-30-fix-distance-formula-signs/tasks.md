# Tasks

## 1. Investigation
- [x] 1.1 Identify bug via failing test "isolated vectors in different orthants"
- [x] 1.2 Read PDF specification (rabitq_query_quantization_detailed.pdf)
- [x] 1.3 Compare implementation against PDF Section 5.5 formula
- [x] 1.4 Identify incorrect signs in term3 and term4

## 2. Analysis
- [x] 2.1 Create distance_computation_analysis.md with mermaid diagrams
- [x] 2.2 Document call/data flow graph
- [x] 2.3 Map code variables to mathematical symbols
- [x] 2.4 Document the four-term formula breakdown

## 3. Implementation
- [x] 3.1 Fix formula signs in estimateDistance function
- [x] 3.2 Change `(term1 + term2 + term3 - term4)` to `(term1 + term2 - term3 - term4)`
- [x] 3.3 Update test expectations for quantization behavior

## 4. Verification
- [x] 4.1 Run all tests (zig test src/rabitq_query.zig)
- [x] 4.2 Verify all 46 tests pass
- [x] 4.3 Confirm orthogonal vector test correctly identifies vector 3 as closest
- [x] 4.4 Verify distance ordering (3.68 vs 14.24)

## 5. Documentation
- [x] 5.1 Create comprehensive analysis document
- [x] 5.2 Document bug and fix in OpenSpec change proposal
- [x] 5.3 Update spec with corrected formula
