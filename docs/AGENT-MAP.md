# Agent Usage Map

> Говорит Claude, КАКОГО агента использовать для КАКОЙ задачи на КАКОЙ фазе.
> Читается вместе с `PLAN.md` — знать, что разрешено прямо сейчас (маркер `🟡`).
> Агенты запускаются через Claude Code из `.claude/agents/`. **Обязателен к прочтению перед запуском любого агента.**

В коробке 5 агентов: `business-analyst`, `architect`, `planner`, `code-reviewer`, `tech-scout`.
Не выдумывай агентов, которых нет в `.claude/agents/`. Если задачи под них нет — сделай сам или спроси.

---

## By Phase (что разрешено когда)

### Phase 0.1: Business Analysis
- ✅ `business-analyst` — **primary**: превратить идею в PRD (`docs/decisions/000-product-scope.md`), отрезать лишнее
- ✅ `tech-scout` — публичный апдейт «начал проект» (по желанию)
- ❌ `architect`, `planner`, `code-reviewer` — **PRD ещё нет, стек не выбран, кода нет**

### Phase 0.2: Tech Architecture
- ✅ `architect` — **primary**: предложить 2-3 варианта стека, зафиксировать ADR, сгенерировать задачи Фаз 1-3
- ✅ `planner` — разбить «реализовать X» на шаги после выбора стека
- ✅ `tech-scout` — пост про выбор стека (по желанию)
- ❌ `code-reviewer` — **кода всё ещё нет**

### Phase 1: Foundation
- ✅ `planner` — разбить задачи инфраструктуры на шаги
- ✅ `code-reviewer` — review каждого нетривиального коммита (>20 строк)
- ✅ `architect` — если по ходу всплывает новое архитектурное решение → ADR
- ✅ `tech-scout` — апдейты о прогрессе

### Phase 2: MVP
- ✅ `planner` — план по фичам из PRD
- ✅ `code-reviewer` — **primary**: каждая фича проходит review
- ✅ `architect` — только при изменении core-поведения системы
- ✅ `tech-scout` — анонс киллер-фич

### Phase 3: Polish
- ✅ All agents (по task type ниже)
- ✅ `code-reviewer` — финальный проход перед релизом
- ✅ `tech-scout` — launch-серия постов

---

## By Task Type

| Task | Pipeline |
|---|---|
| Сформулировать PRD / скоуп | `business-analyst` → `docs/decisions/000-product-scope.md` |
| Выбрать стек / ADR | `architect` → `docs/decisions/NNN-*.md` |
| Спланировать фичу / рефактор | `planner` → шаги-чеклист |
| Написать фичу | `planner` → implement → `code-reviewer` |
| Фикс бага | reproduce → fix → `code-reviewer` |
| Архитектурное решение | `architect` → ADR |
| Пост / публичный апдейт | `tech-scout` → ready-to-copy текст |
| Research-пасс | `Explore` (internal) |

---

## By File Type

| File pattern | Reviewer agent |
|---|---|
| `docs/decisions/**` (ADR) | автор → `code-reviewer` перед merge |
| `docs/**` (методика, память) | `code-reviewer` (sanity) |
| Код (любой язык) | `code-reviewer`; security-чувствительное (auth/secrets/input) — ручная проверка обязательна |
| `.claude/agents/**` | `code-reviewer` |
| `.claude/scripts/**` | `code-reviewer` + ручная проверка побочных эффектов |

---

## Mandatory Pre-Commit Gates

1. Код прошёл `code-reviewer` (если >20 строк или security-чувствительный)
2. Нет хардкода секретов (R8 — Hard-stop)
3. Изменение трассируется к текущей фазе `PLAN.md` (нет work из будущих фаз)
4. Ручной diff-review owner'ом

---

## Parallel Agent Rules

- ✅ **Parallel** — когда агенты работают на разных файлах и независимых задачах
- ❌ **Sequential обязательно** — когда:
  - Два агента меняют один файл
  - Есть зависимость (research до ADR, план до кода, код до review)
  - Одна Claude-сессия без worktrees

---

## Когда Map не покрывает твою задачу

1. Спроси Claude: «Какой из 5 агентов лучше для [описание]?»
2. Claude предлагает 1–2 из `.claude/agents/`
3. Если ни один не подходит — сделай напрямую (без агента)
4. Если задача повторяющаяся — **добавь строку в этот файл**

Keep this alive.
