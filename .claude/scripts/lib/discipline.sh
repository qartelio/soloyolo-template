#!/usr/bin/env bash
# SoloYolo PREMIUM — метрики дисциплины (streak + здоровье harness'а).
# Источят statusline.sh (здоровье — дёшево) и session-state.sh (streak — раз за сессию).
# Только определения функций, без побочных эффектов. Вызывать из корня репо.

# Незакоммиченных файлов (число). Не-git / ошибка → 0.
soloyolo_uncommitted_count() {
  local n
  n="$(git status --short 2>/dev/null | wc -l | tr -d ' ')"
  case "$n" in (''|*[!0-9]*) n=0 ;; esac
  printf '%s' "$n"
}

# Здоровье одним emoji (дёшево, без сканирования git log):
#   😀 чисто / handoff на сегодня уже есть · 😐 есть незакоммиченное · 🤒 много (>5).
# $1 (опц.) — уже посчитанное число незакоммиченных (чтобы не звать git status дважды).
soloyolo_health_emoji() {
  local n today; n="${1:-$(soloyolo_uncommitted_count)}"; today="$(date +%F)"
  if [ "$n" -eq 0 ]; then printf '😀'
  elif ls docs/sessions/"${today}"-*.md >/dev/null 2>&1; then printf '😀'
  elif [ "$n" -le 5 ]; then printf '😐'
  else printf '🤒'; fi
}

# Streak — сколько РАБОЧИХ дней подряд (с коммитами) закрыты handoff'ом, считая
# от самого свежего прошлого дня. Сегодня пропускаем: handoff ещё может не быть.
soloyolo_streak_days() {
  local streak=0 d today; today="$(date +%F)"
  while IFS= read -r d; do
    [ -z "$d" ] && continue
    [ "$d" = "$today" ] && continue
    if ls docs/sessions/"${d}"-*.md >/dev/null 2>&1; then
      streak=$((streak + 1))
    else
      break
    fi
  done < <(git log --format=%cd --date=short 2>/dev/null | awk '!seen[$0]++')
  printf '%s' "$streak"
}
