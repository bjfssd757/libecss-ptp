const std = @import("std");
const lib_name = "ecss-ptp";

pub fn build(b: *std.Build) void {
    const target = b.standardTargetOptions(.{});
    const optimize = b.standardOptimizeOption(.{});
    const is_shared = b.option(bool, "shared", "Build as a shared library (default: false)") orelse false;

    const core_mod = b.createModule(.{
        .root_source_file = b.path("src/root.zig"),
        .target = target,
        .optimize = optimize,
    });

    const c_api_mod = b.createModule(.{
        .root_source_file = b.path("src/c_api.zig"),
        .target = target,
        .optimize = optimize,
    });
    c_api_mod.addImport("ecss_ptp", core_mod);

    const lib = b.addLibrary(.{
        .name = lib_name,
        .linkage = if (is_shared) .dynamic else .static,
        .root_module = c_api_mod,
    });

    lib.installHeader(b.path("include/ecss_ptp.h"), "ecss_ptp.h");
    b.installArtifact(lib);

    const test_step = b.step("test", "Run tests");

    const host_core_mod = b.createModule(.{
        .root_source_file = b.path("src/root.zig"),
        .target = b.graph.host,
    });
    const zig_tests = b.addTest(.{
        .root_module = host_core_mod,
    });
    const run_zig_tests = b.addRunArtifact(zig_tests);
    test_step.dependOn(&run_zig_tests.step);

    const host_c_api_mod = b.createModule(.{
        .root_source_file = b.path("src/c_api.zig"),
        .target = b.graph.host,
    });
    host_c_api_mod.addImport("ecss_ptp", host_core_mod);

    const host_lib = b.addLibrary(.{
        .name = "ecss-ptp-test-lib",
        .linkage = .static,
        .root_module = host_c_api_mod,
    });

    const c_test_mod = b.createModule(.{
        .target = b.graph.host,
        .optimize = .Debug,
        .link_libc = true,
    });
    c_test_mod.addIncludePath(b.path("include"));
    c_test_mod.addCSourceFile(.{
        .file = b.path("tests/test_c_api.c"),
        .flags = &.{ "-std=c99", "-Wall", "-Wextra", "-Werror", "-pedantic" },
    });
    c_test_mod.linkLibrary(host_lib);

    const c_test_exe = b.addExecutable(.{
        .name = "c_api_test",
        .root_module = c_test_mod,
    });

    const run_c_tests = b.addRunArtifact(c_test_exe);
    test_step.dependOn(&run_c_tests.step);
}
