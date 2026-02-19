# ai-bash

Терминальный ассистент: пишешь задачу по-русски — получаешь bash-команду. Работает локально через [Ollama](https://ollama.com) + [Qwen 2.5](https://ollama.com/library/qwen2.5), без внешних API, бесплатно.

```
$ ии распакуй archive.tar.gz
  ➜  tar -xzf archive.tar.gz

$ ии найди файлы больше 100мб
  ➜  find . -size +100M -type f

$ ии переименуй все jpeg в jpg
  ➜  for f in *.jpeg; do mv "$f" "${f%.jpeg}.jpg"; done
  Выполнить? [y/N]

$ ai --explain tar -xzf archive.tar.gz
  tar — программа для работы с архивами
  -x — извлечь файлы
  -z — использовать gzip для декомпрессии
  -f — следующий аргумент — имя файла архива
```

## Возможности

- **Русский язык** — формулируешь задачу как думаешь
- **Локально** — всё крутится на твоей видеокарте, ничего не уходит наружу
- **Бесплатно** — Ollama + open-source модель, $0
- **Ноль зависимостей** — только Python 3 (стандартная библиотека)
- **Три уровня безопасности:**
  - Безопасные команды (`ls`, `df`, `ps`, `curl`...) — выполняются сразу
  - Модифицирующие (`mv`, `rm`, `cp`...) — спрашивает подтверждение `y/N`
  - Опасные (`rm -rf /`, `chmod -R 777 /`...) — блокируются
- **Режим `--explain`** — разбор чужой команды на русском
- **Логирование** — все запросы пишутся в `~/.ai-bash.log`
- **Работает везде** — Linux, macOS, Windows (cmd / PowerShell / Git Bash)

## Требования

| Компонент | Минимум | Рекомендуется |
|-----------|---------|---------------|
| Python    | 3.8+    | 3.10+         |
| Ollama    | 0.1+    | последняя     |
| VRAM (GPU)| 2 GB    | 6+ GB         |
| RAM       | 8 GB    | 16 GB         |
| Диск      | 5 GB    | 10 GB         |

> Без GPU тоже работает — Ollama умеет считать на CPU, просто медленнее (5-10 сек вместо 1-2).

## Быстрая установка

### Linux / macOS

```bash
git clone https://github.com/ZombiePm/ai-bash.git
cd ai-bash
chmod +x install.sh
./install.sh
source ~/.bashrc
```

### Windows

```
git clone https://github.com/ZombiePm/ai-bash.git
cd ai-bash
install.cmd
```

После установки откройте **новое** окно консоли.

## Ручная установка

Если предпочитаете сделать всё руками:

### 1. Установите Ollama

**Linux:**
```bash
curl -fsSL https://ollama.com/install.sh | sh
```

**Windows:**
```
winget install Ollama.Ollama
```

**macOS:**
```bash
brew install ollama
```

Или скачайте с [ollama.com/download](https://ollama.com/download).

### 2. Скачайте модель

```bash
ollama pull qwen2.5:7b
```

Выбор модели зависит от VRAM:

| VRAM   | Модель         | Размер | Скорость |
|--------|----------------|--------|----------|
| 2 GB   | `qwen2.5:1.5b` | 1.0 GB | быстро, но чаще ошибается |
| 4 GB   | `qwen2.5:3b`   | 2.0 GB | хороший баланс            |
| 6+ GB  | `qwen2.5:7b`   | 4.7 GB | рекомендуется             |
| 12+ GB | `qwen2.5:14b`  | 9.0 GB | лучшее качество           |

### 3. Скопируйте скрипт

```bash
mkdir -p ~/bin
cp ai-bash.py ~/bin/
chmod +x ~/bin/ai-bash.py
```

### 4. Создайте враппер

**Linux / macOS / Git Bash:**
```bash
cat > ~/bin/ai << 'EOF'
#!/usr/bin/env bash
exec python3 ~/bin/ai-bash.py "$@"
EOF
chmod +x ~/bin/ai
cp ~/bin/ai ~/bin/ии
```

**Windows (cmd):**

Создайте файл `%USERPROFILE%\bin\ai.cmd`:
```cmd
@echo off
chcp 65001 >nul 2>&1
python %USERPROFILE%\bin\ai-bash.py %*
```

Скопируйте его как `ии.cmd`.

### 5. Настройте окружение

Добавьте в `~/.bashrc` (Linux/macOS/Git Bash):
```bash
export PATH="$HOME/bin:$PATH"
export AI_BASH_URL="http://localhost:11434/v1/chat/completions"
export AI_BASH_MODEL="qwen2.5:7b"
export OPENAI_API_KEY="local"
```

Или для Windows (выполните в cmd):
```cmd
setx AI_BASH_URL "http://localhost:11434/v1/chat/completions"
setx AI_BASH_MODEL "qwen2.5:7b"
setx OPENAI_API_KEY "local"
```

## Использование

```bash
# Генерация команды
ai найди файлы больше 100мб
ии сколько места на диске
ии покажи запущенные процессы
ии убей процесс на порту 8080

# Разбор чужой команды
ai --explain find . -name "*.log" -mtime +7 -delete
ai -e awk '{print $3}'

# Кавычки НЕ нужны (но и не мешают)
ии покажи мой ip
ии "покажи мой ip"    # тоже работает
```

## Использование с OpenAI API (вместо Ollama)

Если хотите использовать облачную модель:

```bash
export AI_BASH_URL="https://api.openai.com/v1/chat/completions"
export AI_BASH_MODEL="gpt-4o-mini"
export OPENAI_API_KEY="sk-ваш-ключ"
```

Стоимость: ~$1-2 в месяц при активном использовании.

## Как это работает

```
┌──────────────────┐     ┌──────────┐     ┌────────────┐
│  ai распакуй     │────>│ ai-bash  │────>│  Ollama    │
│  archive.tar.gz  │     │   .py    │     │  (qwen2.5) │
└──────────────────┘     └────┬─────┘     └─────┬──────┘
                              │                  │
                              │  tar -xzf        │
                              │  archive.tar.gz  │
                              │<─────────────────┘
                              │
                         ┌────┴─────┐
                         │ Безопасна?│
                         └────┬─────┘
                       да/    │    \нет
                      /       │     \
              выполнить   спросить  заблокировать
               сразу       y/N
```

1. Берёт фразу на русском
2. Отправляет в LLM с промптом «ответь одной bash-командой»
3. Проверяет ответ по блеклисту (опасные) и вайтлисту (безопасные)
4. Показывает команду, выполняет или спрашивает подтверждение
5. Пишет запрос и ответ в лог `~/.ai-bash.log`

## Настройка

Все настройки — через переменные окружения:

| Переменная      | По умолчанию                                      | Описание                  |
|-----------------|---------------------------------------------------|---------------------------|
| `AI_BASH_URL`   | `http://localhost:11434/v1/chat/completions`       | URL API (Ollama / OpenAI) |
| `AI_BASH_MODEL` | `qwen2.5:7b`                                      | Модель                    |
| `OPENAI_API_KEY`| `local`                                            | API-ключ (для OpenAI)     |

## FAQ

**Ответ приходит долго (10+ сек)?**
Первый запрос после простоя грузит модель в GPU — это нормально (10-30 сек). Последующие запросы — 1-3 сек.

**Нет GPU — будет работать?**
Да. Ollama автоматически использует CPU. Будет медленнее (5-10 сек), но работает. Попробуйте модель поменьше: `qwen2.5:3b` или `qwen2.5:1.5b`.

**Модель выдаёт ерунду?**
Бывает. ~2-3% ответов будут неточными. Поэтому всегда читайте команду перед выполнением. Модифицирующие команды специально требуют подтверждения.

**Можно другую модель?**
Да. Любая модель из каталога Ollama, которая умеет в chat completions. Хорошие альтернативы: `llama3.1:8b`, `mistral:7b`, `gemma2:9b`.

## Support

Если проект оказался полезен:

| Network  | Address |
|----------|---------|
| **SOL**  | `BMvNKNK7zTRc6jQsdyUKFE6wFL6TJMKL1ZSRhW6pCpNJ` |
| **ETH**  | `0x743d66E349270355200b958FC1caC8427a9efe04` |
| **BTC**  | `bc1qset463vqdydrgpxy4m5hvke0cqvtlqztqrqw2v` |

## Лицензия

MIT
