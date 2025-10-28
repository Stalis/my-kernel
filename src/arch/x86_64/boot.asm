; boot.asm - Минимальный загрузочный код с Multiboot header
; Multiboot-совместимый загрузчик для GRUB/QEMU

section .multiboot
    ; Multiboot header константы
    MULTIBOOT_MAGIC        equ 0x1BADB002
    MULTIBOOT_PAGE_ALIGN   equ 1 << 0
    MULTIBOOT_MEMORY_INFO  equ 1 << 1
    MULTIBOOT_FLAGS        equ MULTIBOOT_PAGE_ALIGN | MULTIBOOT_MEMORY_INFO
    MULTIBOOT_CHECKSUM     equ -(MULTIBOOT_MAGIC + MULTIBOOT_FLAGS)

    ; Multiboot header
    align 4
    dd MULTIBOOT_MAGIC
    dd MULTIBOOT_FLAGS
    dd MULTIBOOT_CHECKSUM

section .bss
    ; Стек (16 КБ)
    align 16
    stack_bottom:
        resb 16384  ; 16 КБ для стека
    stack_top:

section .text
    global _start
    extern kernel_main

_start:
    ; Устанавливаем стек
    mov esp, stack_top

    ; Очищаем флаги
    push 0
    popf

    ; Вызываем C функцию kernel_main
    call kernel_main

    ; Если kernel_main вернётся (не должно случиться), зависаем
.hang:
    cli         ; Отключаем прерывания
    hlt         ; Останавливаем процессор
    jmp .hang   ; На всякий случай зацикливаемся
