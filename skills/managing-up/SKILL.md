---
name: managing-up
description: Review the session for friction — repeated tool failures, silent workarounds, guessed decisions, missing information — log it, and present the issues to Nick with concrete asks. Use at session wrap-up, when the user asks "what's slowing you down / what do you need from me", or whenever the two-strike rule in the global AGENTS.md trips.
---

# Managing up

Nick can only fix problems he can see. This skill turns absorbed friction
into a short, actionable list.

## Steps

1. Review the current session (and the repo's `FRICTION.md`, if one
   exists) for:
   - **Repeated failures** — the same tool, command, or workflow failing
     twice or more, even if a workaround eventually landed.
   - **Silent workarounds** — anything done the long way because the short
     way is broken.
   - **Guessed decisions** — calls made without information Nick could
     supply in seconds (a setting, a credential, which file an export is).
   - **Stale rituals** — steps in an AGENTS.md that no longer match how the
     work actually goes.
2. Log it. In a repo with `FRICTION.md` at root, update it: add new
   entries, move fixed ones to **FIXED** with a date and what the fix was,
   newest first, one entry per problem, each OPEN/PROPOSED entry ending
   with a concrete ask. In a repo without one, create it when there are
   two or more open entries; below that, the wrap-up alone carries it.
3. Present to Nick, ranked by impact — not a dump of the file. For each
   item, one line of problem and one line of ask: either "needs you" (a
   check, a credential, a purchase, a decision) or "I can build it if you
   say go" (with rough size). Three items max in the wrap-up; the rest
   live in the file.
4. If Nick approves a build-it fix, do it in the same session when it is
   small, and mark the entry PROPOSED → FIXED when verified.

## Rules

- A problem worked around three times without being logged is itself a
  friction entry.
- Never pad the list. An empty review is a valid result; say so and stop.
- Fixes that change tooling or rituals update the matching AGENTS.md in
  the same change, so ritual and reality never drift.
