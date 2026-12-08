---
name: file-upstream
description: Report a bug to the third-party project it lives in, as an issue or a small fix PR. Use when a bug traces into a dependency rather than this codebase, or when asked to file something upstream.
---

# File upstream

Maintainers are mostly volunteers, and every report spends their time. A report earns that time by being certain, new, and minimal: a real upstream bug, not already reported or fixed, shown with the smallest **repro** that triggers it.

If the user hasn't asked to file anything, tell them the bug looks upstream and ask whether to pursue a report or just work around it.

All the work happens in a **scratch directory** outside the project (`mktemp -d`) with its own environment (its own `node_modules`, venv, or equivalent): the repro, upstream installs and clones, PR branches, and the draft. The project and its environment stay untouched.

## Steps

1. **Prove it's upstream.** Build a repro in the scratch directory that runs with only the upstream project installed, with nothing from the user's project, local config, or test suite. Then rule out misuse: read the docs for the API involved, and look for `TODO`/`FIXME` comments, tests, and `git blame` history near the suspect code. Done when the repro shows behaviour that the upstream docs or code say is wrong, or that nothing in the docs, tests, or history explains as intended.
2. **Reproduce on upstream HEAD**, not just the latest release: install from the default branch and run the repro. If installing from source is impractical, read the changelog and `git log <version>..HEAD -- <suspect paths>` for a change that touches the fault. If it no longer reproduces, tell the user which release (or commit, if unreleased) fixes it, and stop.
3. **Search for existing reports**: issues and PRs, open and closed, by the error message, the API names, and the symptom in plain words. If the search can't run (no network or auth), tell the user rather than treating it as "none found". For each hit, decide whether it's the same bug, a related one, or unrelated.
   - **Same bug**: give the user the link. Suggest adding the repro only if it gives the maintainers something the thread lacks (usually it doesn't). Stop.
   - **Related bug**: suggest a comment on it explaining how this case differs, and stop unless the difference warrants its own report.
   - **Open PR claiming to fix it**: read its diff, then apply it in the scratch directory and run the repro. If it fixes the bug, suggest confirming on the PR, unless several people already have. If it doesn't, check that the PR targets this bug; if it does, suggest posting the repro there as an uncovered case. Stop.
4. **Choose issue or PR.** Draft a PR only when the fix is small and clearly the way the maintainers would fix it; otherwise draft an issue. The larger the diff, the stronger the case for an issue: a fix that solves the user's case often isn't the systemic fix the maintainers want.
5. **Draft it** following [Writing the report](#writing-the-report), into a Markdown file in the scratch directory. For a PR, also make the change uncommitted in a scratch clone of upstream, run the repro and upstream's own tests and lint against it, and put the commit message and PR description in the Markdown file.
6. **Reread the draft as a maintainer** who knows the project deeply and the user's app not at all. Cut everything they don't need to reproduce and diagnose the bug; every remaining sentence is the repro, evidence, or context the maintainer lacks. Then give the user the draft's path (and the clone's, for a PR). The user submits it after reading it, so they have spent their own time on it before asking for the maintainers'. Submit it yourself only when the user explicitly asks.

## Writing the report

Both kinds:

- Follow the project's `CONTRIBUTING.md`, issue or PR templates, and any policy on AI-assisted contributions.
- Stand alone: nothing about the user's project, setup, or the debugging session that found it. Only the repro and what it shows.
- Link upstream code with permalinks (a commit SHA in the URL, not a branch name).

**Issue:**

- State only what the evidence shows: the repro, expected versus actual behaviour, versions (upstream, runtime, OS). Say whether it's clearly unintended or only likely so.
- For a regression, name the last good and first bad versions; run `git bisect` for the exact commit if that's cheap.
- If writing it up made the fix obvious, go back to step 4: it may be a PR.
- Mention other odd behaviour only if you're confident it's the same bug, in a short note at the end.

**PR:**

- Before writing, read a few recently merged PRs for the maintainers' commit style, test approach, and naming, and match them.
- Keep the diff minimal: the fix and its test, nothing else. No unrelated cleanup, new test infrastructure, or extra features.
- Code comments describe the final code, not what was tried or what it used to do.
- The commit message explains what was wrong before and any caveat of the fix. The PR description covers how the bug was found, why this fix fits, and how it was validated.
