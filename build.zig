const std = @import("std");

pub fn build(b: *std.Build) void {
    const target = b.standardTargetOptions(.{});
    const optimize = b.standardOptimizeOption(.{});

    // Test step
    const test_step = b.step("test", "Run all tests");

    // Add tests for each module
    const test_files = [_][]const u8{
        "src/matrix.zig",
        "src/vector_preprocessing.zig",
        "src/vector_io.zig",
        "src/rabitq_quantization.zig",
        "src/rabitq_query.zig",
    };

    for (test_files) |test_file| {
        const module = b.createModule(.{
            .root_source_file = b.path(test_file),
            .target = target,
            .optimize = optimize,
        });

        const unit_tests = b.addTest(.{
            .root_module = module,
        });

        const run_unit_tests = b.addRunArtifact(unit_tests);
        test_step.dependOn(&run_unit_tests.step);
    }

    // Make test the default step
    b.default_step.dependOn(test_step);
}
