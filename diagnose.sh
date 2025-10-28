#!/bin/bash
# diagnose.sh - Диагностика проблемы с 64-битной сборкой

echo "=========================================="
echo "  Диагностика сборки ядра"
echo "=========================================="
echo ""

# Сборка
echo "1. Пересборка ядра..."
make clean > /dev/null 2>&1
make 2>&1 | tail -5
echo ""

# Проверка объектных файлов
echo "2. Проверка объектных файлов:"
echo ""
echo "boot.o:"
file build/boot.o
/opt/homebrew/Cellar/binutils/2.45/bin/readelf -h build/boot.o 2>/dev/null | grep "Class\|Machine"
echo ""

echo "kernel.o:"
file build/kernel.o
/opt/homebrew/Cellar/binutils/2.45/bin/readelf -h build/kernel.o 2>/dev/null | grep "Class\|Machine"
echo ""

# Проверка финального бинаря
echo "3. Проверка финального kernel.bin:"
file build/kernel.bin
echo ""
/opt/homebrew/Cellar/binutils/2.45/bin/readelf -h build/kernel.bin 2>/dev/null | grep -A 1 "ELF Header:"
/opt/homebrew/Cellar/binutils/2.45/bin/readelf -h build/kernel.bin 2>/dev/null | grep "Class"
/opt/homebrew/Cellar/binutils/2.45/bin/readelf -h build/kernel.bin 2>/dev/null | grep "Machine"
/opt/homebrew/Cellar/binutils/2.45/bin/readelf -h build/kernel.bin 2>/dev/null | grep "Entry"
echo ""

# Проверка секций
echo "4. Секции в бинаре:"
/opt/homebrew/Cellar/binutils/2.45/bin/readelf -S build/kernel.bin 2>/dev/null | grep -E "\.text|\.rodata|\.data|\.bss|\.multiboot"
echo ""

# Проверка символов
echo "5. Ключевые символы:"
nm build/kernel.bin 2>/dev/null | grep -E "_start|kernel_main"
echo ""

# Дизассемблирование начала
echo "6. Первые инструкции (должны быть 64-битные):"
objdump -d build/kernel.bin 2>/dev/null | head -30 | tail -20
echo ""

echo "=========================================="
echo "  Анализ"
echo "=========================================="
echo ""

# Проверяем что всё 64-битное
if file build/kernel.bin | grep -q "ELF 64-bit"; then
    echo "✓ Бинарь 64-битный"
else
    echo "✗ ПРОБЛЕМА: Бинарь НЕ 64-битный!"
fi

if /opt/homebrew/Cellar/binutils/2.45/bin//opt/homebrew/Cellar/binutils/2.45/bin/readelf -h build/kernel.bin 2>/dev/null | grep -q "X86-64\|x86-64"; then
    echo "✓ Архитектура x86-64"
else
    echo "✗ ПРОБЛЕМА: Неправильная архитектура!"
fi

if file build/boot.o | grep -q "ELF 64-bit"; then
    echo "✓ boot.o 64-битный"
else
    echo "✗ ПРОБЛЕМА: boot.o НЕ 64-битный!"
fi

if file build/kernel.o | grep -q "ELF 64-bit"; then
    echo "✓ kernel.o 64-битный"
else
    echo "✗ ПРОБЛЕМА: kernel.o НЕ 64-битный!"
fi

echo ""
echo "=========================================="
echo "  Рекомендации"
echo "=========================================="
echo ""
echo "Если видите проблемы выше:"
echo "1. Убедитесь что установлен x86_64-elf-gcc (не i686-elf-gcc)"
echo "2. Проверьте: x86_64-elf-gcc --version"
echo "3. Проверьте: nasm -version"
echo "4. Попробуйте: brew reinstall x86_64-elf-gcc nasm"
echo ""