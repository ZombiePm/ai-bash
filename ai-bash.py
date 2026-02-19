#!/usr/bin/env python3
"""ai-bash: спрашиваю по-русски — получаю bash-команду.

Локальный терминальный ассистент на базе LLM (Ollama + qwen2.5).
Ноль внешних зависимостей — только стандартная библиотека Python 3.
"""
import sys, os, re, json, urllib.request, datetime, platform

if sys.stdout.encoding and sys.stdout.encoding.lower() not in ("utf-8", "utf8"):
    try:
        sys.stdout.reconfigure(encoding="utf-8", errors="replace")
        sys.stderr.reconfigure(encoding="utf-8", errors="replace")
    except AttributeError:
        pass  # Python < 3.7

API_KEY = os.getenv("OPENAI_API_KEY", "local")
API_URL = os.getenv("AI_BASH_URL",
                     "http://localhost:11434/v1/chat/completions")
MODEL   = os.getenv("AI_BASH_MODEL", "qwen2.5:7b")
LOG     = os.path.expanduser("~/.ai-bash.log")

# Автоопределение ОС для промпта
_IS_WINDOWS = platform.system() == "Windows"
_OS_HINT = "Windows (Git Bash / MINGW64)" if _IS_WINDOWS else "Linux"

SYSTEM_CMD = (
    "Ты — терминальный ассистент. Пользователь описывает задачу "
    "на русском языке. Отвечай ТОЛЬКО bash-командой — одной строкой. "
    "Без пояснений, без markdown, без обратных кавычек. "
    "Несколько команд — через && или |. "
    f"ОС: {_OS_HINT}."
)

SYSTEM_EXPLAIN = (
    "Ты — терминальный ассистент. Пользователь даёт тебе bash-команду. "
    "Разбери её по частям на русском языке: что делает каждый флаг, "
    "каждый аргумент, каждый пайп. Коротко и по делу."
)

# Блеклист заведомо опасных команд — блокируются без вопросов
BLACKLIST = [
    r"rm\s+-rf\s+/\s*$",
    r"rm\s+-rf\s+/\s*[^/]",
    r"chmod\s+-R\s+777\s+/",
    r"mkfs\.",
    r"dd\s+.*of=/dev/sd",
    r":\(\)\s*\{\s*:\|:\s*&\s*\}\s*;",  # fork bomb
    r">\s*/dev/sda",
]

# Безопасные read-only команды — выполняются без подтверждения
SAFE_COMMANDS = {
    "ls", "ll", "dir", "pwd", "echo", "date", "cal", "whoami", "hostname",
    "uname", "uptime", "w", "who", "id", "groups", "env", "printenv",
    "cat", "head", "tail", "less", "more", "wc", "file", "stat", "type",
    "which", "where", "whence", "command",
    "df", "free", "nproc", "lscpu", "lsblk", "lsusb", "lspci",
    "ps", "top", "htop", "pgrep", "pidof",
    "ip", "ifconfig", "ss", "netstat", "ping", "dig", "nslookup", "host",
    "curl", "wget",
    "grep", "egrep", "fgrep", "rg", "ag", "awk", "sed", "cut", "sort",
    "uniq", "tr", "tee", "diff", "comm", "join", "paste",
    "find", "locate", "fd",
    "git", "docker", "kubectl",
    "du",
}


def ask(question: str, system: str) -> str:
    body = json.dumps({
        "model": MODEL,
        "temperature": 0,
        "max_tokens": 300,
        "messages": [
            {"role": "system", "content": system},
            {"role": "user",   "content": question},
        ],
    }).encode()

    req = urllib.request.Request(API_URL, data=body, headers={
        "Content-Type":  "application/json",
        "Authorization": f"Bearer {API_KEY}",
    })

    with urllib.request.urlopen(req, timeout=120) as r:
        data = json.loads(r.read())

    return data["choices"][0]["message"]["content"].strip()


def log_entry(question: str, answer: str):
    try:
        with open(LOG, "a", encoding="utf-8") as f:
            ts = datetime.datetime.now().isoformat(timespec="seconds")
            f.write(f"{ts}\t{question}\t{answer}\n")
    except OSError:
        pass


def is_dangerous(cmd: str) -> bool:
    for pattern in BLACKLIST:
        if re.search(pattern, cmd):
            return True
    return False


def is_safe(cmd: str) -> bool:
    """Проверяет, начинается ли команда с безопасной read-only утилиты."""
    first = re.split(r"[|;&]", cmd)[0].strip()
    first_word = first.split()[0] if first.split() else ""
    return first_word in SAFE_COMMANDS


def main():
    if len(sys.argv) < 2:
        print("Использование:")
        print("  ai найди файлы больше 100мб")
        print("  ai --explain tar -xzf archive.tar.gz")
        sys.exit(1)

    # Режим --explain: разбор чужой команды
    explain_mode = sys.argv[1] in ("--explain", "-e")
    if explain_mode:
        if len(sys.argv) < 3:
            print("Использование: ai --explain команда")
            sys.exit(1)
        question = " ".join(sys.argv[2:])
        result = ask(question, SYSTEM_EXPLAIN)
        print(f"\n{result}\n")
        log_entry(f"[explain] {question}", result[:80])
        return

    question = " ".join(sys.argv[1:])
    cmd = ask(question, SYSTEM_CMD)

    # Убираем обратные кавычки, если модель всё-таки обернула
    cmd = re.sub(r"^```\w*\n?", "", cmd)
    cmd = re.sub(r"\n?```$", "", cmd)
    cmd = cmd.strip()

    log_entry(question, cmd)

    # Блеклист — блокируем опасное
    if is_dangerous(cmd):
        print(f"\n  \033[1;31m⚠  ОПАСНАЯ КОМАНДА: {cmd}\033[0m")
        print("  Заблокировано блеклистом.\n")
        return

    # Безопасные команды — выполняем сразу (зелёная стрелка)
    if is_safe(cmd):
        print(f"\n  \033[1;32m➜  {cmd}\033[0m\n")
        os.system(cmd)
    else:
        # Остальное — спрашиваем подтверждение (жёлтая стрелка)
        print(f"\n  \033[1;33m➜  {cmd}\033[0m\n")
        try:
            answer = input("Выполнить? [y/N] ").strip().lower()
        except (EOFError, KeyboardInterrupt):
            print()
            return
        if answer in ("y", "д"):
            os.system(cmd)


if __name__ == "__main__":
    main()
