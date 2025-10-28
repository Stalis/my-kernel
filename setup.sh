#!/bin/bash
# setup.sh - Полная установка окружения для разработки ядра

set -e

echo "========================================"
echo "  Установка окружения для разработки"
echo "  вашего первого kernel"
echo "========================================"
echo ""

# Цвета
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

# Проверка macOS
if [[ "$OSTYPE" != "darwin"* ]]; then
    echo "Этот скрипт предназначен для macOS"
    exit 1
fi

# Проверка Homebrew
echo -e "${BLUE}Шаг 1: Проверка Homebrew...${NC}"
if ! command -v brew &> /dev/null; then
    echo "Homebrew не установлен. Устанавливаю..."
    /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
else
    echo -e "${GREEN}✓ Homebrew уже установлен${NC}"
fi
echo ""

# Обновление Homebrew
echo -e "${BLUE}Шаг 2: Обновление Homebrew...${NC}"
brew update
echo ""

# Установка зависимостей
echo -e "${BLUE}Шаг 3: Установка необходимых пакетов...${NC}"
echo "Это может занять несколько минут..."
echo ""

packages=("qemu" "x86_64-elf-gcc" "nasm")

for package in "${packages[@]}"; do
    if brew list "$package" &>/dev/null; then
        echo -e "${GREEN}✓ $package уже установлен${NC}"
    else
        echo "Устанавливаю $package..."
        brew install "$package"
    fi
done
echo ""

# Опциональные пакеты
echo -e "${BLUE}Шаг 4: Установка опциональных пакетов...${NC}"
read -p "Установить Zig? (y/n) " -n 1 -r
echo
if [[ $REPLY =~ ^[Yy]$ ]]; then
    if brew list "zig" &>/dev/null; then
        echo -e "${GREEN}✓ Zig уже установлен${NC}"
    else
        brew install zig
    fi
fi
echo ""

# Проверка установки
echo -e "${BLUE}Шаг 5: Проверка установленных инструментов...${NC}"
chmod +x check-deps.sh
./check-deps.sh

echo ""
echo "========================================"
echo -e "${GREEN}✓ Установка завершена!${NC}"
echo "========================================"
echo ""
echo "Что дальше?"
echo ""
echo "1. Прочитайте README.md для понимания структуры проекта"
echo "2. Соберите и запустите ядро:"
echo -e "   ${YELLOW}./run.sh${NC}"
echo ""
echo "3. Или используйте Make напрямую:"
echo -e "   ${YELLOW}make && make run${NC}"
echo ""
echo "4. Для выхода из QEMU нажмите: Ctrl+A, затем X"
echo ""
echo "5. Смотрите EXAMPLES.md для идей по расширению ядра"
echo ""
echo "Удачи в разработке! 🚀"
echo ""
