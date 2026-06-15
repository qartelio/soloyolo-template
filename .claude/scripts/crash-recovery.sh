#!/usr/bin/env bash
# SoloYolo PREMIUM — Crash-recovery (SessionStart). Если прошлая рабочая сессия
# закрылась без handoff (краш, force-quit, разряженный ноут), следующий старт идёт
# "с белого листа" — и новичок даже не знает, что потерял контекст. Этот хук
# замечает «последний день с коммитами не имеет handoff» и предлагает реконструкцию.
#
# Не блокирует. stdout попадает в контекст. Молчит, если всё в порядке.
set -uo pipefail

script_dir="$(cd "$(dirname "$0")" 2>/dev/null && pwd)" || exit 0
# shellcheck source=lib/tier.sh
. "${script_dir}/lib/tier.sh" 2>/dev/null || exit 0
soloyolo_is_premium || exit 0     # basic — молчим

cd "${script_dir}/../.." 2>/dev/null || exit 0
git rev-parse --is-inside-work-tree >/dev/null 2>&1 || exit 0

last_date="$(git log -1 --format=%cd --date=short 2>/dev/null || echo '')"
[ -z "$last_date" ] && exit 0                       # коммитов ещё нет
today="$(date +%F)"
[ "$last_date" = "$today" ] && exit 0               # работали сегодня — не краш

# Есть ли handoff за день последних коммитов?
ls docs/sessions/"${last_date}"-*.md >/dev/null 2>&1 && exit 0

echo "=== ⚠ SoloYolo crash-recovery (premium) ==="
echo "Последние коммиты — ${last_date}, но handoff за этот день НЕ найден."
echo "Похоже, прошлая сессия закрылась без записи памяти. Реконструируй контекст из:"
git log --since="${last_date} 00:00" --until="${last_date} 23:59" --oneline 2>/dev/null | sed 's/^/  /'
echo "Затем создай docs/sessions/${last_date}-recovered.md, чтобы дыра не повторялась."
echo "=== END crash-recovery ==="
exit 0
