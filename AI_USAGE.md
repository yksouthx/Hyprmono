# AI usage

Hyprmono is developed with AI assistants. This file says what is known, how
to check it, and what is not known. It does not claim that AI tools did work
they did not do, and it does not claim that work without a marker was done
without AI.

## Who decides

The vision, the requirements and the specification come from the project owner
(`yksouthx`, who commits as `s0uth09` and `yksouthx`). AI assistants have been
used for research, implementation, refactoring, testing and documentation, as
directed by the owner. The owner reviews AI-produced work and decides what is
merged. Nothing is pushed to the remote without the owner's explicit
permission.

## What git history shows

| Marker | Where | How to check |
| --- | --- | --- |
| Commits authored by `Manus Agent` | 3 commits | `git log --author=Manus` |
| `Co-authored-by: Copilot` trailers | 8 commits | `git log --grep='Co-authored-by: Copilot'` |
| Merged pull requests from branches named `codex/review-and-fix-code-issues*` | PRs #4 and #5 | `git log --merges --grep=codex`. The branch name suggests an OpenAI Codex agent. History does not confirm which tool was used |
| Commits authored by `Claude (AI assistant)` | From the Patch 1 baseline onward | `git log --author=Claude` |

The Hyprmono rebuild series (audit, regression report, CI, QML gate,
documentation, and later patches) is prepared by Claude, an AI assistant made
by Anthropic, working from the project specification and the owner's
instructions. Those patches are delivered for the owner's review as a
`git am`-able series. Their commits are authored as `Claude (AI assistant)` so
the origin is visible in `git log`; the owner may re-author them when applying.

## What is not known

Most of the history is committed under the owner's name. Commit metadata does
not record whether an AI assistant helped with a given commit, so this file
makes no claim either way about those commits. If the owner wants a more
detailed record for earlier work, it should come from the owner.

## Verification

AI-produced changes are held to the same rules as any other change: tests run
and are reported honestly, failures and unverified areas are stated, and
documentation describes implemented behavior only. The sandbox used for the
rebuild series has no Hyprland or Quickshell, so changes to the shell are
validated statically (parsing, structure tests, Rust unit tests) and not by
running the desktop. Each patch report states what was and was not run.
