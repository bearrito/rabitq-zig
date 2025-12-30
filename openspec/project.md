# Project Context

## Purpose
RaBitQ (Residual-aware Binary Quantization) implementation in Zig - a research and experimental project focused on efficient vector quantization for high-dimensional embeddings. The goal is to achieve high compression ratios while maintaining accuracy for similarity search operations in vector databases and retrieval systems.

## Tech Stack
- **Zig** - Primary language (system programming, performance-focused)
- **Benchmarking tools** - For measuring quantization performance and accuracy
- **Testing** - Zig's built-in test framework (`zig test`)
- **Build system** - Zig build system (`zig build`)

## Project Conventions

### Code Style
- Follow **Zig's official style guide**
- Use `zig fmt` for automatic code formatting
- **Naming conventions**:
  - `snake_case` for variables, functions, and constants
  - `PascalCase` for types, structs, and enums
  - `SCREAMING_SNAKE_CASE` for compile-time constants
- Explicit error handling using Zig's error unions
- Document public APIs with doc comments (`///`)
- Prefer explicit over implicit behavior

### Architecture Patterns
- **Allocator-aware design** - All allocations must be explicit and take an allocator parameter
- **Modular structure** - Separate quantization algorithms from data I/O and utilities
- **Memory efficiency** - Design for minimal allocations and cache-friendly data structures
- **Performance-focused** - Profile before optimizing, but be mindful of algorithmic complexity
- **Simple before complex** - Start with straightforward implementations, optimize based on benchmarks
- **Zero dependencies** - Use Zig standard library when possible

### Testing Strategy
- **Unit tests** using Zig's built-in test framework
- **Benchmark tests** to measure:
  - Compression ratio (original size vs. quantized size)
  - Recall accuracy (quality of similarity search)
  - Query latency (speed of similarity operations)
- **Correctness tests** comparing against reference implementations
- Run tests with: `zig test <file>.zig`
- Run benchmarks separately with timing instrumentation
- Test edge cases: empty vectors, single-element vectors, high-dimensional vectors

### Git Workflow
- **Main branch** - Stable, working code
- **Feature branches** - For experimental work and new features
- **Commit conventions**:
  - Clear, descriptive commit messages
  - Prefix commits with type: `feat:`, `fix:`, `test:`, `docs:`, `refactor:`, `perf:`
  - Example: `feat: implement binary quantization step`
- Keep commits atomic and focused
- Test before committing

## Domain Context

### RaBitQ Algorithm
- **RaBitQ** = Residual-aware Binary Quantization
- Quantizes high-dimensional floating-point vectors to compact binary representations
- Key concept: Uses residual information to improve reconstruction accuracy
- Target use case: Approximate nearest neighbor (ANN) search in vector databases

### Key Metrics
- **Compression ratio** - How much space is saved (e.g., 32x for 32-bit floats to 1-bit)
- **Recall@K** - Accuracy of top-K similarity search results
- **Query latency** - Time to perform similarity search on quantized vectors
- **Quantization time** - Time to encode vectors

### Typical Vector Dimensions
- Common embedding sizes: 128, 256, 384, 768, 1536, 2048 dimensions
- Focus on dimensions typical of modern embedding models (768+)

## Important Constraints

### Research Focus
- **Correctness before optimization** - Validate algorithm correctness first
- **Reproducibility** - Code should be clear and well-documented
- **Experimental nature** - APIs may change as we learn
- Not production-ready - focus on research and learning

### Performance Expectations
- Target: Faster than naive floating-point distance computation
- Memory usage: Significantly lower than original vectors
- Benchmark-driven: Make optimization decisions based on measurements

### Technical Constraints
- Pure Zig implementation (no C dependencies if possible)
- Must compile with recent stable Zig releases
- Cross-platform compatibility (Linux, macOS, Windows)

## External Dependencies

### Potential Future Dependencies
- **BLAS/LAPACK** (optional) - For reference implementations and validation
- **Dataset loaders** - For loading benchmark datasets (SIFT, GIST, etc.)
- **Visualization tools** (external) - For plotting recall/latency trade-offs

### Current Dependencies
- Zig standard library only
- No external dependencies yet (keeping it simple)

## Development Notes

### Getting Started
- Install Zig: https://ziglang.org/download/
- Build: `zig build`
- Test: `zig build test`
- Format: `zig fmt src/`

### Performance Considerations
- Use `@Vector` for SIMD operations when beneficial
- Be aware of memory alignment for performance
- Profile hot paths with `zig build -Doptimize=ReleaseFast`
- Measure before and after optimizations

### Research References
When implementing or modifying quantization logic, refer to:
- Original RaBitQ paper/implementation (if available)
- Vector quantization literature
- ANN benchmark results (ann-benchmarks.com)
