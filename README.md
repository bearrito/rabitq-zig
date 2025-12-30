# RaBitQ-Zig

A research implementation of **RaBitQ** (Residual-aware Binary Quantization) in Zig for efficient high-dimensional vector similarity search.

## Overview

RaBitQ is a vector quantization technique that compresses high-dimensional floating-point vectors into compact binary representations while maintaining high accuracy for approximate nearest neighbor (ANN) search. This implementation achieves:

- **~32× compression** ratio (float32 → 1-bit per dimension)
- **Hardware-accelerated** distance computation using bitwise operations
- **Provably decreasing error** as dimensionality increases (O(1/√D))
- **SIMD optimizations** for power-of-2 dimensions

## Features

- **Matrix Operations**: Random orthogonal rotation matrix generation
- **Vector Preprocessing**: Centering and normalization with SIMD
- **RaBitQ Quantization**: Binary quantization with corrective factors
- **Asymmetric Query**: 4/8-bit query quantization for accuracy
- **Hardware Acceleration**: Bit-packed storage with @popCount instructions
- **Vector I/O**: fvecs file format support

## Quick Start

### Prerequisites

- [Zig](https://ziglang.org/download/) 0.15.1 or later

### Building and Testing

```bash
# Run all tests
zig build test

# Run tests for a specific module
zig test src/rabitq_query.zig
zig test src/rabitq_quantization.zig
```

### Project Structure

```
src/
├── matrix.zig                  # Random orthogonal rotation matrices
├── vector_preprocessing.zig    # Centroid computation, normalization
├── vector_io.zig              # fvecs file format I/O
├── rabitq_quantization.zig    # Binary quantization with bit-packing
└── rabitq_query.zig           # k-NN query with distance estimation

openspec/                      # Specification-driven development docs
├── specs/                    # Current capability specifications
└── changes/archive/          # Historical change proposals
```

## Documentation

See `openspec/` directory for detailed specifications of each capability, including:
- Requirements with acceptance criteria
- Design decisions and trade-offs
- Implementation tasks and verification steps

## Testing

The implementation includes comprehensive tests:
- **Unit tests**: Individual function validation
- **Integration tests**: End-to-end query correctness
- **Performance benchmarks**: Compression ratio and query speed

Test coverage includes:
- SIFT-like synthetic datasets (recall@k ≥ 0.8)
- Orthogonal vector validation
- Voronoi cell clustering tests

## Development

This project uses [OpenSpec](https://github.com/StructuredLabs/openspec) for specification-driven development. All changes are documented in `openspec/changes/` with proposals, designs, and delta specifications.

## License

Research and experimental code. See project documentation for usage guidelines.
