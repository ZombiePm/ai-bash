@echo off
chcp 65001 >nul 2>&1
echo === ai-bash: установка для Windows ===
echo.

:: 1. Проверяем Python
python --version >nul 2>&1
if %errorlevel% neq 0 (
    echo [!!] Python не найден.
    echo     Скачайте: https://www.python.org/downloads/
    echo     При установке отметьте "Add Python to PATH"
    exit /b 1
)
echo [OK] Python найден

:: 2. Создаём ~/bin
if not exist "%USERPROFILE%\bin" mkdir "%USERPROFILE%\bin"

:: 3. Копируем скрипт
copy /y "%~dp0ai-bash.py" "%USERPROFILE%\bin\ai-bash.py" >nul
echo [OK] ai-bash.py скопирован в %USERPROFILE%\bin

:: 4. Создаём cmd-врапперы
(
echo @echo off
echo chcp 65001 ^>nul 2^>^&1
echo python %USERPROFILE%\bin\ai-bash.py %%*
) > "%USERPROFILE%\bin\ai.cmd"

copy /y "%USERPROFILE%\bin\ai.cmd" "%USERPROFILE%\bin\ии.cmd" >nul
echo [OK] Созданы врапперы ai.cmd и ии.cmd

:: 5. Создаём bash-врапперы (для Git Bash)
(
echo #!/usr/bin/env bash
echo exec python ~/bin/ai-bash.py "$@" 2^>/dev/null ^|^| exec python3 ~/bin/ai-bash.py "$@"
) > "%USERPROFILE%\bin\ai"

copy /y "%USERPROFILE%\bin\ai" "%USERPROFILE%\bin\ии" >nul
echo [OK] Созданы bash-врапперы ai и ии

:: 6. Добавляем ~/bin в PATH (если нет)
echo %PATH% | findstr /i "%USERPROFILE%\bin" >nul
if %errorlevel% neq 0 (
    setx PATH "%USERPROFILE%\bin;%PATH%" >nul 2>&1
    echo [OK] %USERPROFILE%\bin добавлен в PATH
) else (
    echo [OK] PATH уже содержит %USERPROFILE%\bin
)

:: 7. Переменные окружения
setx AI_BASH_URL "http://localhost:11434/v1/chat/completions" >nul 2>&1
setx AI_BASH_MODEL "qwen2.5:7b" >nul 2>&1
setx OPENAI_API_KEY "local" >nul 2>&1
echo [OK] Переменные окружения установлены

:: 8. UTF-8 для cmd.exe
reg add "HKCU\Software\Microsoft\Command Processor" /v AutoRun /t REG_SZ /d "chcp 65001 >nul" /f >nul 2>&1
echo [OK] UTF-8 включён для cmd.exe

:: 9. Ollama
echo.
where ollama >nul 2>&1
if %errorlevel% neq 0 (
    echo [!!] Ollama не найдена.
    echo     Скачайте: https://ollama.com/download/windows
    echo     Или: winget install Ollama.Ollama
    echo.
    echo     После установки Ollama запустите:
    echo     ollama pull qwen2.5:7b
) else (
    echo [OK] Ollama найдена
    echo.
    echo === Скачиваю модель qwen2.5:7b (~4.7 GB) ===
    ollama pull qwen2.5:7b
)

echo.
echo =========================================
echo   Готово! Откройте НОВОЕ окно консоли.
echo.
echo   Использование:
echo     ai найди файлы больше 100мб
echo     ии покажи мой ip
echo     ai --explain tar -xzf archive.tar.gz
echo =========================================
pause
