#!/usr/bin/env bash
# SoloYolo Vibecoder Template — SessionStart hook. Детерминированно грузит контекст фазы
# В НАЧАЛЕ сессии, чтобы агент физически не стартовал "вслепую" (cold-start).
# stdout попадает в контекст. Не блокирует, не падает — на пустом/не-git проекте молчит.
set -uo pipefail

script_dir="$(cd "$(dirname "$0")" && pwd)"
cd "${script_dir}/../.." 2>/dev/null || exit 0

# PLAN может лежать в PLAN.md (этот шаблон) или docs/PLAN.md.
plan=""
for p in PLAN.md docs/PLAN.md; do
  [ -f "$p" ] && { plan="$p"; break; }
done

echo "=== SESSION START CONTEXT (загружено хуком, не выдумано) ==="

if [ -n "$plan" ]; then
  echo "## Текущая фаза (${plan} 🟡)"
  grep -m1 -E -- '^[[:space:]]*🟡' "$plan" | sed 's/^[[:space:]]*//' || echo "  (🟡 маркер не найден)"
else
  echo "## PLAN не найден — это R1 (premature work без плана)."
fi

latest_handoff="$(ls -1 docs/sessions/2*-*.md 2>/dev/null | sort | tail -1 || true)"
if [ -n "${latest_handoff:-}" ]; then
  echo
  echo "## Последний handoff: ${latest_handoff} (первые 40 строк)"
  sed -n '1,40p' "$latest_handoff"
fi

if [ -f docs/memory/project-facts.md ]; then
  echo
  echo "## L1 — docs/memory/project-facts.md"
  cat docs/memory/project-facts.md
fi

echo "=== END SESSION START CONTEXT ==="
exit 0
