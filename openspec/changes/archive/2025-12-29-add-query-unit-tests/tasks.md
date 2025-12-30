# Implementation Tasks

## 1. computePopCount Unit Tests
- [ ] 1.1 Test: all zeros → count = 0
- [ ] 1.2 Test: all ones single chunk → count = 64
- [ ] 1.3 Test: single bit per chunk → count = 2
- [ ] 1.4 Test: alternating bits (0xAAAA...) → count = 32
- [ ] 1.5 Test: multi-chunk known count → count = 97

## 2. computeDotProductBitwise Unit Tests
- [ ] 2.1 Test: all positive signs → result = 10.0
- [ ] 2.2 Test: all negative signs → result = -10.0
- [ ] 2.3 Test: alternating signs → result = 0.0
- [ ] 2.4 Test: known values (5,10,15 × pattern) → result = 10.0
- [ ] 2.5 Test: multi-chunk (64 +1, 64 -1) → result = 0.0

## 3. quantizeQuery Edge Case Tests
- [ ] 3.1 Test: sparse vector (mostly zeros) → handles correctly
- [ ] 3.2 Test: near-zero values → small width handled
- [ ] 3.3 Test: identical values → width=0, q_bar all 0
- [ ] 3.4 Test: B=8 quantization → values in [0,255]

## 4. estimateDistance Unit Tests
- [ ] 4.1 Setup: create helper for QuantizedData construction
- [ ] 4.2 Test: close vs far vector → dist_close < dist_far
- [ ] 4.3 Test: identical bit patterns → distances equal
- [ ] 4.4 Test: orthogonal patterns → both positive

## 5. Test Infrastructure
- [ ] 5.1 Add test helper section marker
- [ ] 5.2 Document test organization
- [ ] 5.3 Ensure proper memory cleanup in all tests

## 6. Validation
- [ ] 6.1 Run all new unit tests
- [ ] 6.2 Verify no regressions in existing tests
- [ ] 6.3 Check test execution time (<2 seconds)
- [ ] 6.4 Validate with `zig test src/rabitq_query.zig`

## 7. Documentation
- [ ] 7.1 Add comments for expected results
- [ ] 7.2 Document edge case handling
- [ ] 7.3 Add usage examples in test names
