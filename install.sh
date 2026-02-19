#!/usr/bin/env bash
# Установка ai-bash на Linux / macOS / Git Bash (Windows)
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
BIN_DIR="$HOME/bin"
BASHRC="$HOME/.bashrc"

echo "=== ai-bash: установка ==="

# 1. Создаём ~/bin
mkdir -p "$BIN_DIR"

# 2. Копируем скрипт
cp "$SCRIPT_DIR/ai-bash.py" "$BIN_DIR/ai-bash.py"
chmod +x "$BIN_DIR/ai-bash.py"

# 3. Создаём враппер ai
cat > "$BIN_DIR/ai" << 'WRAPPER'
#!/usr/bin/env bash
exec python3 ~/bin/ai-bash.py "$@" 2>/dev/null || exec python ~/bin/ai-bash.py "$@"
WRAPPER
chmod +x "$BIN_DIR/ai"

# 4. Создаём враппер ии (русский алиас)
cp "$BIN_DIR/ai" "$BIN_DIR/ии"
chmod +x "$BIN_DIR/ии"

# 5. Добавляем ~/bin в PATH и переменные окружения (если ещё нет)
add_to_bashrc() {
    local line="$1"
    grep -qF "$line" "$BASHRC" 2>/dev/null || echo "$line" >> "$BASHRC"
}

add_to_bashrc 'export PATH="$HOME/bin:$PATH"'
add_to_bashrc 'export AI_BASH_URL="http://localhost:11434/v1/chat/completions"'
add_to_bashrc 'export AI_BASH_MODEL="qwen2.5:7b"'
add_to_bashrc 'export OPENAI_API_KEY="local"'

echo ""
echo "=== Проверяю зависимости ==="

# 6. Python
if command -v python3 &>/dev/null; then
    echo "[OK] Python: $(python3 --version)"
elif command -v python &>/dev/null; then
    echo "[OK] Python: $(python --version)"
else
    echo "[!!] Python не найден. Установите Python 3.8+"
    echo "     Linux:   sudo apt install python3"
    echo "     macOS:   brew install python3"
    exit 1
fi

# 7. Ollama
if command -v ollama &>/dev/null; then
    echo "[OK] Ollama: $(ollama --version 2>/dev/null | head -1)"
else
    echo "[!!] Ollama не найдена. Устанавливаю..."
    if [[ "$(uname -s)" == "Linux" ]]; then
        curl -fsSL https://ollama.com/install.sh | sh
    elif [[ "$(uname -s)" == "Darwin" ]]; then
        echo "     Скачайте Ollama: https://ollama.com/download/mac"
        exit 1
    else
        echo "     Скачайте Ollama: https://ollama.com/download/windows"
        exit 1
    fi
fi

# 8. Модель
echo ""
echo "=== Скачиваю модель qwen2.5:7b (≈4.7 GB) ==="
echo "    Для GPU с ≥6 GB VRAM. Если VRAM меньше — замените модель:"
echo "    export AI_BASH_MODEL=\"qwen2.5:3b\"   # для 4 GB VRAM"
echo "    export AI_BASH_MODEL=\"qwen2.5:1.5b\" # для 2 GB VRAM / CPU"
echo ""

ollama pull qwen2.5:7b

echo ""
echo "========================================="
echo "  Готово! Перезапустите терминал или:"
echo "  source ~/.bashrc"
echo ""
echo "  Использование:"
echo "    ai найди файлы больше 100мб"
echo "    ии покажи мой ip"
echo "    ai --explain tar -xzf archive.tar.gz"
echo "========================================="
