# Дополнительные примеры и идеи

## Что происходит при запуске

1. QEMU загружает kernel.bin в память по адресу 1MB (0x100000)
2. Выполнение начинается с _start в boot.asm
3. Настраивается стек (16 КБ)
4. Вызывается kernel_main() из kernel.c
5. VGA буфер инициализируется (0xB8000)
6. Текст выводится в VGA память
7. Ядро входит в бесконечный цикл с hlt

## Структура VGA памяти

VGA текстовый режим:
- Адрес: 0xB8000
- Размер: 80 столбцов × 25 строк = 2000 символов
- Каждый символ = 2 байта:
  - Байт 0: ASCII код символа
  - Байт 1: Цветовой атрибут (4 бита фон, 4 бита текст)

Пример:
```
Адрес     Символ    Цвет
0xB8000:  'H'       0x0F (белый на чёрном)
0xB8002:  'e'       0x0F
0xB8004:  'l'       0x0F
...
```

## Идеи для расширения

### 1. Добавить счётчик времени

```c
void kernel_main(void) {
    terminal_initialize();
    terminal_writestring("Hello, World!\n");
    
    int counter = 0;
    while(1) {
        // Простая задержка (очень грубая)
        for(volatile int i = 0; i < 10000000; i++);
        
        terminal_writestring("Tick: ");
        // TODO: Добавить функцию вывода чисел
        counter++;
        
        __asm__ volatile ("hlt");
    }
}
```

### 2. Добавить функцию вывода чисел

```c
void terminal_write_int(int num) {
    char buffer[20];
    int i = 0;
    
    if (num == 0) {
        terminal_putchar('0');
        return;
    }
    
    if (num < 0) {
        terminal_putchar('-');
        num = -num;
    }
    
    while (num > 0) {
        buffer[i++] = '0' + (num % 10);
        num /= 10;
    }
    
    // Выводим в обратном порядке
    while (i > 0) {
        terminal_putchar(buffer[--i]);
    }
}
```

### 3. Добавить цветной "экран смерти"

```c
void kernel_panic(const char* message) {
    // Красный экран смерти
    terminal_setcolor(vga_entry_color(VGA_COLOR_WHITE, VGA_COLOR_RED));
    
    // Очищаем экран красным
    for (size_t y = 0; y < VGA_HEIGHT; y++) {
        for (size_t x = 0; x < VGA_WIDTH; x++) {
            terminal_putentryat(' ', terminal_color, x, y);
        }
    }
    
    terminal_row = 10;
    terminal_column = 25;
    terminal_writestring("KERNEL PANIC!");
    
    terminal_row = 12;
    terminal_column = 10;
    terminal_writestring(message);
    
    while(1) {
        __asm__ volatile ("cli; hlt");
    }
}
```

### 4. Добавить простую прокрутку экрана

```c
void terminal_scroll(void) {
    // Копируем все строки на одну вверх
    for (size_t y = 0; y < VGA_HEIGHT - 1; y++) {
        for (size_t x = 0; x < VGA_WIDTH; x++) {
            size_t src_index = (y + 1) * VGA_WIDTH + x;
            size_t dst_index = y * VGA_WIDTH + x;
            terminal_buffer[dst_index] = terminal_buffer[src_index];
        }
    }
    
    // Очищаем последнюю строку
    for (size_t x = 0; x < VGA_WIDTH; x++) {
        size_t index = (VGA_HEIGHT - 1) * VGA_WIDTH + x;
        terminal_buffer[index] = vga_entry(' ', terminal_color);
    }
}

// Модифицируем terminal_putchar для поддержки прокрутки
void terminal_putchar(char c) {
    if (c == '\n') {
        terminal_column = 0;
        if (++terminal_row == VGA_HEIGHT) {
            terminal_scroll();
            terminal_row = VGA_HEIGHT - 1;
        }
        return;
    }
    
    terminal_putentryat(c, terminal_color, terminal_column, terminal_row);
    if (++terminal_column == VGA_WIDTH) {
        terminal_column = 0;
        if (++terminal_row == VGA_HEIGHT) {
            terminal_scroll();
            terminal_row = VGA_HEIGHT - 1;
        }
    }
}
```

### 5. Добавить Serial Port вывод (для отладки)

```c
#define COM1 0x3F8  // COM1 serial port

void serial_init(void) {
    // Отключаем прерывания
    outb(COM1 + 1, 0x00);
    // Включаем DLAB для установки baud rate
    outb(COM1 + 3, 0x80);
    // Устанавливаем baud rate (115200)
    outb(COM1 + 0, 0x03);
    outb(COM1 + 1, 0x00);
    // 8 бит, без чётности, 1 стоп-бит
    outb(COM1 + 3, 0x03);
    // Включаем FIFO
    outb(COM1 + 2, 0xC7);
    // Включаем прерывания
    outb(COM1 + 4, 0x0B);
}

void serial_putchar(char c) {
    // Ждём пока порт будет готов
    while ((inb(COM1 + 5) & 0x20) == 0);
    outb(COM1, c);
}

void serial_write(const char* str) {
    while (*str) {
        serial_putchar(*str++);
    }
}

// Функции для I/O портов
static inline void outb(uint16_t port, uint8_t value) {
    __asm__ volatile ("outb %0, %1" : : "a"(value), "Nd"(port));
}

static inline uint8_t inb(uint16_t port) {
    uint8_t ret;
    __asm__ volatile ("inb %1, %0" : "=a"(ret) : "Nd"(port));
    return ret;
}
```

## Полезные QEMU флаги

```bash
# С serial выводом в терминал
qemu-system-x86_64 -kernel build/kernel.bin -serial stdio

# С отладочным выводом
qemu-system-x86_64 -kernel build/kernel.bin -d int,cpu_reset

# Без графического окна (только serial)
qemu-system-x86_64 -kernel build/kernel.bin -nographic -serial stdio

# С больше памяти
qemu-system-x86_64 -kernel build/kernel.bin -m 512M

# С мониторингом
qemu-system-x86_64 -kernel build/kernel.bin -monitor stdio
```

## Следующие большие шаги

1. **Прерывания (IDT)** - обработка клавиатуры, таймера
2. **Управление памятью** - malloc/free для ядра
3. **Paging** - виртуальная память
4. **Многозадачность** - переключение контекста
5. **Системные вызовы** - интерфейс для пользовательских программ
6. **Драйверы** - диск, файловая система
7. **Добавление Zig** - новые компоненты на современном языке

## Дебаг в QEMU

### Просмотр регистров
```
Ctrl+Alt+2  # Переключение в монитор QEMU
info registers
```

### Просмотр памяти
```
x/20x 0xB8000  # Показать 20 слов с адреса VGA буфера
```

### Пауза/продолжение
```
stop
cont
```

Удачи в разработке вашего ядра! 🚀
