extern "c" fn terminal_write(str: *const u8, len: usize) void;

pub fn write(str: *const u8, len: usize) void {
    terminal_write(str, len);
}

pub fn writeln(str: *const u8) void {
    write(str, str.len);
    write("\n", 1);
}

export fn zig_line() void {
    writeln("Zig line");
}
