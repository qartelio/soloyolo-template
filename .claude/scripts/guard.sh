#!/usr/bin/env bash
# SoloYolo Vibecoder Template — PreToolUse guard. ТОЛЬКО Hard-stop'ы (RISKS: R8 secrets, R4 force-push).
#
# Читает JSON вызова инструмента со stdin и ищет узкий набор паттернов,
# которые практически никогда не дают ложных срабатываний. Намеренно НЕ пытается
# ловить всё — это не замена gitleaks/pre-commit, а последний барьер на границе.
#
# Контракт Claude Code: exit 2 = заблокировать инструмент (stderr уходит модели),
# exit 0 = пропустить. Никаких других побочных эффектов.
#
# ⚠️ ДВЕ КОПИИ: этот файл и templates/SoloYolo/.claude/scripts/guard.sh должны
# совпадать построчно, КРОМЕ строки 2 (заголовок). Расхождение ловит CI
# (.github/workflows/guard-sync.yml). При правке — менять обе копии.
set -uo pipefail

# Работаем из корня репо независимо от CWD хука: иначе определение git-ветки
# ниже смотрит на чужой каталог. (Привязка самого хука — через $CLAUDE_PROJECT_DIR
# в settings.json, см. там.)
script_dir="$(cd "$(dirname "$0")" 2>/dev/null && pwd)" || script_dir=""
if [ -n "$script_dir" ]; then cd "$script_dir/../.." 2>/dev/null || true; fi

payload="$(cat)"

block() {
  echo "🚨 SoloYolo guard заблокировал действие (Hard-stop): $1" >&2
  echo "   Осознанно? Выполни вручную вне агента и оформи ADR (см. docs/RISKS.md R4/R8)." >&2
  exit 2
}

# Имя инструмента. Git-паттерны применяем ТОЛЬКО к Bash-вызовам: содержимое
# Write/Edit (доки методики, уроки) легально цитирует опасные команды текстом —
# раньше это давало ложные hard-stop'ы на запись документации.
# Если распарсить не удалось — считаем Bash (fail-closed).
tool_name="$(printf '%s' "$payload" | grep -oE '"tool_name"[[:space:]]*:[[:space:]]*"[A-Za-z_-]+"' | head -n1 | sed -E 's/.*"([A-Za-z_-]+)"$/\1/')"
[ -z "$tool_name" ] && tool_name="Bash"

# Префикс git-команды: допускает глобальные флаги перед под-командой, в т.ч.
# `-C <dir>` (агент из чужого CWD) и `-c key=val` (двусловный флаг конфига),
# чтобы их нельзя было использовать как обход.
GIT_ADD='git +(-C +[^ "]+ +|-c +[^ "]+ +|-[A-Za-z0-9=./_-]+ +)*add'
GIT_PUSH='git +(-C +[^ "]+ +|-c +[^ "]+ +|-[A-Za-z0-9=./_-]+ +)*push'

# --- R8: секреты в содержимом (любой инструмент) ---
printf '%s' "$payload" | grep -qE -- '-----BEGIN [A-Z ]*PRIVATE KEY-----' \
  && block "приватный ключ в содержимом (R8)"
printf '%s' "$payload" | grep -qE -- 'AKIA[0-9A-Z]{16}' \
  && block "AWS access key в содержимом (R8)"

# --- R8: секретный файл как цель Write/Edit ---
if [ "$tool_name" = "Write" ] || [ "$tool_name" = "Edit" ]; then
  printf '%s' "$payload" | grep -oE '"file_path"[[:space:]]*:[[:space:]]*"[^"]*"' | head -n1 \
    | grep -qE -- '(\.env|\.envrc|\.env\.(local|prod|production|staging|dev|development)|id_rsa|\.pem|credentials\.json|service-account\.json)"$' \
    && block "запись в секретный файл (R8)"
fi

# --- R8: git-add секретного файла (только Bash) ---
# .env блокируем, но НЕ .env.example/.env.sample; id_rsa — но НЕ id_rsa.pub.
# git-commit намеренно не матчим: сообщение -m "..." с упоминанием .env давало
# ложные hard-stop'ы, а незатреканный секрет не попадёт в коммит без git-add.
if [ "$tool_name" = "Bash" ]; then
  # окно поиска — внутри одной команды (до |/;/&): упоминание секретного имени
  # в сообщении коммита после && — не аргумент git-add
  printf '%s' "$payload" | grep -qE -- "$GIT_ADD"'[^|;&]*(\.env([[:space:]"\\]|$)|\.envrc([[:space:]"\\]|$)|\.env\.(local|prod|production|staging|dev|development)|id_rsa([[:space:]"\\]|$)|\.pem([[:space:]",;\\]|$)|credentials\.json|service-account\.json)' \
    && block "git-add секретного файла (.env/.envrc/.pem/id_rsa/credentials.json/service-account.json) (R8)"
fi

# --- R4: защита main/master от перезаписи и удаления (feature-ветка РАЗРЕШЕНА) ---
# Три деструктивные формы по main/master ловим как Hard-stop:
#   (1) форс-пуш флагом:   git push --force / -f      (НЕ --force-with-lease — safe)
#   (2) форс-пуш рефспеком: git push origin +main      (+ = форс БЕЗ флага)
#   (3) удаление ветки:     git push origin :main      (пустой src = delete remote)
# Форс-пуш в feature-ветку остаётся разрешён (R4 — safe-альтернатива при rebase).
if [ "$tool_name" = "Bash" ]; then
  cur_branch="$(git branch --show-current 2>/dev/null || echo '')"
  on_main=0
  { [ "$cur_branch" = "main" ] || [ "$cur_branch" = "master" ]; } && on_main=1

  # main/master как ЦЕЛЬ рефспека. Граница слева ([+:/] или пробел/кавычка)
  # не даёт matchить main внутри имени feature-ветки (`+feature-main` — ок).
  TGT_MAIN='([^"|;&]*[[:space:]:/'"'"'"])?(main|master)([[:space:]"'"'"']|$)'

  if printf '%s' "$payload" | grep -qE -- "$GIT_PUSH"'[^"|;&]*[[:space:]]\+'"$TGT_MAIN"; then
    # (2) форс рефспеком: токен с ведущим + и целью main/master
    block "форс-пуш рефспеком (+) в main/master (R4)"
  elif printf '%s' "$payload" | grep -qE -- "$GIT_PUSH"'[^"|;&]*[[:space:]]:'"$TGT_MAIN"; then
    # (3) удаление main/master: push с пустым src (ведущее двоеточие)
    block "удаление ветки main/master через push (R4)"
  elif printf '%s' "$payload" | grep -qE -- "$GIT_PUSH"'[^"|;&]*(--force([^-]|$)| -f([[:space:]"]|$))'; then
    # (1) форс флагом --force/-f — блок только если цель main/master
    if printf '%s' "$payload" | grep -qE -- "$GIT_PUSH"'[^"|;&]*[[:space:]:'"'"'"](main|master)([[:space:]"'"'"']|$)'; then
      block "форс-пуш в main/master (R4)"
    elif [ "$on_main" = "1" ] && printf '%s' "$payload" | grep -qE -- "$GIT_PUSH"'[^"|;&]*[[:space:]:]HEAD([[:space:]"]|$)'; then
      # push HEAD при текущей ветке main/master = push в main/master
      block "форс-пуш HEAD в main/master (R4)"
    elif [ "$on_main" = "1" ]; then
      # push без явной ветки → идёт в текущую (main/master). Явная ветка = два
      # подряд НЕ-флаговых аргумента после push (флаги -x/--x не считаются веткой).
      if ! printf '%s' "$payload" | grep -qE -- "$GIT_PUSH"'[^"|;&]*[[:space:]][A-Za-z0-9._/][A-Za-z0-9._/-]*[[:space:]]+[A-Za-z0-9._/][A-Za-z0-9._/-]*([[:space:]"]|$)'; then
        block "форс-пуш в main/master (текущая ветка) (R4)"
      fi
    fi
    # иначе — форс-пуш в feature-ветку, пропускаем (R4 разрешает как safe-альтернативу)
  fi
fi

exit 0
