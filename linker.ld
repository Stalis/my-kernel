/* linker.ld - Скрипт линковщика для ядра (совместимый с Zig) */

OUTPUT_FORMAT(elf64-x86-64)
OUTPUT_ARCH(i386:x86-64)

/* Точка входа в наш kernel */
ENTRY(_start)

SECTIONS
{
    /* Ядро загружается по адресу 1 МБ в физической памяти */
    . = 1M;

    /* Multiboot header ОБЯЗАТЕЛЬНО должен быть в начале! */
    .multiboot : ALIGN(4K)
    {
        *(.multiboot)
    }

    /* Код (текст) - включаем все секции с кодом */
    .text : ALIGN(4K)
    {
        *(.text)
        *(.text.*)
        *(.ltext)
        *(.ltext.*)
    }

    /* Данные только для чтения (константы, строки) */
    .rodata : ALIGN(4K)
    {
        *(.rodata)
        *(.rodata.*)
        *(.lrodata)
        *(.lrodata.*)
        /* Добавляем EH frame для C++ исключений и отладки */
        *(.eh_frame)
        *(.eh_frame_hdr)
    }

    /* Инициализированные данные */
    .data : ALIGN(4K)
    {
        *(.data)
        *(.data.*)
        *(.ldata)
        *(.ldata.*)
    }

    /* Неинициализированные данные (BSS - Block Started by Symbol) */
    .bss : ALIGN(4K)
    {
        *(COMMON)
        *(.bss)
        *(.bss.*)
        *(.lbss)
        *(.lbss.*)
    }

    /* Отбрасываем ненужные секции для уменьшения размера */
    /DISCARD/ :
    {
        *(.comment)
        *(.gnu.version*)
        *(.note*)
    }

    /* Выравниваем конец ядра */
    . = ALIGN(4K);
}
