#!/usr/bin/env bash
# SoloYolo Vibecoder Template — PreCompact hook (memory rescue).
#
# Срабатывает ПЕРЕД авто-сжатием контекста. Дыра без него: если контекст сжимается
# в середине сессии, L2/lessons ещё не обновлены — решения и "почему" теряются молча.
# Это исполнение принципа №9 (Continuity): спасаем непрерывность ДО потери.
#
# Делает два дела:
#   (a) инжектит детерминированное состояние (фаза/ветка/правки/коммиты) в контекст сжатия;
#   (b) даёт summarizer'у явную директиву сохранить решения / next actions / override'ы.
# Не блокирует. stdout уходит в процесс компакта. Никаких записей в файлы (read-only).
set -uo pipefail

script_dir="$(cd "$(dirname "$0")" && pwd)"
cd "${script_dir}/../.." 2>/dev/null || exit 0

plan=""
for p in PLAN.md docs/PLAN.md; do [ -f "$p" ] && { plan="$p"; break; }; done

echo "=== PRECOMPACT RESCUE (SoloYolo) — сохрани это при сжатии ==="

if [ -n "$plan" ]; then
  grep -m1 -E -- '^[[:space:]]*🟡' "$plan" 2>/dev/null | sed 's/^[[:space:]]*/Фаза: /' || true
fi

if git rev-parse --is-inside-work-tree >/dev/null 2>&1; then
  echo "Ветка: $(git branch --show-current 2>/dev/null || echo '(detached)')"
  uc="$(git status --short 2>/dev/null || true)"
  if [ -n "$uc" ]; then
    echo "Незакоммиченное (НЕ потеряй контекст этих правок):"
    printf '%s\n' "$uc" | sed 's/^/  /'
  fi
  recent="$(git log --oneline -5 2>/dev/null || true)"
  if [ -n "$recent" ]; then
    echo "Последние коммиты:"
    printf '%s\n' "$recent" | sed 's/^/  /'
  fi
fi

cat <<'EOF'
ДИРЕКТИВА summarizer'у — в summary ОБЯЗАТЕЛЬНО сохрани:
  • принятые в этой сессии решения и ПОЧЕМУ (иначе будут передоговорены заново);
  • next actions / WIP, которые ещё не закоммичены;
  • любой override RISKS-правил и его причину.
После сжатия первым действием дозапиши их в docs/memory/recent-sessions.md.
=== END PRECOMPACT RESCUE ===
EOF
exit 0
