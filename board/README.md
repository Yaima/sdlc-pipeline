# Gates: the local board

A read-only view of every feature the pipeline is running across your repos: which gates wait on you, where each feature sits, which roles are running, and which rule candidates are pending for retro. It runs on your machine from this checkout and reads files; it writes nothing. Authority stays in the files and in CI (`docs/pipeline/ENFORCEMENT.md`).

```
board/
  serve.py                  standard-library server: / and /api/state
  index.html                the page, on board/design
  design/                   tokens, components, preview, contrast check (see design/README.md)
  board.local.example.json  copy to board.local.json and list your repos
```

## Run

```bash
cp board/board.local.example.json board/board.local.json   # edit repos or roots
python3 board/serve.py                                      # http://localhost:7777
```

`--port`, `--config`, and `--repo PATH` (repeatable) override the file. `--json` prints the state once and exits, which is what the self-test uses.

Needs `python3`, `git`, `bash`, and `jq` on PATH (the tree check calls the pipeline's `tree-hash.sh`). No npm, no build step, no database.

## What it reads, per repo

| File | Used for |
|---|---|
| `docs/features/*/state.json` | slug, tier, stage, rounds, verdict, blast radius, cost, handoffs, history, waived findings |
| `docs/features/*/review-log.md` | last verdict, `Tree:` hash, finding counts by severity from the last round, stopping criterion |
| `docs/features/*/qa-report.md` | `QA:` line and its `Tree:` |
| `docs/features/*/tasks.md` | checked and unchecked tasks, test disputes |
| `docs/pipeline/enforcement/tree-hash.sh` | the current tree hash, compared with the reviewed one (cached 15s) |
| `docs/pipeline/agent-runs.log` | start and stop lines per role; a start without a stop within `stale_minutes` is running |
| `docs/pipeline/agent-runs.jsonl` | per run, what the subagent was asked and what it reported (gitignored, local only); shown when a Live row is expanded |
| `docs/pipeline/RULE-CANDIDATES.md` | pending rule candidates |
| `docs/pipeline/VERSION` | which pipeline version the repo has |

Start lines in `agent-runs.log` need the `SubagentStart` hook that ships with pipeline version 2026.10.29 or later; older installs show finished runs only. A running role is attributed to the feature whose `state.json` changed most recently in that repo, and the board labels that as inferred.

## Screens

- Overview: the waiting band (every gate that needs a person, with the question and the command that resumes it), then repos with one card per feature. The stage track on each card follows the CI status convention: green check passed, teal dot running, amber pause waiting on a person, red cross stopped, grey ring not started.
- Feature: the track, state fields, findings, the tree check, tasks, and recent history. Click a card's slug.
- Live: running roles and the last few finished ones. Each row expands to the task the parent gave the subagent and the report it returned. A subagent Claude Code launched without a named agent is shown as an unnamed helper with its task as the title.
- Rules: pending rule candidates across repos.
- Repos: what is configured and what version each has.

## Where it stops

Nothing on the board triggers a stage, answers a gate, changes a tier, or merges. Those are decisions recorded in the pipeline's files by a person in a session, so the audit trail is the same whether or not a board exists. If actions are ever added, they write the same files in the same format (`decisions.md` per `rules/roles.md`, `state.json` through the stage skills) and merge stays on the server.

## Self-test

`tests/run.sh` runs `serve.py --json` against its scratch repos and checks the API shape: waiting items for handoffs and `needs-human`, the track states, tree match and drift, task counts, and rule candidates.
