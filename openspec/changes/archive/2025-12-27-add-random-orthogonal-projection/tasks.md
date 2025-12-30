# Implementation Tasks

## 1. Module Setup
- [x] 1.1 Create `src/matrix.zig` module
- [x] 1.2 Define `Matrix` struct with allocator, dimensions, and data fields
- [x] 1.3 Add basic matrix initialization and deinitialization functions
- [x] 1.4 Add power-of-2 validation function (`isPowerOfTwo`)

## 2. Random Matrix Generation
- [x] 2.1 Implement Gaussian random number generator (Box-Muller)
- [x] 2.2 Create function to generate random Gaussian matrix (m×n)
- [x] 2.3 Add seeded random generation support for reproducibility

## 3. Orthogonalization (QR Decomposition)
- [x] 3.1 Implement Gram-Schmidt orthogonalization (modified version for stability)
- [x] 3.2 Normalize orthogonal vectors to ensure orthonormality
- [x] 3.3 Handle edge cases: m < n vs m ≥ n

## 4. Main API Function
- [x] 4.1 Implement `createRandomOrthogonalProjection(allocator, m, n, seed)` function
- [x] 4.2 Add input validation (dimensions > 0 AND powers of 2)
- [x] 4.3 Provide clear error messages for non-power-of-2 dimensions
- [x] 4.4 Document function behavior and memory ownership

## 5. SIMD Implementation
- [x] 5.1 Implement vector dot product using @Vector
- [x] 5.2 Implement vector normalization using @Vector
- [x] 5.3 Implement vector subtraction using @Vector
- [x] 5.4 Use @Vector operations in Gram-Schmidt orthogonalization loops
- [x] 5.5 Ensure proper alignment for SIMD operations
- [x] 5.6 Optimize with @reduce intrinsic for vector sum
- [x] 5.7 Remove dead code for leftover elements (power-of-2 guarantee)

## 6. Testing
- [x] 6.1 Test orthogonality: verify M^T * M = I (or M * M^T = I depending on dimensions)
- [x] 6.2 Test reproducibility: same seed produces same matrix
- [x] 6.3 Test different dimension combinations (square, tall, wide matrices with power-of-2)
- [x] 6.4 Test valid power-of-2 dimensions: 1, 2, 4, 8, 16, 32, 64, 128, 256, 512, 1024, 2048
- [x] 6.5 Test invalid dimensions: zero, negative, and non-power-of-2 (e.g., 100, 768)
- [x] 6.6 Test error messages for non-power-of-2 dimensions
- [x] 6.7 Test edge cases: 1×1, 2×2, 4×4 matrices
- [x] 6.8 Add error handling tests

## 7. Documentation
- [x] 7.1 Add doc comments to public API
- [x] 7.2 Document power-of-2 constraint clearly in function docs
- [x] 7.3 Include usage examples with valid dimensions
- [x] 7.4 Document computational complexity and memory requirements
- [x] 7.5 Add note about SIMD optimization benefits
- [x] 7.6 Include examples for common use cases (SIFT, ResNet embeddings)
