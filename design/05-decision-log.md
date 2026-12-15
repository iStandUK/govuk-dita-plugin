# 05 — Decision log

Decisions taken with Nicholas on 2026-09-01, lightweight-ADR style. Status **Accepted** unless
noted. Revisit a decision by adding a superseding entry, not by editing history.

*Implementation note (v0.1.0):* D-01, D-02, D-03 (neutral half), D-05, D-07, D-08, D-09,
D-10, D-11, and D-12 are implemented and validated in the released plugin. D-04 (Pagefind
search) and D-06's glossary/index features are decided but not yet built — they head the v1
backlog. D-03's official-branding mode remains declared-but-unimplemented (FR-T2).

---

## D-01 · Extend the `html5` transtype

**Options:** (a) extend `org.dita.html5` with XSLT overrides; (b) standalone transtype on the
preprocess pipeline; (c) two-stage DITA-OT → static-site generator (e.g. Eleventy +
x-govuk plugin).

**Decision:** (a) — extend `html5`.

**Rationale:** Inherits the whole processing pipeline (keys, conref, DITAVAL, chunking, link
management) and upstream fixes; single-command build; the pattern is proven in the wild by
`net.infotexture.dita-bootstrap`. (b) re-implements navigation and chunking glue for no gain.
(c) reuses GDS tooling but adds a Node toolchain, a second build stage, and an intermediate
format to maintain — against the "DITA-OT + Java only" constraint.

**Consequences:** Markup control is bounded by what the html5 import chain lets us override —
acceptable, since import precedence covers all rendering templates. We must track html5
behaviour across DITA-OT minors (mitigated by NFR-M1/C-15).

---

## D-02 · Vendor the precompiled govuk-frontend dist

**Options:** (a) vendor the prebuilt release; (b) Sass build pipeline in the plugin;
(c) vendored default plus optional documented npm re-theme workflow.

**Decision:** (a) — vendor the pinned dist. (c) can grow out of (a) later without rework.

**Rationale:** Keeps the build pure DITA-OT + Java (FR-B4); upgrades are a deliberate
drop-in + snapshot test. Sass-level theming isn't needed for v1: the only divergence from
stock styling is the neutral-branding overlay, which is small enough to hand-write over the
compiled CSS.

**Consequences:** No Sass variables — neutral mode is a CSS overlay, which must be kept
minimal and re-verified when the vendored release is bumped (risk logged in 03-architecture).

---

## D-03 · Branding configurable, non-government default

**Options:** (a) configurable with neutral default; (b) official GOV.UK branding baked in;
(c) never emit official branding at all.

**Decision:** (a).

**Rationale:** The crown and GDS Transport font are legally restricted to official GOV.UK
services. The publications driving this work (standards bodies, arm's-length material) must
not use them, but the plugin should still serve genuine government services. Neutral-by-default
is the safe failure mode; (c) would exclude the government audience an open plugin should serve.

**Consequences:** Branding becomes a first-class module (C-13) with template branches,
conditional asset copying, and a documented legal position; official mode logs a warning so
misuse is at least deliberate.

---

## D-04 · Pagefind for search, as an optional post-build step

**Options:** (a) Pagefind; (b) Lunr.js with a build-generated JSON index (the GDS
tech-docs-template approach); (c) no search in v1.

**Decision:** (a).

**Rationale:** Search is a hard expectation carried over from the current commercial output (parity table, 01-context).
Pagefind indexes the rendered HTML with zero XSLT integration, scales far better than Lunr,
ships as a self-contained binary (no Node runtime), and self-hosts its UI (no CDN, NFR-P1).
Lunr would make index generation our code to write and maintain.

**Consequences:** One binary outside the DITA-OT world. Softened by `govuk.search=auto`
(graceful skip with notice, FR-S4) so Pagefind never becomes a hard dependency.

---

## D-05 · Tech-docs sidebar layout

**Options:** (a) GDS Technical Documentation Template pattern (persistent left nav);
(b) GOV.UK mainstream guide pattern (breadcrumbs + contents + prev/next); (c) both,
selectable.

**Decision:** (a); (b) recorded as roadmap R8.

**Rationale:** Reference/standards documentation has deep trees — the sidebar is the right
pattern and the closest match to the help-system mental model readers already have. Implementing
both roughly doubles v1 layout work.

**Consequences:** Nav module (C-03) is the largest front-end component; guide-pattern layout
remains possible later because rendering and layout are separated in the XSLT.

---

## D-06 · V1 content features: glossary/abbreviations and back-of-book index

**Options considered (multi-select):** syntax-highlighted code; glossary & abbreviations;
back-of-book index; version switcher.

**Decision:** Glossary & abbreviations (FR-G) and index (FR-X) in v1. Syntax highlighting →
roadmap R1; version switcher → roadmap R2.

**Rationale:** Glossary and index are load-bearing for standards publications and both exist
in the current commercial output (parity). Highlighting and versioning are valuable but
separable, and neither blocks the architecture.

**Consequences:** C-08/C-09 are genuinely new logic (html5 has no reference implementation) —
budgeted as such and given their own fixtures.

---

## D-07 · Apache-2.0, GitHub, DITA-OT plugin registry

**Options:** (a) Apache-2.0 + GitHub + registry; (b) MIT + GitHub + registry; (c) private for
now.

**Decision:** (a).

**Rationale:** Matches DITA-OT's own licence (least friction for the plugin ecosystem) and
includes the patent grant. The MIT-licensed govuk-frontend can be vendored under Apache-2.0
distribution with its licence text and attribution retained (NFR-L1).

**Consequences:** Public repo hygiene from day one (licence headers, NOTICE for vendored
assets, semver releases, registry `plugin.json` metadata).

---

## D-08 · Target DITA-OT 4.x

**Options:** (a) 4.x line; (b) also support 3.6+; (c) latest release only.

**Decision:** (a) — the 4.x line, exact minimum minor to be pinned (done: D-11, 4.4.1).

**Rationale:** 4.x is what current commercial DITA editors bundle and gives a clean XSLT 3.0/Saxon
baseline. Supporting 3.x adds a compatibility test burden for installs that can upgrade;
latest-only would break users on stable editor releases.

**Consequences:** CI matrix across supported 4.x minors (NFR-M1); extension-point IDs verified
against the pinned minimum at implementation start.

---

## D-09 · Repository home: iStandUK/govuk-dita-plugin, public

**Options:** repo name `dita-govuk`, `GDS-DITA`, or `govuk-dita-plugin`; public now vs private
until first release.

**Decision:** Public repository **`iStandUK/govuk-dita-plugin`** from the design phase onward.

**Rationale:** `govuk-dita-plugin` is the most explicit about what the project is. Publishing
the design openly matches D-07 (open plugin) and invites early review; the repo contains only
design documents, which stand on their own.

**Consequences:** Narrows OQ-1 to the plugin ID alone (resolved by D-10). Public-repo hygiene
(licence, vendor-neutral language) applies from the first commit.

---

## D-10 · Plugin ID: `org.istanduk.gov-uk`

**Options:** `uk.istand.govuk`, `io.github.istanduk.govuk`, `org.istanduk.gov-uk`.

**Decision:** **`org.istanduk.gov-uk`**.

**Rationale:** Reverse-DNS on the iStandUK identity, following DITA-OT convention
(`org.dita.html5`, `net.infotexture.dita-bootstrap`); the `gov-uk` segment names the target
design system without claiming to *be* GOV.UK.

**Consequences:** Closes OQ-1. The plugin directory, `plugin.xml` `@id`, and registry entry
all use `org.istanduk.gov-uk`; the transtype users type remains the short `govuk`
(`dita -f govuk`).

---

## D-11 · Minimum DITA-OT version: 4.4.1

**Options:** any 4.x minor from 4.0 upward; 4.4.1 (the latest release at decision time).

**Decision:** **DITA-OT 4.4.1** is the pinned minimum and the primary CI target.

**Rationale:** 4.4.1 is the current latest release (verified against the dita-ot GitHub
releases on 2026-09-01), so extension-point verification (NFR-M1) happens once against a
fresh baseline rather than against older minors no one installs new, and the plugin starts
life with the longest possible runway before its minimum feels old.

**Consequences:** Closes OQ-2. Documentation states "DITA-OT 4.4.1 or later"; the CI matrix
starts at 4.4.1 and adds newer releases as they appear; extension-point IDs
(03-architecture) are verified against 4.4.1 at implementation start.

---

## D-12 · Vendored front-end release: govuk-frontend v6.5.0

**Options:** stay on the v5.x line the design documents assumed; move to the current v6.x
line.

**Decision:** **govuk-frontend v6.5.0** is the pinned vendored release.

**Rationale:** v6.x is the current line (the v5.x assumption predated checking the releases);
pinning the latest stable matches the D-11 philosophy. v6 also bakes in the 2025 GOV.UK
rebrand, so no rebrand flag is needed. Verified against the fixture publication visually and
by the CI checks.

**Consequences:** Constraint C5 updated; the pin is recorded in
`resource/govuk-frontend/VERSION.txt`/`NOTICE.md` and the `$govuk-frontend-version` XSLT
variable. Upgrades follow the NFR-M2 process (deliberate change, fixture rebuild, checks).

**Update, October 2026 (#162):** the policy is to keep in step with govuk-frontend, release
by release, and the vendored release is now **6.5.1**. So that an uplift is cheap, the
version is written once, in `VERSION.txt`: the stylesheets and the CI assertions read it from
there, and `tools/branding/upgrade.sh <version>` fetches a release, swaps the vendored files,
records the checksum CI holds it to and recompiles the NHS stylesheet. Dependabot's pull
request for govuk-frontend is the prompt; it cannot pass until the uplift is made. The
snapshot review and the CI checks of NFR-M2 stand.

---

## D-13 · Landing-page layouts: auto-selected by map shape, publisher-overridable

**Date:** 2026-09-02 (accepted from the
[landing-page layouts spike](spikes/landing-page-layouts.md), PR #13).

**Options:** keep the single plain contents tree; adopt boxed tiles via an extension library
(MoJ/x-govuk cards); a fixed richer layout; or a set of GDS-core layouts selected
automatically with an override.

**Decision:** The cover page selects its layout **automatically from the map's shape** —
1 top-level entry → guide start (Start button); 2–8 → annotated contents (link +
`shortdesc`); 9+ or multi-chapter bookmaps → grouped sections — with a
**`govuk.homepage.layout`** parameter (`auto | start | list | grid | grouped | accordion`)
keeping control in the publisher's hands. "Tiles" are delivered as the GDS typography-grid
idiom, never boxed cards; the accordion is explicit opt-in only.

**Rationale:** Pragmatic: every layout uses only core govuk-frontend (no new dependencies),
builds from data the cover generation already has, and reuses `shortdesc` as entry
descriptions — the biggest visual upgrade over both the current page and the commercial
outputs' bare lists. The override preserves publisher control where `auto` guesses wrong.

**Consequences:** Extends FR-N8/C-10 and the 03-architecture parameter table; implementation
tracked as its own issue with fixture coverage per layout; `list` keeps today's behaviour
available for continuity.

*Implementation note:* delivered on the v1 epic branch with one addition — `annotated` is
also accepted as an explicit override value (the spike named the layout but omitted it from
the parameter's enumeration).

---

## D-14 · Publisher theme: `govuk.branding=istanduk`

**Date:** 2026-09-03.

**Options:** publisher CSS only via `args.css` (FR-T4); a generic theme mechanism; or a
built-in iStandUK theme value.

**Decision:** A third `govuk.branding` value, **`istanduk`**, layered on top of neutral mode:
white masthead with the iStandUK logo above a brand-blue rule (the treatment established in
iStandUK's adoption-tracker), `--govuk-brand-colour: #003888` (Pantone 072) driving the
govuk-frontend v6 brand surfaces such as the footer band, and an Arial text stack per the
brand guideline (Rockwell is proprietary and appears only inside the outlined logo artwork).

**Rationale:** iStandUK is the plugin's home organisation and its publications are the
first users; the brand assets were already curated in adoption-tracker (`design/brand`),
including a redistributable outlined-path logo and a documented palette. Layering on neutral
keeps every legal guarantee intact; publisher-specific theming for other organisations
remains available via `args.css`.

**Consequences:** `overlay-istanduk.css` and the logo ship in the plugin
(`resource/brand/istanduk/` with provenance README); CSS load order is
plugin.css → overlays so themes win the cascade; masthead furniture accepts a branding
parameter. A generic multi-theme mechanism can grow from this pattern if other organisations
need built-in themes.

---

## D-15 · Release staging: 0.9 before registry, registry at 1.0

**Date:** 2026-09-03.

**Options:** go straight for a 1.0 with registry listing once the gap list closes; or stage
a 0.9 first and defer the registry.

**Decision:** Target **v0.9** for the full gap-list, official branding, and verification
work (epic #26); run **live trials** on real publications; only then submit to the DITA-OT
plugin registry and release **v1.0** (#21).

**Rationale:** The registry makes the plugin discoverable to the whole DITA community —
first impressions there are lasting. A 0.9 proven robust in live use is the evidence that
the listing is deserved; the verification NFRs (axe, determinism, page weight, visual
regression) belong to the robustness work, not the listing step.

**Consequences:** #21 narrowed to registry-only; verification NFRs moved to #35 inside the
0.9 epic; epic #15 restaged as 0.9 → live trials → 1.0.

## D-16 · Official branding deferred from 0.9 to 1.0

**Date:** 2026-09-02.

**Options:** keep official branding (`govuk.branding=official`, #20) inside the v0.9 epic as
D-15 first framed it; or move it to the v1.0 epic so it does not gate live trials.

**Decision:** Move **#20 out of the v0.9 epic (#26) and into the v1 epic (#15)**. v0.9 ships
with neutral and iStandUK branding only; official branding lands for **1.0**.

**Rationale:** Live trials run on iStandUK's own publications, which use neutral/iStandUK
branding — official GOV.UK branding is not needed to start them, and holding 0.9 for it only
delays the feedback the staging exists to gather. Official mode also carries the heaviest
legal surface (crown, GDS Transport, OGL, entitlement assertion) and depends on assets the
publisher supplies from their own govuk-frontend copy; that scrutiny belongs with the 1.0
release gate, not the robustness milestone. Refines D-15, which had bundled it into 0.9.

**Consequences:** #26 goal and acceptance drop official branding; #15 gains #20 as a direct
sub-issue; design/08 and the C-13 disposition note the 1.0 target. The build-log warning and
neutral-default guarantees already shipped are unaffected.

## D-17 · Official branding: NHS and crown as recoloured GDS, not nhsuk-frontend

**Date:** 2026-09-02.

**Options:** (a) build a true NHS Design System output on `nhsuk-frontend` (its own `nhsuk-*`
markup and components); (b) offer NHS as a **brand variant** of the existing GOV.UK Design
System output — NHS colour, typography, header/footer identity on GDS component structure.

**Decision:** Option (b). Add **`govuk.branding=nhs`** alongside the crown `official`, both
delivered by a **Sass recompile** of `govuk-frontend` against brand colour variables at
maintainer/vendor time (the compiled CSS stays vendored, so builds remain Node-free — preserves
D-12), plus a thin per-variant overlay for header/footer/logo. No `nhsuk-frontend`, no
NHS-specific components ([design/09](09-nhs-branding.md), #47).

**Rationale:** `nhsuk-frontend` is a separate frontend, not a GDS theme; adopting it would fork
the whole rendering chain and duplicate the plugin. Most NHS *conformance* the users need is
identity, colour, typography and accessibility — all reachable as a recoloured GDS variant. The
NHS's Frutiger font (licensed, not web-shipped, Arial fallback) mirrors the GDS Transport
situation we already handle, and the NHS logo is legally restricted to NHS organisations exactly
as the crown is to GOV.UK services — so both are gated by one mechanism.

**Consequences:** `govuk.branding` gains `nhs`; #47 delivers both official identities on a shared
recompiled-palette foundation and supersedes #20's crown-only scope; the accepted residual is
that recoloured GDS components are not NHS Design System components (documented). Neutral stays
the default and no restricted asset (crown, NHS logo, Frutiger, GDS Transport) is ever bundled.

## D-18 · Search relevance follows the DITA, with a query-time scoring preset

**Date:** 2026-09-03.

**Options:** (a) leave Pagefind's scoring and markup untouched; (b) tune weights inside the
plugin by element type; (c) expose Pagefind's ranking options as a build parameter and let DITA
semantics drive the index attributes.

**Decision:** Option (c), both halves ([#54](https://github.com/iStandUK/govuk-dita-plugin/issues/54)).
`govuk.search.ranking` selects `default`, `reference` (`termFrequency: 0, pageLength: 0`) or a
JSON object passed through; the DITA carries the rest — `shortdesc` weighted 4,
`outputclass="search-ignore"` excludes, `outputclass="search-demote"` or
`importance="obsolete|deprecated"` demotes (body 0.3, title 2, shortdesc 1), prolog `keywords`
become searchable metadata, `searchtitle` the result title, `category`/`audience` filters.

**Rationale:** measured on the 10,000-page trial index with ten queries: Pagefind's defaults
buried exact-title definition pages; index-time multipliers (title weight 7 → 10, boosted
keywords) changed nothing because repeated terms saturate; the query-time preset fixed seven
of ten; only exclusion fixed the rest; and demotion works through the title weight, not the
body. Publishers' DITA already encodes the needed semantics (summaries, retired items,
cross-reference lists), so the plugin translates rather than guesses.

**Consequences:** search relevance is a documented, testable contract (FR-S5, fixture,
manual section); the default scoring is unchanged for existing sites; publishers with
dictionary-like content set `reference` and mark their lists; generated corpora gain three
cheap markers.

## D-19 · Toolkit limitations: diagnose, warn, document — do not reimplement

**Date:** 2026-09-03.

**Context:** the first live trial hit two DITA-OT 4.4.1 behaviours — the chunk
compatibility-mode regression and keys left unresolved inside keyref'd maprefs — both
reproduced in plain `html5` output with three-topic cases.

**Decision:** the plugin does not work around toolkit preprocessing defects by
re-implementing key resolution or chunking. It (1) confirms the behaviour upstream with a
minimal reproduction, (2) makes the silent case loud where it is the last to see the merged
map (`GOVK001W`), and (3) documents the remedy for publishers (manual Troubleshooting topic)
and for the source generator (hand-off notes). Reproductions are kept in `design/drafts/`
until filed.

**Rationale:** preprocessing is the toolkit's contract (NFR-M1); duplicating it would fork
behaviour the plugin cannot keep in step with, while a warning plus a documented setting or
source change resolves the trial in practice and helps every other DITA-OT user.

**Consequences:** `messages.xml` and the `keyref-nest` fixture exist; the manual carries a
Troubleshooting topic; upstream filing (dita-ot#4755 already covers the `copy-to` half) is a
standing offer rather than a blocker.

## D-20 · PDF output: CSS Paged Media, in two steps — A4, PDF/UA and an open font by default

**Date:** 2026-09-06. **Amended by D-23 (2026-09-07):** the engine ships as a separate generator product joined by the command mechanism, not inside the plugin. **Implemented (1.0 half):** FR-P1 and FR-P2 in
[#63](https://github.com/iStandUK/govuk-dita-plugin/issues/63); one departure from
[10](10-pdf-css.md) §9a — the over-ceiling notice is a **warning** (`GOVK003W`), not an info
message, because the toolkit's default build log shows no info-level messages and a
publisher who asked for `govuk.print=yes` must see why no file appeared.

**Options:** (a) keep PDF a non-goal; (b) the toolkit's XSL-FO routes (`pdf2`, the theme
generator) styled to resemble GOV.UK; (c) a CSS-based route — print stylesheet, a single merged
print document, and a build-time CSS Paged Media engine; (d) commercial CSS formatters only.
Analysis in [10-pdf-css.md](10-pdf-css.md).

**Decision:** Option (c), staged. **1.0** ships the print stylesheet (FR-P1, closing roadmap
R3) and the **print document** (FR-P2): one merged XHTML file per publication, off by default
(`govuk.print`), with the guards in [10](10-pdf-css.md) §9a — topic ceiling, excluded from
search and sitemap, honest heading levels, unique ids. **1.1** adds the build-time engine
(FR-P3; Open HTML to PDF, pure Java, LGPL 2.1, bundled with its notice) after a one-week spike
against the acceptance criteria in [10](10-pdf-css.md) §9. Defaults accepted as recommended:
- **Paper A4** (`govuk.pdf.paper`); Letter, Legal, Ledger, A5, A3, the B and JIS sizes or
  explicit lengths are one parameter away; portrait by default, `landscape` named pages for
  wide tables, mirrored margins for double-sided printing on request.
- **Tagged PDF/UA on by default**, with a documented opt-out, validated with veraPDF in CI.
- **A bundled SIL Open Font Licence TrueType family** for neutral and iStandUK PDFs, chosen in
  the spike from a shortlist (Noto Sans, Public Sans, Source Sans 3, each with a matching
  monospace) by legibility at 12 pt, coverage of Welsh and European diacritics, TrueType
  availability and size. Official and NHS PDFs embed only publisher-supplied fonts
  (`govuk.pdf.fonts`), falling back to the bundled family with a warning — the web output's
  posture (C1, D-17) carried into print. Commercial formatters are reachable through
  `govuk.pdf.command` and never bundled.
- **One PDF per publication**, written beside `index.html` and linked from the cover, named
  after the map.

**Rationale:** one stylesheet family (CSS) instead of two (CSS and XSL-FO) to keep in step;
the print document is the engine-neutral, largest piece of the work and is useful on its own
(browser printing of whole publications now that `@page` margin boxes are Baseline; offline
single-file reading; a ready input for any CSS formatter); the Node-free build (D-12) holds
because the engine is pure Java; the accessibility regulations make tagged PDF/UA the only
defensible default; A4 is the UK and European norm while the toolkit's own PDF routes default
to US Letter with the size buried in an attribute set.

**Consequences:** FR-P1–P3 added; roughly two to three weeks added to 1.0 and three to five to
1.1; a new LGPL dependency and a font family (a few megabytes) join the plugin at 1.1; PDF
output for corpora above the topic ceiling is per part or none, by design; the engine's
limits (no flexbox or grid, limited right-to-left text, TrueType only) shape the print
document, which is why it is assembled by the plugin rather than fed the site's pages.

## D-21 · Release 1.0.0 after the first live trial, with the registry listing

**Date:** 2026-09-06.

**Options:** hold 1.0 until the regenerated NHS Data Dictionary DITA has been rebuilt and
tested (the position taken at v0.9.2); or release 1.0.0 now, with the print output in, and
treat further trial rounds as ordinary maintenance.

**Decision:** Release **v1.0.0** now — v0.9.2 plus FR-P1/FR-P2 (#63) — and submit the
DITA-OT plugin registry entry with it (#21, D-15), so `dita install org.istanduk.gov-uk` works
by name. The regenerated trial DITA is tested against 1.0.x as it arrives.

**Rationale:** The first trial did its job: the toolkit behaviours it exposed are characterised,
worked around and documented, and the plugin changes it called for (`GOVK001W`, search
relevance from the DITA) are released and measured on the real corpus. Every Must-priority
requirement in [02](02-requirements.md) is delivered except the registry half of FR-B2, which
this release completes. The print output was the last 1.0 scope item (D-20). Waiting for the
next regeneration of one publisher's DITA would gate a community release on that publisher's
schedule.

**Consequences:** the v1 epic (#15) closes; FR-B2 becomes ✅ when the registry pull request is
merged; 1.1 is the PDF engine epic (FR-P3) plus #59–#61; further trial findings are 1.0.x point
releases, each re-submitted to the registry as a new version entry.

## D-22 · Repository governance: Gitflow, protected branches, a written release process

**Date:** 2026-09-07. Security review follow-up, epic #71, guided by the organisation's
exemplar [iStandUK/hello-world](https://github.com/iStandUK/hello-world).

**Options:** (a) keep trunk-based development — feature branches squash-merged into `main`,
releases committed and tagged on `main` by hand; (b) the exemplar's Gitflow — `main` for
released code only, `dev` as the default integration branch, `feature/*`, `release/*` and
`hotfix/*` branches, with `main` and `dev` protected; (c) Gitflow without protection, as the
exemplar itself currently runs.

**Decision:** (b). `dev` is created from `main` and becomes the default branch; feature work
branches from `dev` and returns by squash-merged pull request; a release is a `release/x.y.z`
branch from `dev` carrying the version bump, merged into `main` with a merge commit, tagged
there, and merged back into `dev`; hotfixes branch from `main` and merge into both. Both
long-lived branches take a ruleset: pull request required, the `ci` status required and up to
date, no force-push or deletion, review threads resolved; `main` additionally requires one
approval, which repository administrators may bypass on a pull request (the bypass is
recorded) so a single maintainer can release. Contribution scaffolding (`CONTRIBUTING.md`,
`SECURITY.md`, `CODEOWNERS`, pull-request and issue templates) and the release checklist
(`docs/RELEASING.md`) live in the repository. Private vulnerability reporting, secret scanning
with push protection and Dependabot security updates are switched on. The existing v1.0.0
release and `main` are not changed by this decision; the next release is the first to follow
the release-branch path.

**Rationale:** the exemplar is the organisation's stated practice, and a public, registry-listed
plugin should be run the way its organisation says repositories are run. Trunk-based work
served one maintainer well, but it left `main` unprotected and releases hand-built on a
laptop — two findings of the security review. Protection is the one departure from the
exemplar (which has none yet): a listed plugin needs it, and the exemplar's own text says
`main` should never be committed to directly.

**Consequences:** pull requests target `dev` by default; every release costs one branch and
two merges; the CI workflow gains a `ci` summary status so the required check survives
matrix changes; the release recipe is a checklist rather than memory; when a second
maintainer joins, the `dev` ruleset can require a review without any other change.

## D-23 · Print PDFs: an external-formatter hook first, then a separately licensed generator joined by it (amends D-20)

**Date:** 2026-09-07. From [13-print-page-numbers.md](13-print-page-numbers.md); sponsor's decision on OQ-14.

**Options:** the CSS engine bundled inside the plugin (D-20 as written); a companion DITA-OT plugin on the common core; a separately licensed generator product that the plugin only calls; reader-side pagination; XSL-FO; download on demand.

**Decision:**
1. **`govuk.pdf.command` ships in the core first**, in a 1.0.x release: a command template the build runs after the print document, `no` by default, failures reported as a warning with the tool's output; `print.css` gains the page-reference rules (`target-counter` on in-document cross-references, contents and index) with the label stamped from the string registry, which browsers ignore; CI proves the join with an open-source formatter installed in CI only.
2. **The engine, the OFL font family and PDF/UA validation ship as a separate generator product** — its own repository under the organisation, its own licence, its own releases with attestation and veraPDF in its CI; **not a DITA-OT plugin**. The core detects it as it detects Pagefind: `govuk.pdf = auto` (default; produce a PDF when the generator is on the PATH or at `govuk.pdf.cmd`, otherwise build without one and say so) | `yes` | `no`. The generator checks the `govuk-print-contract` marker in `print.html` and refuses a document it does not understand. The engine's LGPL library never enters any DITA-OT plugin distribution or registry entry; the engine runs as its own process, so the toolkit's PDFBox is never on its classpath.
3. Not chosen: the engine inside the core; a companion plugin (which may follow later as a thin installer for the generator); reader-side pagination (on request only); download on demand; XSL-FO.

**Delivered so far:** step 1 shipped in **v1.0.1** (2026-09-08) — `govuk.pdf.command`, the page-reference rules in `print.css` with a localised label, and the `govuk-print-contract` marker (#106–#108), alongside the duplicate-id fix the Open Referral UK demo exposed (#121). Step 2 shipped on **2026-10-03**: **DesignSystemPDF 0.1.0** (`pdf-v0.1.0`) with plugin **v1.1.0**, which finds it (`govuk.pdf=auto|yes|no`, `govuk.pdf.cmd`, `govuk.pdf.fonts`, #113), with `govuk.pdf.command` still taking precedence. CI proves the join against the published release, fetched by checksum, and tests the generator in the tree separately. Epic #105 is complete; right-to-left text in the PDF remains a known defect (#153).

**Settled the same day (OQ-14):** the generator is **DesignSystemPDF**; its own code is **Apache-2.0**, with the third-party notices alongside (LGPL-2.1 engine, Apache-2.0 PDF and SVG libraries, OFL-1.1 fonts), the engine kept as separate unmodified jars with its source jars attached to each release; **one repository, two products** — the plugin and DesignSystemPDF as sibling directories in this repository, **not bundled**, each with its **own version number and release lifecycle** (distinct tag prefixes drive two release workflows); **auto-detection** (`govuk.pdf=auto`) is the default join; **reader-side pagination (option B) is not offered** — judged low value.

**Rationale:** the plugin's publishers include very large corpora that will never produce a PDF and organisations whose policy excludes GPL-family components; the option-A hook gives page-numbered PDFs to anyone with a formatter this quarter and validates the print document under a real paginator before the generator exists; the generator on its own channel tracks an engine that releases weekly without touching the plugin, needs none of the companion plugin's toolkit plumbing, and is useful beyond DITA.

**Consequences:** FR-P3 is delivered by two products; the print document, `print.css` and the contract marker become a versioned interface; the plugin's CI fetches the generator's release by checksum; the manual documents `govuk.pdf` beside `govuk.search`; NFR-L1 records no new licence in the plugin. In the repository: a `designsystempdf/` product directory with its own build, `THIRD-PARTY-NOTICES`, README and release checklist; the release workflow gains a second trigger (`pdf-v*` tags) producing the generator's zip, its attestation and its source jars, independent of the plugin's `v*` releases; `docs/RELEASING.md` gains the generator's steps; the registry lists only the plugin.

## D-24 · Structured data: defaults settled; asset declarations belong to the maps, not the book

**Date:** 2026-09-08. From [12-structured-data.md](12-structured-data.md); sponsor's decisions on OQ-13. Epic [#97](https://github.com/iStandUK/govuk-dita-plugin/issues/97).

**Decisions taken:**

1. **`govuk.metadata=basic` is on by default** — canonical link, Open Graph, social card, `prev`/`next` and Dublin Core on every page. It changes no visible page and adds only tags derived from content that already exists, so a publisher gets working link previews without asking. `full` adds the schema.org JSON-LD; `no` emits nothing.
2. **Personal authors never appear by default.** `author` and `publisher` are the organisation (bookmeta `organization`, else `govuk.organisation`, else the service name); prolog authors become `Person` only under `govuk.metadata.persons=yes`.
3. **`HowTo` (tasks) and `DefinedTermSet` (glossary) are emitted**, although no search feature currently rewards them: the vocabularies are valid, cheap to derive and read by consumers other than search engines. **`FAQPage` is not emitted** — no DITA construct maps to it and the rich result has been withdrawn.
4. **Decided 2026-10-05 as D-26:** a branch declares itself with `<data name="rdf:type" value="…"/>` in its topicmeta (option (a) below, generalised). Was open, but constrained (see below): how a publication declares a dataset, standard, data service or code list.
5. **`llms.txt` follows separately**, as its own epic ([#116](https://github.com/iStandUK/govuk-dita-plugin/issues/116)), not part of the structured-data epic.
6. **DCAT keeps its own switch** rather than riding on `govuk.metadata=full`: a catalogue record is a publishing act with legal and stewardship weight, and a publisher should turn it on deliberately. The checker enforces **data.gov.uk's mandatory set by default** (the harvester most UK publishers will meet first), with the Cross-Government Metadata Exchange Model's shapes available as an **optional SHACL validation in CI only** — never in a publisher's build. The switch's *values* depend on decision 4.
7. **Conventions first, specialisation later.** `data` elements in map `topicmeta`, `prolog/metadata/category`, `glossentry`/`glossgroup`, `subjectScheme` maps, `properties` tables, `resourceid` and `related-links` carry the semantics; a `dcat`/`adms` DITA specialisation may follow once the convention has proved itself, because a specialisation costs every generator and author a DTD dependency.

**The constraint that reopens decision 4.** A publication may contain **more than one dataset**, so the declaration cannot be a property of the book: the NHS Data Model and Dictionary is one publication containing many data set specifications; Open Referral UK is one publication containing a standard, its taxonomies and a register of feeds. The declaration therefore belongs **at map level** — a submap, or a topicref that heads a branch — and the publication as a whole becomes a `dcat:Catalog` whose members are the declared branches, each with its own type, title, description, identifier, landing page and distributions. `bookmeta` remains the source of publication-wide properties (publisher, licence, version, contact) that members inherit unless they override them.

**Options for the mechanism, to decide:** (a) `<data name="dcat:type" value="dataset"/>` in the `topicmeta` of a submap's `<map>` element or of the topicref that heads the branch — no DTD change, and it is where the other catalogue properties already sit; (b) an `outputclass` token on the topicref, read the way `search-demote` is; (c) a `subjectScheme` binding that types branches by subject; (d) a separate manifest map listing the assets. (a) is the natural companion to decision 7 and to the existing bookmeta convention; (b) is terser but carries no properties; (c) and (d) add a construct for authors to learn.

**Consequences:** decision 4 is expected to take time, so the work that waits on it was separated from the work that does not (2026-09-08): it blocks the DCAT record ([#102](https://github.com/iStandUK/govuk-dita-plugin/issues/102)), schema.org `Dataset` ([#122](https://github.com/iStandUK/govuk-dita-plugin/issues/122)) and ADMS typing of publication parts ([#123](https://github.com/iStandUK/govuk-dita-plugin/issues/123)) — the last two split out of [#101](https://github.com/iStandUK/govuk-dita-plugin/issues/101) and [#103](https://github.com/iStandUK/govuk-dita-plugin/issues/103), which no longer depend on it. Everything else proceeds: page metadata ([#99](https://github.com/iStandUK/govuk-dita-plugin/issues/99)), the JSON-LD core ([#100](https://github.com/iStandUK/govuk-dita-plugin/issues/100)), `HowTo`/`DefinedTermSet` (#101) and SKOS concept schemes (#103). Requirements **FR-D1–FR-D4** are added to [02](02-requirements.md); `govuk.dcat` is no longer a type list but an on/off switch over declarations the DITA carries, with its final shape settled by decision 4.

## D-25 · DesignSystemPDF: the engine is proven — go, with Noto Sans

**Date:** 2026-10-01. Outcome of the spike ([#109](https://github.com/iStandUK/govuk-dita-plugin/issues/109)); measurements and method in [spikes/designsystempdf-engine.md](spikes/designsystempdf-engine.md). Epic [#105](https://github.com/iStandUK/govuk-dita-plugin/issues/105).

**Options:** (a) go — build DesignSystemPDF on the Open HTML to PDF community fork, as D-23 intends; (b) go with a reduced feature set; (c) no-go — keep `govuk.pdf.command` (option A of [13](13-print-page-numbers.md)) as the only route to a page-numbered PDF.

**Decision:** (a), **go**, with nothing reduced.

1. **Engine:** Open HTML to PDF 1.1.87 (LGPL-2.1-or-later, confirmed from the licence text in the jars), with Apache PDFBox 3.0.7, Batik 1.17 and JEuclid 3.1.12, shipped as separate unmodified jars. From the manual's unchanged `print.html` it produced: page numbers in the contents, the index and on cross-references; footnotes at the page foot; running heads; landscape pages for marked tables; repeated table headers; a 104-entry outline; and a tagged file that **passes veraPDF PDF/UA-1** on A4, A5 and Letter. Two runs are byte-identical. 529 topics render to 1,065 pages in 30 seconds within 512 MB. The generator ran from a real toolkit build through `govuk.pdf.command`, its PDFBox 3.0.7 in its own process beside the toolkit's 3.0.5.
2. **What the engine lacks is covered in memory, never on disk:** it has no `string-set` or `bookmark-level` and floats a footnote only from where it stands, so the generator repeats the titles as running elements, builds the outline from the headings, and moves each endnote body to its call before layout. `print.html` is read, never written; nothing is added that the document does not already say. Figures with no alternative text, characters with no glyph, and resources on another origin are **warnings** with `DSPDF` codes, in the plugin's manner.
3. **Fonts:** **Noto Sans** (regular, bold, italic, bold italic) with **Noto Sans Mono** (regular, bold), hinted TrueType, OFL-1.1 — chosen over Public Sans (no Greek, Cyrillic, monospace or arrows) and Source Sans 3 (sets visibly smaller at 12 pt) on x-height, coverage of Welsh and every European language in Latin, Greek and Cyrillic, and a monospace with the same vertical metrics from the same project. The faces also answer to the generic and system names stylesheets ask for, so nothing falls back to an unembedded font; the monospace fills the sans's gaps (arrows, operators). Official and NHS PDFs use publisher fonts supplied with `--fonts`, falling back to Noto with nothing restricted bundled (C1, D-17).
4. **Determinism:** the generator never stamps the clock into a file. A date is written only when the caller gives one (`--fixed-date`, or `SOURCE_DATE_EPOCH`); otherwise none is, so equal input gives equal bytes (FR-B6).
5. **No request to another origin:** stylesheets, images and fonts that are not local files are reported and left out.
6. **Fallback, should the fork stall:** option A alone — the same print document through `govuk.pdf.command`, which CI has proved since 1.0.1. Only the generator's `pdf.css` and its preparation pass are engine-specific.

**Rationale:** every acceptance criterion in [10](10-pdf-css.md) §9 and [13](13-print-page-numbers.md) §6a was met on the real print document rather than a hand-assembled sample; the gaps found are small, are closed without touching the plugin or the print contract, and are recorded with the limits that remain (right-to-left and complex scripts, small MathML, PDF/UA-1 without PDF/A, TrueType only). The fork is active — six releases in the month to 26 September 2026, 51 pull requests merged since July from 14 authors — though most of the work is one maintainer's, which is why the fallback is named.

**Consequences:** the print contract stays at 1; DesignSystemPDF needs Java 17, as the toolkit does; veraPDF is a pinned test-scope dependency from Maven Central rather than an installer fetched in CI; the distribution is about 12 MB (11 MB of jars, 3.6 MB of fonts before compression). The scaffold ([#110](https://github.com/iStandUK/govuk-dita-plugin/issues/110)), command line ([#111](https://github.com/iStandUK/govuk-dita-plugin/issues/111)) and release workflow ([#112](https://github.com/iStandUK/govuk-dita-plugin/issues/112)) proceed from the spike's code. For the core ([#113](https://github.com/iStandUK/govuk-dita-plugin/issues/113)): pass the paper parameters and a date derived from the source, and give the contents entries for the glossary and index the page label the others have.

## D-26 · Metadata: one model, mapping tables and three writers; assets declared with `data` (closes OQ-13)

**Date:** 2026-10-05. From a design review of [12-structured-data.md](12-structured-data.md) before any code, recorded as [14-metadata-model.md](14-metadata-model.md); sponsor's decisions. Epic [#97](https://github.com/iStandUK/govuk-dita-plugin/issues/97); decision issue [#98](https://github.com/iStandUK/govuk-dita-plugin/issues/98).

**Context:** the epic as written would build about ten separate emitters (Open Graph, Dublin Core, four JSON-LD shapes, `Dataset`, DCAT and SKOS in two syntaxes each, ADMS), each restating the same precedence and gating rules, three with their own checker, on top of six places that already read book and prolog metadata. The real corpora carry little metadata, so a missing value is the normal case.

**Decisions:**

1. **One harvest, mapping tables, three writers.** The DITA is read once into neutral records (publication, asset, page, scheme, term, step, file, agent) whose properties use Dublin Core terms. Each scheme is an XML mapping table, not a transform. Output is written per syntax: `meta`/`link`, JSON-LD, Turtle. The precedence and the gates (dates, persons, licence, site URL) are applied once, in the harvest. A `required` column drives one checker for every scheme.
2. **`data` carries any property.** `<data name="prefix:term" value="…"/>` in bookmeta, a map's or topicref's topicmeta, or a topic's prolog reaches every scheme whose table maps the term. An unmapped term is a warning.
3. **A branch declares a data asset with `<data name="rdf:type" value="…"/>` in its topicmeta** (D-24's decision 4, OQ-13). Rejected: an `outputclass` token (untyped, collides with styling); a `subjectScheme` binding (cannot carry identifiers or other properties); a manifest map (a second source of truth).
4. **A keyword that only repeats a word of the page's title is not published as a tag.**
5. **A publisher's own mapping table is a later step**; the table format allows for it.

**Unchanged from D-24:** `basic` on by default; no persons by default; `HowTo` and `DefinedTermSet` emitted, `FAQPage` not; DCAT keeps its own switch and data.gov.uk's mandatory set; conventions before any specialisation.

**Consequences:** #102, #122 and #123 are unblocked. #99 grows (it carries the harvest, the first writer, the checker and three tables) and the rest shrink to tables and harvesters; the `Dataset`/DCAT agreement test in #122 is unnecessary, since both read one record. The six existing harvests (footer, covers, books, dates, search) stay as they are until there is a reason to touch them. A generator gains most by writing `category`, `data`, `resourceid` and true `keywords` (14 §9).

---

## D-27 · Stylesheet assets: an opt-in folder, not the whole of `args.cssroot`

**Date:** 2026-10-09. Issue [#197](https://github.com/iStandUK/govuk-dita-plugin/issues/197), from theming contsys.org with a self-hosted typeface.

**Context:** FR-T4 lets a publisher append a stylesheet with the toolkit's `args.css`, but `args.copycss=yes` copies that one file. Fonts and images it names with `url()` had to be copied after every build. Under `govuk.csp=meta` a self-hosted font is the only route to a brand typeface (`font-src 'self'` blocks fonts from `data:` URLs and other sites), and when the files are missing the reader quietly gets the fallback face.

**Options:** (a) a new parameter naming a folder of assets; (b) copy the whole `args.cssroot` folder when `args.copycss=yes`; (c) leave it to the publisher's build script.

**Decision:** (a). `govuk.css.assets` names a folder whose contents, subfolders included, are copied to where DITA-OT copies the stylesheet (`args.csspath`, or the site root), so a `url()` resolves as written. Empty by default. Everything in the folder is copied (Ant's default excludes aside), not a list of file types: the folder exists for this purpose, and a type list would silently drop formats it did not foresee. A name that is not a folder, or an `args.csspath` on another site, is a warning (`GOVK013W`), never a failure.

**Rejected:** (b) changes what an existing toolkit parameter does and would publish whatever else sits beside the stylesheet (sources, notes, licences). (c) is the status quo each publisher had to rediscover.

**Consequences:** FR-T4 is complete for fonts and images. The print document links the same stylesheet, so the same files serve it. DesignSystemPDF could later look in this folder for TrueType fonts when `govuk.pdf.fonts` is empty; that is a separate change.

---

## D-28 · Embedded view: a query switch the plugin implements, not a head-fragment hook

**Date:** 2026-10-09. Issue [#201](https://github.com/iStandUK/govuk-dita-plugin/issues/201), from contsys.org's companion site, which frames concept pages on a screen in a walk-through hospital.

**Context:** some publishers show their own pages inside a frame on a page they control. There the masthead, contents, pagination and footer work against the reader, and diagram links with `target="_top"` replace the page around the frame. The WebHelp build did this with a publisher head fragment and inline script; the GOV.UK build has no such hook, and `govuk.csp=meta` allows no publisher inline script.

**Options:** (a) the plugin implements an opt-in view, switched on per page by `?embed=1`; (b) a general head-fragment hook for publisher scripts; (c) nothing, leaving publishers to restyle framed pages without a way to tell them apart.

**Decision:** (a). `govuk.embed=yes` (default `no`) links `govuk/embed.js` in every page's head: a same-origin file, so `'self'` covers it and the published hash is unchanged, not deferred so the furniture never shows first. When the page is inside a frame and its address has `embed=1`, the script marks `<html>` with `app-embed`; `plugin.css` hides the furniture; same-site links keep `embed=1`. `_top` and `_parent` targets are dropped from inlined SVG links at build time, which needs no script. The view applies only in a frame, so a copied `?embed=1` link opened in a window shows the full page.

**Not offered with `official` or `nhs` branding** (`GOVK014W`): the Design System puts the GOV.UK header and footer on every page of a GOV.UK service, and the NHS identity has the same expectation. In `neutral` and `istanduk` the masthead and footer are the publisher's own.

**Rejected:** (b) reproduces the old behaviour exactly but conflicts with the strict policy the plugin publishes and puts untested code on every page. (c) leaves the problem where it was.

**Consequences:** FR-N9. NFR-A3 holds (without JavaScript the page is complete); NFR-S3 holds (no inline script; framing remains the host's `frame-ancestors` choice, which the manual explains). An SVG shown through DITA's `<object>` keeps its own targets; the page cannot reach into it.

---

## D-29 · Navigation shows titles; a description is text on the page, never a hover tooltip

**Date:** 2026-10-09. Sponsor's decision, from moving the contsys.org publication off Oxygen WebHelp. WebHelp's contents tree showed each topic's short description in a tooltip on mouse hover; the plugin's sidebar shows none.

**Options:**

- (a) The target's short description as a `title` attribute on sidebar, contents-list and home-page links.
- (b) A tooltip or toggletip of the plugin's own. It would have to appear on focus as well as on hover, be dismissible with Escape, stay put while pointed at (WCAG 2.2 SC 1.4.13), and work on touch screens.
- (c) No tooltips on navigation. The link text is the title, and a description is visible text wherever the plugin shows one.

**Decision:** (c).

**Rationale:**

- **(a) puts the description where many readers can't reach it.** The Design System has no tooltip component, and its team's position is not to rely on `title` tooltips ([alphagov/govuk-design-system#1289](https://github.com/alphagov/govuk-design-system/issues/1289)):
  - they can't be used on touch screens;
  - they ignore page zoom and text customisation;
  - screen readers either read them verbosely or ignore them.

  Browsers also don't show a `title` on keyboard focus.
- **(b) would make the plugin the author of a component the Design System has chosen not to provide**, for a convenience: the same words are on the page the link leads to.
- **On a large tree the cost is real.** A 172-concept publication has 194 sidebar links on every page, and each would gain a sentence for screen-reader users to hear.
- **Where a description helps a reader choose, the plugin already shows it as text:**
  - beneath each entry on the home page (`govuk.homepage.layout`, `govuk.homepage.depth`);
  - in a topic's list of its children;
  - under every topic's own title.

**Consequences:**

- Sidebar, contents-list and home-page links carry no `title`.
- Publishers moving from WebHelp lose its hover descriptions in the contents tree. The manual's navigation topic says so, and where the descriptions appear instead.
- **Not changed:** two `title` tooltips are inherited from the toolkit and supplement the linked page rather than replace it: the one DITA-OT puts on in-text cross-references (the target's short description), and the glossary's definition tooltip (FR-G2). Whether to remove them is a separate question.
- **Revisit** if the Design System publishes a tooltip or toggletip component.

---

## D-30 · `llms.txt`: the plugin writes the index, like the sitemap; no full-text copy

**Date:** 2026-10-11. Sponsor's decisions on [#117](https://github.com/iStandUK/govuk-dita-plugin/issues/117), epic [#116](https://github.com/iStandUK/govuk-dita-plugin/issues/116). Split out of the structured-data work by D-24 (decision 5). Shape and evidence in [12-structured-data.md](12-structured-data.md) §5c.

**Options:**

- **Who writes it:** (a) the plugin, from the map, beside `sitemap.xml`; (b) no code, with the manual recommending the registry plugin `fox.jason.llms.txt`.
- **`llms-full.txt`:** (c) not offered; (d) offered as `govuk.llms=full`, from the print document's reading order and under its topic ceiling.
- **Default:** (e) `auto`, written whenever `govuk.site.url` is set, as the sitemap is; (f) off, with publishers opting in.

**Decision:** (a), (c) and (e).

**Rationale:**

- **(a) over (b).** The registry plugin is a separate Markdown transform. Its index links Markdown files the GOV.UK site does not serve, with relative paths, and a publisher would need a second build to get it. Written by the cover transform, the index links the site's own pages by absolute URL and leaves out what the sitemap leaves out.
- **(c) over (d).** The full text would be a second copy of the site, with no documented consumer, and the print document already serves reading the whole publication.
- **(e) over (f).** The file is an index of pages the site already publishes, with no visible effect, like `sitemap.xml`. A publisher who sets `govuk.site.url` gets both, and `govuk.llms=no` turns it off.
- **The evidence is weak, and the record says so.** As of October 2026 no major AI provider has said its production systems read `llms.txt`, and server logs show the main crawlers rarely request it; coding agents and documentation tools are its readers. It is a low-cost courtesy, not a feature with a measured payoff.

**Consequences:**

- `govuk.llms` = `auto` (default) | `yes` | `no`. `yes` without `govuk.site.url` fails the build; `auto` without it writes nothing and says so at info level, as the sitemap does. Requirement **FR-D5**.
- The entries are the sitemap's pages, with the titles and short descriptions the home page shows, grouped by top-level map entry; the glossary, index and list pages go in the convention's `Optional` section.
- **`llms.txt` is not a consent mechanism.** The manual tells a publisher who does not want their content used for training to look at `robots.txt` and licensing, and does not present publishing an index as advice.
- [#119](https://github.com/iStandUK/govuk-dita-plugin/issues/119) (`llms-full.txt`) is closed as not planned. **Revisit** if publishers ask for it, or if a major consumer documents reading either file.

## D-31 · The root map sits at the top of the folder tree; a root map in a subfolder is not supported

**Date:** 2026-10-21. Sponsor's decision, closing [#255](https://github.com/iStandUK/govuk-dita-plugin/issues/255). It followed the uFTi-Docs findings ([#239](https://github.com/iStandUK/govuk-dita-plugin/issues/239)), which built a root map in `maps/` with its topics and images in folders beside it.

**Question:** should the plugin make a site work when the root map is below the top of the folder tree its topics are in, so that its topic references begin `../`?

**What the layout does (DITA-OT 4.4.1, plugin 1.3.0):**

- DITA-OT takes the root map's folder as the input directory and reports each file above it as `DOTJ036W`; `args.input.dir` does not change that test.
- It writes topics and images relative to the **top of the tree**, while the plugin works out the path to the output root from the **map's folder**, and writes its own map-level files (`index.html`, `print.html`, the `govuk/` assets) at the output root.
- So topic pages link `../maps/govuk/plugin.css` where the file is `govuk/plugin.css`, the cover links `../topics/first.html`, and `print.html` links `../images/pixel.png`. The site is unstyled and its links break.

**Options:**

- (a) Support the layout: pass the map's folder relative to the output root as an offset, and use it in the page's path to the output root and in every map-level page's reference to a topic or asset, in about a dozen places.
- (b) Follow DITA-OT: the root map at the top of the tree, topics, images, diagrams and key maps beneath it, and maps kept in subfolders included with `<mapref href>`. Warn when a publication does not, and say so in the manual.

**Decision:** (b).

**Rationale:**

- **The workaround is one file.** Moving the root map to the top of the tree fixes the layout, and the reporter's own conclusion was the same: every bookmap moved to the publication root, shared chapter maps left in `maps/structure/` and included by `mapref href`.
- **(a) would build a second layout on a first that the toolkit itself reports as out of scope.** `DOTJ036W` is DITA-OT's signal that the input directory is the root map's folder. The plugin would be making work what the toolkit warns about, and keeping it working as the toolkit changes.
- **The cost falls on every build, for a rare case.** An offset threaded through the cover, the utility pages, the print document, the sitemap, canonical URLs, search and the books pages is a change to code every publication runs.

**Consequences:**

- `GOVK016W` stays: one warning when a root map's topic references reach above its folder, naming the first and the remedy. It is a warning, never a failed build.
- The manual's build topic says where the root map goes. The fixture `fixtures/subfolder-root` keeps both layouts under test: the root map in a subfolder, which must warn, and `top.ditamap`, which must be silent with every link and print path resolving.
- `args.input.dir` still widens the plugin's own inline scope (`govuk.inline.scope`), so a publisher who accepts the layout keeps inlined diagrams. It is a convenience and not support.
- **Revisit** if a publication cannot move its root map, for a reason other than preference.

## D-32 · Vocabularies in 1.5.0: one address for a concept, keywords as the publisher chooses, and what is left out

**Date:** 2026-11-23. Sponsor's decisions on the issues raised by publishing a draft Open Referral UK service classification as DITA ([#293](https://github.com/iStandUK/govuk-dita-plugin/issues/293) to [#300](https://github.com/iStandUK/govuk-dita-plugin/issues/300)): three `subjectScheme` maps and 258 `concept` topics, each concept both a `subjectdef` and a page. Recorded in the 1.5.0 epic ([#285](https://github.com/iStandUK/govuk-dita-plugin/issues/285)). Shape in [14-metadata-model.md](14-metadata-model.md) §18 and §19.

**Options:**

- **The address of a concept that is both a `subjectdef` and a page:** (a) one address, the page's, when the source states none; (b) one address, the key in the vocabulary file, which a `concept` topic the `subjectdef` points at takes as well; (c) both, with a warning that tells the publisher to state one.
- **Keywords on a concept:** (d) a parameter that says what they are; (e) always `skos:altLabel`, as the guide for source systems already says; (f) always `skos:hiddenLabel`.
- **The vocabulary files in `sitemap.xml`:** (g) not listed; (h) listed.
- **The vocabulary in the PDF** ([#299](https://github.com/iStandUK/govuk-dita-plugin/issues/299)): (i) attached as PDF/A-3 associated files; (j) its address in the XMP; (k) neither, and the manual says so.
- **The concept in its page's JSON-LD:** (l) kept, built with the concept records in [#263](https://github.com/iStandUK/govuk-dita-plugin/issues/263) and written only under `govuk.skos=yes`; (m) dropped.
- **Status:** (n) `draft`, `completed` and `deprecated` beside `retired`; (o) `retired` only, as built.

**Decision:** (a), (d), (g), (k), (l) and (n).

**Rationale:**

- **(a) over (b) and (c).** A term's address is, in order, the one its source states, its page, its key. That is the order §18 already gives a glossary entry, and under it a `subjectdef` and the `concept` topic it points at are one concept with one address. With (b) the address would move on the day a publisher drops the scheme map and keeps the topics, which is what #263 makes possible; with (c) the default output describes one concept twice.
- **(d) over (e) and (f).** The guide says a keyword is a synonym, a former name or a plural, which is an alternative label. The classification that raised the question has about five search phrases a topic, 1,292 in all, which are not names: SKOS has `hiddenLabel` for exactly those. Neither reading is wrong for every publisher, so the publisher says which.
- **(g) over (h).** The sitemap stays a list of pages. A harvester finds a vocabulary through `rel="alternate"` and `llms.txt`, and search engines do not index Turtle.
- **(k) over (i) and (j).** The sponsor ranks it low: a paragraph of documentation now. (i) needs a change to DesignSystemPDF and a release of its own.
- **(l) over (m).** A glossary entry's page already names its `DefinedTerm` (§15). Without (l) the richer page says less. Tied to `govuk.skos` so that a publication that publishes no vocabulary keeps the JSON-LD it has.
- **(n) over (o).** A vocabulary that is not final should say so, concept by concept and as a whole. `deprecated` was not asked for; it completes the ADMS status vocabulary, and leaving it out would repeat the gap.

**Consequences:**

- **The address of a `subjectdef` with an `@href` changes** from 1.4.1, from `vocab/NAME.ttl#KEY` to its page, unless it states one. The release notes say so, and the manual tells a publisher whose vocabulary is cited to state its addresses ([#294](https://github.com/iStandUK/govuk-dita-plugin/issues/294), [#300](https://github.com/iStandUK/govuk-dita-plugin/issues/300)).
- `govuk.skos.keywords` = `alt` (default) | `hidden` | `no`, one rule for subject-scheme terms and for `concept` topics. The default was settled on the same day: `alt`, which is what the guide for source systems already tells a generator a keyword is.
- [#298](https://github.com/iStandUK/govuk-dita-plugin/issues/298) links the vocabulary files from the cover, the term pages and `llms.txt`, and not from the sitemap.
- #299 becomes a paragraph of the manual. **Revisit** if a publisher needs the PDF to carry its vocabulary.
- Status is four words in the `skos` and `adms` tables. They are stated in `data`; only `retired` is also read from `outputclass` and `importance`, and only that demotes a page in search (D-18).
- How a page's `@id` and its concept's `@id` relate, now that they can be the same address, is settled in #263 and recorded in design 14 §18.

## D-33 · Page addresses without the extension are a parameter, written once, in the page path

**Date:** 2026-12-15. Issue [#212](https://github.com/iStandUK/govuk-dita-plugin/issues/212), from a publisher on Azure Static Web Apps, which serves `/concept/care_plan` from `concept/care_plan.html` and answers the address with the extension with a redirect. The plugin wrote `.html` in every address it tells another site: the canonical link, `og:url`, the previous and next links, the JSON-LD, `sitemap.xml`. The one a search engine was told to index was never the one the host served.

**Options:**

- **Who decides:** (a) a parameter, off by default; (b) always extensionless; (c) always as built.
- **Where the change is made:** (d) once, in the function that turns a page path into an address, so that every writer follows; (e) in each writer.
- **The relative links between pages:** (f) unchanged; (g) extensionless too.
- **The home page:** (h) the site root; (i) `index`, as the host redirects it.

**Decision:** (a), (d), (f) and (h).

**Rationale:**

- **(a) over (b) and (c).** On a host that does not serve clean addresses every canonical would become one that does not exist, and a search engine told to index it would index a 404. The plugin cannot know the host, so the publisher says. Off by default keeps every existing site as it is: a build with the parameter unset is byte-identical to a build before it existed.
- **(d) over (e).** Design 14 §5: rules are applied once, in the harvest. A page's address is made in `govuk:md-page-path`, and the page record, a related page's record (previous, next, parent), a concept's page and the sitemap and `llms.txt` ask it. A new writer that asks it follows without being told.
- **(f) over (g).** The relative links are how the site works from a file system, in a preview and on a host with no clean addresses. Dropping the extension there would break all three for no gain: a reader's browser follows a redirect, a search engine reads the canonical.
- **(h) over (i).** The host redirects `index` to the root, so the root is the address that is served.

**Consequences:**

- `govuk.site.extensionless` = `no` (default) | `yes`. It does nothing without `govuk.site.url`, since without it no address is written. A file that is not a page, such as a vocabulary or an image, keeps its name and its extension: only `govuk:md-page-path` drops one, and only from a page.
- The address of a page, and with it the IRI of a glossary scheme and of a concept whose address is its page's (D-32), changes with the parameter. A vocabulary that others cite should state its addresses, as the manual already says.
- `check_metadata.py` takes `--extensionless`, and CI builds the metadata fixture both ways.
- Not decided here: a host that serves a directory's `index` at the directory (`concept/` for `concept/index.html`) is not told; only the home page is the root.
