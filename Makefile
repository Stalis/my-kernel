# Makefile для сборки ядра

# Компиляторы и инструменты
AS = nasm
CC = x86_64-elf-gcc
LD = x86_64-elf-ld

# Флаги
ASFLAGS = -f elf64
CFLAGS = -std=c11 -ffreestanding -O2 -Wall -Wextra -nostdlib -lgcc -m64 -mcmodel=large -mno-red-zone -mno-mmx -mno-sse -mno-sse2
LDFLAGS = -m elf_x86_64 -T linker.ld -nostdlib

# Директории
SRC_DIR = src
ARCH_DIR = $(SRC_DIR)/arch/x86_64
BUILD_DIR = build

# Исходные файлы
ASM_SOURCES = $(ARCH_DIR)/boot.asm
C_SOURCES = $(SRC_DIR)/kernel.c

# Объектные файлы
ASM_OBJECTS = $(BUILD_DIR)/boot.o
C_OBJECTS = $(BUILD_DIR)/kernel.o

# Целевой файл
KERNEL = $(BUILD_DIR)/kernel.bin

# Цель по умолчанию
all: $(KERNEL)

# Создание директории build
$(BUILD_DIR):
	mkdir -p $(BUILD_DIR)

# Компиляция ассемблера
$(BUILD_DIR)/boot.o: $(ASM_SOURCES) | $(BUILD_DIR)
	$(AS) $(ASFLAGS) $(ASM_SOURCES) -o $@

# Компиляция C
$(BUILD_DIR)/kernel.o: $(C_SOURCES) | $(BUILD_DIR)
	$(CC) $(CFLAGS) -c $(C_SOURCES) -o $@

# Линковка
$(KERNEL): $(ASM_OBJECTS) $(C_OBJECTS)
	$(LD) $(LDFLAGS) -o $@ $(ASM_OBJECTS) $(C_OBJECTS)

# Запуск в QEMU
run: $(KERNEL)
	qemu-system-x86_64 -cpu qemu64 -machine q35 -kernel $(KERNEL)

# Запуск с serial output (для отладки)
run-serial: $(KERNEL)
	qemu-system-x86_64 -cpu qemu64 -kernel $(KERNEL) -serial stdio

# Запуск с отладкой (GDB)
debug: $(KERNEL)
	qemu-system-x86_64 -cpu qemu64 -kernel $(KERNEL) -s -S

# Очистка
clean:
	rm -rf $(BUILD_DIR)

# Информация о ядре
info: $(KERNEL)
	@echo "=== Kernel Info ==="
	@ls -lh $(KERNEL)
	@file $(KERNEL)
	@/opt/homebrew/Cellar/binutils/2.45/bin/readelf -h $(KERNEL) 2>/dev/null || echo "readelf not available"

# Помощь
help:
	@echo "Доступные команды:"
	@echo "  make          - Собрать ядро"
	@echo "  make run      - Собрать и запустить в QEMU"
	@echo "  make debug    - Запустить с GDB (в другом терминале: gdb)"
	@echo "  make clean    - Удалить собранные файлы"
	@echo "  make info     - Показать информацию о ядре"
	@echo "  make help     - Показать эту справку"

.PHONY: all run run-serial debug clean info help
