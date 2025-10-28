#!/bin/bash
# run.sh - Удобный скрипт для сборки и запуска ядра

set -e  # Остановиться при ошибке

echo "================================"
echo "  Building Kernel..."
echo "================================"

# Сборка
make clean
make

echo ""
echo "================================"
echo "  Kernel built successfully!"
echo "================================"
echo ""

# Показываем информацию
make info

echo ""
echo "================================"
echo "  Starting QEMU..."
echo "================================"
echo ""
echo "Нажмите Ctrl+A затем X чтобы выйти из QEMU"
echo ""

# Запуск
make run
