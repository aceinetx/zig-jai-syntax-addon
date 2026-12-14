const std = @import("std");

pub fn rewrite_source_file(b: *std.Build, rewriter: *std.Build.Step.Compile, source_file: std.Build.LazyPath) std.Build.LazyPath {
    const run = b.addRunArtifact(rewriter);

    run.addFileArg(source_file);
    const output = run.addOutputFileArg2("out.zig", .{});

    return output;
}

pub fn build(b: *std.Build) void {
    const target = b.standardTargetOptions(.{});
    const optimize = b.standardOptimizeOption(.{});

    // ----------------------------------------------------------

    const rewriter = b.addExecutable(.{
        .name = "zig_jai_syntax_rewriter",
        .root_module = b.createModule(.{
            .root_source_file = b.path("rewriter/main.zig"),
            .target = target,
            .optimize = optimize,
        }),
    });

    b.installArtifact(rewriter);

    // ----------------------------------------------------------

    const src = rewrite_source_file(b, rewriter, b.path("src/main.zig"));

    const exe = b.addExecutable(.{
        .name = "zig_jai_syntax",
        .root_module = b.createModule(.{
            .root_source_file = src,
            .target = target,
            .optimize = optimize,
        }),
    });

    b.installArtifact(exe);
}
