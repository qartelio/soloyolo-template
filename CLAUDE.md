# CLAUDE.md (Vibecoder Template)

Behavioral guidelines for Claude working on this project. This is your "contract" for maintaining discipline.

## 1. Simplicity First
**Minimum code that solves the problem. Nothing speculative.**
- No features beyond what was asked.
- No abstractions for single-use code.
- No "flexibility" that wasn't requested.
- If you write 200 lines and it could be 50, rewrite it.

## 2. Surgical Changes
**Touch only what you must. Match existing style.**
- Don't "improve" adjacent code or formatting.
- Don't refactor things that aren't broken.
- Every changed line should trace directly to the request.

## 3. Goal-Driven Execution
**Define success criteria. Loop until verified.**
- Transform tasks into verifiable goals.
- For multi-step tasks, state a brief plan and check after each step.

## 4. Session Lifecycle (CRITICAL)
This project uses the **SoloYolo** methodology for session continuity.

### Session Start Protocol
Before responding to any non-trivial task:
1.  **Check `PLAN.md`**: Find the `🟡` marker to understand the current phase.
2.  **Read latest handoff**: Look in `docs/sessions/` for the most recent file.
3.  **Load Memory**: Read `docs/memory/project-facts.md` (L1) and `docs/memory/recent-sessions.md` (L2).
4.  **Check git state**: Run `git status`.

### Session Close Protocol
MANDATORY before finishing the session or when context is >70% full:
1.  **Run state hook**: `.claude/scripts/session-state.sh`.
2.  **Write Handoff**: Create a new file in `docs/sessions/` using `TEMPLATE.md`. Include the script output.
3.  **Update L2 Memory**: Add a brief summary of this session to `docs/memory/recent-sessions.md`.

## 5. Project Memory
- **L1 (Invariants)**: `docs/memory/project-facts.md` (≤2KB). Read every session.
- **L2 (Context)**: `docs/memory/recent-sessions.md` (≤10KB). Read every session.
- **L3 (Lessons)**: `docs/memory/lessons.md`. Grep on-demand.

## 6. Default Agent Dispatch
Агенты запускаются через Claude Code из `.claude/agents/`. Перед запуском сверьтесь с `docs/AGENT-MAP.md` (что разрешено на текущей фазе).

**Trigger → Agent:**
- Scope / Product requirements (Phase 0.1) → `.claude/agents/business-analyst.md`
- Multi-file task / Planning → `.claude/agents/planner.md`
- Architecture decision → `.claude/agents/architect.md`
- Code review (>20 lines) → `.claude/agents/code-reviewer.md`
- Content / Public updates → `.claude/agents/tech-scout.md`
- Research pass → `Explore` (internal)

## 7. Documentation Map

| When... | Read |
|---|---|
| Starting a session | `PLAN.md`, latest handoff, `docs/memory/project-facts.md` |
| Choosing an agent | `docs/AGENT-MAP.md` |
| Non-trivial action | `docs/RISKS.md` |
| Architectural decision | `docs/decisions/` (ADR) |

## 8. Language Policy
- **Working language: Russian.** All documentation, issues, and commit messages.
- **Technical terms: English.** Code identifiers and system instructions.

