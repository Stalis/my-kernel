# Makefile для сборки ядра

# Компиляторы и инструменты
AS = nasm
CC = x86_64-elf-gcc
LD = x86_64-elf-ld

# Флаги
ASFLAGS = -f elf64
LDFLAGS = -m elf_x86_64 -T linker.ld -nostdlib

# Директории
SRC_DIR = src
ARCH_DIR = $(SRC_DIR)/arch/x86_64
BUILD_DIR = build
ISO_DIR = $(BUILD_DIR)/iso
ISO_BOOT_DIR = $(ISO_DIR)/boot
ISO_GRUB_DIR = $(ISO_BOOT_DIR)/grub

# Автоматический поиск всех C файлов в src/
C_SOURCES = $(shell find $(SRC_DIR) -name '*.c')

# Исходные файлы
ASM_SOURCES = $(ARCH_DIR)/boot.asm

# Объектные файлы
ASM_OBJECTS = $(BUILD_DIR)/boot.o
C_OBJECTS = $(patsubst $(SRC_DIR)/%.c, $(BUILD_DIR)/%.o, $(C_SOURCES))

# Целевые файлы
KERNEL = $(BUILD_DIR)/kernel.bin
ISO = $(BUILD_DIR)/mykernel.iso

# Цель по умолчанию
all: $(KERNEL)

# Создание директории build
$(BUILD_DIR):
	mkdir -p $(BUILD_DIR)

# Линковка
$(KERNEL): $(ASM_SOURCES) $(C_SOURCES) | $(BUILD_DIR)
	zig build --verbose
	cp zig-out/bin/kernel.bin $(KERNEL)

# Создание ISO образа с GRUB
$(ISO): $(KERNEL)
	@echo "Creating ISO image..."
	@mkdir -p $(ISO_BOOT_DIR)
	@mkdir -p $(ISO_GRUB_DIR)
	@cp $(KERNEL) $(ISO_BOOT_DIR)/kernel.bin
	@echo 'set timeout=0' > $(ISO_GRUB_DIR)/grub.cfg
	@echo 'set default=0' >> $(ISO_GRUB_DIR)/grub.cfg
	@echo '' >> $(ISO_GRUB_DIR)/grub.cfg
	@echo 'menuentry "MyKernel OS" {' >> $(ISO_GRUB_DIR)/grub.cfg
	@echo '    multiboot2 /boot/kernel.bin' >> $(ISO_GRUB_DIR)/grub.cfg
	@echo '    boot' >> $(ISO_GRUB_DIR)/grub.cfg
	@echo '}' >> $(ISO_GRUB_DIR)/grub.cfg
	@i686-elf-grub-mkrescue -o $(ISO) $(ISO_DIR) 2>&1 || \
		x86_64-elf-grub-mkrescue -o $(ISO) $(ISO_DIR) 2>&1 || \
		grub-mkrescue -o $(ISO) $(ISO_DIR) 2>&1 || \
		echo "Error: grub-mkrescue not found. Install with: brew install i686-elf-grub xorriso"

# Запуск ISO образа в QEMU (рекомендуется)
run: $(ISO)
	qemu-system-x86_64 -cdrom $(ISO) -no-reboot -no-shutdown

# Попытка запустить напрямую через -kernel (может не работать с 64-bit)
run-kernel: $(KERNEL)
	qemu-system-x86_64 -cpu qemu64 -machine q35 -kernel $(KERNEL)

# Запуск с serial output (для отладки)
run-serial: $(ISO)
	qemu-system-x86_64 -cdrom $(ISO) -serial stdio

# Запуск с полным логированием (для отладки Triple Fault и других ошибок)
run-log: $(ISO)
	@echo "Запуск QEMU с логированием в qemu.log..."
	@qemu-system-x86_64 -cdrom $(ISO) -no-reboot -no-shutdown \
		-d int,cpu_reset,guest_errors -D qemu.log
	@echo "\n=== Последние 50 строк из qemu.log ==="
	@tail -50 qemu.log

# Запуск с отладкой (GDB) - только QEMU
debug: $(ISO)
	qemu-system-x86_64 -cdrom $(ISO) -s -S -no-reboot -no-shutdown

# Запуск с автоматическим подключением GDB
run-debug: $(ISO)
	@echo "Запуск QEMU с GDB на порту 1234..."
	@qemu-system-x86_64 -cdrom $(ISO) -s -S -no-reboot -no-shutdown > /dev/null 2>&1 &
	@sleep 1
	@echo "Подключение GDB..."
	@gdb -q -x .gdbinit zig-out/bin/kernel.bin || killall qemu-system-x86_64 2>/dev/null

# Подключиться к уже запущенному QEMU debug
gdb:
	gdb -x .gdbinit zig-out/bin/kernel.bin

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
	@echo "  make run      - Собрать ISO и запустить в QEMU (рекомендуется)"
	@echo "  make run-kernel - Попытка запуска через -kernel (может не работать)"
	@echo "  make run-serial - Запустить с выводом в serial port"
	@echo "  make run-log  - Запустить с подробным логированием (Triple Fault, CPU reset, etc)"
	@echo "  make debug    - Запустить QEMU с GDB сервером (порт 1234)"
	@echo "  make run-debug - Запустить QEMU и автоматически подключить GDB"
	@echo "  make gdb      - Подключиться GDB к уже запущенному QEMU"
	@echo "  make clean    - Удалить собранные файлы"
	@echo "  make info     - Показать информацию о ядре"
	@echo "  make list-sources - Показать список всех исходных файлов"
	@echo "  make help     - Показать эту справку"

.PHONY: all run run-kernel run-serial run-log debug run-debug gdb clean info help
