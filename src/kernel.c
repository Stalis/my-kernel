// kernel.c - Основной файл ядра

#include <stdint.h>
#include <stddef.h>
#include "terminal/terminal.h"

extern void halt(void);

// Главная функция ядра - вызывается из boot.asm
void kernel_main(void) {
    // Пробуем написать напрямую в VGA память
    volatile uint16_t* vga = (volatile uint16_t*)0xB8000;
    
    // Пишем "TEST" красным на черном фоне
    vga[0] = 0x4F54; // 'T' красным
    vga[1] = 0x4F45; // 'E' красным  
    vga[2] = 0x4F53; // 'S' красным
    vga[3] = 0x4F54; // 'T' красным
    
    // Если это сработает, попробуем terminal
    // terminal_initialize();
    
    // Бесконечный цикл - ядро не должно завершаться
    while(1) {
        halt();
    }
}
