; boot.asm - 64-битный загрузочный код с переходом в long mode
; Multiboot-совместимый загрузчик для GRUB/QEMU

section .multiboot
    ; Multiboot2 header для 64-битного ядра
    align 8
multiboot_header_start:
    dd 0xE85250D6                ; Multiboot2 magic number
    dd 0                         ; Architecture: 0 = i386 protected mode
    dd multiboot_header_end - multiboot_header_start  ; Header length
    dd -(0xE85250D6 + 0 + (multiboot_header_end - multiboot_header_start))  ; Checksum
    
    ; End tag
    align 8
    dw 0    ; type
    dw 0    ; flags
    dd 8    ; size
multiboot_header_end:

section .bss
    ; Стек (16 КБ)
    align 16
    stack_bottom:
        resb 16384  ; 16 КБ для стека
    stack_top:

    ; Страничные таблицы для long mode
    align 4096
    pml4_table:
        resb 4096
    pdp_table:
        resb 4096
    pd_table:
        resb 4096

    ; IDT - Interrupt Descriptor Table (256 записей по 16 байт)
    align 16
    idt64_table:
        resb 256 * 16

section .text
    bits 32
    global _start
    extern kernel_main

_start:
    ; Устанавливаем стек
    mov esp, stack_top

    ; Проверяем поддержку long mode
    call check_long_mode
    
    ; Настраиваем страничную адресацию для long mode
    call setup_page_tables
    call enable_paging

    ; Загружаем 64-битный GDT
    lgdt [gdt64.pointer]

    ; Делаем far jump в 64-битный код
    ; Это установит CS в code selector и переключит процессор в long mode
    ; Используем косвенный far jump через память
    jmp far [jump_target]

; Проверка поддержки CPUID
check_cpuid:
    pushfd
    pop eax
    mov ecx, eax
    xor eax, 1 << 21
    push eax
    popfd
    pushfd
    pop eax
    push ecx
    popfd
    xor eax, ecx
    jz .no_cpuid
    ret
.no_cpuid:
    mov al, 'C'
    jmp error

; Проверка поддержки long mode
check_long_mode:
    call check_cpuid
    
    mov eax, 0x80000000
    cpuid
    cmp eax, 0x80000001
    jb .no_long_mode
    
    mov eax, 0x80000001
    cpuid
    test edx, 1 << 29
    jz .no_long_mode
    ret
.no_long_mode:
    mov al, 'L'
    jmp error

; Настройка страничных таблиц
setup_page_tables:
    ; Очищаем таблицы
    mov edi, pml4_table
    mov ecx, 3 * 4096 / 4
    xor eax, eax
    rep stosd

    ; Связываем таблицы
    mov eax, pdp_table
    or eax, 0b11  ; present + writable
    mov [pml4_table], eax

    mov eax, pd_table
    or eax, 0b11
    mov [pdp_table], eax

    ; Маппим первые 2 МБ памяти
    mov ecx, 0
.map_pd_table:
    mov eax, 0x200000  ; 2 МБ
    mul ecx
    or eax, 0b10000011  ; present + writable + huge page
    mov [pd_table + ecx * 8], eax
    inc ecx
    cmp ecx, 512
    jne .map_pd_table

    ret

; Включение PAE и long mode
enable_paging:
    ; Загружаем PML4 в CR3
    mov eax, pml4_table
    mov cr3, eax

    ; Включаем PAE
    mov eax, cr4
    or eax, 1 << 5
    mov cr4, eax

    ; Включаем long mode (устанавливаем бит LME в EFER MSR)
    mov ecx, 0xC0000080
    rdmsr
    or eax, 1 << 8
    wrmsr

    ; Включаем paging
    mov eax, cr0
    or eax, 1 << 31
    mov cr0, eax

    ret

; Обработка ошибок
error:
    mov dword [0xb8000], 0x4f524f45  ; "ER" красным на белом
    mov dword [0xb8004], 0x4f3a4f52  ; "R:" красным на белом
    mov byte [0xb8008], al
    mov byte [0xb8009], 0x4f
    hlt

section .rodata
; 64-битный GDT
gdt64:
    dq 0  ; null descriptor
.code: equ $ - gdt64
    dq (1<<43) | (1<<44) | (1<<47) | (1<<53)  ; code segment
.data: equ $ - gdt64
    dq (1<<44) | (1<<47)  ; data segment
.pointer:
    dw $ - gdt64 - 1
    dq gdt64

; 64-битный IDT pointer
idt64:
.pointer:
    dw 256 * 16 - 1  ; размер IDT - 1 (256 записей по 16 байт)
    dq idt64_table   ; адрес IDT

; Far jump target для перехода в long mode
jump_target:
    dd long_mode_start  ; offset (32-bit)
    dw gdt64.code       ; selector (16-bit)


    bits 64
long_mode_start:
    ; Теперь мы в 64-битном режиме!
    
    ; В 64-битном режиме большинство сегментных регистров игнорируются
    ; Устанавливаем их в 0 (кроме FS и GS, которые можно использовать)
    xor ax, ax
    mov ss, ax
    mov ds, ax
    mov es, ax
    mov fs, ax
    mov gs, ax

    ; Устанавливаем стек для 64-bit режима
    mov rsp, stack_top

    ; Настраиваем базовую IDT (чтобы избежать Triple Fault)
    call setup_idt
    lidt [idt64.pointer]

    ; Вызываем C функцию kernel_main
    extern kernel_main
    call kernel_main

    ; Если вернулись - зависаем
.hang:
    cli
    hlt
    jmp .hang

; Обработчики для разных исключений с номерами
%macro EXCEPTION_HANDLER 1
exception_handler_%1:
    ; Выводим "E" и номер исключения
    mov rax, 0x4f004f45  ; "E " красным
    mov [0xb8000], rax
    ; Выводим номер (в hex)
    mov al, %1
    shr al, 4
    add al, '0'
    cmp al, '9'
    jle %%digit1
    add al, 7  ; A-F
%%digit1:
    mov byte [0xb8002], al
    mov byte [0xb8003], 0x4f
    
    mov al, %1
    and al, 0x0F
    add al, '0'
    cmp al, '9'
    jle %%digit2
    add al, 7  ; A-F
%%digit2:
    mov byte [0xb8004], al
    mov byte [0xb8005], 0x4f
    
    cli
    hlt
    jmp $
%endmacro

; Создаем обработчики для первых 32 исключений
%assign i 0
%rep 32
    EXCEPTION_HANDLER i
%assign i i+1
%endrep

; Обработчик по умолчанию для остальных (IRQ и т.д.)
default_exception_handler:
    mov rax, 0x4f3f4f45  ; "E?" красным
    mov [0xb8000], rax
    cli
    hlt
    jmp $

; Инициализация IDT - заполняем записи обработчиками
setup_idt:
    push rax
    push rbx
    push rcx
    push rdi
    push rdx
    
    mov rdi, idt64_table
    xor rcx, rcx  ; счетчик
    
.fill_exceptions:
    ; Для первых 32 исключений используем специфичные обработчики
    cmp rcx, 32
    jge .fill_default
    
    ; Вычисляем адрес exception_handler_N
    ; Каждый обработчик одинакового размера, поэтому используем таблицу
    lea rax, [exception_handlers_table]
    mov rax, [rax + rcx * 8]
    jmp .set_entry
    
.fill_default:
    ; Для остальных - обработчик по умолчанию
    mov rax, default_exception_handler
    
.set_entry:
    ; Формат 64-bit IDT entry (16 байт)
    mov rbx, rax
    
    ; Биты 0-15 offset
    mov word [rdi], ax
    ; Selector (code segment)
    mov word [rdi + 2], 0x0008
    ; IST = 0
    mov byte [rdi + 4], 0
    ; Type = 0x8E (present, interrupt gate, DPL=0)
    mov byte [rdi + 5], 0x8E
    ; Биты 16-31 offset
    shr rbx, 16
    mov word [rdi + 6], bx
    shr rbx, 16
    ; Биты 32-63 offset
    mov dword [rdi + 8], ebx
    ; Reserved
    mov dword [rdi + 12], 0
    
    ; Следующая запись
    add rdi, 16
    inc rcx
    cmp rcx, 256
    jl .fill_exceptions
    
    pop rdx
    pop rdi
    pop rcx
    pop rbx
    pop rax
    ret

; Таблица адресов обработчиков исключений
exception_handlers_table:
%assign i 0
%rep 32
    dq exception_handler_%+i
%assign i i+1
%endrep
