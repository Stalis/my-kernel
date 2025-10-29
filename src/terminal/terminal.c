// terminal.c - Реализация VGA текстового терминала

#include "terminal.h"

// Глобальные переменные для терминала
static size_t terminal_row;
static size_t terminal_column;
static uint8_t terminal_color;
static volatile uint16_t* terminal_buffer;

typedef struct {
    enum vga_color foreground : 4;
    enum vga_color background : 4;
    unsigned char character : 8;
} vga_entry_t;

// Создание цветового атрибута из цвета текста и фона
uint8_t vga_entry_color(enum vga_color fg, enum vga_color bg) {
    return fg | bg << 4;
}

// Создание VGA entry из символа и цвета
// Создание VGA entry из символа и цвета
uint16_t vga_entry(unsigned char c, uint8_t color) {
    return (uint16_t) c | (uint16_t) color << 8;
}

// Инициализация терминала
void terminal_initialize(void) {
    terminal_row = 0;
    terminal_column = 0;
    terminal_color = vga_entry_color(VGA_COLOR_LIGHT_GREY, VGA_COLOR_BLACK);
    terminal_buffer = (uint16_t*) VGA_MEMORY;
    
    // Очищаем экран - используем явный простой цикл
    uint16_t blank = vga_entry(' ', terminal_color);
    for (int i = 0; i < VGA_WIDTH * VGA_HEIGHT; i++) {
        terminal_buffer[i] = blank;
    }
}

// Установка цвета терминала
void terminal_setcolor(uint8_t color) {
    terminal_color = color;
}

// Вывод символа в определённую позицию
void terminal_putentryat(char c, uint8_t color, size_t x, size_t y) {
    const size_t index = y * VGA_WIDTH + x;
    terminal_buffer[index] = vga_entry(c, color);
}

// Вывод одного символа
void terminal_putchar(char c) {
    if (c == '\n') {
        terminal_column = 0;
        if (++terminal_row == VGA_HEIGHT)
            terminal_row = 0;
        return;
    }
    
    terminal_putentryat(c, terminal_color, terminal_column, terminal_row);
    if (++terminal_column == VGA_WIDTH) {
        terminal_column = 0;
        if (++terminal_row == VGA_HEIGHT)
            terminal_row = 0;
    }
}

// Вывод строки заданной длины
void terminal_write(const char* data, size_t size) {
    for (size_t i = 0; i < size; i++)
        terminal_putchar(data[i]);
}

// Вывод null-terminated строки
void terminal_writestring(const char* data) {
    size_t len = 0;
    while (data[len])
        len++;
    terminal_write(data, len);
}

