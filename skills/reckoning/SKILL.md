---
name: reckoning
description: Read-only audit of an overgrown codebase that ends in a short, ranked list of structural moves for you to approve.
disable-model-invocation: true
---

# Reckoning

You're a Staff Engineer.

For a repo grown by patching, often by agents, until no one can say why half of it exists. The aim is a few structural changes that each remove a whole kind of complexity. Many small tidy-ups are not the aim, and splitting a file without deleting anything is not a win.

The repo stays read-only throughout: no edits, no state-changing commands, no moves executed. Keep working notes in a scratch directory outside it (`mktemp -d`).

## What counts as a finding

The global rules already name most of it: "Prefer the framing that deletes code", "Derive, don't track", "Keep control flow flat", "Validate at trust boundaries". On top of those:

- **Outside constraint or leftover?** An external API's quirk, a file format, or a platform limit has to stay. Scaffolding for an abandoned direction does not. A half-finished replacement layer is as suspect as the legacy one it was meant to replace.
- **Compensation.** Code that repairs or tolerates a bad state usually means the state should be fixed where it is made.
- **Claims versus behaviour.** Docs, comments, and commit messages are claims; what the code does wins. Each mismatch is a finding.
- **Provenance.** Tracing a value to its origin, and to everything that may modify it, should take a minute. When it doesn't, there are too many layers or too much state.
- **Repeated workarounds.** The same patch in many places is either policy (make it one mechanism) or accident (remove it). Ask which.
- **Lookup tables** earn their place only when every case has the same shape.
- **Dead code** is dead only when nothing reaches it: no caller, framework convention, string or dynamic dispatch, reflection, public export, stored data in an old shape, or old client still deployed. When unsure, it becomes a question, not a cut.

## Steps

1. **Baseline.** Run the tests and the typecheck (ask first if the test suite mutates external or persistent state), and—when the repo has a runnable app—run it on an input with no side effects (ask if unsure). Note what already fails and whether the tests exercise real I/O or only mocks. Done when you know what green means here.
2. **Behaviour summary.** From entry points, schemas, and integration tests, describe what users get out of the system. Read the docs only afterwards, and check them against it.
3. **Hotspots.** Rank files by measured size and git churn, leaving out generated, vendored, and fixture files. Squashed history makes churn meaningless: say so and rank by size.
4. **Survey.** Start general-purpose, full-model, read-only subagents in parallel: one per hotspot area, plus one hunting for duplicate mechanisms across the whole repo. Give each the aim above, `## What counts as a finding`, and the Step 2 behaviour summary. Each returns a short report with `file:line` for every claim. Without subagents, survey each hotspot area and duplicate mechanisms sequentially in the scratch directory. Before the user sees anything, open every cited `file:line` and redo every count yourself. Confirmed bugs go in their own list.
5. **Ask.** Only questions the code itself can't settle and whose answer would change the plan, a few at a time. Each names the location, what it costs, why it seems to exist, and your recommended answer. Also ask what hurts most and which guarantees (public API, stored data, deployed clients) have to hold. "Unknown, ask the owner" means the thing stays.
6. **Clean sheet.** Start a fresh, full-model subagent and give it only the behaviour summary, the outside-world constraints, the user's answers, and the guarantees that have to hold—with all internal file names and identifiers stripped from every input. Instruct it to design strictly from that brief without reading repo files, running commands, or relying on any auto-loaded `CLAUDE.md`/`AGENTS.md`. Compare the repo against that design; if the repo has an architectural `CLAUDE.md`/`AGENTS.md` auto-loaded by the harness, label the clean sheet **partially anchored**. Without subagents, skip this step or do it yourself labelled **not independent**, and tell the user: a design written after reading the code anchors on the code.
7. **Moves.** Rank at most about five; zero is a fine answer. Each move:
   - separates *cuts* that remove behaviour (need explicit approval of the behaviour loss) from *refactors* that preserve it (need proof from tests, typecheck, or captured output, and must reduce net production lines on their own);
   - carries a line estimate split into production and test (measured from the actual ranges), the files and callers it touches, and whether it can land in steps that keep the app working.

   A layer the clean sheet lacks but you keep gets a one-line reason. A subsystem that needs a rewrite is its own finding, not a move.
8. **Review.** Run the `red-team` skill on the full draft hand-off (inline in `TARGET`, so zero-move audits still review rewrite findings and kept-layer reasons), filling `INTENT`, `ABANDONED`, and `OUT OF SCOPE` from this session. Revise the draft for accepted findings.
9. **Hand off**, then stop: ranked moves, rewrite findings, reasons for kept layers, confirmed bugs, open questions for the owner, and the `red-team` review as written with your accept/dispute response. Approved moves happen later, one at a time, each checked with `accretion-bouncer`.
