# Delivery & External Agent Routing

Project-specific settings for the **tech-lead** orchestrator (`.github/agents/tech-lead.agent.md`). This file is seeded once by the Sdlc.Planner package and never overwritten — edit it for your project.

Sdlc.Planner intentionally ships **no** coding, unit-testing, or code-review specialist agents of its own. Instead, **tech-lead** reads tickets from Jira or Kaneo, compiles the relevant context from `docs/` (`userstories/`, `reqs/`, `architecture.md`, `technical-decisions/`, `designs/`, `qa/`), and dispatches your preferred third-party or community Copilot agents (installed in `.github/agents/`, `~/.copilot/agents/`, `.claude/agents/`, or via VS Code extensions/plugins) through `runSubagent`.

If any required `<PLACEHOLDER>` remains when **tech-lead** runs, it inspects the external agents currently installed in VS Code, suggests a mapping via `askQuestions`, auto-detects your repo's branch/build/test defaults, and writes your choices here.

## Delivery Settings

- **Execution mode**: `code-first` *(default: `Code → Unit Tests → Build/Test check → Review`; change to `tdd` for `Unit Tests → Code → Build/Test check → Review`)*
- **Max auto-fix rounds**: `2` *(automatic fix-and-reverify cycles on build/test failure or blocking review findings before escalating to you)*
- **Base branch**: `<BASE_BRANCH>` *(e.g. `main` — ticket branches start here unless stacking onto an unmerged dependency in the same queue)*
- **Branch pattern**: `feat/<KEY>-<slug>` *(features/stories use `feat/`; bug tickets use `fix/<KEY>-<slug>`)*
- **Build command**: `<BUILD_COMMAND>` *(e.g. `dotnet build` or `npm run build`)*
- **Unit test command**: `<TEST_COMMAND>` *(e.g. `dotnet test` or `npm test`)*

## Agent Routing

`tech-lead` evaluates rows **top-to-bottom** per stage (`code`, `unit-test`, `review`). Put specific conditional rules **above** fallback (`default`) rows.

- If a vertical ticket matches **multiple** `code` rows (for example, a story touching both backend APIs and a UI screen with `Design:` links), `tech-lead` dispatches each matched `code` agent in table order with its slice of the ticket before moving to `unit-test`.
- Never map any row to Sdlc.Planner's own planning/bookkeeping agents (`business-analyst`, `architect`, `designer`, `product-owner`, `automation-qa`, `proposals`, `ticket-sync`, `tech-lead`, `user-manual`).

| Stage | Condition | Agent | Invocation hints (included in the subagent brief) |
|---|---|---|---|
| `code` | `default` | `<CODE_AGENT>` | Follow `docs/architecture.md` and `Accepted` entries in `docs/technical-decisions/`. Write production code only — do not edit `docs/` or write unit tests in this step. |
| `unit-test` | `default` | `<UNIT_TEST_AGENT>` | Write unit/component tests covering every Acceptance Criterion and every `Test Case Requirements` scenario. Never weaken production code to make a test pass. |
| `review` | `default` | `<REVIEW_AGENT>` | Read-only review: verify every Acceptance Criterion and `Test Case Requirements` scenario is implemented and genuinely tested, check `Out of Scope` and `docs/architecture.md` compliance, and classify findings into `Blocking` vs `Non-blocking`. |

## Examples: Conditional Multi-Agent Routing

To route different kinds of work to specialized agents, insert specific rows **above** the `default` row for that stage:

```markdown
| Stage | Condition | Agent | Invocation hints (included in the subagent brief) |
|---|---|---|---|
| `code` | Story links `Automation plan: docs/qa/<domain>.md` | `playwright-engineer` | Implement the `Definition of Automated` at the chosen layer; `tech-lead` skips the separate `unit-test` stage when the deliverable itself is an automated test suite. |
| `code` | Backend API, domain model, or database changes | `dotnet-specialist` | Implement backend slices first so API contracts exist before UI wiring. |
| `code` | Story has `Design:` links or touches frontend UI | `frontend-specialist` | Match `docs/designs/` HTML+Tailwind mockups, light/dark tokens in `docs/designs/design.md`, and shared components in `docs/designs/_shared/`. |
| `code` | `default` | `fullstack-developer` | Fallback for general code changes. |
```

## Overrides & Reconfiguration

- **One-off chat override**: Tell `tech-lead` in your prompt (e.g. `"implement PROJ-42 using my-blazor-agent for code"`) to override the table for that run without editing this file.
- **Re-run the setup wizard**: Ask `tech-lead` to `"reconfigure agents"` after installing new Copilot extensions or `.agent.md` files to inspect available external agents and update the table interactively.
