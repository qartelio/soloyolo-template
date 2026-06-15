#!/usr/bin/env bash
# SoloYolo Vibecoder Template — Stop gate (soft-block, loop-safe).
#
# Блокирует закрытие сессии РОВНО ОДИН раз, если в сессии была работа,
# но handoff-файл на сегодня не создан. Handoff — единственная память ИИ между
# сессиями; без него следующий старт идёт "с белого листа".
#
# Остальные пункты (PLAN-чекбокс / ADR / recent-sessions) НЕ блокируем — они требуют
# суждения, которое хук вынести не может. Их печатает session-state.sh как напоминание.
#
# Контракт Claude Code: exit 2 = не дать закрыть (stderr уходит модели как причина);
# exit 0 = пропустить. Никаких других побочных эффектов.
set -uo pipefail

input="$(cat)"

# --- Loop-safety #1: если это уже продолжение после Stop-хука — не блокируем снова. ---
printf '%s' "$input" | grep -qE '"stop_hook_active"[[:space:]]*:[[:space:]]*true' && exit 0

script_dir="$(cd "$(dirname "$0")" && pwd)"
cd "${script_dir}/../.." 2>/dev/null || exit 0

# Без git не можем судить, "была ли работа" — fail-open.
git rev-parse --is-inside-work-tree >/dev/null 2>&1 || exit 0

# --- Была ли работа: незакоммиченные правки ИЛИ коммиты за сегодня. ---
work=""
[ -n "$(git status --short 2>/dev/null || true)" ] && work="yes"
[ -z "$work" ] && [ -n "$(git log --since=midnight --oneline 2>/dev/null || true)" ] && work="yes"
[ -z "$work" ] && exit 0   # тривиальная сессия без изменений — фиксировать нечего

# --- Loop-safety #2: handoff на сегодня уже есть → пропускаем. ---
today="$(date +%F)"
if ls docs/sessions/"${today}"-*.md >/dev/null 2>&1; then
  exit 0
fi

# --- Работа была, handoff на сегодня нет → soft-block (один раз). ---
{
  echo "🛑 SoloYolo Stop-gate: в сессии есть изменения, но handoff на сегодня не создан."
  echo "   Файл: docs/sessions/${today}-<тема>.md — единственная память ИИ между сессиями."
  echo "   Без него следующий старт будет 'с белого листа'."
  echo "   Создай его (Scope / Done / Not done / Decisions / Next), затем закрывай сессию."
  echo "   Заодно пройди чек-лист выше: PLAN-чекбокс, ADR-кандидат, recent-sessions."
} >&2
exit 2
