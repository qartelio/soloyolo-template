#!/usr/bin/env bash
# SoloYolo Vibecoder Template — Stop hook (session-state).
# Выводит РЕАЛЬНОЕ состояние проекта + forcing-function чек-лист закрытия.
# Правило: вывод включается в closing message ДОСЛОВНО, не пересказывается.
# Не блокирует — только показывает (строгость по умолчанию: reminder, не block).
set -uo pipefail

script_dir="$(cd "$(dirname "$0")" && pwd)"
cd "${script_dir}/../.." 2>/dev/null || exit 0

plan=""
for p in PLAN.md docs/PLAN.md; do
  [ -f "$p" ] && { plan="$p"; break; }
done

echo "=============================================="
echo "  SoloYolo — SESSION STATE (факты, не память)"
echo "=============================================="
echo "When:   $(date +'%Y-%m-%d %H:%M %Z')"

if git rev-parse --is-inside-work-tree >/dev/null 2>&1; then
  echo "Branch: $(git branch --show-current 2>/dev/null || echo '(detached)')"
else
  echo "Branch: (no git yet)"
fi
echo

# --- PREMIUM: дисциплина (streak + здоровье harness'а) ---
if . "${script_dir}/lib/tier.sh" 2>/dev/null && soloyolo_is_premium; then
  if git rev-parse --is-inside-work-tree >/dev/null 2>&1; then
    . "${script_dir}/lib/discipline.sh" 2>/dev/null || true
    streak="$(soloyolo_streak_days 2>/dev/null || echo 0)"
    echo "--- 🔥 Дисциплина (premium) ---"
    if [ "${streak:-0}" -gt 0 ] 2>/dev/null; then
      echo "  🔥 Streak: ${streak} раб. дн. подряд с handoff'ом — не разрывай сегодня."
    else
      echo "  🔥 Streak: 0 — закрой сессию handoff'ом, начни серию."
    fi
    echo "  Здоровье harness: $(soloyolo_health_emoji 2>/dev/null || true)"
    echo
  fi
fi

# --- Текущая фаза ---
echo "--- Текущая фаза ---"
if [ -n "$plan" ]; then
  grep -m1 -E -- '^[[:space:]]*🟡' "$plan" | sed 's/^[[:space:]]*/  /' || echo "  (🟡 маркер не найден)"
else
  echo "  (PLAN не найден)"
fi
echo

# --- Git state ---
if git rev-parse --is-inside-work-tree >/dev/null 2>&1; then
  echo "--- Git state ---"
  uncommitted="$(git status --short 2>/dev/null || echo '')"
  if [ -z "$uncommitted" ]; then
    echo "  Uncommitted: (clean)"
  else
    printf '%s\n' "$uncommitted" | sed 's/^/  /'
  fi
  unpushed="$(git log @{u}..HEAD --oneline 2>/dev/null || echo '')"
  [ -n "$unpushed" ] && { echo "  Unpushed:"; printf '%s\n' "$unpushed" | sed 's/^/    /'; }
  echo

  # --- PLAN.md freshness (только если PLAN уже закоммичен) ---
  plan_sha=""
  [ -n "$plan" ] && plan_sha="$(git log -1 --format='%H' -- "$plan" 2>/dev/null || echo '')"
  if [ -n "$plan_sha" ]; then
    last_plan_commit="$(git log -1 --format='%h %ad' --date=short -- "$plan" 2>/dev/null || echo '')"
    commits_since="$(git rev-list --count "${plan_sha}..HEAD" 2>/dev/null || echo 0)"
    echo "--- PLAN freshness ---"
    echo "  Последнее изменение ${plan}: ${last_plan_commit:-(нет)}"
    if [[ "$commits_since" =~ ^[0-9]+$ ]] && [ "$commits_since" -gt 5 ]; then
      echo "  ⚠ ${commits_since} коммит(ов) после последнего ${plan} — тикнуть чекбокс?"
    fi
    echo
  fi
fi

# --- Forcing-function: чек-лист закрытия ---
echo "--- ⚠ ЧЕК-ЛИСТ ЗАКРЫТИЯ (пройди КАЖДЫЙ пункт явно) ---"
echo "  [ ] PLAN — тикнуть чекбокс / сдвинуть 🟡, если progress изменился?"
echo "  [ ] ADR — было нетривиальное решение? → docs/decisions/NNN-<slug>.md"
echo "  [ ] memory — дописать docs/memory/recent-sessions.md?"
echo "  [ ] handoff — создать docs/sessions/<YYYY-MM-DD>-<тема>.md?"
echo "  Правило: пункт нельзя молча пропустить — по каждому либо 'сделал',"
echo "           либо явно 'не нужно, потому что …'."
echo "=============================================="
