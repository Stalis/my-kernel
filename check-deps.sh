#!/bin/bash
# check-deps.sh - Проверка установленных зависимостей

echo "================================"
echo "  Проверка зависимостей"
echo "================================"
echo ""

# Цвета для вывода
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

all_ok=true

# Функция проверки команды
check_command() {
    if command -v $1 &> /dev/null; then
        echo -e "${GREEN}✓${NC} $1 установлен: $(command -v $1)"
        if [ ! -z "$2" ]; then
            echo "  Версия: $($1 $2 2>&1 | head -n1)"
        fi
    else
        echo -e "${RED}✗${NC} $1 НЕ УСТАНОВЛЕН"
        echo -e "  ${YELLOW}Установите с помощью: brew install $3${NC}"
        all_ok=false
    fi
    echo ""
}

# Проверяем Homebrew
echo "Проверка Homebrew..."
if command -v brew &> /dev/null; then
    echo -e "${GREEN}✓${NC} Homebrew установлен"
    echo ""
else
    echo -e "${RED}✗${NC} Homebrew НЕ УСТАНОВЛЕН"
    echo -e "${YELLOW}Установите Homebrew: /bin/bash -c \"\$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)\"${NC}"
    echo ""
    all_ok=false
fi

# Проверяем необходимые инструменты
check_command "qemu-system-x86_64" "--version" "qemu"
check_command "x86_64-elf-gcc" "--version" "x86_64-elf-gcc"
check_command "nasm" "-version" "nasm"
check_command "make" "--version" "make"

# Опциональные инструменты
echo "Опциональные инструменты:"
check_command "zig" "version" "zig"
check_command "gdb" "--version" "gdb"

echo "================================"
if [ "$all_ok" = true ]; then
    echo -e "${GREEN}✓ Все необходимые зависимости установлены!${NC}"
    echo ""
    echo "Можете приступать к сборке:"
    echo "  ./run.sh"
    echo "или"
    echo "  make && make run"
else
    echo -e "${RED}✗ Некоторые зависимости отсутствуют${NC}"
    echo ""
    echo "Установите недостающие пакеты с помощью Homebrew:"
    echo "  brew install qemu x86_64-elf-gcc nasm"
fi
echo "================================"
