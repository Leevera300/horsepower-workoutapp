# HorsePower

Workout app. Flutter rewrite (Riverpod, drift) of the Expo MVP; the Expo code in `src/` stays as reference until issue #27. Work happens on `dev`.

- Plan and order: `docs/plan.md`. Per-issue detail: `docs/issues.md`. Mockups: `docs/mockups/`.
- Work the project board first, in its order: https://github.com/users/Leevera300/projects/3 (Ready before Backlog).

## UI first (Michael, 2026-12-02)

Build the front end before the logic: every screen laid out to match `docs/mockups/` with sample data, so Michael can see how the app is meant to look and flow, then wire real functions (database, stats, medals) into the finished screens afterwards. Sample data comes from one replaceable source, never scattered literals. "Looks like the mockup" is an acceptance criterion: QA compares each screen side by side with the mockup, section by section, and a build that merely contains the right widgets does not pass.

## Minimal code (Ponytail)

Write the smallest change that fully does the job, following the rules below. Where they conflict with this file, this file wins: matching the mockups, the issue's "Done when" list and the test steps are never "extra".

@.claude/skills/ponytail/SKILL.md

The skills `ponytail*` in `.claude/skills/` are unmodified copies from https://github.com/DietrichGebert/ponytail (v5.4.0, MIT). To update, copy them again from a newer tag.

## How issues get built

Every issue runs through the `horsepower-issue` workflow (`.claude/workflows/horsepower-issue.js`): Opus plans and briefs, Sonnet codes, Opus reviews (max 3 rounds), a fresh Opus runs QA.

The main session (Fable) is used as little as possible:

- Read the issue. If Opus can plan it, launch the workflow with `{issue}` only.
- Only if it looks too complicated for Opus, write a plan and pass `{issue, plan}`.
- One-line fixes: `{issue, trivial: true}` skips the Opus brief.
- Relay the workflow's result. Do not re-review or re-test what it already covered.

Local test comes before any commit or PR, and an Opus agent runs it (build, tests, and the app on the simulator), never the main session. The workflow's QA step is that test; for anything outside the workflow, spawn an Opus agent.

## After merge

Once a PR is merged, an Opus agent runs a post-merge check on the updated `dev` (in its own worktree, not the main checkout): `flutter analyze`, `flutter test`, the app on the simulator, and the issue's "Done when" list again. When it passes, tick every "Done when" checkbox in the GitHub issue body that the check actually verified (`gh issue edit --body`, changing `- [ ]` to `- [x]`), and leave unticked any box that only Michael can judge or that was not verified. Only then does the issue move to Final check or Done. If it fails, move the issue back to In progress, tell Michael what broke, and fix it through the workflow.

## Project board

Keep each issue's Status on the board in step with the work, at the moment it changes:

| Status | When |
|---|---|
| In progress | The workflow starts on the issue |
| In review | PR is open |
| Merge | Review, local test and CI all passed; merged or about to be, post-merge check not finished |
| Final check | Merged, post-merge check passed, and the issue needs Michael's confirmation before it closes |
| Done | Merged, post-merge check passed, and Michael has confirmed (or no confirmation was needed) |

An issue needs Final check when its "Done when" includes something only Michael can judge: how it looks or feels on a device, a product decision, or anything not covered by an automated or agent-run check. Do not close such an issue; leave it in Final check and tell Michael what to look at. PRs say `Closes #N` only when no Final check is needed, otherwise `Refs #N`.

Board: project 3 of user Leevera300, id `PVT_kwHOCjFQxM4BoWU7`, Status field `PVTSSF_lAHOCjFQxM4BoWU7zhm22g4`. Read option ids with `gh project field-list 3 --owner Leevera300 --format json`; set with `gh project item-edit`.

Agents inside the workflow leave changes uncommitted. Committing and closing an issue are Michael's call.
