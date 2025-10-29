// kernel.c - Основной файл ядра

#include <stdint.h>
#include <stddef.h>
#include "terminal/terminal.h"

extern void halt(void);

typedef struct {
    unsigned char character : 8;
    enum vga_color foreground : 4;
    enum vga_color background : 4;
} __attribute__((packed)) vga_entry_t;

void terminal_clear(void) {
    volatile uint16_t* vga = (volatile uint16_t*)VGA_MEMORY;
    uint16_t clear_value = ' ' | (VGA_COLOR_BLACK << 8) | (VGA_COLOR_CYAN << 12);
    for (int i = 0; i < VGA_WIDTH * VGA_HEIGHT; i++) {
        vga[i] = clear_value;
    }
}

// Главная функция ядра - вызывается из boot.asm
void kernel_main(void) {

    terminal_initialize();
    // Пробуем написать напрямую в VGA память
    volatile uint16_t* vga = (volatile uint16_t*)0xB8000;
    vga_entry_t* entry = (vga_entry_t*)vga;
    // Пишем "TEST" красным на черном фоне
    entry[0] = (vga_entry_t){ .foreground = VGA_COLOR_RED, .background = VGA_COLOR_BLUE, .character = 'T' };
    entry[1] = (vga_entry_t){ .foreground = VGA_COLOR_RED, .background = VGA_COLOR_BLUE, .character = 'E' };
    entry[2] = (vga_entry_t){ .foreground = VGA_COLOR_RED, .background = VGA_COLOR_BLUE, .character = 'S' };
    entry[3] = (vga_entry_t){ .foreground = VGA_COLOR_RED, .background = VGA_COLOR_BLUE, .character = 'T' };
    
    // Бесконечный цикл - ядро не должно завершаться
    while(1) {
        halt();
    }
}
