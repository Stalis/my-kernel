# GDB конфигурация для отладки ядра

# Подключаемся к QEMU GDB серверу
target remote localhost:1234

# Отключаем подтверждения
set confirm off

# Включаем TUI режим (опционально, можно закомментировать)
# layout src

# Устанавливаем архитектуру
set architecture i386:x86-64

# Красивый вывод
set print pretty on
set print array on
set print array-indexes on

# Полезные команды
define cls
    shell clear
end

# Показать VGA память (первые 10 символов)
define vga
    x/10hx 0xB8000
end

# Показать стек
define stack
    x/20gx $rsp
end

# Продолжить выполнение
echo \n
echo ====================================\n
echo GDB подключен к QEMU (порт 1234)\n
echo ====================================\n
echo Полезные команды:\n
echo   c или continue    - продолжить выполнение\n
echo   si                - выполнить одну инструкцию\n
echo   b *0xADDRESS      - установить breakpoint по адресу\n
echo   b kernel_main     - breakpoint на функции\n
echo   info reg          - показать регистры\n
echo   vga               - показать первые 10 символов VGA памяти\n
echo   x/10i $rip        - показать следующие 10 инструкций\n
echo   layout asm        - показать ассемблер в TUI\n
echo   Ctrl+X,A          - переключить TUI режим\n
echo   quit              - выйти из GDB\n
echo ====================================\n

echo \n
echo Теперь вы можете:\n
echo   1. Установить breakpoint: b kernel_main\n
echo   2. Продолжить выполнение: c\n
echo   3. Или выполнять по шагам: si\n
echo \n

