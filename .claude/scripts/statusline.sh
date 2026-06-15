#!/usr/bin/env bash
# SoloYolo Vibecoder Template — statusLine. Делает дисциплину видимой:
# 🟡 фаза + git-ветка одним взглядом, чтобы не забыть, где ты по PLAN.
#
# Намеренно НЕ читает stdin: Claude Code запускает statusLine из корня проекта
# (как и остальные хуки с относительным путём), а чтение stdin через `cat` могло бы
# зависнуть и заморозить статус-бар. Корень берём через git, фазу — как номер
# (без локале-зависимого разбора описания фазы). Grep-only, без jq.
set -uo pipefail

# script_dir вычисляем ДО cd: после смены каталога относительный $0 «уедет»
# и путь к lib/ сломается (премиум-суффикс молча пропал бы).
script_dir="$(cd "$(dirname "$0")" 2>/dev/null && pwd)" || script_dir=""

# Корень репо — надёжнее, чем полагаться на cwd. Если не git — остаёмся где есть.
root="$(git rev-parse --show-toplevel 2>/dev/null || echo '')"
[ -n "$root" ] && cd "$root" 2>/dev/null || true

# Фаза из PLAN (🟡 marker в начале строки — как в session-state.sh; номер фазы).
phase=""
for p in PLAN.md docs/PLAN.md; do
  if [ -f "$p" ]; then
    phase="$(grep -m1 -E -- '^[[:space:]]*🟡' "$p" 2>/dev/null | grep -oE 'Phase[[:space:]]*[0-9]+(\.[0-9]+)?' | head -1)"
    break
  fi
done
[ -z "$phase" ] && phase="no-PLAN"

# Git-ветка.
branch="$(git branch --show-current 2>/dev/null || echo '')"
[ -n "$branch" ] && branch="  ⎇ ${branch}"

# --- PREMIUM-суффикс: незакоммиченное + handoff-сегодня + здоровье. ---
# Дёшево (git status + ls), без чтения stdin — статус-бар не зависнет.
premium=""
if [ -n "$script_dir" ] && . "${script_dir}/lib/tier.sh" 2>/dev/null && soloyolo_is_premium \
   && git rev-parse --is-inside-work-tree >/dev/null 2>&1; then
  . "${script_dir}/lib/discipline.sh" 2>/dev/null || true
  n="$(soloyolo_uncommitted_count 2>/dev/null || echo 0)"   # один git status на рефреш
  [ "$n" -gt 0 ] 2>/dev/null && premium="${premium}  ⚠${n}"
  if ls docs/sessions/"$(date +%F)"-*.md >/dev/null 2>&1; then premium="${premium}  📝✓"; else premium="${premium}  📝✗"; fi
  premium="${premium}  $(soloyolo_health_emoji "$n" 2>/dev/null || true)"
fi

printf '🟡 %s%s%s' "$phase" "$branch" "$premium"
