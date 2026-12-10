---
name: accretion-bouncer
description: Audit a diff or files for accretion (mechanism out of proportion to the problem) and find the reframing that deletes it. Use when a change grew more lines than its job needs, when reviewing for over-engineering, or when asked to bounce, trim, or de-bloat code.
---

# Accretion bouncer

Code written by patching, especially by agents, grows by addition: a helper, a conversion pass, a cleanup loop, a mode flag. Each looks reasonable alone. The bouncer asks why that much mechanism exists, and looks for the change to a data shape, caller, or boundary that makes it unnecessary.

This is not a bug hunt; use `red-team` for that.

## Steps

1. **Pick the target.** What the user named (files, commits, a range); otherwise the uncommitted diff; otherwise the branch against its base. Write one line on what the change is for. If you don't know, write `unknown`; a guessed purpose sends the audit after the wrong mechanism.
2. **Start a fresh read-only subagent.** Its prompt is the full text of [bouncer.md](bouncer.md), unedited, followed by `TARGET` (paths or git range) and `PURPOSE` (the line from step 1).
   - Use a general-purpose agent on the full model, not a fast search agent.
   - Without subagents, read `bouncer.md` and audit under its rules yourself, head the report **Self-audit, not independent**, and say so to the user.
3. **Report** the audit as written, then your response: which findings you accept and which you dispute, and why.
4. **Apply, only when the user asked to trim or bounce, or the target is your own work in this task.** Otherwise stop after step 3.
   - `pre-existing` findings are follow-ups: list them, never apply them.
   - One reframing at a time, largest first. Run the project's tests after each.
   - A reframing that changes behaviour, a public API, stored data, or a wire format goes to the user first.
   - Compare each reframing with its estimate (`git diff --stat`). If it doesn't shrink production code, reverse your own edits for it by editing the files back (other sessions may share the checkout), and report why instead of forcing it through with adapters.
   - Finish with the net line change, split into production and test.
