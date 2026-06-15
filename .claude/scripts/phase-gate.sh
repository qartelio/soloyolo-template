#!/usr/bin/env bash
# SoloYolo PREMIUM — Phase-gate (PreToolUse). Детерминированный R1: в фазе 0.x
# (Business Analysis / Tech Architecture) код ещё не пишут — сначала PRD и ADR.
# Базовая версия лишь предупреждает текстом CLAUDE.md; премиум блокирует физически.
#
# Блок РОВНО ОДИН раз за сессию (потом пропускает — это nudge, не тюрьма).
# Контракт Claude Code: exit 2 = заблокировать (stderr → модели), exit 0 = пропустить.
set -uo pipefail

script_dir="$(cd "$(dirname "$0")" 2>/dev/null && pwd)" || exit 0
# shellcheck source=lib/tier.sh
. "${script_dir}/lib/tier.sh" 2>/dev/null || exit 0
soloyolo_is_premium || exit 0     # basic — молчим

cd "${script_dir}/../.." 2>/dev/null || exit 0
payload="$(cat)"

# Только Write/Edit. Bash-команды фазу не нарушают так очевидно — не трогаем.
tool_name="$(soloyolo_json_str "$payload" '.tool_name' 'tool_name')"
{ [ "$tool_name" = "Write" ] || [ "$tool_name" = "Edit" ]; } || exit 0

# Фаза из PLAN. Гейт активен только в Phase 0.x.
plan=""
for p in PLAN.md docs/PLAN.md; do [ -f "$p" ] && { plan="$p"; break; }; done
[ -z "$plan" ] && exit 0
phase="$(grep -m1 -E -- '^[[:space:]]*🟡' "$plan" 2>/dev/null | grep -oE 'Phase[[:space:]]*[0-9]+(\.[0-9]+)?' | head -1)"
printf '%s' "$phase" | grep -qE 'Phase[[:space:]]*0(\.|$| )' || exit 0   # не 0.x — пропускаем

# Цель правки. Доки/конфиг harness'а разрешены; код — нет.
file_path="$(soloyolo_json_str "$payload" '.tool_input.file_path' 'file_path')"
[ -z "$file_path" ] && exit 0
case "$file_path" in
  *.md|*/docs/*|docs/*|*/.claude/*|.claude/*|*.gitignore|*.gitkeep) exit 0 ;;  # легально в 0.x
esac

# Loop-safety: один блок за сессию. Маркер по session_id в gitignored .claude/local/.
session_id="$(soloyolo_json_str "$payload" '.session_id' 'session_id')"
# Санитайзинг: session_id идёт в путь файла-маркера → выкидываем всё, кроме
# [A-Za-z0-9_-], чтобы исключить path traversal (`/`, `..`).
session_id="$(printf '%s' "$session_id" | tr -cd 'A-Za-z0-9_-')"
[ -z "$session_id" ] && session_id="nosession"
ack=".claude/local/phase-gate-ack-${session_id}"
[ -f "$ack" ] && exit 0
mkdir -p .claude/local 2>/dev/null || true
: > "$ack" 2>/dev/null || true

{
  echo "🛑 SoloYolo phase-gate (premium): ты в ${phase}, а правишь код-файл (${file_path})."
  echo "   В фазе 0.x сначала фиксируют ЧТО строим (PRD → docs/decisions/000-product-scope.md),"
  echo "   потом КАК (ADR → 001-initial-architecture.md). Код — с Phase 1 (Foundation)."
  echo "   Это правило R1: преждевременный код переписывается в 5–10× времени экономии."
  echo
  echo "   Осознанно? Повтори то же действие — этот блок срабатывает один раз за сессию."
} >&2
exit 2
