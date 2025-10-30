// kernel.c - Основной файл ядра

#include <stdint.h>
#include <stddef.h>
#include "terminal/terminal.h"

extern void halt(void);
extern void zig_line(void);

// Главная функция ядра - вызывается из boot.asm
void kernel_main(void) {

    terminal_initialize();
    
    // Выводим приветствие
    terminal_setcolor(vga_entry_color(VGA_COLOR_LIGHT_GREEN, VGA_COLOR_BLACK));
    terminal_writestring("Hello, Kernel World!\n");
    
    terminal_setcolor(vga_entry_color(VGA_COLOR_LIGHT_CYAN, VGA_COLOR_BLACK));
    terminal_writestring("Welcome to your first operating system kernel!\n");
    
    terminal_setcolor(vga_entry_color(VGA_COLOR_LIGHT_GREY, VGA_COLOR_BLACK));
    terminal_writestring("\nThis is a minimal x86_64 kernel written in C.\n");
    terminal_writestring("Running in QEMU emulator.\n");
    
    terminal_setcolor(vga_entry_color(VGA_COLOR_YELLOW, VGA_COLOR_BLACK));
    terminal_writestring("\nKernel initialized successfully!");

    zig_line();

    // Бесконечный цикл - ядро не должно завершаться
    while(1) {
        halt();
    }
}
