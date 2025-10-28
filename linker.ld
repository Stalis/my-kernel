/* linker.ld - Скрипт линковщика для ядра */

OUTPUT_FORMAT(elf64-x86-64)
OUTPUT_ARCH(i386:x86-64)

/* Точка входа в наш kernel */
ENTRY(_start)

SECTIONS
{
    /* Ядро загружается по адресу 1 МБ в физической памяти */
    . = 1M;

    /* Multiboot header должен быть в начале */
    .multiboot : ALIGN(4K)
    {
        *(.multiboot)
    }

    /* Код (текст) */
    .text : ALIGN(4K)
    {
        *(.text)
    }

    /* Данные только для чтения (константы, строки) */
    .rodata : ALIGN(4K)
    {
        *(.rodata)
    }

    /* Инициализированные данные */
    .data : ALIGN(4K)
    {
        *(.data)
    }

    /* Неинициализированные данные (BSS - Block Started by Symbol) */
    .bss : ALIGN(4K)
    {
        *(COMMON)
        *(.bss)
    }

    /* Выравниваем конец ядра */
    . = ALIGN(4K);
}
