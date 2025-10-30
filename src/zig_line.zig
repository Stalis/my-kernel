extern fn terminal_write(str: [*:0]const u8, len: usize) void;

pub fn strLen(str: [*:0]const u8) usize {
    var i: usize = 0;
    while (str[i] != 0) {
        i += 1;
    }
    return i;
}

pub fn write(str: [*:0]const u8, len: usize) void {
    terminal_write(str, len);
}

pub fn writeln(str: [*:0]const u8) void {
    write(str, strLen(str));
    write("\n", 1);
}

export fn zig_line() void {
    writeln("Zig line");
}
