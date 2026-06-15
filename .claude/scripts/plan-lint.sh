#!/usr/bin/env bash
# SoloYolo PREMIUM — PLAN-линтер (PostToolUse). На маркере 🟡 держатся 4 скрипта
# коробки (session-start, session-state, statusline, precompact). Задвоенный или
# потерянный маркер ослепляет весь harness МОЛЧА — этот хук ловит порчу сразу
# после правки PLAN.md и просит починить.
#
# Контракт Claude Code: PostToolUse exit 2 = stderr уходит модели как фидбек.
set -uo pipefail

script_dir="$(cd "$(dirname "$0")" 2>/dev/null && pwd)" || exit 0
# shellcheck source=lib/tier.sh
. "${script_dir}/lib/tier.sh" 2>/dev/null || exit 0
soloyolo_is_premium || exit 0     # basic — молчим

cd "${script_dir}/../.." 2>/dev/null || exit 0
payload="$(cat)"

# Реагируем только на правку PLAN.md.
file_path="$(soloyolo_json_str "$payload" '.tool_input.file_path' 'file_path')"
printf '%s' "$file_path" | grep -qE '(^|/)PLAN\.md$' || exit 0

plan=""
for p in PLAN.md docs/PLAN.md; do [ -f "$p" ] && { plan="$p"; break; }; done
[ -z "$plan" ] && exit 0

# Инвариант: ровно одна строка-маркер фазы (🟡 в начале строки).
# grep -c на одиночном файле всегда печатает число (и exit 1 при 0 совпадений) —
# поэтому БЕЗ `|| echo 0`, иначе склеилось бы "0\n0" и ушло в неверную ветку.
count="$(grep -cE -- '^[[:space:]]*🟡' "$plan" 2>/dev/null)"; count="${count:-0}"
[ "$count" = "1" ] && exit 0

{
  if [ "$count" = "0" ]; then
    echo "🛑 SoloYolo PLAN-линтер: в ${plan} ПОТЕРЯН маркер 🟡 текущей фазы."
    echo "   Без него session-start / statusline / session-state / precompact слепнут."
    echo "   Поставь 🟡 ровно на одной строке текущей фазы."
  else
    echo "🛑 SoloYolo PLAN-линтер: в ${plan} НЕСКОЛЬКО маркеров 🟡 (${count}) — фаза неоднозначна."
    echo "   Должен быть ровно один. Убери лишние, оставь 🟡 на текущей фазе."
  fi
} >&2
exit 2
