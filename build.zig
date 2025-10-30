const std = @import("std");

const CFlags = &.{
    "-std=c11",
    "-ffreestanding",
    "-O2",
    "-Wall",
    "-Wextra",
    "-nostdlib",
    "-m64",
    "-mcmodel=large",
    "-mno-red-zone",
    "-mno-mmx",
    "-mno-sse",
    "-mno-sse2",
    "-fno-stack-protector",
    "-fno-stack-check",
    "-fno-sanitize=all", // Отключаем все sanitizers
    "-fno-unwind-tables",
    "-fno-asynchronous-unwind-tables",
    "-Isrc",
};

pub fn build(b: *std.Build) void {
    const target = b.standardTargetOptions(.{
        .default_target = .{
            .cpu_arch = .x86_64,
            .os_tag = .freestanding,
            .abi = .none,
        },
    });
    // Используем ReleaseFast для минимального runtime
    const optimize = b.standardOptimizeOption(.{ .preferred_optimize_mode = .ReleaseFast });

    const kernel = b.addExecutable(.{ .name = "kernel.bin", .root_module = b.createModule(.{
        .target = target,
        .optimize = optimize,
    }) });

    // Отключаем все runtime проверки для bare metal
    kernel.root_module.unwind_tables = .none;
    kernel.root_module.omit_frame_pointer = true;
    kernel.root_module.strip = true; // Убираем debug info
    kernel.root_module.stack_protector = false; // Отключаем stack protector

    // Отключаем Single-threaded для уменьшения runtime
    kernel.root_module.single_threaded = true;

    const asm_files = findAllAsmFiles(b) catch unreachable;
    for (asm_files) |asm_file| {
        const o_file = addNasmBuildStep(b, b.path(asm_file.file), asm_file.output_name);
        kernel.addObjectFile(o_file);
    }

    const zig_line_obj = b.addObject(.{ .name = "zig_line", .root_module = b.createModule(.{
        .target = target,
        .optimize = optimize,
        .root_source_file = b.path("src/zig_line.zig"),
    }) });
    zig_line_obj.addIncludePath(b.path("src"));
    kernel.addObject(zig_line_obj);

    const c_files = findAllCFiles(b) catch unreachable;
    for (c_files) |c_file| {
        kernel.root_module.addCSourceFile(.{
            .file = b.path(c_file),
            .flags = CFlags,
        });
    }

    kernel.setLinkerScript(b.path("linker.ld"));

    b.installArtifact(kernel);
}

fn addNasmBuildStep(b: *std.Build, input_file: std.Build.LazyPath, output_name: []const u8) std.Build.LazyPath {
    const step = b.addSystemCommand(&.{
        "nasm",
        "-f",
        "elf64",
    });
    step.addFileArg(input_file);
    step.addArg("-o");

    return step.addOutputFileArg(output_name);
}

fn findAllCFiles(b: *std.Build) ![]const []const u8 {
    var files = std.ArrayList([]const u8){};

    try files.append(b.allocator, "src/kernel.c");
    try files.append(b.allocator, "src/terminal/terminal.c");

    return files.toOwnedSlice(b.allocator);
}

const AsmFile = struct {
    file: []const u8,
    output_name: []const u8,
};

fn findAllAsmFiles(b: *std.Build) ![]AsmFile {
    var list = std.ArrayList(AsmFile){};

    try list.append(b.allocator, .{ .file = "src/arch/x86_64/boot.asm", .output_name = "boot.o" });
    try list.append(b.allocator, .{ .file = "src/arch/x86_64/io.asm", .output_name = "io.o" });

    return list.toOwnedSlice(b.allocator);
}

fn findAllZigFiles(b: *std.Build) ![]const []const u8 {
    var files = std.ArrayList([]const u8){};

    try files.append(b.allocator, "src/zig_line.zig");

    return files.toOwnedSlice(b.allocator);
}
