---
name: 'User Manual Standards'
description: 'Diátaxis structure, 7-part task how-to layout, screenshot conventions, symptom-first troubleshooting, A-Z glossary, and plain-language rules for docs/user-manual/.'
applyTo: 'docs/user-manual/**'
---

# User Manual Standards

All pages under `docs/user-manual/` follow the **Diátaxis framework** and are written for end users accomplishing real work — never for developers reading technical specs.

## 1) Diátaxis Separation & File Layout

Keep Tutorials, How-To Guides, Reference, and Explanation in their own pages (4–6 top-level categories in `README.md`, max 3 levels deep):

| File | Quadrant | Content |
|---|---|---|
| `docs/user-manual/README.md` | Overview & Navigation | Product intro, `Applies to` / `Last updated` / Light-Dark theme note, **Quick Start by Role**, **Table of Contents** |
| `docs/user-manual/getting-started.md` | Tutorial | Prerequisites, sign-in/setup, navigation tour with screenshot, and one simple first task |
| `docs/user-manual/guides/<domain-or-topic>.md` | How-To Guides | Role-tagged, task-focused `## How to ...` sections |
| `docs/user-manual/reference.md` | Reference | Role & Permissions matrix, status/badge legend, shortcuts, notification lookup |
| `docs/user-manual/troubleshooting.md` | Support | Symptom-first `Symptom → Cause → Solution` entries + escalation path |
| `docs/user-manual/glossary.md` | Explanation / Reference | Strictly alphabetical **A–Z** glossary cross-linked from task guides |
| `docs/user-manual/images/*.png` | Visual Assets | Cropped/annotated or state-specific screenshots not already in `docs/designs/` |

## 2) Plain User Language & 1:1 UI Labels

- Never leak internal jargon (frameworks, DB tables/columns, API routes, HTTP status codes, concurrency tokens) — translate constraints into plain, user-observable behavior.
- Match button labels, field names, navigation items, and status badges **1:1** with approved `docs/designs/**` mockups (or live `src/**`), styled in **bold** (e.g., click **Save Changes**).

## 3) 7-Part Task How-To Layout

Every `## How to ...` section in `docs/user-manual/guides/*.md` follows this order:

1. `## How to <Accomplish Specific Goal>`
2. `- **Who can do this**: <Exact user role(s)>` and `- **Before you start**: <Prerequisites>` (omit prerequisites if none)
3. Numbered action steps referencing exact bold UI labels
4. Relevant screenshot (`![descriptive alt text](...)`) with a `*Key controls shown above:*` mapping
5. Concise GitHub-style callout (`> [!TIP]`, `> [!NOTE]`, `> [!IMPORTANT]`, `> [!WARNING]`, `> [!CAUTION]`) only where genuinely helpful (1–2 sentences)
6. `**Expected result**: <Immediate visible outcome when the task succeeds.>`

## 4) Screenshots & Visual Hygiene

- Reuse light-mode PNGs from `docs/designs/<domain>/<slug>.png` via relative Markdown links rather than duplicating full-screen mockups.
- Save new PNGs under `docs/user-manual/images/` only for cropped or interactive states (dialogs, error alerts, dropdowns) not shown in `docs/designs/`. Never edit `docs/designs/`.
- Never include an unexplained image; every image needs descriptive alt text and a control callout/caption.

## 5) Troubleshooting, Glossary & Link Integrity

- **Troubleshooting**: Use user-visible symptom headings (e.g., `### "Save button is disabled"`), with **Symptom**, **Cause**, and numbered **Solution** steps.
- **Glossary**: Keep `glossary.md` strictly alphabetized **A–Z** and link terms where they first appear.
- **No proposal leaks**: Never link into `docs/proposals/**` from `docs/user-manual/**`; verify all relative Markdown links and image paths resolve to real files.
