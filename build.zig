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

    const boot_o = addNasmBuildStep(b, b.path("src/arch/x86_64/boot.asm"), "boot.o");
    kernel.addObjectFile(boot_o);
    const io_o = addNasmBuildStep(b, b.path("src/arch/x86_64/io.asm"), "io.o");
    kernel.addObjectFile(io_o);

    // Отключаем все runtime проверки для bare metal
    kernel.root_module.unwind_tables = .none;
    kernel.root_module.omit_frame_pointer = true;
    kernel.root_module.strip = true; // Убираем debug info
    kernel.root_module.stack_protector = false; // Отключаем stack protector

    // Отключаем Single-threaded для уменьшения runtime
    kernel.root_module.single_threaded = true;

    kernel.root_module.addCSourceFile(.{
        .file = b.path("src/kernel.c"),
        .flags = CFlags,
    });
    kernel.root_module.addCSourceFile(.{
        .file = b.path("src/terminal/terminal.c"),
        .flags = CFlags,
    });

    kernel.linker_script = b.path("linker.ld");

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

fn buildBootAsm(b: *std.Build) void {
    const boot_asm = b.addSystemCommand(&.{
        "nasm",
        "-f",
        "elf64",
        "-o",
        "build/boot.o",
        "src/arch/x86_64/boot.asm",
    });
    boot_asm.step.dependOn(b.getInstallStep());
    return boot_asm;
}
