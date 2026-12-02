---
name: code-license
description: Choose the licence for the repository's code (player, tools, engine, sounds, track files); options, consequences, and a pick-if guide
status: backlog
created: 2026-12-01T12:00:00Z
---

# PRD: code-license

## Executive Summary

The repository is public and has no `LICENSE` file. Without one, all rights are reserved: nobody may legally copy,
modify or share the code, and contributors have no stated terms. This PRD lays out the licence options for the **code**,
what each one means in practice, and a plain "choose if" guide so the maintainers can decide. It ends with the work that
follows once a licence is chosen.

Out of scope here: licences for samples, recordings and music (PRD `sample-licensing-attribution`), trademark, and
history rewriting. The code licence does not cover those.

## What counts as code

Player and tools (`tools/`), engine, sounds and track files (`sc/lib/`, `sc/sounds/`, `sc/tracks/`), stems and lab
project files (`sc/stems/`, `sc/lab/`), docs (`docs/`). Audio and recordings are not code.

## Prerequisites (decide before the licence file lands)

1. **Strudel-derived files.** `sc/lib/mini.scd` and `sc/lib/strudel.scd` re-implement Strudel's mini-notation and random
   numbers "bit for bit". Strudel is AGPL-3.0. If these files were written by reading Strudel's source, they may be
   derivative works and fall under AGPL-3.0 whatever licence we pick for the rest.
   - Written from observed behaviour only: no issue, say so in the PR.
   - Written from the source: rewrite them clean-room (from the mini-notation spec and test outputs), or keep them under
     AGPL-3.0 with a header, or drop them.
2. **Who holds the copyright.** Every contributor owns what they wrote. List them (`git shortlog -sne`). Contributors
   with employers may need permission for side projects. AI-assisted parts: in several jurisdictions purely AI-generated
   output is not copyrightable, only the human contribution is, so the licence covers what can be owned.
3. **Git history.** Old commits keep removed Strudel tracks and unclear samples. A licence on the current tree does not
   change the terms of those old files. Cleaning history is destructive and needs the maintainers' explicit go-ahead; the
   licence can land first.

## Options

| # | Option | What others may do | What others must do | Main consequence for us |
|---|---|---|---|---|
| 1 | **MIT** | Use, change, sell, close-source | Keep the copyright notice | Maximum reach and simplest; no patent grant; a company can take it closed and sell it |
| 2 | **Apache-2.0** | Same as MIT | Keep notices, state changes; includes a patent grant | Like MIT plus patent safety; slightly longer; widely accepted; fits a later open-core split |
| 3 | **MPL-2.0** | Use, change, sell, combine with closed code | Share changes to *our files* under MPL | Middle way: improvements to our files come back, a closed product can still use them |
| 4 | **GPL-3.0** | Use, change, share | Anything built on it and shared must be GPL too, with source | Improvements come back; a closed or paid product cannot embed it; matches SuperCollider's own licence |
| 5 | **AGPL-3.0** | Same as GPL | Same, and also when offered as a network service | Strongest protection for a hosted player; deters companies; same licence as Strudel |
| 6 | **Source-available** (PolyForm Noncommercial, BSL) | Read, run, change for non-commercial use | No commercial use without a deal | We keep the money angle; not open source, so some contributors and tools will not touch it |
| 7 | **No licence** (today) | Nothing, legally | n/a | Safe for us, useless for everyone else; contributions have no terms |

Common to all open options: the licence applies to what contributors hand in, so add DCO sign-off (a one-line
"Signed-off-by") to `CONTRIBUTING.md`; use a contributor licence agreement (CLA) only if relicensing or dual licensing is
planned.

SuperCollider and its plugins are GPL-3.0. The player starts `sclang` as a separate process and track files are scripts
it interprets, so most SC users publish under any licence. Do not bundle SuperCollider binaries into a closed product
without following the GPL.

## Choose if

- **Choose Apache-2.0 if** you want anyone to use and build on this, including companies, and you want clear patent
  terms. Best default for a tool that might get a paid add-on layer later. *Recommended.*
- **Choose MIT if** you want the shortest, most familiar text and do not care about patents.
- **Choose MPL-2.0 if** you want improvements to your files to come back but still allow closed products around them.
- **Choose GPL-3.0 if** you want everything built on this to stay open, and you accept that companies will mostly
  avoid it.
- **Choose AGPL-3.0 if** you worry about someone running a hosted version of the player without sharing changes.
- **Choose source-available if** the main goal is to keep control of commercial use, and you accept being outside
  "open source".
- **Keep no licence if** you are not ready to let anyone reuse the code yet; accept that it then stays closed to others.
- **Do not choose copyleft (GPL, AGPL) if** you want to sell closed add-ons that include our code, or dual-license
  later: that needs every contributor's agreement.
- **Do not choose MIT or Apache if** you cannot accept a company shipping your code in a closed product.

## Recommendation

Apache-2.0 for code and docs, DCO sign-off now, CLA later only if dual licensing becomes real. Music, recordings and
samples are separate decisions (PRD `sample-licensing-attribution`) and stay all rights reserved until decided.

## Decisions needed

1. Licence option (1-7).
2. Prerequisite 1: are the Strudel-derived files derived from its source? What to do with them.
3. Contributor list and whether any contributor needs employer permission.
4. DCO now: yes or no.
5. History: leave as is, or clean later (separate PR).

## Work after the decision

1. `LICENSE` file at the repo root, SPDX identifier in `tools/package.json`, short licence section in `docs/README.md`.
2. `NOTICE` listing third-party code and its licences (SuperCollider is a runtime dependency, not bundled).
3. DCO paragraph in `CONTRIBUTING.md`.
4. Strudel-derived files: header or rewrite per prerequisite 1.
5. Optional: SPDX header check in `npm test` (every source file names its licence or is covered by the root licence).

Each item is a small PR after the plan PR merges; items 1-3 can be one PR.

## Out of scope

Sample, recording and music licensing; attribution of influences; trademark policy; history rewriting; legal review
(recommended before the first public release).
