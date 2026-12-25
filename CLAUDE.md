# Project Constitution

This file is the standing contract for how this codebase is built. It loads
into every Claude Code session automatically. Specs and plans (see below)
must not contradict it; if a spec needs to, the constitution gets amended
first, explicitly, in its own commit.

## What this project is

**Trove** — *Your Gear, Valued*. A personal gear inventory app for
hobbyists who own valuable equipment (cameras/lenses, guitars/amps,
audiophile gear) and regularly buy and sell within their hobby. Core loop: track what you own and what you paid for it,
track what you want to buy next, and use the gap between current value and
original cost to plan sales that fund future purchases. Design quality —
visual polish and low-friction interaction — is a primary requirement, not
a nice-to-have. Pulling resale values from marketplaces, first
imagined as an eBay/Reverb/Facebook extension, ships in `002` as a
**Reverb asking-price indicator beside the person's value** — never a
replacement for it, and never a sold price, because no source offers
one to a non-partner app; eBay is its own follow-up spec with
prerequisites of its own (amended 2026-09-03, spec `002` Decision 19).

**A destructive action is always drawn in the redesign's red, and asks in
words before anything is deleted**, so colour is never the only signal
(amended 2026-12-22, `025`'s approved spec, Decision 4; it was rust from
2026-09-23, `009`): coloured on the control itself wherever the app draws
it, since the root brass tint overrides the role's red; the role alone
where the system draws it. `design/tokens.md`'s "Destructive actions" is
the rule, `DestructiveColourPolicyTests` the guard.

## Platform

- **Target**: iOS 26.0+ only. No back-compat shims, no `@available` branching
  for older OS versions.
- **UI framework**: SwiftUI only. No UIKit except where a genuine SwiftUI
  API gap forces it — either a `UIViewRepresentable` wrapper, or a narrow
  bridge/decode utility confined to one file (e.g. `UIImage(data:)` as
  the only path from `Data` to a SwiftUI `Image`, since `Image` has no
  `Data`-based initializer of its own). Either shape is a flagged
  exception, not a default: it should be visibly called out when it
  happens, confined to the smallest file that needs it, and never used
  as a shortcut past a SwiftUI API that does exist.
- **Language**: Swift 6, default (non-strict) concurrency mode.
  `SWIFT_DEFAULT_ACTOR_ISOLATION = MainActor` project-wide is intentional
  — it's what makes MVVM view-model access convenient without hand
  annotation. One forced exception: `TroveUITests` overrides this to
  `nonisolated`, because `XCTestCase`'s designated initializers are
  `nonisolated` and a `MainActor`-isolated subclass can't override them.
  `TroveTests` (Swift Testing, plain structs) doesn't hit this and keeps
  the `MainActor` default deliberately. Individual UI test methods opt
  into `@MainActor` where `XCUIApplication` needs it, per Apple's own
  template pattern.
- **Project management**: plain `.xcodeproj`, managed through Xcode itself.
  See "Project file safety" below.

## Architecture

- **Pattern**: MVVM.
  - Views are declarative and own no business logic beyond trivial
    formatting/layout decisions.
  - Each screen (or cohesive cluster of views) gets an `@Observable` view
    model that owns its state and exposes intent methods (`func loadX()`,
    `func submit()`), not raw setters.
  - View models do not import SwiftUI.
  - Models are plain Swift types (structs where possible). Persistence and
    networking are injected into view models as protocols, not concrete
    types, so they can be faked in tests.
- No Combine. Use Swift concurrency (`async`/`await`, `AsyncSequence`) for
  everything asynchronous.
- **Networking** (from `002`, amended 2026-09-03): every remote service
  sits behind a `nonisolated protocol …: Sendable` whose requirements
  are `@concurrent` (on the requirement and the implementation, for the
  reason `ExportService` records), constructor-injected as
  `(any X)? = nil` → the live implementation. Decoding and computation
  are tested against fixtures recorded from real responses by a script
  under `scripts/`, trimmed to the fields the app reads and committed
  under `TroveTests/Fixtures/`. No test in `TroveTests` opens a network
  connection; the live API is exercised by hand at a spec's device
  pass, and the recording script is run by hand, never by the build.

## Testing

- **Framework**: Swift Testing (`import Testing`, `@Test`, `#expect`), not
  XCTest, except for UI automation tests which still require `XCTest`'s
  `XCUIApplication`.
- **What runs when** (amended 2026-12-24, at the person's instruction, so
  that a spec iterates faster; it overrides anything below that asks for
  more per task).
  - **Per task**: build, and run only the test suites for what the task
    touched, selected by suite with the count checked. Tests are still
    written with each task. Visual work is checked by normal tests and by
    pictures beside the design. No mutation runs.
  - **Once per spec, the end-of-spec run**, just before the pre-merge
    sweep: the full unit suite, the full UI suite, and one mutation pass
    (a mutation is a deliberate break that a guard should turn red).
  - **The mutation pass covers only** guards on money and arithmetic,
    saved data (saving, deleting, undoing, migration), import and export,
    and syncing. Visual, layout, wording and color guards aren't mutated.
    It is batched: incremental builds, only the guarding suite for each
    break, and several independent breaks in one build where none can hide
    another.
  - **A task that writes such a guard adds a line to `tasks.md`'s
    "To break at the end" list**: the guard, and what to break.
  - **Unchanged**: no test is weakened or skipped to go green, crash
    reports are checked after every run, reviews stay where they are, and
    whatever the end-of-spec run finds is fixed before the merge is
    offered.
- Every view model gets unit tests covering its intent methods and state
  transitions, using fakes/mocks for injected dependencies — no networking
  or disk I/O in unit tests. This rule is scoped to view-model tests
  specifically, where the point is faking the dependency rather than
  hitting it for real. It doesn't extend to tests that are themselves
  verifying an infrastructure claim that can't be checked any other way —
  see the CloudKit schema-validation exception below.
- **Any architectural compatibility claim stated in `plan.md` — "this
  schema is CloudKit-compatible" being the motivating example — should
  have an automated test that actually verifies it, not just a sentence
  asserting it.** `specs/001-core-inventory/plan.md`'s Data model section
  makes this concrete: `CloudKitSchemaTests.swift` builds a real
  `ModelContainer` against a CloudKit `ModelConfiguration` and asserts it
  validates, needing no entitlement, account, or network to run. It does
  real disk I/O by necessity — CloudKit's validator can't run against an
  in-memory store — which is a deliberate, narrow exception to the rule
  above, not a loophole. Apply the same instinct going forward: if a plan
  document claims something is true about how the system is built, prefer
  writing the test that would catch it being false over writing the
  sentence and trusting it.
- **This isn't only for schema claims — visual/design correctness is
  testable too, not just eyeballed.** The desire dial's color ramp
  (`specs/001-core-inventory/plan.md`, signature element) is guarded by
  two mutation-verified tests: no adjacent level reads as visually
  confusable with its neighbor (a minimum perceptual-distance floor), and
  no level reads as confusable with `accentBrass` (which sits nearby as
  the price figure's color). Found via an Oklab model checked against
  actual rendered pixels, not picked by eye. Same principle as the
  CloudKit test, different domain: a claim like "these five colors are
  each distinguishable" is exactly as testable as "this schema validates"
  — write the test, don't just render it and glance. (`025` retires the
  dial, noted 2026-12-22; the example stays as history, and the lesson
  stands.)
- **A passing test is not evidence it can fail.** Four separate times in
  this project a test has been correct-looking, correctly named, green,
  and verifying nothing: a tie-break test that couldn't detect its own
  rule being deleted (`FetchDescriptor` doesn't return insertion order),
  a persistence test that refetched on the same `ModelContext` (which
  hands back objects carrying unsaved changes, so `save()` could be
  removed and it still passed), a color-literal guard whose pattern
  was so broad it fired on legitimate helpers (the same over-broad
  shape returned in `002` as a policy scan for seven nouns that the
  prose alone satisfied — the table it guarded could be deleted and it
  stayed green), and a test asserting an invariant that a
  `precondition` in the code under test already guaranteed — it could
  only ever fail by trapping first, so it was deleted (`002`, T021's
  review). So the guards on money, saved data, import and export, and
  syncing are broken on purpose and seen to go red, in the end-of-spec
  run ("What runs when"). For any other test, ask while writing it what
  would turn it red. When one turns out to be false-passing, audit for the same *shape* elsewhere rather than
  fixing the single instance. If a test can't be made to fail, delete
  it or restructure what it tests; leaving it reads as coverage that
  isn't there. One mechanical rule from the same family: when a
  reviewer is scoped to a diff, cut the diff after `git add -N` so
  untracked files appear in it — a bundle that silently omits the new
  files gets a sign-off on nothing (`002`, T021).
- **A test that asserts on source text pins the spelling, not the
  behavior — so a source scan may pin an injection point that nothing
  else can reach, and never a behavior a view-model test could reach
  instead.** Added 2026-09-19, at the person's instruction, from the
  `spec-driven-development` skill's principles section. It is the shape
  the rule above catches most often, and it needs its own statement
  because it passes that rule's letter while failing its substance: a
  claim did become a test, and the test cannot fail for a behavioral
  reason or pass for one. Rename a parameter and it goes red with
  nothing broken. Write the same behavior a different way and it goes
  red. **Delete the behavior and keep the string and it stays green.**
  This project has already shipped that last case twice — the
  seven-noun policy scan the prose alone satisfied, whose table could
  be deleted while it stayed green (`002`), and `014`'s guard that the
  wishlist page builds no menu rows, which `015`'s own planning found
  could be kept green by spelling the rows `.init(` while the thing it
  guarded had already happened.
  The rule is narrow on purpose, and an absolute ban would lose to the
  real problem the pattern solves: some layers genuinely cannot be
  reached any other way. `MenuPolicyTests` is the legitimate shape —
  "every '…', sort and order control opens a system menu and no view
  floats a surface of its own" is a fact about view bodies that no
  view-model test can observe (until `018` the example quoted `013`'s
  opposite rule, "no system menu inside page content"). A scan asserting that a view model
  sets a particular property is not: that is a behavior, and the
  view-model suite reaches it.
  Two consequences worth stating. **When a source scan is the only
  coverage of something load-bearing, the honest reading is that the
  thing is untested** — not that it is covered awkwardly. And the same
  root cause produces an opposite symptom worth checking for at the
  same time: **testing effort follows testability, not risk.** The
  awkward layer gets a scan or nothing while some easy pure function
  beside it accumulates exhaustive coverage. Coverage inverted against
  risk reads as discipline and isn't; the check is to list what would
  actually hurt if it broke, then see where the tests are.
  **Measured here on 2026-09-19, before the rule existed: 164 of 1,542
  test functions assert on source text — 10 %, about 3,600 lines,
  concentrated in the thirteen `*WiringTests` files, three of which are
  nothing else.** (A larger figure quoted from the skill — 502 of 1,547
  — is another project's measurement, not this one's.) These
  **are not a defect list**: they were written correctly under the
  rules in force at the time, and per the amendment rule this one binds
  work from the commit that adds it. Nothing is retired on its account
  until the person decides otherwise, and if a sweep is ever worth
  doing it is its own spec scoped to named guards, never "apply the new
  rule to the suite," which has no acceptance criterion and no end.

- **UI tests need a controlled starting state, and a narrow test-only
  branch in shipping code is an acceptable way to get one.** A UI test
  whose starting data is whatever the simulator happened to have left
  over from a previous run is the same defect as an unfalsifiable test,
  arriving from the other direction — the result is indeterminate rather
  than guaranteed, but either way a pass or fail doesn't mean what it
  claims to. `T050`'s `-uiTesting` launch argument (swaps the store to
  in-memory) is the pattern: read exactly once at startup, and its only
  possible effect is *losing* data for that one launch, never exposing
  or corrupting real persisted data — bounded enough that the test-only
  branch is worth the unease it should still provoke. Confirm isolation
  actually holds by running the suite twice back to back, don't assume
  the flag does what it's supposed to. The same bounded branch may
  *add* rows for one launch — `003`'s seeded market history, so a UI
  test can exercise a ranking no real device has the history for yet —
  on two conditions (amended 2026-09-06, at `003`'s plan sign-off): the
  seed is gated on the store the app actually built being the in-memory
  one, never on reading the flag a second time, so the in-memory bound
  is structural and a test can show the seed refusing a persistent
  store even with every flag set; and it takes its own second argument,
  so the flag alone keeps starting from an empty collection and every
  existing UI test keeps the starting state it was written against.
- **When checking whether a mechanism fired, instrument the mechanism —
  don't inspect an artifact that might not reliably show it.** `T056`'s
  pull-to-refresh was reported as broken on `ScrollView` — a platform
  capability with years of history — because a synchronous action
  completes within a single frame, so its spinner is gone before any
  screenshot can catch it. "No visible spinner" and "the action never
  fired" look identical and mean opposite things; only one of them is
  true. What actually settled it was a `print` inside the action itself.
  The control test made it worse, not better: comparing against `List`
  seemed to confirm the finding, but `List` and `ScrollView` differ in
  how they *render* a completed refresh, not in whether `.refreshable`
  fires — the comparison wasn't isolating the variable it claimed to.
  Two things follow: verify a claim about behavior with a probe on the
  behavior itself, not a visual proxy for it; and a long-standing
  platform API is the least likely thing in the room to be broken —
  suspect the newest, most custom code first. `002`'s pre-merge sweep
  ran the rule the other way round: a reviewer suspected that dismissing
  the match sheet re-rendered it as the picker and fired a live search
  from the picker's `.task` — a trigger the view-model suite cannot see,
  since it lives in a view. Reasoning about SwiftUI's sheet lifecycle
  would have settled nothing either way; a file probe inside the service
  did, in one relaunch (it never fired). A `.task` inside sheet content
  is a mechanism to instrument once on the device before the tests are
  trusted to speak for it.
- A task is not "done" until its tests exist and the suites for what it
  touched pass; a spec is not done until its end-of-spec run is green.
  Claude Code should run the test command itself and show the result, not
  assert completion from reading the code.

## Dependencies

- No third-party Swift packages by default. Apple frameworks only
  (SwiftUI, SwiftData, Foundation, etc).
- If a task seems to need a third-party dependency, stop and ask rather than
  adding it.

## Project file safety

- Prefer adding new files via Xcode's own "New File" flow, or ask the user
  to add file/target membership by hand, over direct edits to `.pbxproj`.
- If a change genuinely requires editing `.pbxproj` (e.g. adding a new
  target), stop and flag it before doing so — don't fold it silently into
  an unrelated task.

## Involvement level

Decided 2026-09-03, per the `spec-driven-development` skill's
"Involvement level" section.

**Product owner.** The person owns `spec.md`, attests to behavior by
using the app at phase pauses, and decides escalations. They do not
approve technical work: `plan.md` and `tasks.md` are drafted by the
`sdd-planner` and signed off by the `skeptical-reviewer`, each phase
(and any task the planner marked for its own review) is reviewed by
the `skeptical-reviewer` rather than the person, and what reaches the
person is a spec-conformance summary, not an architecture review.
Implementation pauses after each phase unless the person says to run
further, and whenever something unexpected bears on spec adherence.

## Model policy

**Opus profile** (reconciled 2026-09-24, at the person's instruction,
with the `spec-driven-development` skill's constitution template as
changed on 2026-09-23/24; the profile itself was chosen 2026-09-19).
Opus for everything: top tier `opus`; implementation tier `opus`;
session tier `claude-opus-5-5` at medium effort. Every dispatch runs
at high effort — the agent definitions' own default — and only
orchestration runs at medium. Nothing runs on Fable: the planner and
sign-off dispatches carry no override, the close-out goes to
`sdd-implementer`, and the top-tier allowance fallback never applies.
Settings from the skill's `project/.claude/settings.opus.json`,
copied verbatim to this repo's `.claude/settings.json`. Opus is
`claude-opus-5-5` everywhere; `claude-opus-4-8` is not part of this
profile and appears here only if the person asks for it.

These names are the only place a model is spelled out; everything
below refers to the roles.

**History.** Experiment 1 (adopted 2026-09-11, the skill's
experiment-1 branch) ran the orchestrating seat and the top-tier
decisions on `claude-fable-5-1` at medium with `opus` implementing,
and a `claude-opus-4-8` fallback session model. Its results, recorded
2026-09-13 at `005`'s merge, are in `specs/005-stock-photos/tasks.md`'s
tier log: the seat was about a tenth of a spec's spend, 96 % of its
tokens cache reads, and the fallback was never needed. Partway
through `014-sold-side-parity` the person said to use Opus for every
role for the rest of that spec, and at its merge asked for that to
stand — recorded there as the fallback clause exercised by choice.
The prior policies (2026-09-04 through 2026-09-09) and their
measurements stay in `002`'s, `003`'s, `005`'s and `014`'s tier logs
as history; this section supersedes rather than deletes them.

### The role table

Every dispatch in this project resolves here. Cells hold tier names,
never model IDs, so switching profile re-points every row at once and
the names above stay the only place a model is spelled out.
"Override" means the orchestrator passes a per-call model override on
that dispatch; without one, the agent's own frontmatter applies, and
every agent definition defaults to the implementation tier except
`sdd-implementer-fable`, which pins the top tier's model at medium.
Under the Opus profile the top tier *is* the implementation tier, so
no dispatch in this project carries an override.

| Role | Dispatched as | Model | Effort |
|---|---|---|---|
| Spec conversation | the spec session itself | session tier | high (raised per session) |
| Plan and tasks draft | `sdd-planner` | implementation tier (no override) — trial from 2026-09-24, see below | high |
| Plan and tasks sign-off | `skeptical-reviewer` | top tier (no override) | high |
| Decision review | `skeptical-reviewer` | top tier (no override) | high |
| Task implementation | `sdd-implementer` | implementation tier | high |
| Close-out task | `sdd-implementer` | implementation tier | high |
| Device or browser pass | `general-purpose` agent | implementation tier | high |
| Per-task and phase review | `skeptical-reviewer` | implementation tier | high |
| Pre-merge sweep | `skeptical-reviewer` | implementation tier | high |
| Orchestration and bookkeeping | the session itself | session tier | medium |

**Trial, 2026-09-24, at the person's instruction: the plan-and-tasks
draft row runs at the implementation tier (no override).** Under this
profile that is the same model and effort the row already resolved
to, so the trial changes the row's wording and what a later move to
the Fable profile would inherit, not what runs today. It starts with
the first spec opened after this date — that spec's `tasks.md` tier
log records it as its first row ("plan-and-tasks draft at the
implementation tier, no override, trial from 2026-09-24, started with
this spec") so the change is dated in the log and not only here. It
persists until the person says otherwise; never infer its end.

**Moving a role.** Edit its row, nothing else. To change the
implementer, change the agent name in that row — both definitions
stay installed, so it is a word, not a reinstall. To move this
project to the Fable profile, change the three names above, swap the
settings file for the skill's `project/.claude/settings.json`, and
re-point the draft, sign-off, decision-review and close-out rows at
the top tier with an override (close-out to `sdd-implementer-fable`
at medium), in one commit.

**A change the person asks for gets written here before it is acted
on.** If they say to move a role — for one window, for this project,
for good — edit the row, note it in the current spec's tier log with
the date and which spec it changed at, and commit, in the same turn,
*before* the next dispatch. Then do it. A model preference that lives
only in a session's context is gone at the next session boundary and
the next session will not know it ever existed, which is the one
failure this whole repo-as-interface arrangement exists to prevent.
If the person frames it as temporary ("while my allowance is low"),
write the row with the condition and the date in the comment, so
whoever reads it next knows when it stops applying and can ask. Never
infer the end of a temporary change and revert it unasked.

- **The session runs at the session tier, at medium effort**, set in
  this repo's `.claude/settings.json` — written from the profile's
  settings file in the skill's `project/.claude/` (`"model"` set to
  the session tier's full ID, `"effortLevel": "medium"`, and a level
  under `"modelSettings"` for each tier's full model ID). If that file
  is missing or lacks these keys, recreate it from the template and
  commit it before dispatching anything; nobody creates it by hand.
  Project settings outrank user settings, so a model picked in the
  app's picker only affects the session it was picked in — new
  sessions in this repo start here regardless. The app's effort
  indicator may show the model's default rather than the level in
  effect; `/effort status` inside the session is the authoritative
  check. The orchestrating session takes many bookkeeping turns and
  re-sends its whole context on each one — the dominant cost of the
  workflow — and it makes no design decisions: it assembles bundles,
  dispatches, verifies, commits, and reports. The role never needs
  the top tier. If it drops the protocol (a skipped review, a stale
  `tasks.md` edit, a task done by hand), the first fix is high
  effort, one line in the same file.
- **The session tier never resolves a design question.** When triage
  finds a task that isn't routine, the session frames the question in
  Plan Mode — so nothing is touched meanwhile — and dispatches the
  `skeptical-reviewer` at the top tier on a decision bundle: the task
  line, the plan section, the acceptance criteria, and the options as
  the session sees them. It transcribes the recommendation into
  `plan.md` and dispatches what remains. A product question `spec.md`
  doesn't settle goes to the person instead.
- **Everything the person reads is plain language.** Pause reports,
  spec-conformance summaries, and questions use short sentences and
  everyday words — no task IDs, agent names, tier names, or internal
  shorthand unless the person asks — and assume the reader won't open
  `plan.md`. Say what can now be tried, where execution deviated from
  the spec and why, and what needs a decision. Technical detail
  belongs in `plan.md` and the commit log, not in the report.
- **What the person's walkthrough finds is a finding, not a task
  line.** When the person reports at a phase pause that something is
  wrong, the session restates it — which acceptance criterion, what
  they saw, what the spec says — and dispatches a diagnosis bundle to
  the `sdd-implementer` (the report, the restatement, the task line,
  the plan section, the acceptance criterion, the files). The
  implementer finds the cause and fixes it if the fix is routine and
  inside the footprint; otherwise it returns the diagnosis and
  options, which go to a decision review at the top tier. A fix is
  logged as a sub-lettered task; a finding that is really the spec
  being ambiguous goes back to the person as a product question. The
  session never diagnoses in place.
- **The top tier runs only where the role table says it does**: the
  `skeptical-reviewer` on plan/tasks sign-off and on decision reviews,
  and the close-out dispatch (the `sdd-planner` draft is on trial at
  the implementation tier, per the table). Under this profile that is the same model as everything
  else, so those dispatches carry no override. The agent definitions
  carry `effort: high`, which overrides the session's medium, so
  reasoning stays at full strength where it matters.
- **Spec conversations happen in a Claude Code spec session of their
  own**, at the top tier, never inside an implementation session. The
  spec session also runs planning once `spec.md` is approved — the
  planner dispatch, the sign-off, the spec-conformance summary — and
  ends when `plan.md` and `tasks.md` are final, with a new session
  (not `/clear`, which keeps the model) whose opening prompt is the
  spec session's last message. A session in this repo opens at the
  session tier at medium, so a spec session states its model and
  effort first (`/effort status`) and asks the person to raise effort
  to high for this session (`/effort high`) before continuing. The
  next session opens at medium again from `.claude/settings.json`.
  (The project's very first spec, `001`, with no codebase yet,
  happened in chat; `012` and `003` were the first written in a
  Claude Code session.)
- **The `skeptical-reviewer` runs at the implementation tier by
  default** (its definition says `opus`) for per-phase reviews, the
  per-task reviews the planner marks, and the pre-merge sweep. Each
  review gets a single bundle file assembled with shell — diff, task
  lines, plan sections, acceptance criteria; for the sweep, the
  documents and the spec's full diff — and reads nothing else. Stage
  before cutting the diff (`git add -A`), so untracked files appear in
  it. `tasks.md` states which phases are foundational and which tasks
  are marked `review: per-task` — an orchestrator left to guess
  guesses "all of them."
- **Review loop cap**: one review and at most one re-review per
  invocation — task, phase, sign-off, or sweep. The re-review sees the
  findings and the fix diff only. Blocking means it would fail an
  acceptance criterion or a test, or contradicts `plan.md` or
  `CLAUDE.md`; nothing else blocks. Anything open after the re-review
  goes to the tier log and the sweep; a blocking finding still open
  after a sign-off's re-review is fixed by the orchestrator directly
  and logged, not sent around a third time.
- **Implementation runs in the subagent the role table names** — the
  task implementation row for ordinary tasks, the close-out row for
  close-out — one task per dispatch, sequentially. Neither is
  re-decided per spec: the table is the answer until the person
  changes a row. The orchestrating session triages each task,
  dispatches routine ones on a task bundle assembled with shell (task
  line, plan section, acceptance criteria, files, the pattern file to
  copy), and on return verifies with the verification command below —
  re-run by the orchestrator for tasks marked `review: per-task`,
  taken from the implementer's verbatim output otherwise — never by
  re-reading the diff. Only the orchestrator edits `tasks.md` or
  commits, and the orchestrator never implements second-look notes or
  does device or browser checks by hand.
- **The close-out runs before the pre-merge sweep, on a bundle that
  carries the evidence** (adopted 2026-09-24 from the skill's
  `references/collaboration-workflow.md`). The orchestrator assembles
  it with shell, as for a review bundle: each acceptance criterion
  with the test names or Done notes that satisfied it, the walkthrough
  list and what the person said at each pause, the tier log, the
  spec's summary and its decided lines, the `ROADMAP.md` entries this
  spec touches, and the previous spec's `DECISIONS.md` section as the
  shape to copy. **The dispatch forbids full reads of `spec.md`,
  `plan.md` and `tasks.md`.** The close-out drafts the `ROADMAP.md`
  and `DECISIONS.md` text into a file on the branch, to be applied to
  `main` after the merge, updates the README if user-facing behavior
  changed. The end-of-spec run ("What runs when", under Testing) comes
  next, dispatched on its own or run by the orchestrator. Only then is the
  sweep dispatched, so it verifies the close-out instead of pre-dating it.
  The skill measured why the bundle matters: on the same model, a
  close-out allowed full reads that hunted its own evidence for 23
  criteria took 111 turns and $12.38; one handed the bundle and told
  not to read the documents took 24 turns and $0.99.
- **A device or browser pass runs in a `general-purpose` agent, never
  in the implementer** (adopted 2026-09-24 from the same reference,
  replacing the policy gap `005` logged): both implementer definitions
  have no simulator or browser tools, so a task whose Verify criterion
  needs one gets it from the person's walkthrough at the phase pause
  or from a `general-purpose` agent the orchestrator dispatches for
  that check alone. Don't write a task whose verification the
  implementer cannot perform and then read its report as if it had.
  A dispatched pass costs mostly re-read context, not thinking — the
  skill's measured one ran 319 turns and $17.19, three quarters of it
  cache reads as it kept every screenshot — so three habits bound it:
  **fold waits into the next call** (`sleep 2 && <screenshot>`, or
  wait on a condition, never a bare sleep turn); **one dispatch per
  checklist section**, each given only its own section and returning
  a short pass/fail list, so context resets instead of compounding;
  and **leave the pass only what needs eyes** — a check with a
  deterministic answer (an element exists, a label reads right, a tap
  reaches the right screen) belongs in the automated UI tests the plan
  already names, and the device pass keeps layout, motion and feel. A
  smaller model is not the lever; the bundle discipline is.
- **One implementation session per spec.** It opens when `plan.md` and
  `tasks.md` are final and ends at the merge; a phase pause is a pause
  in it, not a boundary — the person attests and says continue.
  `/compact` if the context grows large; never clear or compact
  mid-task. `/clear` is not part of the workflow: both session
  boundaries are new sessions.
- **Two pauses end with a continuation prompt, and only two**: plan
  and tasks final, and the merge with the next spec waiting on
  `ROADMAP.md`. At those the report's last item is the exact prompt to
  paste into the next session, in its own fenced block. It names the
  spec directory, the files to read, where to resume, the involvement
  level, the pause cadence, and any effort switch the next session
  needs. Write anything the next session needs to a file first; the
  prompt points at files. If nothing can proceed until the person
  decides something, say so instead.
- **A phase pause never ends with a continuation prompt.** The phase
  report ends with what to check in the app and how to say continue —
  nothing else. The session cannot know whether the person is about to
  stop, so a rule conditioned on that produces a prompt at every phase.
  If the person says they are stopping, or asks for a prompt, write one
  then, as the next message — the resume form from the first unchecked
  task. Asked for, it costs one turn; volunteered, it costs the session.
- **Batch the bookkeeping**: commit, checkbox, and tier-log row in one
  shell command; bundle assembly and dispatch back to back. Every turn
  saved is one fewer re-send of the whole context.
- **Fallback**: none under this profile. Every role already runs on
  the one model and one allowance, so there is no top-tier allowance
  to run out of and no step-down to make. If the person asks for a
  different session model for a window, that is a role-table edit per
  "A change the person asks for" above, not a fallback.
- **Escape hatch**: two failed verifications on one task, or a "stopped
  on a judgment call" the orchestrator considers well-specified, and
  the orchestrator does that task itself, noting the miss in
  `tasks.md`.
- **Lighter implementer**: off. <!-- Turn on per project once a
  spec's tier log justifies it: "the session tier for tasks with
  an automated Verify check, a named pattern file, and a small
  footprint." -->
- **Log token usage per implementer run and per reviewer invocation**,
  plus tier misses, in `tasks.md`'s tier log for every spec, and
  compare against the previous spec before treating a policy change as
  settled — `002`'s and `003`'s tier logs are the pre-experiment
  baselines, `005`'s the experiment-1 rows, and `014`'s the first half
  spec on the Opus profile.

## Spec-driven workflow

This project follows spec → plan → tasks → implement, gated by review
between each phase — the person's or the `skeptical-reviewer`'s, per
the involvement level above. Artifacts live in `specs/<NNN>-<slug>/`:

- `spec.md` — what and why, user-facing behavior, acceptance criteria,
  explicit non-goals. No implementation detail.
- `plan.md` — technical design: types, data flow, what changes where.
- `tasks.md` — ordered, small, independently verifiable tasks.

Authorship: `spec.md` is written in the spec conversation — which,
now that this project has shipped code, happens in a Claude Code
session of its own at the top tier, per the model policy above, and
ends when the spec is approved. (`001` was written in chat, before
there was a codebase; `012` and `003` were the first written in a
Claude Code session.) The person makes the product decisions, the
resulting `spec.md` is committed to the spec branch marked **Draft**,
and it is human-approved before `plan.md` is drafted against it.
Because shipped code is now what plans extend, the `sdd-planner`
subagent drafts `plan.md` and `tasks.md` — at the top tier, from a
planning bundle (the spec, the previous spec's plan and tasks as the
pattern, the file listing), against the actual codebase — and the
orchestrator commits them to the spec branch with the PR still in
draft. Both are signed off before any implementation task starts: at
the product-owner level by the `skeptical-reviewer` (blocking findings
fixed and re-reviewed), with the person receiving a spec-conformance
summary to approve; at the technical-lead level by the person
directly. If planning surfaces something that is actually a product
decision — scope, user-facing behavior, a spec contradiction — it goes
back to the person rather than being settled in `plan.md`. (Amended
2026-08-30, 2026-08-31, 2026-09-03, 2026-09-06 and 2026-09-07; the
reasoning for moving plan authorship out of chat once code exists is
in `DECISIONS.md`, 2026-08-30.)

Do not begin implementation on a feature without an approved spec and
plan in that feature's directory. When resuming a session, check
`specs/<feature>/tasks.md` for current state before doing anything else.

## Collaboration workflow

If the `spec-driven-development` skill is installed
(`~/.claude/skills/spec-driven-development/` or a project-level
`.claude/skills/`), its collaboration workflow applies automatically —
routine tasks proceed normally, real decisions resolve via Plan Mode and
the `skeptical-reviewer` subagent, and beyond the pauses their
involvement level defines, the person is looped in only when something
in the design turns out infeasible or needs real rework, or a
previously-unknown consideration surfaces that would materially change
the project's direction. Nothing needs to be repeated here.

## Verification

The verification command for this project is:

    scripts/verify.sh

It builds the app and runs the unit suite (`TroveTests`) on the
simulator, then prints a short summary instead of the raw log: compile
errors, test failures, the count lines, and the last 40 lines with the
per-test and CloudKit chatter filtered out. It fails on its own if no
test-count line appears, since a bad `-only-testing:` selector runs
zero tests and still reports success. `scripts/verify.sh ui` runs the
UI suite instead and `scripts/verify.sh all` runs both. **A task runs
only the suites it touched**, by naming them or their files:

    scripts/verify.sh MoneyEntryTests SaleCopyTests

A UI test is named with its target and class,
`TroveUITests/TroveUITests/testName`. The full suites run once, in the
end-of-spec run (amended 2026-12-24; see "What runs when"). Raw build logs are the largest single thing an agent can put in its
context; every verification — implementer, reviewer re-run,
orchestrator check — uses this command and nothing more verbose.

After any implementation task, Claude Code must run that command on the
task's suites and report its actual output, not a paraphrase.

A task is not complete until that output is green. Do not weaken, skip,
or delete a test to make it pass — if a test seems wrong, flag it and
ask. When the task was dispatched to the `sdd-implementer`, its verbatim
output is the verification; for a task marked `review: per-task` the
orchestrator re-runs the command itself before committing.

## Git conventions

- **One branch per spec, not per task or phase.** When starting work on
  a spec (e.g. `specs/001-core-inventory/`), create and switch to a
  branch named after that spec's folder (e.g. `001-core-inventory`)
  before making any changes. Commit into that branch as work proceeds.
  Do not create additional branches per task or phase within a spec —
  that's finer-grained than useful here.
- **Never commit code directly to `main`.** All implementation work
  happens on a spec branch. **One documented exception, amended
  2026-09-19 at the person's instruction and widened 2026-10-01:
  documentation-only changes may be committed straight to `main`** —
  `specs/ROADMAP.md`, `DECISIONS.md`, `README.md` and prose like them
  ("Documentation updates do not need their own branch", at `018`'s
  merge; until then the exception was the roadmap alone). The roadmap
  is a backlog, not part of any spec's deliverable — an entry added or
  re-read between specs belongs to no branch — and the same holds for
  the decisions log and the README once a spec has merged: routing
  them through a branch produces a pull request whose entire diff is
  prose that needs no review. The exception stops at prose: anything
  touching code, a test, or a spec's own `spec.md`/`plan.md`/`tasks.md`
  still takes a branch, and a documentation edit made *during* a spec
  still rides that spec's branch rather than jumping to `main`.
- Opening the pull request early, as a **draft**, right after the branch
  is pushed, is fine and even encouraged — it gives a running diff to
  review on GitHub alongside each phase, separate from your own summary.
  What matters is that it stays in draft, unmerged, until every task in
  the spec's `tasks.md` is complete and verified — only then mark it
  "Ready for review" and merge. Never merge partway through a spec, even
  if an individual phase looks done.
- Keep the default `Co-Authored-By: Claude` attribution on commits and
  PR descriptions — don't strip it. It's accurate and worth keeping for
  a project meant to demonstrate an AI-assisted workflow.
- Never force-push.
- **Never delete a remote branch** (added 2026-10-07, at the person's
  instruction, at `020`'s merge). A spec's branch stays on the remote
  after its pull request merges — no `git push origin --delete`, no
  `gh pr merge --delete-branch`, no "delete branch" on the pull request,
  and no pruning of merged remote branches as tidying. The remote
  branches are the record of how each spec was built. Deleting a merged
  *local* branch is a separate matter and is not forbidden by this rule;
  if in doubt, leave it and ask.
- **A bug found in already-merged code gets its own small branch**
  (`fix/<short-description>`), never a reopened spec branch — that
  branch's job ended at merge. Not a new spec either, unless the fix
  turns out to need substantial rework or reveals a genuinely new
  design question, in which case treat it as one (see the
  `spec-driven-development` skill's "Bugs found after a spec ships"
  section). If the fix corrects a real misunderstanding about how the
  system works, update the relevant spec's `plan.md` in place, even
  though that spec already shipped.

## Commits

- One commit per completed task where practical, referencing the task ID
  from `tasks.md` — made by the orchestrating session after its own
  verification, never by the implementer subagent.
- Commit messages describe what changed and why, not "implement task 3".
