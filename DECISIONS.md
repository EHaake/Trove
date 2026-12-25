# Decisions & Context Log

Repo-wide, not spec-specific — lives at the root alongside `CLAUDE.md`.
This captures reasoning and context that shaped the project but doesn't
fit into `CLAUDE.md`'s directives or the specs' structured docs. Mostly
product/business-side decisions made in conversation. Purpose: survive a
fresh chat or a new Claude Code session without the reasoning getting
lost, even though the *outcomes* of these decisions are also reflected
in the other files where relevant.

## App identity

- **Name**: Trove. Runner-up was Flywheel (leaned into the buy-sell-buy
  mechanic more literally; Trove won on being a better standalone brand
  word — short, works as an icon name, implies "a collection worth
  having" rather than describing the mechanism).
- **Subtitle**: "Your Gear, Valued." Added because "Trove" alone
  collides with at least three existing App Store apps (a trading-card
  app, an investing app, an eBay-alerts app) — Apple doesn't require
  unique names, but the subtitle is the practical disambiguation tool in
  search results (30-character cap).

## Bundle ID and Apple Developer Program

- **Bundle ID**: `com.erikhaake.trove` (lowercase), chosen over a
  studio-name-style prefix. Reasoning: the bundle ID is invisible to
  users — the public "Seller" name on the App Store comes from Individual
  vs. Organization enrollment in the Developer Program, not from the
  bundle ID string. It also doesn't lock in naming for future apps, since
  each app picks its own bundle ID independently. Cheap to change before
  first submission; effectively impossible after (a new bundle ID means
  a brand-new App Store listing, losing any reviews/ratings/history).
- **Developer Program membership**: lapsed/expired at the start of this
  build. Decision: build now on the free Personal Team (covers local
  build/run, and CloudKit development against your own iCloud account),
  renew the $99/year membership only when actually ready for TestFlight
  or App Store submission. Not needed before then.

## Studio/brand name for future apps

Explored at length — see `studio-name-brainstorm.md` for the full
candidate list (~30 names across math/philosophy/navigation/photography/
music themes) and the rules of thumb that emerged: a real, existing
dual-meaning phrase beats an invented portmanteau; the name should read
as a noun, not a verb/instruction (this is why "Steering the Manifold"
was rejected in favor of trying to find a noun-phrase alternative); avoid
words with a negative connotation even if the wordplay is sound (this is
why "Drift" was dropped despite fitting well). No name has been settled
on. Current status: proceeding with the personal name
(`com.erikhaake.trove`) for Trove specifically; the studio name is a
parallel, non-blocking exploration, picked up in its own chat.

**On the App Store "Seller" name specifically**: decided not to pursue
this. Showing a studio name there instead of a personal legal name
requires enrolling with Apple as an Organization, which requires being
an actual legal entity (LLC or corp — Apple explicitly does not accept
DBAs or trade names for this) plus a D-U-N-S number and a verification
call. Not worth forming a company purely to change a display string;
the threshold for revisiting this is real revenue or a real business
reason, not branding preference. This doesn't affect the studio name's
other uses — bundle ID prefixes for future apps, informal branding,
a portfolio site — none of which need Apple's involvement at all, since
Apple never verifies that a bundle ID's reverse-DNS prefix corresponds
to anything real. Trove and any near-term future apps ship under the
personal Apple Developer account regardless of what the studio name
ends up being.

## Market values (`002`, shipped 2026-09-05)

The product decisions themselves are numbered 1–37 in
`specs/002-live-market-value/spec.md`; this records the reasoning that
reaches beyond that spec.

- **The first network dependency, and the first unsynced store.** Until
  `002` every byte the app held was the person's own and synced through
  their private CloudKit database. Market figures broke both habits on
  purpose: they are Reverb's data, not the person's, so they live in a
  second SwiftData configuration (`MarketLocal.store`) that never syncs
  and is deleted with the match — which is also what Reverb's retention
  terms ask for. Only the match (a product identifier) and the item's
  year ride on the synced model. The two-store pairing was the one
  architectural risk in the spec, so its spike was the first task, and
  the fallback it insured against (a second `ModelContext` threaded
  through five view models) was never needed.
- **Reverb over a crawler; eBay deferred.** No marketplace offers sold
  prices to a non-partner app, so the honest figure is an *asking*
  price, shown beside the person's value and never in place of it.
  Reverb's catalog and listings are free, catalog-keyed,
  condition-tagged and inside its terms. Building a crawler for
  eBay/Facebook was declined: it breaches every relevant site's written
  terms and adds a server and a new privacy posture. eBay's own API
  needs a hosted proxy (its token secret cannot ship in an app) and a
  decision to accept partner-only production access — the two
  prerequisites on the roadmap's eBay entry.
- **Reverb's terms put four obligations on the app, and each has one
  home.** The attribution line, verbatim, in Settings › About
  (`MarketCopy.attribution`, pinned by test); a displayed contact
  address, also in About and sent as the `User-Agent` on every request
  (`MarketCopy.contactAddress` — provisional, the person's own until
  publication, a two-file swap with `PRIVACY.md`); a privacy policy of
  the app's own, `PRIVACY.md` at the repo root, linked from About and
  the one-time notice; and a link back to the product wherever its data
  is shown, the candidate picker included. Two prohibitions — no
  retention beyond a reasonable period, no analytics/ML/scraping — are
  met by the per-match retention rules and by computing nothing across
  items.
- **The `010` line restated for a per-device fact.** `010` settled that
  a device-local fact never gates a synced write; `002` kept it: the
  figure never blocks adopting, editing or syncing, and there is no
  launch sweep over local rows (plan Q18) — nothing is fetched on
  launch, on appear or in the background, only on the person's tap, a
  pick, or the Settings walk.
- **Constitution amendment reconciled (spec Decision 19).** The
  routing rule below says `CLAUDE.md` edits go to `main` post-merge; the
  constitution's own "amend first, in its own commit" rule won for an
  amendment a spec contradicted (pulling values from marketplaces →
  an indicator beside the value). The amendment landed on the spec
  branch before implementation; this entry is the post-merge record.
  The same precedence applies next time: a spec that needs the
  constitution changed amends it first, wherever the commit lands.
- **A fifth routing bucket: `PRIVACY.md`** (plan Q20). Repo-root, but
  not repo-wide in the sense of `CLAUDE.md`: it describes shipped
  behaviour, so it travels with the branch that changes what it
  describes, like `design/` and `docs/`. Its test
  (`PrivacyPolicyTests`) reads it by `#filePath` and pins the notice
  text, the address, and each row of the retention table.
- **Blob URL first, GitHub Pages later (spec Decision 18).** The policy
  link points at the GitHub blob URL, which works the moment the branch
  merges; Pages is a later one-line `fix/` swap. "Is published" was the
  one criterion clause that could only become true at merge.
- **A corrupt local store never ends in `fatalError` (plan Q21).** The
  container builder's third attempt deletes the *local* store's files
  (never the collection's `default.store`) and rebuilds; the assertion
  that it is never handed the collection's URL caught a mutation that
  would have deleted the person's data. Market figures are recoverable
  by a refresh; the person's items are not.
- **The live network is touched twice in a spec's life, and by no
  test.** Once by the fixture-recording script, run by hand, whose
  trimmed responses are committed under `TroveTests/Fixtures/`; once by
  the device pass. `TroveTests` stubs every `URLSession` and an
  unregistered URL fails as `.unsupportedURL`. The rule is in
  `CLAUDE.md`'s Networking bullet; `002` was its first application.
- **The first spec under the model policy** (`CLAUDE.md`, 2026-09-04).
  From T009a on, routine tasks went to the `sdd-implementer` one tier
  down, with the orchestrator re-running build and tests itself before
  each commit; foundational tasks got a per-task `skeptical-reviewer`
  pass on a diff bundle. `tasks.md`'s tier log holds the evidence:
  about 2.97 M implementer tokens and 1.43 M reviewer tokens across 42
  logged runs, no escape-hatch redo (one task handed two stale doc
  widths back to the orchestrator), and a pre-merge sweep at the top
  tier whose single blocking finding was settled by instrumentation
  rather than argument. Compare against the next spec before treating
  the policy as settled.

## Stock photos (`005`, shipped 2026-09-13)

The product decisions are numbered 1–7 (plus the P-items) in
`specs/005-stock-photos/spec.md`; this records what reaches beyond that
spec.

- **The second network dependency, and the first one that stores what
  it fetches.** `002` established the posture — on demand only, a
  one-time notice, a policy that names the service. `005` reuses all of
  it for Wikimedia Commons and breaks one half of it deliberately: the
  bytes stay. A market figure is Reverb's data about a moving market, so
  it lives in an unsynced local store and dies with the match; a stock
  photo, once picked, is a file the person is licensed to keep, so it is
  an ordinary `Photo` row on the synced store. Two outside services now,
  each with a notice, and one of them leaves something behind.
- **Wikimedia Commons because storing is allowed at all.** Unsplash and
  Pexels were ruled out on their terms (no storing a copy, and their
  content is artistic rather than product photography); Reverb's own
  catalog image is hotlink-only and matched-music-only. Wikimedia's
  CC-BY / CC-BY-SA / CC0 / public-domain files are the only ones that
  can be *kept* — which is what makes a fetched photo sync to a second
  device and show with no network, the same as a photo the person took.
  The licence set is enforced in code (`StockPhotoLicence.classify`) and
  the credit is composed in one place, because the permission depends on
  the attribution travelling with the image everywhere it appears,
  including the PDF export.
- **A fetched photo syncs; `002`'s figures still don't — and the policy
  says both.** This is the one place the two network features differ in
  what the person can observe, so `PRIVACY.md`'s retention table and its
  iCloud section each state it in a line a test pins whole. The reason
  isn't a change of mind about sync: it's that the figures are somebody
  else's data held under retention terms, and the photo is the person's
  to keep.
- **The notice flag is one `UserDefaults` bool, not a row in `002`'s
  local store** (plan Q7). A per-device acknowledgement is the lighter
  pattern `004` used for the appearance choice, and reusing
  `MarketDeviceState` would have made `005` depend on `002`'s two-store
  arrangement for a single boolean. The cost showed up immediately, and
  is recorded in the process note below: a flag outside the SwiftData
  store is a flag `-uiTesting` doesn't reset.
- **`AppContact` is a unification candidate, not done here** (plan Q6).
  Wikimedia's User-Agent policy asks for a contact address exactly as
  Reverb's terms do, so `StockPhotoCopy.contactAddress` now holds the
  same real address as `MarketCopy.contactAddress`. `005` kept it
  self-contained rather than depending on `002`'s copy; the moment a
  third service or a publication-time address swap arrives, the two
  should become one `AppContact` and each `Copy` type should read from
  it. Both are pinned by placeholder guards, so the duplication is
  visible rather than silent.
- **Self-containment from `002` holds for copy and services, not for
  view chrome.** `005`'s notice and its Find a photo… actions reuse
  `002`'s button chrome as it stands — `marketFilledChrome`,
  `marketOutlinedChrome` and `MarketButtons`' hit/notice heights — in
  `PhotoNoticeView` and all four detail/form screens. Duplicating a
  button style to keep the `market` prefix honest would have been two
  identical modifiers drifting apart; the chrome is app-wide styling
  that happens to have been written for `002`. The `market` prefix is
  now a misnomer, and a generic rename (`noticeFilledChrome` or
  similar) is **deferred** to whichever spec next touches all its call
  sites.

## Marking something sold (`006`, shipped 2026-09-15)

The product decisions are numbered 1–14 (plus the P-items) in
`specs/006-mark-as-sold/spec.md`; this records what reaches beyond that spec.

- **The sale is four fields and a link on `Item`, not a `Sale` model** (plan
  Q1). The deciding reason is sync, not tidiness: stored properties travel as
  one CloudKit record, while a relationship is a second record that can arrive
  before or after its item — so a second device could briefly show a sold item
  as owned, or a sale pointing at nothing. Three consequences fell out of the
  same choice: every reader tells the two sides apart with one stored-property
  predicate (`soldDate == nil`), usable inside a `#Predicate` and in memory
  alike; "Return to collection" is nil-ing five fields, with no row to delete
  and no orphan to leak (the `PhotoSelection.orphaned` class of bug cannot
  arise); and `TroveSchema.models` is unchanged, so `002`'s store-disjointness
  pin needed no edit. The cost is four nil columns on every unsold item, paid
  knowingly. The general rule worth keeping: **when a fact belongs to a record
  and arrives with it, make it a field; reach for a relationship when the fact
  has its own identity or repeats.** An item is sold once, whole, so it has
  neither.
- **The Owned / Sold side is plain view-model state, with one intent that
  changes it** (plan Q4, Q15). Nothing persists the side, so "the tab opens on
  Owned at every launch" is true by construction rather than by a reset
  somewhere — there is no stored value that could be wrong. And because the
  sign-off found that a CSV exported from the Sold side would otherwise inherit
  the Owned side's category and search narrowing with no chip on screen to say
  so, `show(_ side:)` is the only way the side changes and it clears every
  narrowing in both directions; `side` is `private(set)`, so binding a control
  straight to it does not compile. The rule this is an instance of: **when two
  views share one view model, make the switch between them an intent, not a
  setter** — the state that must be reset lives in the same function as the
  change that invalidates it.
- **Copy and colour have one home each, and they are different homes.** Every
  string `006` fixes lives in `SaleCopy` (a `Trove/Models/` file: Foundation
  only, no SwiftUI, no colour), pinned whole by its tests and read by the views
  — the `MarketCopy` / `StockPhotoCopy` pattern, for the same reason, that two
  surfaces saying the same thing must not drift apart. The *colour* rule lives
  on the model as a boolean — `SaleOutcome.isLoss` for one sale and, after the
  Phase 5 review, `SaleTotals.isLoss` for a sum — and each view maps that to
  `accentRustText` / `accentMossText` itself. The review finding is the part
  worth remembering: the loss-over-a-sum rule had quietly grown two spellings
  (a card building a `SaleOutcome` over a delta, a list reading the sign
  directly), which a scan could not see until the rule had a name. **A
  predicate that decides an appearance belongs on the model with a name, not
  inline at each surface**; the scan that pins the surfaces to it is only as
  good as that name existing. Related and separate: the word carries the
  meaning and the colour only repeats it — "Gain $350 vs paid" / "Loss $150 vs
  paid" / "At cost" (spec Decision 11), so nothing is lost to a colour-blind
  reader or a greyscale print.
- **Import treats a sale as a pair, and counts the drop once** (plan Q6, R3). A
  row is a sold item only if both `Sold Date` and `Sale Price` parse; either
  half alone imports the item unsold and reports **one** counted default, not
  one per non-blank cell — an import report that overstates the damage is as
  misleading as one that hides it. Two asymmetries are recorded rather than
  smoothed over: a negative price is already unreadable to `012`'s parser, so
  it drops as "price unreadable", while a future sold date imports as written,
  because the parser has no clock and `Purchase Date` has always been accepted
  unbounded. The sheet's future-date bound is a data-entry courtesy; import
  trusts the file.
- **A second UI-test seed, and the conditions under which a seed may add
  rows.** `-seedSold` is the first use of `CLAUDE.md`'s amended `-uiTesting`
  rule — a test-only branch that *adds* data for one launch rather than only
  losing it — and it holds to both conditions the amendment set: it is gated on
  the store the app actually built being in-memory (never on a second read of a
  launch argument), so the bound is structural and a test can watch it refuse a
  persistent store; and it takes its own argument, so `-uiTesting` and
  `-seedSellPlan` alone keep the starting states every existing UI test was
  written against. It writes through `ItemSaleStore.markSold` rather than
  setting fields directly, so the seed cannot produce a shape the app itself
  could not, and its test reads the seeded totals back through
  `SaleOutcome.totals` rather than a third hand-written sum.
- **What the person's walkthrough changed, and why it took measurement**
  (spec Decisions 12–14, at the Phase 4 and Phase 5 pauses). Three of the four
  findings were about how the app *moved* or what it *said*, not what it
  computed. An Owned side emptied by selling now has its own empty state
  ("Everything's sold. Add something new.") instead of the first-launch "No
  gear yet", because the person has been using the app rather than just
  installing it. The Sold side keeps its stats line at zero sales ("0 sold ·
  $0") so the switch above it never moves — the jump the person saw measured
  19.7 pt, and only with an empty collection, which is why the seeded
  simulator had not shown it. And the stutter under that switch was not the
  cause anyone reasoned their way to: a `matchedGeometryEffect` pair across an
  `if isActive` insert/remove is a *structural* change that `.animation(_:
  value:)` never covered, so the fill crossfaded — a 22 % brightness dip while
  the travel stepped at about 20 Hz — and it took a screen recording with
  per-frame timing to see that, since a screenshot cannot show motion at all.
  It ships as one rectangle with an animatable offset. **Two general notes**:
  any other `matchedGeometryEffect` across an insert/remove in this app is a
  silent crossfade wearing the source code of a slide; and a layout finding a
  person reports should be reproduced with *their* data shape before it is
  diagnosed. The fourth, Decision 14 — a sell plan keeps listing its sold items
  under the empty state, each row marked sold — changed an accessibility label
  (the row now announces "Sold" first) and broke a UI-test helper that matched
  name-first. The miss is recorded in `tasks.md`: **a view change that alters
  an accessibility label must verify the UI suite, not just the unit suite.**

## Process and tooling notes

- **Git routing**: edits to `CLAUDE.md`, `specs/ROADMAP.md`, and this
  file go to `main` directly (repo-wide) — in practice through a
  `fix/docs-<spec>-shipped` branch and PR right after each merge, never
  a direct push. Edits inside `specs/<feature>/` go to that feature's
  own branch. Three more buckets, settled by how `011`–`013` actually
  moved (recorded 2026-09-02): **`design/`** (`brief.md`, `tokens.md`)
  and **`docs/`** travel with the feature branch that changes what
  they describe — tokens are "as implemented", the CSV reference is
  the contract's paper half; **`README.md`** splits — a feature
  sentence that becomes true on the branch (T015 of `013` reworded the
  import bullet when the template moved) goes with the branch, while
  the Status paragraph, the tree and the specs listing wait for the
  post-merge docs pass, since they describe what `main` has. See
  `CLAUDE.md`'s Git conventions section for the full
  branch-per-spec / draft-PR workflow this implements.
- **Model and effort**: originally tiered per phase (Opus 5 for
  foundational/logic-dense phases, Sonnet 5 for mechanical ones — see
  `tasks.md`'s "Model and effort per phase" table). Later switched to
  running Opus 5 across all tasks for the remainder of the build, for
  peace of mind on a first SDD project — upgraded to a Max x5 plan
  specifically to support this. The phase-tiered table in `tasks.md` is
  now historical context for why each phase was originally built the way
  it was, not a live instruction. **2026-09-24: reconciled with the
  Solowright skill's 2026-09-23/24 change.** `CLAUDE.md`'s model policy
  now reads as the skill's **Opus profile** with a role table — every
  row `claude-opus-5-5`, no overrides, no fallback session model
  (`claude-opus-4-8` dropped from `.claude/settings.json`, which is the
  skill's `settings.opus.json` verbatim). Two rules adopted from the
  skill's `references/collaboration-workflow.md` at the same time: the
  close-out runs on an evidence bundle and its dispatch forbids full
  reads of `spec.md`, `plan.md` and `tasks.md` (the skill measured
  $12.38/111 turns against $0.99/24 turns for the two shapes); and a
  device or browser pass runs in a `general-purpose` agent, one
  dispatch per checklist section, waits folded into the next call,
  deterministic checks moved to automated UI tests. The plan-and-tasks
  draft row is on trial at "implementation tier (no override)" from
  the same date; the first spec opened afterwards records the start in
  its tier log.
- **Claude Code context management**: prefer `/clear` at phase
  boundaries over `/compact`, specifically because this project's
  discipline of keeping real decisions in the actual files (not just in
  conversation) means a cleared session loses very little — `CLAUDE.md`
  re-reads automatically. Use `/compact` instead only when mid-task and
  reluctant to interrupt.
- **This chat (claude.ai)**: no manual compact/clear command exists here
  — context is managed automatically, on a rolling basis. When starting
  a fresh chat for this project, make sure the Trove project's knowledge
  base has current versions of all files first — it's a manual-upload
  snapshot, not a live sync to the repo.
- **Working across two machines (desktop and laptop)**: the first
  concrete incident of this — a laptop `main` diverged from `origin/main`
  after a long desktop-only stretch, caught only when a push was
  rejected. Fixed cleanly with `git pull --no-rebase` since the two
  histories touched different parts of the same files, but the standing
  habit going forward is to check *before* editing, not after a rejected
  push: `git fetch && git status` on whichever machine is in use, before
  touching any file, every time work resumes there. Non-destructive,
  cheap, and would have caught this before any new content was written
  against a stale base rather than after. Worth running against both
  active branches (`main` and whatever spec branch is current) if a
  session is expected to touch both.
- **The collaboration workflow moved from ad hoc to a formal skill.**
  What started as a hand-written "Collaboration workflow" section in
  `CLAUDE.md` (routine tasks proceed, real decisions get a subagent
  check, the person is looped in only for infeasibility or a
  direction-changing unknown) was generalized into a portable
  `spec-driven-development` skill and a `skeptical-reviewer` subagent,
  installed once at the user level
  (`~/.claude/skills/spec-driven-development/`,
  `~/.claude/agents/skeptical-reviewer.md`) so every project gets it
  automatically rather than needing its own copy. `CLAUDE.md`'s section
  is meant to shrink to a short pointer to the installed skill once that
  swap actually lands. A second instance of the machine-sync gap noted
  above surfaced while confirming this: the section briefly looked
  missing entirely when reviewed from the desktop, which simply hadn't
  pulled the laptop's earlier push yet — not a lost commit, the same
  class of incident happening again from the other direction. A
  `.github/PULL_REQUEST_TEMPLATE.md`, built for the companion
  `spec-driven-development-template` repo, was retrofitted into this
  repo around the same time.
- **One claude.ai chat per spec, plus one standing administrative
  chat.** After `001` shipped, the single long project chat that had
  carried the whole v1 build (design, reviews, workflow-tooling, git
  troubleshooting, all of it) had become an everything-drawer — the
  same anti-pattern the methodology avoids at the file level, at the
  conversation level. Going forward: one dedicated chat per spec
  (`010`'s scoping and reviews live in their own chat, `011`'s in
  another), and the original long chat is kept as the standing home for
  administrative and workflow-tuning discussion that isn't spec-specific.
  This works precisely because the durable context lives in the repo and
  the Project knowledge base, not the chat log — a fresh spec chat needs
  no prior chat history, only current files. **Before starting a new
  spec chat, refresh the Project knowledge base with current versions of
  the repo files** (at minimum `CLAUDE.md`, `ROADMAP.md`, `DECISIONS.md`,
  and the relevant spec's docs) — the knowledge base is a manual-upload
  snapshot, not a live sync, and a stale one starts the new chat with a
  subtly wrong picture. The `spec-driven-development` skill applies
  automatically to every chat regardless, so working style carries over
  without being re-established.
- **`plan.md`/`tasks.md` authorship moved into Claude Code (2026-08-30,
  during `011-data-export`).** This is the entry `CLAUDE.md`'s
  authorship-split amendment points at; it was written after the fact
  (the T019 close-out found the pointer dangling). The original rule
  placed `plan.md` authorship in the chat conversation alongside
  `spec.md` — written when the project had no code, so a plan could be
  authored anywhere. With an established codebase that stopped being
  true: a plan's quality depends on ground truth only the repo has
  (actual model definitions, view structure, injection shapes), and the
  chat's knowledge-base snapshot is a manual upload that is reliably
  stale. So: `spec.md` stays with the chat conversation (product
  intent, no repo access needed); `plan.md` and `tasks.md` are drafted
  by Claude Code in-session — Plan Mode, `skeptical-reviewer` on
  non-routine calls, committed as Draft — with the human review gates
  unchanged (plan approved before tasks, both before implementation).
  `011` validated the split immediately: its plan was grounded in facts
  a chat draft would have missed (the custom header with no navigation
  bar, the `SortBadge`/T029c history, synchronized folder groups), and
  the walking-skeleton task it prescribed caught a toolchain behavior
  (`NonisolatedNonsendingByDefault`) that falsified part of its own
  concurrency design before any UI was built on it. The same amendment
  was proposed upstream to the `spec-driven-development` skill.
- **Spec-authorship venue is a per-spec call (2026-08-31, during
  `012-data-import`).** The 2026-08-30 authorship split fixed *who
  decides* (always the person) and *where grounding lives* (the repo),
  but had hard-coded *where the spec conversation happens* (a dedicated
  claude.ai chat). `012` relaxed that to the person's per-spec choice:
  its design questions hung almost entirely off `011`'s shipped CSV
  contract — pinned headers, positional order, empty-cell semantics,
  which fields the models actually require — all of which lives in the
  repo, so for once the in-session venue had the fresher ground truth,
  the same argument that moved `plan.md` in-session. The default for a
  green-field spec remains a dedicated chat (with the knowledge-base
  refresh first); the person picks per spec. `CLAUDE.md`'s
  authorship-split section carries the amended rule.
- **The roadmap is updated on the spec branch, not after merge
  (2026-09-07, `003`'s close-out).** `002` updated `specs/ROADMAP.md` on
  a post-merge `fix/docs-002-shipped` branch, reasoning that the
  constitution forbids committing to `main` directly. `003`'s pre-merge
  sweep pointed out the reasoning doesn't hold — an edit on the spec
  branch merges through the PR like everything else — and that the
  mechanism left the roadmap listing shipped work as future between the
  two PRs. From `003` on, the roadmap's entry and status row are written
  on the spec branch in the close-out task, citing the draft PR's
  number, and the post-merge docs branch exists only if something is
  learned at merge itself.
- **An inline link in a `Text` gets an `accessibilityRepresentation`,
  never an `accessibilityLabel` (2026-09-11, `005`'s device pass).** The
  stock-photo credit's link was a sibling `Link` view beside a wrapping
  `Text`, so on any credit long enough to wrap the link sat beside line
  one and the sentence continued under it. A SwiftUI link is either a
  *view* (its own label, hint and identifier; cannot wrap inside a
  paragraph) or an *inline run* (wraps; no per-run accessibility). The
  decision review chose the run for layout and touch, with an
  `accessibilityRepresentation { Link … }` for VoiceOver — because an
  `accessibilityLabel` on a `Text` holding inline links strips the Links
  rotor on iOS 17+, and a hint on an element with no activation is a
  promise VoiceOver can't keep. Any link at the end of a sentence that
  may wrap faces the same choice; plan §6 of `005` records the fallback
  if the representation doesn't activate on device.
- **A controlled UI-test starting state has to be structural for every
  persisted flag, not just the store (2026-09-10, `005`'s Phase 3
  review).** `CLAUDE.md`'s `-uiTesting` rule was written for the
  SwiftData store, and read as if swapping the store were the whole of
  a controlled start. `005` put one bool in `UserDefaults`, which
  `-uiTesting` doesn't touch — so a UI test's starting state depended on
  whether an earlier run had tapped Continue, the indeterminate-start
  defect the rule exists to prevent. The generalization: **every piece
  of state that survives a launch needs its own reset**, and the reset
  must be gated on *the store the app actually built* being the
  in-memory one, never on reading the launch argument a second time.
  Gating it that way is what makes the in-memory bound structural — a
  test can show the reset refusing a persistent store even with every
  flag set (`PhotoNoticeStoreTests.theResetRefusesAPersistentStore`),
  which a second flag read could never demonstrate.
- **Two `.sheet` modifiers chained at the same level both present on
  iOS 26 (2026-09-13, `005`'s pre-merge sweep).** The detail screens
  chain `002`'s match sheet and `005`'s photo sheet on the same view. The
  old single-sheet limitation was suspected twice (Phase 3 review, the
  sweep) and settled once, on the simulator: both present on both
  screens in either order, no runtime warning. A third sheet can chain
  the same way; a decision to fold them into one step enum is not
  needed for that reason.

## Reversing a shipped approach mid-branch — the segmented-picker theming (2026-09-09, spec `004`)

- **`004`'s Appearance picker: the UIKit `UISegmentedControl.appearance()`
  bridge (T008) was removed and replaced by a SwiftUI sheet-level fix
  (T009).** The person's device pass found the segmented control's
  unselected labels illegible: near-black on the dark track in Dark, then
  (after the first fix) near-white on the light track in Light. T008 set
  the `.normal` title through a process-global `UISegmentedControl`
  appearance proxy with a trait-dynamic `UIColor`. That treated the
  symptom and keyed the colour off the control's UIKit trait — which,
  inside the Settings `.sheet`, does **not** follow a live in-app
  appearance switch (the app drives appearance with `.preferredColorScheme`
  at the root, and an already-presented sheet doesn't inherit the changed
  override). So the bridge read the wrong trait and mis-coloured. The same
  cause produced the "faint nav title" first mis-recorded at T006 as a
  non-reproducible transient.
- **Decision: fix the root, not the symptom, and delete the bridge.** T009
  makes the Settings sheet adopt the choice itself —
  `AppearanceChoice.sheetColorScheme(device:)` resolves the choice to a
  **concrete** `ColorScheme` (never `nil`: passing `nil` to a *presented*
  sheet's `.preferredColorScheme` hits a documented SwiftUI
  refresh-failure bug), read from each presenting host's own
  `@Environment(\.colorScheme)` and applied to the Settings sheet's
  `NavigationStack`. With the sheet's trait correct, the system segmented
  control renders its unselected label legibly by default, so the T008
  UIKit bridge (and its test, and its flagged-exception allow-list entry)
  were deleted. Net over T008+T009: **no** new UIKit exception, a system
  control taking the system label colour, and both the label and the title
  symptoms fixed at one cause. The trade — the unselected label is the
  system `.label`, not the exact `ThemeColors.textPrimary` token — was
  accepted: legibility is the requirement, a system control taking the
  system semantic colour is appropriate, and the person can ask for the
  exact token (which would mean retaining a bridge) if they ever want it.
- **Why on the spec branch, not a `fix/` branch.** `CLAUDE.md`'s "bug
  found in already-merged code gets a `fix/` branch" rule is scoped to
  *merged* code; `004` had not merged, so both fixes rode the spec branch
  before the PR was marked ready — the same reasoning as any late task in
  a spec. The `skeptical-reviewer` vetted the T009 mechanism as a decision
  before implementation (Fallback clause: at `opus`), which is why the
  reversal is recorded here rather than discovered later.

## 2026-09-14 — Xcode 27 arrived mid-spec (`006`)

The Mac moved to Xcode 27.0 between `006`'s Phase 4 and Phase 5. HEAD did
not build under it: two `Shape` conformances on `MainActor`-isolated
structs needed `nonisolated` under `InferIsolatedConformances`, and one
chained `#expect` timed out the type-checker. The three one-line fixes
went in as their own commit ahead of T013, outside any task's file list,
disclosed in T013's Done note and the tier log. Two operational facts for
the next upgrade: the license must be accepted by the person
(`sudo xcodebuild -license accept`) before git or xcodebuild run at all,
and `xcrun simctl list devices` must run once so CoreSimulator restarts
before `scripts/verify.sh` can find a destination.


## Sold-side parity and the export scope (`014`, complete 2026-09-18)

The product decisions are numbered 1–7 (plus the P-items) in
`specs/014-sold-side-parity/spec.md`; this records what reaches beyond that
spec.

- **Per-side state is two values behind one set of names** (plan Q1). The
  Items list now keeps a separate search, chip and sort for Owned and for
  Sold, and the obvious shape — a `side` check at every reader — would have
  put that check in the view, the chips, the empty states, the router's
  `apply` and both exports. Instead `ItemListViewModel` holds a private
  `ownedNarrowing` and `soldNarrowing` and exposes `categoryFilter`,
  `searchText` and `showsOnlyUnvalued` as computed properties over *the side
  on screen's* value. Nothing outside the view model can name the hidden
  side's narrowing, so "the controls always show the side on screen" and "a
  file is never narrowed by something not visible" are true by construction
  rather than by everyone remembering — and every existing test and binding
  kept its spelling. The rule this instances: **when one screen has two
  modes, make the mode a private selector over two stored values, not a
  parameter every reader has to pass.** Its one refusal is in the same
  spirit: `showsOnlyUnvalued`'s setter silently declines the write while Sold
  is on screen (`006`'s reasoning — a sold item's current value is not
  something the app has an opinion about), so the Sold copy can never be
  true and the shared chip row needs no side check. A refusal rather than a
  `precondition`, because no legitimate writer exists on that side.
- **A file's order comes from the record, its contents from the screen.** The
  CSV's sold half is always in date-sold order, whatever sort the Sold side
  is showing, while *which* rows it holds follows exactly what is narrowed on
  screen — and the hidden side's own narrowing plays no part at all. The two
  halves of that rule pull in opposite directions on purpose: the view's sort
  is a reading aid and the file's order is the record's, but a file that
  quietly held rows the screen was hiding would make its own coverage label a
  lie. It is also what keeps `013`'s byte identity between the Items list's
  unnarrowed export and Settings' export-everything alive with two sides in
  play. From the **Owned** side the owned rows are in visible order, as `011`
  always wrote them, so that identity holds under Custom specifically — the
  person corrected the criterion's wording to say so at their reading.
- **"Sell" on the button, "Mark as sold…" to VoiceOver.** The leading swipe
  action is 76 pt wide beside a glyph, which "Mark as sold" does not fit, so
  the visible word is "Sell" and the button's `.accessibilityLabel` is
  `SaleCopy.markAsSold` — the "…" menu row's own name — so the same action is
  announced the same way wherever it is reached from. That a modifier on a
  swipe-action `Button` overrides its `Label`'s text is a platform claim no
  unit test in this project can check; it was settled by reading the live
  accessibility tree with XCUITest, which reports the button as "Mark as
  sold…". **The shipped name is the spoken one.** The general note: when a
  visible string and a spoken string differ deliberately, pin both, and
  verify the spoken one against the tree rather than against the source.
- **The export scope is a chooser, not six menu rows** (spec Decision 7, plan
  Q14–Q17). Once exports could be owned, sold or both for either format, the
  obvious move was six rows in the "…" menu. Rejected on three counts: `013`
  criterion 1 fixes that menu's row order and its tests `#require` four rows;
  the menu is shared with the Wishlist, which has no sold half; and six rows
  reads as six unrelated actions. The two existing rows now *open* a second
  dropdown on the same badge — headed EXPORT AS CSV / EXPORT AS PDF, offering
  Owned items · Sold items · Owned and sold, each disabled when it has no
  rows — so the plate stays put and its contents swap. Also rejected: scoping
  by "this side", because changing side changes which *narrowing* is in
  force, and the two choices must be independent.
- **"Owned and sold" as a PDF is two documents, not one.** A single combined
  cover would have to print TOTAL VALUE beside TOTAL SOLD FOR under one item
  count — the mixed figures `006` Decision 7 refused — or grow a section page,
  which is new drawing in a spec with no design pass. So the choice stages
  two documents in **one** `exportFiles` call, owned then sold, with an empty
  half left out. One call, not two, because the export path writes one
  directory and a second call would purge the first file.
- **The sold document needs its own filename, and the shared one is not a
  bug.** `Trove-Sold-Items-<date>` exists because `exportFiles` writes a
  directory keyed by filename, so two documents under one name would
  overwrite each other; `.owned` keeps `Trove-Items-<date>` because it is the
  very document Settings ships under that name. The consequence worth writing
  down so nobody "fixes" it later: **"Owned and sold" over a collection where
  everything has sold writes a sold-only file under `Trove-Items-<date>`.**
  That is P15 as written — only the sold-*only* scope takes the sold name —
  not a mistake.
- **Settings' PDF pair is no longer "the complete record".** Settings exports
  owned + wishlist as PDFs and the complete record as a CSV pair, unchanged
  by this spec. With a sold document now available from the Items list, the
  PDF half of Settings' export is the narrower one, and any future wording
  about "everything" on that screen has to say which format it means.
- **`WishlistView.header` was left duplicated on purpose.** `014` extracted
  the Items header into `ItemsListHeader` to fix a wrap that pushed the side
  switch 13.67 pt down; the Wishlist's header is the same construction with
  the same latent wrap, and it was **not** changed — out of the spec's
  footprint, covered by no criterion, and a shared header is a small
  mechanical change that deserves its own diff rather than riding along in a
  close-out. It is on `ROADMAP.md` as the follow-up, with the guard to extend
  named. The rule: **finding a second instance of a bug you just fixed is a
  roadmap entry, not a licence to widen the current task** — as long as it is
  actually written down.
- **The session moved to the stepped-down Opus model mid-spec, by choice.**
  At the Phase 2b pause on 2026-09-18 the person instructed: for the rest of
  the spec, use the step-down Opus model for every task. That ends experiment
  1's Fable seat and the explicit top-tier overrides on decision reviews for
  this spec; the `sdd-implementer` and `skeptical-reviewer` defaults already
  matched, so nothing from T010 on carried an override. It is `CLAUDE.md`'s
  **Fallback clause exercised by choice rather than by an exhausted
  allowance**, which is a result of experiment 1 in itself, and the tier log
  records what ran and from when. Whether it becomes the standing policy is
  the person's call, not a decision `014` makes.

## Marking something bought (`015`, complete 2026-09-21)

The product decisions are numbered 1–7 (plus the P-items) in
`specs/015-mark-as-bought/spec.md`; this records what reaches beyond that
spec.

- **The purchase's marker is one optional date, with no relationship to the
  item it created** (plan Q1). `WishlistItem.boughtDate: Date?`, declared
  exactly as `Item.soldDate` is, with `isBought` as the one predicate. The
  tempting shape was a link from the wanted entry to the `Item` the purchase
  produced, and it was refused on three counts. Nothing in the spec reads one:
  no screen shows a bought entry at all. Decision 2 is precisely about not
  asserting links the app cannot stand behind, and "this item came from that
  want" is a claim the app would then have to keep true through an edit, a
  delete and a hand correction. And an optional relationship is
  **CloudKit-additive**, so `009` can add one later without a migration if a
  screen turns out to want it. Nothing else goes on the entry either — the
  price and the date of the purchase live on the `Item`, which *is* the record
  of the purchase. The general rule: a marker that answers one question
  ("has this happened?") should not grow a second job before something needs
  it.
- **Photos are moved, not copied — and the copy path in the app is the wrong
  shape** (plan Q6). A `Photo` carries two independently optional parents,
  `item` and `wishlistItem`, and the invariant "at most one of the two" has
  been held by every writer only ever writing its own side. The purchase is
  the one place a photo **changes parent**, so it writes both — `wishlistItem
  = nil`, `item = item`, per photo, in display order with `sortOrder`
  renumbered — and constructs nothing. The reason this mattered enough to plan
  is the alternative that was already in the codebase:
  `WishlistViewModel.duplicate(id:)` rebuilds photos through
  `Photo(imageData:source:sortOrder:)`, an initializer that writes **none** of
  the three attribution fields, so a duplicated wanted item's `005` stock
  photo loses its photographer, licence and link while still being displayed.
  Copying the purchase into that shape would have broken criterion 7 and the
  licence with it. It is a real defect in merged code, found by asking this
  question and deliberately **not** fixed inside `015` — no criterion there
  authorised touching it, and `CLAUDE.md` gives a merged-code bug its own
  branch. It is on `ROADMAP.md` as one. The rule worth keeping: **moving a
  child between parents is two link writes, never a reconstruction** — a
  reconstruction silently drops every field the initializer doesn't take, and
  a row count in the store is the cheapest test that catches it.
- **Settings treats a bought entry as off the wishlist, in all three of its
  wishlist surfaces** (plan R1, disclosed to the person at the Phase 2 pause
  and not overturned). The spec settled only the export: a bought entry is in
  neither wishlist file. The other two were the plan's reading and go the same
  way — it is **not counted** in the wanted-items number, and **"Delete all
  wanted items" does not delete it**. Counting it would put a number in a
  destructive alert that disagrees with the list the person just looked at;
  deleting it would destroy the completed sell plan Decision 3 exists to keep,
  on a gesture whose count never mentioned it. The accepted cost is that a
  bought entry survives a wishlist wipe as an unreachable row — the same
  consequence the Non-goals already accept for a purchase corrected by hand,
  and `009-sell-plan-list` is where both get addressed.
- **The purchase date is unbounded, and the sale date is not** (plan Q9). This
  is a deliberate inconsistency between two sheets the spec calls twins, and
  the reason is that they fill different fields. `SaleFormView` bounds its
  picker at today and rejects a future date, because a sale that has not
  happened is not a sale. The purchase sheet fills `Item.purchaseDate`, and
  that field's *own* editor — `ItemFormView`'s "Date bought" — has always
  taken any date at all. A sheet that refuses what the Edit screen accepts is
  one rule with two answers, and the person meets both. The general form:
  **when a new surface writes an existing field, it inherits that field's
  rules, not its neighbour's.**
- **The comparison line is silent below a dollar, which makes a genuinely
  zero estimate read as no estimate** (plan Q7). "$120 less than you
  estimated" appears only when the two differ by at least a dollar — the
  spec's criterion says "when they differ", and this is narrower on purpose,
  because every money figure in the app draws whole dollars and a 40-cent
  difference would otherwise render "$0 more than you estimated", which is
  worse than the silence the spec asks for at equality. The consequence worth
  writing down: `estimatedCostCents` is a **non-optional `Int` whose 0 means
  "none"**, as the pre-fill already read it, so an entry estimated at exactly
  $0 gets no pre-fill and no comparison line, while every other surface in the
  app renders it as "$0". Making the two distinguishable would mean an
  optional field and a migration, for a case no criterion mentions. One
  implementation note that outlives the decision: **the sub-dollar floor is
  what carries the equality case too** (`abs(delta) >= 100` covers delta 0),
  so removing the floor without adding an explicit `deltaCents != 0` guard
  would make the app say "$0 more than you estimated".
- **A `006` decision was reversed, and the guard that pinned it was rewritten
  rather than dodged.** `006` left the wanted item's page on
  `DetailOverflowMenu`'s two-argument initializer, wrote that into the
  component's doc comment ("which is what the wishlist's page asks for — it is
  untouched by this spec"), and pinned it from the caller's side with a scan
  asserting the file contains no `DetailOverflowMenu.Row`. Criterion 2 puts
  **Mark as bought…** in that menu, so **the wishlist page now builds its own
  rows** — two of them — and all three of those artefacts were corrected in
  the same commit: the doc comment says what `015` did and leaves `006`'s
  reasoning above it intact, a "Superseded by `015`" pointer was appended in
  place beside the original claim in `006`'s `plan.md` (never editing the
  shipped claim away), and the guard was **rewritten to pin the new rule** —
  two `Row` argument lists, exactly one naming `PurchaseCopy.markAsBought`,
  and still no `SaleCopy`, which is the half of the original claim that is
  still true. The alternative was spelling the rows `.init(` to keep the old
  scan green, and that is the false-passing shape `CLAUDE.md` records four
  times. **It was demonstrated rather than argued**: the mutation spelled the
  rows `.init(` *and* temporarily re-added `006`'s guard verbatim beside the
  rewrite — the rewritten guard went red while `006`'s own assertions passed
  over a page that had already grown the row. The rule: **when a spec falsifies
  an earlier spec's claim, correct the claim where it was written, and rewrite
  the test to hold the new rule — never adjust the code's spelling so the old
  test keeps passing.**
- **"Buy" on both buttons, "Mark as bought…" everywhere it is spoken.** The
  wishlist row's swipe action is ~76 pt wide beside a glyph, which the full
  name does not fit, so the visible word is "Buy" and the button's
  `.accessibilityLabel` is the menu row's own name — `014`'s arrangement,
  transferred. **Confirmed on the device, not assumed**: XCUITest read the
  swipe button back from the live accessibility tree as **`Mark as bought…`**,
  so the modifier takes; the UI test pins that spelling **alone**, with no
  `OR "Buy"` hedge, which is `014`'s close-out lesson (a hedge lets the
  accessibility label silently stop working). The **Sell Plan's bar button
  wears the same word**, which was not the plan: it shipped as a bare SF `bag`
  glyph, the device pass judged it a puzzle — alone in a toolbar an outline bag
  most often reads as *cart*, on the one screen whose subject is selling — and
  the person agreed ("the bag suggests Shopping Cart"). "Buy" rather than
  "Bought" because it is already the short form of this exact action on the
  swipe: one short word for one action in both places, where "Bought" would
  read as a state and be a second short form for the same thing. No new
  string.
- **A refused purchase says so, and the person overruled a review to get
  there.** The Phase 2 review found that a refused purchase was silent on all
  three screens — the reason was written to a view-model property no view read
  — and recommended a roadmap entry rather than a close-out fix. Shown it at
  the walkthrough, the person said "Do it now." Two things came out of doing
  it that are worth more than the alert. First, **a message that cannot
  survive to be displayed is the wrong property**: the Wishlist reported into
  `loadFailureMessage`, and its sheet's `onDismiss: viewModel.load` wipes that
  before any alert could read it — so the plan's careful per-host ordering
  rule was not merely awkward, it could not have worked. Giving all three
  hosts their own `purchaseFailureMessage` **deleted** the rule rather than
  adjusting it. Second, **the alert belongs on the host's view, not inside the
  sheet's content**: "alert dropped when presented right after a sheet
  dismissal" is a long-standing SwiftUI behaviour, and the reason it does not
  bite here is structural — the two are not competing for the same
  presentation slot. That was confirmed by driving a real refusal on the
  device, because no test in this project can observe it. A refused **sale**
  is still silent, deliberately untouched, and on `ROADMAP.md`.

## Sell plans as things you create (`009`, complete 2026-09-23)

The product decisions are numbered 1–19 (plus the P-items) in
`specs/009-sell-plan-list/spec.md`. Decisions 13–19 are its Amendment A,
from the person's walkthroughs. This records what reaches beyond that spec.

- **A plan is one optional date on the wanted item, not an entity** (plan
  Q1). `WishlistItem.sellPlanCreatedAt: Date?`, with nil meaning no plan. The
  spec forbids more than one plan per want and a plan spanning wants, so a
  `SellPlan` model would have been a one-to-one relationship holding nothing
  but a date. It would also have been a CloudKit relationship whose two ends
  can arrive out of order. "Active" is `hasSellPlan && !isBought` and
  "completed" is `hasSellPlan && isBought`, with no stored lifecycle and no
  third state. `015`'s marker is the ending, and the date is the beginning.
  The rule is `015`'s again: **a fact that answers one question is a field,
  not a model**, until something needs a second question answered.
- **"Once" is recorded on each row, and it syncs** (plan Q2). Existing plans
  had to carry over exactly once (spec P10), and the obvious way to record
  that is a per-device `UserDefaults` flag. That would have been wrong in a
  way no single-device test could show. Picture a second device updated a
  week after the first. By then the person has deleted some of the plans
  the first device carried over, but their sold-toward history is still
  there (spec P3). The second device would run the carry-over over those
  rows and bring the deleted plans back. So "already looked at" is a second
  synced field, `sellPlanCheckedAt`, stamped at `init` for every entry made
  from `009` on and by the carry-over for older ones. A delete leaves the
  stamp, so no device ever looks at that row again. The general rule: **when
  a one-time migration's effect can be undone by the person, record that it
  ran on the record, not on the device.**
  **Its limits, stated rather than implied.** Three windows remain where a
  write can land on an old copy. (1) A signed-in device launched offline may
  finish its setup *failed*, look signed-out, and run the carry-over on local
  rows. (2) A multi-pass first import can carry a row from its old state
  when its newer state is still in a later pass. (3) It is unknown which
  write CloudKit keeps when a carried row meets a deletion made elsewhere, or
  whether an app older than `009` editing a row keeps fields it doesn't know.
  Delete all sell plans has a fourth window of the same class: it deletes
  only the plans this device has, so a plan made elsewhere and not yet
  arrived appears after the next import. **As the two-device step left them:
  none of the four was observed.** The person cannot run a two-device pass
  yet and asked for them to be marked untested. They are gathered in
  `specs/SYNC-CHECKS.md` for one later pass, with criterion 17's, 20's and
  22's sync halves. These are the same class of limit `015` inherited.
- **Deriving the plan on read was weighed and rejected** (the plan sign-off
  review's alternative). Treating "unchecked and has a selection or a sale"
  as a plan on read removes every launch-time write, so no stale write can
  happen at all, and that is a real strength. But a derived plan lives only
  as long as its evidence. At least seven writers in five files destroy that
  evidence: `SellPlanViewModel.toggle`; `ItemSaleStore.markSold`, which drops
  the sold item from **every** plan's selection; `returnToCollection`;
  `WishlistPurchaseStore.markBought`; and every owned-item delete, through the
  implicit `.nullify`. Each would have had to store the derived plan of every
  affected row first, or criterion 2 breaks silently when the last ticked
  item goes. The only guard able to list those writers would have been a
  source scan, which `CLAUDE.md` says leaves the thing untested. **What was
  kept, read-only**: the carry-over's own predicate, `awaitsCarryOver`, is
  read in exactly one other place. An empty Plans side says "Catching up
  with iCloud" rather than "No sell plans yet" while any row awaits it. The
  wanted item's page deliberately does **not** read it. The first draft let a
  tap on **View** there store the plan, which is the same stale-copy write
  moved from launch to a button the person pressed only to look. A row that
  is waiting reads **Create a sell plan**, and the only write the page makes
  is an explicit create.
- **The carry-over runs on events, never on a phase edge** (plan Q3,
  sign-off finding B1). `SyncMonitor` calls `onSettled` only when this
  device's copy is known to be current or known to be the only copy: after a
  successful import, after a finished failed setup (the signed-out
  signature), and at launch for an in-memory store. It never runs after a
  failed import, and never in `.localOnly`, which is the synced store opened
  without its mirror for one launch, where a write would export next launch
  from a copy of unknown age. Skipping costs one launch. The tempting
  trigger was the `.unavailable` edge, but `SyncMonitor.phase` maps *any*
  finished failed event there, a failed import included, which is exactly
  the stale-copy case. The hook runs before `completedImports` moves and is
  followed by its own `settledCount`, so the screens that reload on it see
  the carried plans in the same pass. That ordering holds by construction,
  not by the unspecified order of two `onChange` handlers.
- **The readings the person left standing.** A completed plan's record has
  no figures card (R1). Carried-over plans are dated when the carry-over
  ran, not guessed, so they sort together (R3). There is no Plans card on
  the first-run Dashboard (R4, spec Decision 12). "Delete all wanted items"
  takes active plans with their wanted items and leaves completed ones (R5).
  On iCloud the carry-over waits for the first successful import, with an
  accepted one-launch "Catching up" on a `.localOnly` launch (R7). **R2** (no
  picture slot on Completed) and **R6**'s "no '…'" were overturned at the
  walkthroughs (Decisions 16 and 17, below).
- **Two `015` decisions were revised and one was nearly reversed.** The
  wanted item's Sell Plan button, which `015` T012c derived from the
  selection, now reads a stored plan and gains a *Create* state (spec P9),
  and the pointer is appended in `015`'s plan. The Sell Plan's Buy button's
  gate became `offersPurchase`, because a bought entry's plan now opens as a
  read-only record where an ungated Buy would offer to buy the thing twice.
  `015`'s G18 was **rewritten** to the new gate, and the old gate was put
  back to show the old guard stay green while the new one went red.
  `015`'s own rule, **the one nearly reversed**, is "a one-row menu is a menu
  for nothing". `009` planned Delete behind a one-row "…" on the Sell Plan,
  and the person had it withdrawn at the Phase 3 walkthrough for exactly
  that reason ("I'd just have two separate buttons: Buy and Delete"). So
  `015`'s rule stands, and Delete is its own bar button (spec Decision 13).
- **A destructive action is always rust, as a standard** (spec Decision 14,
  T009d; `CLAUDE.md` amended in its own commit, `b42c70c`). The person, on
  the Sell Plan's brass-tinted Delete: "This needs to be implemented as
  standards across the app so that I don't have to manually point it out
  every time." The cause was general. `ContentView`'s brass `.tint`
  overrides the destructive role's red on every control the app draws
  itself, so the role alone is not enough there. A decision review settled
  the shape. Where the app draws the control, the colour goes on the control
  itself: `accentRust` as a fill, `accentRustText` as a word. Where the
  system draws it (alerts, the detail "…" menu), the role alone does it.
  **Rust, not system red**, because the swipe rule and "no new colour"
  already said so. There is **no shared modifier**, because swipes, words and
  Settings' rows each colour differently and one modifier would have meant
  rewriting merged screens. The guard, `DestructiveColourPolicyTests`,
  classifies every `.destructive` in `Trove/Views` and `Trove/App` by its
  enclosing call, so a new uncoloured one fails by name. That is a view-body
  fact no view model can see, so the source scan is the legitimate shape.
  The guard proves the colour is named, and the device pass proved it
  renders.
- **A card, row or chip responds anywhere in its box** (spec Decision 15,
  T009c and T014a). A `.plain` button hit-tests only what it draws, so taps
  in a card's padding did nothing. `.contentShape(Rectangle())` now goes last
  on every such label, and `design/tokens.md` states it as a standard. Two
  things worth keeping from how this went. First, **the fix to merged code
  rode this branch at the person's "Fix it now"**, not a `fix/` branch, which
  is a deliberate deviation recorded in `tasks.md`. Its code landed early,
  swept into an unrelated commit (`6f1b591`) by a `git commit -a` made while
  the implementer was mid-task, so the rule is now: commit named paths while
  an agent works. Second, **the chip test was deleted because it could not
  fail**: a 69 × 34 pt chip is within the label's own tap reach everywhere,
  so no mutation turned it red. The callout test, placed from a frame
  outside every text and image, can fail, and it is the one that shipped.
- **A purchase now records the item it became** (spec Decision 16, plan
  QA1). The person: "Why can't the completed sale plan show the same image
  as from the active plan?" It couldn't, because `015` moves the wanted
  item's photos to the bought item and keeps no link back. So
  `WishlistItem.boughtItem` ↔ `Item.boughtFromWishlistItem` was added, an
  optional pair, `.nullify` at both ends, written only by
  `WishlistPurchaseStore.markBought`. **The delete rules are the design.**
  Deleting the bought item nils the link and leaves the completed plan on
  Completed with the placeholder (criterion 13). Deleting the entry could
  never take owned gear with it. Selling the item leaves the link, and the
  picture stays. Deleting the plan leaves it, since the record belongs to
  the purchase, not the plan. `.cascade` on either end fails its own test.
  **Weighed and rejected: a stored `boughtItemID: UUID?`.** It has no inverse
  and no delete rule to get wrong. But a deleted item would leave a dangling
  id forever, reading it needs a second fetch of every `Item`, and nothing
  enforces an id's uniqueness. The schema's idiom for "which item" is a
  relationship (`soldTowardWishlistItem`). **It revises `015` Decision 2 only
  as `015`'s plan carried it** ("no relationship to the item the purchase
  created"), and the pointer is appended in `015`'s plan. The decision's
  substance stands. The link's **one reader takes photos, never money**: a
  Plans row carries `[Photo]`, never the `Item`, and nothing claims the sales
  funded the purchase. Purchases made before it have no link and show the
  placeholder, so every row on both sides keeps one shape. That is what
  Decision 11 was after when it removed the slot, reached the other way. One
  measured surprise: the plan feared that without `inverse:` SwiftData would
  pair the new link with `soldTowardWishlistItem` and still validate. It
  didn't. It made two one-way links, and the CloudKit tests went red.
- **Settings is reachable from every tab, and the guard reads the tab list**
  (spec Decision 17, plan QA3). The person: "There should always be a way to
  get to the settings menu." The Plans tab gained the "…" the other three
  have, holding Settings alone, which is the Dashboard's one-row precedent
  from `013`. It is not the one-row menu objected to on the Sell Plan,
  where Delete would have been the only row. What is worth keeping is the
  guard. `SettingsWiringTests.everyTabsRootReachesSettings` derives each
  tab's root screen from `ContentView`'s `Tab(` closures, requires as many
  as `AppRouter.Tab.allCases`, and requires each to host the badge and the
  sheet. A fifth tab added without Settings fails it with no list for
  anyone to remember to extend. The sheet block is now copied four times,
  on purpose, and the extraction is a roadmap line.
- **"Delete all sell plans" goes through the one writer, and takes rows
  still waiting to carry over** (spec Decision 18, plan QA4, RA2). It loops
  `SellPlanStore.delete`, so every plan it removes is removed exactly as a
  single delete removes it: the plan and selection go, and the entry, every
  item, the sold-toward record and the purchase record stay. Each row is
  stamped checked, so no carry-over brings it back. No new write path means
  no new way for criteria 10–12 to break, and G35 checks them anyway. **RA2,
  answered (b) by the person on 2026-09-23**: a row still awaiting the
  carry-over holds no stored plan, but it is counted and cleared too, so
  after "Delete all" no plan comes back on its own. The cost, stated in the
  plan: while the Plans tab still says "Catching up with iCloud", the count
  in the alert can be higher than the rows it lists. Its copy lives in
  `DeleteAllCopy` beside the other two Delete All rows, not in
  `SellPlanCopy`, because every mechanism it needs is already keyed by
  `DeleteTarget`.
- **Deleting a bought item says what it costs a completed plan, and only
  then** (T021a, RA4). Since completed rows draw the bought item's picture,
  Delete All Items now also blanks those pictures, and the person said the
  warning "should probably mention it". The several-items message always
  does. For a single item, the person chose to add the clause only when it
  is true: the item is one a purchase created **and** that wanted entry still
  holds a plan, active or completed
  (`item.boughtFromWishlistItem?.hasSellPlan == true`). Otherwise the text is
  exactly what it was, so no alert grows a clause that isn't true of the
  thing being deleted. The first version checked only for the purchase record
  (`boughtFromWishlistItem != nil`). The pre-merge sweep found that it
  broke its own reason: a purchase made with no plan, or one whose plan was
  since deleted, has no Plans row to lose a picture, yet its alert still said
  one would. The plan check restores the rule.
- **The Plans tab icon is a tipped scale** (spec Decision 19, T021b). The
  first mark was drawn to match the other three without a design pass
  (Decision 8), and the device pass measured it at about half their visual
  weight: an 18.5 × 6.7 pt mark beside marks that fill the box. The person
  chose a replacement over three rounds of candidates. It shows a beam on a
  post, tipped, with a faint block on the low end (what is set aside) and a
  solid one on the high end (what is wanted), in the Wishlist mark's shade
  steps. They passed over a busier candidate because "the multiple blocks
  will be too small to be noticeable on a small screen." Measured the way the
  device pass measured the old mark (25 pt @3x): 21.0 × 18.0 pt and 1,166 ink
  px, beside 1,202, 1,922 and 1,661 for the other three. The rule worth
  keeping: **a drawn-to-match icon still needs a weight check against its
  neighbours**. Count ink, don't eyeball it.
- **Sell plans stay out of the exports, for now** (criteria 18 and 23, RA3).
  Exports and import are unchanged in shape. That makes "Delete all sell
  plans" the one Delete All row whose footer ("Export first if you want a
  copy.") cannot save what it deletes. The person kept the footer: "fine for
  now, but we should add sell plans to the export eventually." It is on
  `ROADMAP.md` as a spec of its own, since it changes both formats and the
  import that must round-trip them.

## System controls, Trove content (`018`, complete 2026-10-01)

The product decisions are numbered 1–23 (plus the P-items) in
`specs/018-system-design-language/spec.md`. Decisions 15–23 came from the
person's walkthroughs at the three phase pauses. This records what reaches
beyond that spec.

- **The rule was reversed, and its guard with it, in the open** (spec
  Decisions 1–3, 5, 12 and 13). `013` Amendment A had written *bespoke
  inside the page, system in the bars* and made it a failing build:
  `MenuPolicyTests` walked every view and allowed a system menu in one
  file. The person chose to lean system — the tab bar already wore
  Liquid Glass, less bespoke surface is less to build and maintain, and
  it keeps the app in Apple's current language — and to settle it before
  `019`, so a foldable layout would not be drawn around surfaces about to
  be thrown away. The new line is **system controls, Trove content**:
  every menu, picker and switch is the one iOS provides; the app's
  identity moves off its chrome onto its type, its colour and what its
  cards say. The order of work was the point. `CLAUDE.md` quoted the old
  guard as the example of a legitimate source scan, so its example was
  reworded first, in its own commit ("every header control opens a system
  menu and no view floats a surface of its own", noting that it quoted
  `013`'s opposite rule until `018`), and only then was `MenuPolicyTests`
  inverted: each tab root, derived from `ContentView`, composes the
  system menus; no view floats a surface through anchor preferences;
  glass in exactly four files; no appearance proxy. It was broken
  deliberately — a bespoke row put back on the Wishlist's Sort By — to
  show it goes red. The merged decisions it reverses keep their text,
  with a pointer appended in `013`'s spec, `010`'s tasks, `014`'s spec and
  `009`'s plan, and `design/brief.md` quotes the old rule as superseded.
  The general rule: **a guard pointed the wrong way is rewritten with the
  policy that points it, never deleted to get to green.** Blind spots the
  Phase 4 review named (a bespoke overlay beside a kept `SortMenu(`, the
  `Button(action:)` spelling, `backgroundPreferenceValue`, an explicit
  `GlassButtonStyle()`) are carried to `024`.
- **The tear was measured before anything else, and its result decided
  a trade** (criterion 1, P4, Decision 18). `010` T035 took the system
  `Menu` off Sort By because of T029c's tear, so putting it back started
  with a film, not an assumption. T002: clean on iOS 27.0; on 26.5 the
  tear in a settled form, the capsule left at the previous label's width
  until the next tap. P4's pre-authorised constant footprint fixed it
  (T003, re-filmed whole on both runtimes). Then the person asked for the
  capsule sized to its text and the "…" a circle, and the only fix found
  for 26.5 at that size — `.id(selection)` — replaced the system's
  menu-to-button morph with a crossfade on **both** runtimes. Asked
  whether the morph is standard iOS behaviour (it is), the person kept
  it: "it would be jarring to have menu buttons that look like standard
  iOS but then behave differently when tapped." **P4 was withdrawn** and
  26.5's transient accepted: on the finished header (T009) 27.0 is whole
  on every frame and 26.5 snaps right after 1.54–1.78 s, with a stale
  wider shadow on Light after a wide-to-narrow one; both were shown and
  passed. How it was measured matters as much: the Phase 1 review found
  the probe's TEAR verdict **could not fire** — a label's anti-aliased
  fringe counted as capsule, so a label past the rim widened the capsule
  with it — and the first films' claim was restated onto the settled
  extent against XCUITest's frame. Before the final film the probe was
  made able to fail and shown firing on T002's 26.5 frames. `CLAUDE.md`'s
  "a passing test is not evidence it can fail" applies to a film probe
  as much as to a unit test.
- **The switches became a glass side toggle, brass on the primary side,
  after the segmented control proved unstyleable** (Decisions 7 and
  19–21). The plan put Owned/Sold and Active/Completed on the system
  segmented control, and T009 filmed its glass selection sliding with the
  header still to the pixel. On the device the person saw what no render
  could: the control takes no font and no colour from SwiftUI (measured:
  SF about 13 pt medium, pure white or black, `.tint` inert) — "the font
  difference looks like a glaring oversight and we can't ship that." Of
  three rendered homes the person chose a glass capsule in the header's
  control row showing the current side as an SF Symbol and its word,
  which flips to the other side on a tap and opens nothing; a "Show"
  section in the "…" menu is recorded as their fallback. It sits between
  Sort By and the "…" because Sort By vanishes on an empty side and the
  toggle should not move (Decision 20), and it reads **brass on Owned and
  Active** — the one header control carrying the app's colour, a
  narrowing of Decision 15 by the person's choice. It is **one width for
  both its sides** on each screen (Decision 21): the glass capsule's
  resize runs outside SwiftUI's transactions, so a growing capsule
  clipped "Completed" for 0.17 s and no animation setting reached it. The
  person refused to trade the motion for it ("The animations are a big
  part of the liquid glass aesthetic"), so the swap is a
  `.blurReplace` at `.smooth(duration: 0.3)`, picked by film from
  thirteen candidates on both runtimes. The rule worth keeping: **a
  system control that ignores the app's type is not a free win for an app
  whose identity is its type** — measure what it will take before
  planning around it.
- **Glass only on the header's controls and the add button** (P8,
  Decisions 13–15 and 17). The sort capsule, the side toggle and the "…"
  wear `.glass`; the add button `.glassProminent`, brass-tinted. The
  search field ("I consider it to be in the body") and the Dashboard's
  order label, which sits in a card, keep their drawing, and no glass sits
  on a card or on other glass. The glass labels take the system's label
  colour, not brass (Decision 15, matching Apple's guidance to keep colour
  out of Liquid Glass controls) — reached through `.tint(.primary)`,
  because the glass style resolves a hierarchical `.foregroundStyle(.primary)`
  on its label against the button's tint (the reason the shape bars drew
  dimmed) — an explicit colour on the label holds, as the side toggle's
  brass shows, but `.primary` does not — which only the device showed.
  `NoHardcodedColorsTests` gained a per-file, per-line exemption list with
  a stale-entry check for those lines — a recorded exception to `004`'s
  rule, not a hole in it — and both colour scans moved to a simple word
  boundary after a system colour followed by a member was found slipping
  past. Size: `.regular` with 4 pt of label padding, 36.33 pt, chosen by
  the person from four rendered candidates between the system's two sizes
  (Decision 17).
- **The header's geometry is the person's, set by eye and then held by
  measurement** (Decisions 22–23). The title's line box is centred on the
  three controls, at a new `listTitle` size of 34 pt that shrinks to fit
  rather than truncating on narrower phones; the Dashboard's drill-down
  path keeps 30. The meta line sits midway between the title row and what
  follows it, and the search field and first row do not move by a point
  (the Wishlist's search field moved 4 pt once, to sit level with
  Items'). Plans' capsule reads "Wishlist" for the "Wishlist order" sort,
  because Plans' title already truncated beside its three controls; the
  menu row keeps the full name. The mechanisms are a custom `Layout`
  (`TitleRowLayout`) and one split function (`MetaLineSpacing`), each
  guarded by a render at 3×. One process note: T009e's first dispatch
  stopped because its bundle's premises were the orchestrator's
  arithmetic rather than read from the code — **a bundle states what the
  code says, not what it should say**.
- **What the renderer cannot see, the device carries** (the G1 stand-in).
  `ImageRenderer` crashes on a glass `Menu` in a `VStack` with siblings,
  draws glass as an opaque placeholder, and draws a glass circle as
  width × label height. So the header layout test renders a stand-in
  sized from a render of the control row alone (37 pt there, 36.33 on the
  device), no test compares the stand-in to its own source, and the
  circle's diameter, every glass colour and the title's ink centre were
  measured on the device pass instead — each test's doc comment says
  which.
- **The tests retired, and why each could go** (criteria 9, 12 and 13).
  Every one is named in `tasks.md`'s retirement table beside the control
  whose removal made it moot. The two-tap UI test went with the
  behaviour: two system menus behind two buttons switch in one tap, which
  is the system's rule (P5). The dropdown's wiring, anchor, placement and
  render suites went with the dropdown, the host and the drawn hairlines
  they guarded. The bespoke switch's slide, fill and half-width tests went
  with the switch (`009`'s G18 among them). P4's one-width leg went with
  P4, and the export chooser's header test with its two strings.
  `MenuPolicyTests`' old test was rewritten, not retired. No surviving
  guard was loosened: the header's heights were re-measured at every
  change and never given a tolerance.
- **Settled with the person at the close-out (2026-10-01).** The Dark
  add button's white plus on brass measures 2.6:1 (Light's darker brass
  7.4:1) — under the 3:1 guideline and a change from the old disc's
  dark ink; the person: "Looks fine." Reduce Motion does not stop the
  toggle's blur, where the old switch faded only; the person: "Leave
  it." Both accepted as shipped (spec Decision 24), with a later design
  pass left possible. The Accessibility Inspector pass came back "All as
  expected" (the badges as pop-up buttons, the toggle's label and value,
  Plans' "Wishlist" capsule speaking "Sort by Wishlist order"), and the
  one-language attestation was given. Still an observation, not a
  decision: on iOS 26.5 every trailing header control sits 5 pt further
  from the right edge than on 27.0.
- **What was deferred.** The system navigation bar and toolbar on the tab
  roots (Decision 11) — the fully Apple-shaped header, and the floating
  bottom search that needs it — are `ROADMAP.md`'s `024`, placed before
  `019`.

## Bought new or used, and a sixth grade (`020`, complete 2026-10-06)

The product decisions are numbered 1–12 (plus the P-items, now decisions)
in `specs/020-purchase-provenance/spec.md`. Decisions 11 and 12 came from
the person's walkthroughs at the Phase 1 and Phase 3 pauses. This records
what reaches beyond that spec.

- **Very Good is stored as Good plus a refinement, and nothing may read
  the raw grade alone** (spec Decision 6 and P4; plan Q2 and R4). The
  simple shape — a sixth raw value, `very good`, in the field that already
  holds the grade — fails a spec requirement on data already on disk, and
  it fails on someone else's device. A copy of the app older than `020`
  does know that field: it reads a grade it has never heard of as
  Excellent and writes its form's grade back on every save. So any edit
  of a Very Good item on a device that had not updated would have reset
  it to Excellent, silently, which is exactly what P4 forbids. The
  shipped shape is the more complex of the two and was chosen for that
  one reason: `conditionRawValue` keeps holding one of the five grades an
  older app knows, and a new optional `conditionRefinement` holds
  `"very good"` beside `"good"` and is nil otherwise. **Its cost is
  visible and accepted** (R4): on a device that has not updated, a Very
  Good item reads **Good** — its nearest known grade, rather than the
  Excellent a naïve value would have fallen back to. One edge is stated
  rather than solved: if the older device moves the item off Good and
  back to Good, the refinement is still there, and the item reads Very
  Good again on an updated device. **And it leaves a rule for everything
  after it: every future query, predicate, sort or grouping reads
  `condition` (or both stored fields), never `conditionRawValue` alone**,
  because that field says "good" for a Very Good item.
  `022-grouped-browsing` is the likely first consumer. At the close-out
  no production code outside `Item.swift` touched the raw field. The
  claim "an older app neither resets nor
  misreads it" is a test, not a sentence: a frozen five-grade replica of
  the pre-`020` read and save ("Very Good and an app older than 020"),
  red under the naïve storage. It runs in memory and cannot see the
  iCloud leg — see what is untested, below.
- **One value type for both facts, and nil is "not recorded" everywhere**
  (spec Decisions 2–4, 8 and 9; plan Q1). Bought and Looking for share
  `NewOrUsed`, stored as an optional raw string. There is no third case:
  the person declined a gift value because a gift can itself be new or
  used, and declined an "either" preference because leaving it blank
  already says so. Nothing is prefilled and nothing is inferred from
  condition — New is a state, not a history — so every row that existed
  before the update reads not recorded, including items graded New.
- **The words describe the figure shown, not the live preference** (plan
  Q4 and R5, after `002`'s `yearFilter`). A wanted item's market figure
  now depends on its Looking for preference: New reads Reverb's brand-new
  and B-stock listings, Used or not recorded reads exactly what it read
  before (spec Decision 9 — reading all listings when unstated would have
  moved every existing wanted figure on update, the same reasoning that
  kept Good's comparison unchanged in Decision 6). A changed preference
  takes effect at the next refresh, as a changed condition does, so for
  up to an hour the screen holds a figure read under the old one. The
  simpler shape — take the words from the entry's current preference —
  would say "new listings" over a used-listings figure for that hour. So
  the figure **records what it was read from** (`isNewStockOnly` on the
  local record, written by the refresher, on withheld readings too) and
  the section reads its words off the figure. The history is not cleared
  on a change, so a trend arrow may compare across it once; that is
  stated, not solved. Checked against live Reverb on the device pass, one
  product read both ways: 58 listed at $439–$670 as new stock, 35 listed
  at $168–$440 as used.
- **One row, not two: the date row's label carries new or used, and the
  PDF matches the page** (spec Decision 10; plan R1, R2, R3 and R6, each
  answered by the person before sign-off). The item's page already had a
  row labelled "Bought" holding the purchase date. A second row reading
  "Bought | New" would have put the word twice in one table, and "Bought
  new" is not a label and a value. So that one row's label becomes
  "Bought new" or "Bought used" when recorded and stays "Bought" when
  not — which also makes the page exactly what it was for every existing
  item (P3). The PDF had the same field and got the same answer, at the
  person's instruction: no second "Bought" field. The wanted item's page
  takes the table's ordinary shape instead, a "Looking for" row with its
  value, left out when not recorded. And one sentence was deliberately
  **not** changed: when a wanted item looking for new has too few new
  listings, the second sentence still names the lowest *used* asking
  price. It says "used" plainly, it is true whatever the preference, and
  it tells the person a used one is to be had.
- **The wrap was rejected at a pause, and the guard was rebuilt around
  what replaced it** (spec Decision 11; plan Amendment A). The first
  Draft said six chips wrapping onto a second line was fine. At the Phase
  1 pause the person saw it on an iPhone 17 Pro — "the condition
  selections span 2 rows, which isn't good" — and, offered five grades or
  a scrolling row, chose six grades on one row that scrolls sideways,
  everywhere it appears. A decision review picked the shape: copy the
  scrolling chip row `CategoryPickerField` already ships in the same
  form, with the row opening on the selected grade; `FlowLayout`, left
  with no user, was deleted. The guard is the instructive part. The
  original layout test had already been found vacuous at sign-off —
  `FlowLayout` reports the width it is offered, so "the row fits" could
  not fail — and a scrolling row cannot be judged from a render at all:
  whether it overflows, scrolls and opens on the selected grade are
  facts about a live scroll view. So the guard became two UI tests, each
  leg broken on purpose and seen red (a two-row layout; the scroll view
  removed; scrolling disabled; the scroll-on-appear deleted), plus a
  render test for the two things a render can say (no chip squeezed, the
  spacing). The six chips measure 434 pt against a 327 pt field on the
  narrowest iPhone, so the row scrolls on every one. **What stays
  eyes-only**: how the chip cut off at the edge looks, which is the
  row's only hint that it scrolls. `.scrollClipDisabled()` is pinned by a
  source scan, which pins a spelling. On an iPhone SE the cut chip is
  Fair with about 85 % showing — a thin cue, put to the person as an
  observation, not decided.
- **Two shipped rules changed, each with a pointer and a rewritten
  guard** (`018`'s rule, applied twice). `002`'s plan pinned the
  condition-to-Reverb sets as pairwise-disjoint; Decision 6 makes Very
  Good and Good overlap on "very good" on purpose. The test was rewritten
  to pin the new rule — exactly one overlap, exactly there — and renamed,
  since its old name had become false, and `002`'s sentence keeps its
  text with "Superseded in part by `020`" beside it. `015`'s purchase
  sheet was pinned at four fields in order; it has five now, and that
  test was rewritten to the new order. Neither guard was deleted to get
  to green.
- **Two test shapes were caught before they could pass for coverage**
  (`CLAUDE.md`, "a passing test is not evidence it can fail"). First, the
  mutation written for the persistence guard — put the refetch back on
  the same context and drop the save — **stays green**: it describes the
  false-pass shape itself, since a same-context refetch hands back
  unsaved changes. The guard was shown able to fail the other way round,
  with the save dropped and the refetch still on a second context. A
  mutation is only evidence if it is the right mutation. Second, the
  **carried-across nil**: "every row from before the update opens as not
  recorded" (criteria 5 and 20) cannot be shown by building a row in a
  test and reading nil back, because a fresh row is nil whatever the app
  does. One such assertion was written and removed; the model-level test
  that remains is cited as agreeing, not as the evidence. The evidence is
  the device pass: `main`'s build with real rows, this build installed
  over it on the same persistent store, and both pages and both forms
  read as the criteria say — an item graded New included, and Good and
  New unchanged (criterion 11). A third, smaller instance: because a
  direct write of `"very good"` into the old field also reads back as
  Very Good on this build, every save-path test asserts the stored pair
  as a literal on a second context, or it could not tell the two
  storages apart. And one thing is said plainly rather than dressed as
  coverage: the Market section's wording has one source scan at the view
  layer, which by the constitution's own reading means that layer is
  untested by the suite; the live check on the device is what speaks for
  it.
- **What is untested, and waiting** (criterion 27; P4). No second
  signed-in device was to hand, so nothing has been seen to sync:
  criterion 27 is unticked, an honest partial by the house convention.
  P4 splits in two. Its Very Good half is tested, by the replica above
  — as far as that app's own code goes; whether its sync leaves the
  refinement field alone waits on step 3.11 with the rest.
  Its other half is not and cannot be here: an older copy of the app
  does not know the Bought and Looking for fields at all, and whether
  its edits leave them alone depends on CloudKit exporting only the
  fields that app changed — the same claim `009` recorded as unverified.
  The plan does nothing extra for those fields and says so. Both wait in
  `specs/SYNC-CHECKS.md`: step 3.11, an older build on the second device
  editing a Bought-used, Very Good item and a Looking-for-new entry
  (whether an app older than `020` editing a row keeps Bought and
  Looking for), and step 3.12, all three reaching the other device.
  Smaller gaps, named for the sweep: the wanted page showing no row when
  nothing is recorded has no automated assertion; the wishlist form's
  reopen and clear steps and the sheet's clear step are view-model tests
  and the person's walkthrough, not UI tests; the "Too few new listings"
  sentence was not seen live.
- **Two readings confirmed at the Phase 3 pause** (spec Decision 12; the
  person, 2026-10-03: "Everything looks good and I like your
  suggestions"). The match picker's candidate line keeps saying "used"
  ("Lowest used asking price …") for a wanted item looking for new: it
  is a fact about Reverb's catalogue, not about the preference, the same
  reasoning as the kept sentence above. And criterion 7 had said the
  purchase sheet's Bought field opens unselected while criterion 23 and
  P6 preselect it from the preference; it was built to 23, and 7 gained
  "unless the entry has a Looking for preference". A contradiction
  between two criteria is a product question even when the build already
  picked a side, so it went to the person rather than being settled in
  the plan.
- **The device pass ran as four dispatches, one checklist section each**
  — upgrade in place, a narrow phone in both appearances, a live market
  probe, relaunch — per the constitution's 2026-09-24 rule. Four
  sections came to 585,061 tokens and 27.6 minutes,
  against the skill's measured single pass of 319 turns. The probe was a
  temporary file write inside the store function, removed, with the tree
  byte-identical afterwards: instrument the mechanism, don't infer it
  from the screen. One protocol note from the Phase 1 pause: the build
  the person was asked to try had been installed only on the test
  simulator, so a pause report should say which simulator carries it.
- **The person's own spreadsheet stays `021`'s.** At the Phase 4 pause
  they asked whether their gear spreadsheet would import. It would not —
  the header gate, `$` prices and `M/D/YYYY` dates — and none of that is
  this spec's: `020` reads its one new column and its one new grade
  leniently and nothing else. They chose to leave it there ("we'll
  handle it in the next spec. Continue here"), and `ROADMAP.md`'s `021`
  entry carries their words and the file's facts.
- **Seen on the device pass and left for the person's eye, not decided.**
  On an iPhone SE the Mark as bought sheet opens with Bought showing and
  Condition below the fold. Unselected chip outlines are faint in light
  appearance. When the condition row is slid, chips run off the left
  screen edge with no margin. The wishlist PDF's Looking for field is
  not set in mono like its neighbours. And on the estimate sheet, which
  predates this spec, a new-stock reading shows the "median" label
  overprinting the low-end price when the two are equal, and the hint
  about dragging toward the high end "if yours is in better shape than
  most" reads oddly for something you don't own yet.

## A sheet you keep by hand, and updating from it (`021`, complete 2026-12-22)

The product decisions are numbered 1–25 (plus the P-items, now decisions) in
`specs/021-import-expansion/spec.md`. This records what reaches beyond that
spec.

- **The Trove ID is `id`, the identifier every row has had since `001`**
  (spec Decision 9; plan §1). Matching a row to an item needed a code that
  survives a spreadsheet. The other shape was a new stored code; `id` was
  chosen as the simpler one, since every row on every device already had it.
  It is written as a UUID, a shape with no number or date in it for a
  spreadsheet to convert.
  So there is no schema change and no migration. What it rests on is
  tested: an edit, a sale and a return never change it, and on an upgrade in
  place the exported codes equalled the ones the old build had stored.
  Matching by name was turned down by the person.
- **Two rows can share one code, and the app has to cope** (spec Decision 18;
  plan R2). CloudKit allows no unique constraint. Importing a backup before
  iCloud has finished downloading is enough to make a pair, on one device.
  Planning found that such a pair would have crashed the app, in the
  dictionary that gathers market figures. That is fixed, and the lists went
  further than the plan expected: SwiftUI drew both rows with the first one's
  content, so rows are now keyed by the store row and a delete removes exactly
  the copy tapped. An import refuses such a code and says why. **The limits
  left**: nothing repairs a pair; an item's page and Copy act on whichever the
  app finds first; and ticking one on a Sell Plan ticks both. **The rule for
  later work**: never build a dictionary that traps on a repeated `id`, and
  never key a list of items by `id` alone.
- **Dates are compared by day** (plan §7). A date typed in the form carries a
  time of day and a date from a sheet is midnight. Compared by instant, every
  row of an untouched export would have read as changed. Text is compared the
  same forgiving way, trimmed and with line endings ignored, so a spreadsheet's
  re-save changes nothing.
- **The import is worked out twice, and what is shown is what is compared**
  (spec Decisions 24 and 25; plan R9 and §14). The file is matched against the
  collection when it is opened and again when Import is tapped. If the two
  differ, nothing is written and the person sees the current state. The first
  version compared counts. The sign-off review of the new screen asked what
  happens when a value changes elsewhere, and a temporary test answered: "1
  updated" was still true, so an older value from the sheet would have
  overwritten a newer one. Now the comparison is over the finished lines on the
  screen, old values included, and those come from the same change set that is
  written. **Its limits**: a change iCloud hasn't delivered can't be seen, and
  no real arrival has been tried, only a forced one.
- **The pop-up became a full screen** (spec Decision 25). Counts were the
  approved design (P9), and a per-item preview was a stated non-goal. Then the
  person tried it: "I can't tell from the UI what was added/modified, etc."
  They were asked, and chose the review screen over leaving it to the redesign,
  knowing it would take longer. It names every item to be updated with its old
  and new values, every addition and every skipped row, with no cap. A failed
  save is said on the same screen, because an alert raised while a full screen
  closes can be lost. After trying that, they asked for rules between items and
  between sections.
- **The boundary widths are retired** (spec Decision 3 and P1; criterion 9).
  From `002` to `020`, older files imported because each shipped column count
  was recorded and accepted. Finding columns by name makes that unnecessary, so
  the arrays and the header gate are gone. The evidence is a test per layout:
  12, 14, 18 and 19 columns for items, 7, 9 and 10 for the wishlist, each with
  no skips and no defaults. New columns still append at the end, by habit now
  and not because the reader needs it.
- **The warning reads the file, not the sync status** (spec Decision 19; plan
  R10). The person first chose a warning "when iCloud is still syncing".
  Planning found the app can't tell: `SyncMonitor` reads as caught up after the
  first batch arrives, so the warning would have been silent exactly when it
  mattered. The person reworded it. It now says how many rows have a Trove ID
  this iPhone doesn't have, and that importing during a first sync adds them
  twice. The accepted cost is that it also shows on a genuine restore.
- **An empty cell never changes anything, and nothing is ever deleted** (spec
  Decisions 10–12). The cost was accepted: a field can't be cleared from a
  sheet. A sale can be corrected from one but not made or undone.
- **What a spreadsheet does to the file was recorded, not assumed** (criterion
  20). The person ran an export through Google Sheets and handed it back.
  Every code survived; Sheets dropped the byte-order mark, the last line ending
  and the `.00` on whole prices. The file is committed untouched and pinned.
  Their own collection file is not in the repository, since it holds serial
  numbers and the repository is public; a sample with invented rows copies its
  shape.
- **What is untested, and waiting.** Two devices (criterion 40, an honest
  partial by the house convention; `specs/SYNC-CHECKS.md` 3.13 and 3.14); a real
  iCloud change landing during a review; the message after a failed save, which
  has never run because a failing save can't be forced; how the screen sounds in
  VoiceOver, or looks with larger text; Excel and Numbers. A scroll while the
  file is read could not be tried, because the read was over too soon. Every
  on-screen check was on a simulator.

## Every value, with its date (`016`, complete 2026-12-22)

The product decisions are numbered 1–3 (plus the P-items, now decisions) in
`specs/016-collection-value-history/spec.md`. This records what reaches beyond
that spec.

- **Each item's values are recorded, not the collection's total.** The roadmap's
  idea was a regular snapshot of the total. Item values give that total for any
  date, and the per-item and per-category charts as well.
- **There is one writer** (plan Q4, Q5). `Item.setCurrentValue` is the only way a
  value changes, and it takes the history with it. The setter is private, so code
  that skips it doesn't compile. A new item starts its own history when it is
  created.
- **Read history through the item, never on its own.** `Item.valueEntries` gives
  the entries in order, without duplicates and repeats. A plain fetch of the
  entries would include those, and any left behind by an item deleted on another
  device.
- **An entry never changes after it is made** (plan Q3). A later value for the
  same day is a new entry, and the old one is deleted. If entries were rewritten,
  two devices could each delete the one the other had just updated.
- **The duplicate rule** (plan §3). Two devices can each record a day before
  seeing the other's entry. For one day, the entry set later stays; if they were
  set in the same second, the one with the greater `id`. One write seen in two
  time zones keeps the earlier day. The rule never looks at the order entries
  arrive in, so every device that has the same entries keeps the same one.
- **Repeats are left out on reading, not deleted.** With 400, 500 and 400
  recorded, a device that hasn't received the 500 yet sees two 400s in a row.
  Deleting the second would lose a real value for good.
- **What a day is** (plan R7): the calendar day where the device was, stored as
  text and never worked out again. Travel or a second time zone doesn't move an
  entry.
- **Three readings of the spec.** *R2*: when the last entry is newer than the item's
  last edit, Trove adds nothing, because the item's own change may still be
  arriving. The history comes back in step at the item's next edit. *R8*: "one
  starting entry" is what a reader gets, and usually what is stored. An item edited
  on the old build in between can have two stored. Both differ from the spec's
  words, and only with more than one device. *R3*: a value changed and changed
  back on one day leaves no entry for that day.
- **A refused save could stop the app; the form, the slider, an import and
  the item deletes now guard against it.** Recording a
  value changes a relationship, and SwiftData's `rollback()` aborts, or loses
  links, when an item's relationships weren't loaded before the change (seen on
  iOS 27.0). An existing import test crashed on it during the build. **The rule for
  later work**: code that changes anything else on an item before its value calls
  `Item.loadRelationships()` first, code that deletes an item calls
  `loadForDeletion()` first, and each brings a refused-save test.
- **A weakness that shipped, corrected in `fix/refused-save-relationships`.** This
  said Mark as sold, Mark as bought and deleting a plan could stop the app when a
  save is refused. Measured, they don't. Adding a photo in the wishlist form could,
  and so could undoing the delete of a wishlist entry with photos before it was
  saved. Both are fixed. **The rule, widened**: code that adds something new to a
  list on a stored item or wishlist entry loads its relationships before the first
  change. **Still open**: a refused delete on the item's or the entry's page isn't
  undone, so a later save can carry it out; and several refused saves in a row can
  still stop the app (`016`'s plan §5).
- **A limit accepted in the form** (plan §5). After a refused save, the photo tiles
  can show in the wrong order if a kept photo had moved. Saving again stores the
  right order, unless another photo is added or removed first. Fixing it needs the
  form to keep its own order.
- **What it costs at launch.** The catch-up looks at every item each time iCloud
  settles, on the main thread. On the simulator, 500 items with six entries each
  took about 0.11 s with nothing to do, and 0.15 s on the first run. It grows with
  the history, so it is worth measuring again if collections get much larger.
- **Before any TestFlight or App Store build, deploy the CloudKit schema to
  Production** (`specs/SYNC-CHECKS.md` 6.1). Builds run from Xcode add the new
  record type by themselves; those builds don't. Without it, history stops syncing
  and nothing says so.
- **What is untested, and waiting.** Two devices, and a real older copy changing a
  value (`specs/SYNC-CHECKS.md` 3.15 to 3.17); updating a store that has already
  been syncing, since the ones tried never had. `ValueEntry` sorts before
  `WishlistItem`, and in 2020 adding a type in that position was reported to
  duplicate synced rows on update (reported fixed in iOS 14). It waits for the one
  iCloud pass (3.16). Also untested: a real refused save in the form,
  the slider, an import or a copy; and iOS 26.
- **iCloud is tested once, at the end** (the person, 2026-12-22): "I think we should
  test iCloud compatibility once all features that use it are in place, instead of
  stopping at the end of each section with a manual test." So no stage of the redesign
  stops for a manual iCloud or two-device pass. Each adds its steps to
  `specs/SYNC-CHECKS.md`, leaves its sync criteria unticked, and keeps the automated
  CloudKit schema tests.

## A new look, and the iPhone's text size (`025`, complete 2026-12-25)

The product decisions are numbered 1–5, with the P-items and two amendments, in
`specs/025-new-look/spec.md`. This records what reaches beyond that spec.

- **The prototype wins on size and spacing** (plan §14). The first screens followed the
  prototype's colors and type but kept their own arrangement. The person found them most of
  the way there and asked for a comparison. Its findings became the rule: where the app and
  the prototype differ in size, spacing, weight or alignment, the prototype is right, unless
  it breaks a criterion. Three screens were rebuilt and shown before the rest followed. **For
  later stages**: put the build beside the prototype before anyone is asked how it looks.
- **Static font files, not variable ones** (Q1). SwiftUI has no way to set a variable font's
  axes. It would have taken a UIKit bridge, and lost the text growth that comes free with a
  named font. The cost is two weights rounded to the nearest file. The files are unmodified, as
  the license asks for a reserved name.
- **One red** (Q2). It marks a loss, a deletion, a rejected field and something that failed. The
  word beside it says which. An item with no value is no longer red, since nothing is lost.
- **The swipe actions' fills don't change with the mode.** The system draws their icons white in
  both modes. White on dark mode's brass or red is about 2.3 to 1, so the darker fills of light
  mode serve both. The word under each circle is the system's too, in a gray that Trove can't
  set; in light mode it is 3.34 to 1. Apart from disabled buttons, that is the one text below 4.5
  to 1.
- **The header scrolls away and its controls stay** (plan §14 D5), on the three lists, at every
  text size. This reverses `001`, which kept the title, search and chips in place. It costs a
  scroll back to the top to change a search. It gives more rows in view, and one layout instead of
  two: at the largest sizes a header that stayed would fill a small iPhone's screen. The Overview
  and the Sell Plan do the same with their bar.
- **Lists end with room under the last row** (Q11). This reverses `001`, which let the + button
  cover the last rows so that its glass had something to show through. What it covered then was
  the dial. Now it would be the money. Above the tab bar the content fades out instead.
- **List controls lose their glass** (plan §14 D4). This reverses the look of `018`, not its rule:
  every menu is still the system's. The sort is a word, "…" is plain, and the two sides are
  underlined tabs again. Glass is left on the + button and on the system's back button.
  Hiding that one on the item page cost the swipe back.
- **Words in the tab bar** (the person's instruction, 2026-12-24): "I'd just remove the icons and
  replace them with the text from the prototype for now." The system's bar can show words, but iOS
  27 ignores every setting for the color behind the chosen one. So Trove draws a small bar over
  the system's tabs. Every pushed screen has to go through `tabDestination`, which leaves room for
  it. Icons, if any, are a later spec; three tabs are stage 3.
- **Fields stay one line, and show their whole text at rest** (Q12). Turning them into growing
  fields would have changed what Return does. Instead the field draws its text in clear ink while
  nobody types, with the same words over it, wrapped. The field is never swapped for another view,
  which broke typing in `001`. Notes are the exception: they grow, and keep their line breaks. A
  one-line field turned those into spaces.
- **The Sell Plan's green has a word** (Q7). The total turned green when the plan covered the cost,
  and color was the only sign. The line under it now starts with "Covered". It states a fact and
  urges nothing, so it keeps `001`'s rule against nudging.
- **Condition's numbers are written out as a table.** The scale runs from 1 for Broken to 6 for New,
  the reverse of the order the grades are declared in. Taking the number from that order would
  have been shorter, and wrong as soon as someone reordered it. What is saved didn't change.
- **Drawings are chosen, never stored** (plan §14 D2). A piece without a photo gets a drawing from
  its category, innermost part first, then its name. It is chosen as the screen is drawn. It is
  not in the store, an export or what VoiceOver reads, so a better rule later needs no migration.
  The drawings are masks filled with one color, so one file serves both modes, and a category's own
  tint can come in stage 3. They aren't template images, because four of them cover the lines
  behind the lens, and a template turns the cover into a solid disc.
- **The PDF's Inter is set 2.5% tighter** (plan §9). Inter is 6.2% wider than the old typeface, and
  moved rows to other pages. The tracking is in the PDF alone, and puts a six-page example back
  line for line. The test compares with positions recorded in the old typefaces. They must never be
  recorded again from the new ones.
- **A price is read by Trove, not by the system** (plan §14 D15). The system's parser stops at the
  first thing it can't read and keeps the rest: "12 or 13" was 12, and "1.200,50" on an American
  phone was 1.20. A figure that can't be read whole now stops the Save, and what was typed stays in
  the field. Another currency's sign is refused, never converted. One reading to know about: a mark
  that groups thousands is ignored wherever it stands, so "$1,50" on an American phone is $150.
- **When the store refuses, the sheet stays open and says so.** Before, a refused sale or purchase
  closed its sheet, and a refused form showed nothing. Every form now says that nothing
  was changed, undoes the change and keeps what was typed.
- **What tests run when** (the person's instruction, 2026-12-24, so that a spec moves faster). A
  task runs only the test suites for what it touched. Once, at the end of the spec, everything runs,
  with one round of deliberate breaks to show that the guards can fail. That round covers only
  money, saved data, import and export, and syncing. `CLAUDE.md` has the rule ("What runs when").
- **What is untested.** How VoiceOver sounds; iOS 26; a value set from real Reverb prices, since
  Reverb changed an address the app uses (`specs/ROADMAP.md`); and a sale confirmed just after its
  item was deleted on another device (`specs/SYNC-CHECKS.md` 3.18). No test stops a list's rows from
  reading the view model, which draws a dragged row in the wrong place; `plan.md`'s "As built" says
  what to do instead.
