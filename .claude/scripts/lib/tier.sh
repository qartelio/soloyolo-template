#!/usr/bin/env bash
# SoloYolo — общий хелпер тира. Источник его НЕ запускают напрямую; его `source`'ят
# премиум-скрипты, чтобы одной проверкой решить «работать или промолчать».
#
# Приоритет источника: переменная окружения SOLOYOLO_TIER > .claude/soloyolo.conf > basic.
# Путь к conf вычисляется от расположения ЭТОГО файла (не от cwd), чтобы работать
# из любого хук-каталога. Никаких побочных эффектов, только определение функции.

# Возврат: 0 (success) если премиум, иначе 1. Использование: `soloyolo_is_premium || exit 0`.
soloyolo_is_premium() {
  local tier="${SOLOYOLO_TIER:-}"
  if [ -z "$tier" ]; then
    local lib_dir conf
    lib_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" 2>/dev/null && pwd)" || lib_dir=""
    conf="${lib_dir}/../../soloyolo.conf"   # lib → scripts → .claude/soloyolo.conf
    if [ -f "$conf" ]; then
      tier="$(grep -m1 -E '^[[:space:]]*SOLOYOLO_TIER=' "$conf" 2>/dev/null \
        | sed -E 's/^[[:space:]]*SOLOYOLO_TIER=[[:space:]]*"?([A-Za-z]+)"?.*/\1/')"
    fi
  fi
  [ "$tier" = "premium" ]
}

# Извлечь строковое поле JSON из payload хука. С jq (точно, со scope на нужный
# путь) если он есть; иначе grep-эвристика как в guard.sh. Это закрывает обман
# парсинга (экранированные кавычки, лишние "file_path" в content payload'а).
# $1 = payload, $2 = jq-путь (напр. '.tool_input.file_path'), $3 = grep-ключ (напр. 'file_path').
soloyolo_json_str() {
  local payload="$1" jqpath="$2" key="$3" v=""
  if command -v jq >/dev/null 2>&1; then
    v="$(printf '%s' "$payload" | jq -r "${jqpath} // empty" 2>/dev/null)" || v=""
  fi
  if [ -z "$v" ]; then
    v="$(printf '%s' "$payload" | grep -oE "\"${key}\"[[:space:]]*:[[:space:]]*\"[^\"]*\"" | head -n1 | sed -E 's/.*:[[:space:]]*"(.*)"$/\1/')"
  fi
  printf '%s' "$v"
}
