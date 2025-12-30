# Change: Add Random Orthogonal Projection Matrix

## Why
The RaBitQ quantization algorithm requires orthogonal transformations to rotate high-dimensional vectors before quantization. Random orthogonal projection matrices are a fundamental building block for this transformation step, helping to decorrelate vector components and improve quantization quality.

## What Changes
- Add a new capability: `matrix-operations` for matrix generation and manipulation
- Implement function to generate random orthogonal projection matrices with power-of-2 dimensions (m×n)
- **Constraint**: Both dimensions must be powers of 2 (e.g., 64, 128, 256, 512, 1024)
- **SIMD optimization**: Use Zig's `@Vector` for efficient arithmetic operations
- Support seeded random number generation for reproducibility
- Ensure generated matrices satisfy orthonormality constraints
- Include comprehensive tests for orthogonality properties and edge cases

## Impact
- **Affected specs**: `matrix-operations` (new capability)
- **Affected code**: New module for matrix operations, integration point for quantization pipeline
- **Dependencies**: Zig standard library (random number generation, math operations, @Vector)
- **Performance**: 
  - Matrix generation is O(n³) due to QR decomposition
  - SIMD optimization via @Vector provides significant speedup for arithmetic operations
  - Power-of-2 constraint enables optimal memory alignment and cache usage
  - Setup phase only - not in hot path
- **Constraint impact**: Users must use power-of-2 dimensions (typical for image embeddings like SIFT: 128, ResNet: 256/512)
