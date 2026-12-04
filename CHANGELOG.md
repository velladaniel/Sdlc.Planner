# Changelog

All notable changes to **Sdlc.Planner** are documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/), and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [1.1.0] - 2026-12-04

### Added
- **`tech-lead` agent** (`.github/agents/tech-lead.agent.md`) — orchestrates Ready tickets from Jira or Kaneo (synced stories and standalone board tasks/bugs), reconciles them with `docs/`, sequences by dependency, and dispatches external coding, unit-testing, and code-review subagents via `runSubagent` with up to 2 auto-fix rounds before creating local commits and moving tickets to `In Review`.
- **Seeded external agent routing** (`docs/tickets/agents.md`) — configurable delivery settings (`code-first`/`tdd`, retry limit, branch/build/test commands) and conditional subagent routing table populated by `tech-lead`'s first-run setup wizard.
- **`user-manual` agent** (`.github/agents/user-manual.agent.md`) and **`user-manual.instructions.md`** (`applyTo: "docs/user-manual/**"`) — writes and maintains Diátaxis end-user manuals under `docs/user-manual/` (plus focused proposal guides under `docs/proposals/<slug>/user-manual/`).
- **Managed harness instructions** (`.github/instructions/sdlc-planner.instructions.md`, `applyTo: "**"`) — keeps the Sdlc.Planner agent roster, `docs/` map, workflow diagram, and shared conventions updated automatically on package upgrades.
- **Manifest-based managed file pruning** (`build/Sdlc.Planner.targets`) — tracks synced managed paths in `.github/.sdlc-planner.manifest` so future retired/renamed package files are cleaned up automatically without touching user or third-party agents (disable with `-p:SdlcPlannerPruneManaged=false`).
- **Validation script and CI workflow** (`scripts/validate.ps1`, `.github/workflows/validate.yml`) — checks agent frontmatter/handoffs, built-in agent exclusion lists, Jira/Kaneo adapter operation parity, and end-to-end NuGet pack + consumer build behavior.

### Changed
- Extended `.github/trackers/jira.md` and `.github/trackers/kaneo.md` with `GetTicket`, `ListReadyTickets`, `StartTicket`, `MoveToReview`, and `AddComment`, and added optional review status/column fields to `docs/tickets/config.md`.
- Slimmed down seeded `.github/copilot-instructions.md` to project-specific conventions, pointing to the managed `sdlc-planner.instructions.md`.
- Wired `tech-lead` and `user-manual` handoffs and proposal rules across `ticket-sync`, `designer`, `proposals`, `proposals.instructions.md`, `docs/readme.md`, `docs/project-overview.md`, and `skills/sdlc-planner/SKILL.md`.

## [1.0.0] - 2026-04-04

### Added
- Initial release of the `Sdlc.Planner` NuGet harness (`business-analyst`, `architect`, `designer`, `product-owner`, `automation-qa`, `proposals`, `ticket-sync` for Jira and Kaneo, instructions, and docs templates).
