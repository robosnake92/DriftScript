# CLAUDE.md — Drift Script (working title)

You are building a complete, playable 2D skywriting puzzle game in Godot 4.7.2, from the
documentation in this repository. It ends in a Linux release export. Work autonomously; the
owner expects few questions.

## What this game is
You fly a tiny plane that follows the mouse at a fixed speed and lay smoke while the button
is held. A visible, deterministic wind field (steady wind, shear bands, thermals, gusts)
moves every smoke particle. At the reveal time the crowd reads the sky, and the score is the
word's legibility (coverage × precision against stroke templates). Smoke laid earlier drifts
longer, so you write each letter pre-distorted, the first letters most of all. A forecast
marker teaches this in levels 1-3 and becomes a rationed lens after. 15 levels, 26-96 s
each, about 15 minutes of first play.

## Read order (do this before writing any code)
1. `idea.md`: current state and what was done last session (local only, not in git)
2. `docs/design/game-design.md`: pillars, rules, wind, scoring, forecast, risks, open
   questions
3. `docs/design/content-catalog.md`: canonical IDs (glyph templates, levels, fixtures, bots,
   skies, sounds, fonts, strings)
4. `docs/design/levels.md`: the 15 levels, the **Must** rules, content budget, depth reserve
5. `docs/design/art-direction.md`: layout, palette, smoke rendering, readability, audio
6. `docs/tech/architecture.md`: the one-clock split, layout, data formats, solver, tooling,
   the `playtime.sh` contract
7. `docs/tech/environment.md`: verified toolchain and CLI gotchas (read before running any
   `godot` command)
8. `docs/tech/implementation-plan.md`: phases with acceptance criteria; follow in order

`docs/design/interview-answers.md` records how the design questions were answered without
the owner. Read it only if a decision's rationale is unclear.

## Decided, tunable and open
- **Decided** (binding; don't redesign):
  - Cursor-following plane at fixed speed with a turn cap; the wind never moves the plane.
  - Smoke particles advected by a pure wind function (base, shear, thermals, gusts) with
    midpoint RK2 at a fixed 30 Hz tick.
  - Scoring: per-letter coverage × precision, mean over letters and reveal moments, three
    star thresholds; the overlay draws exactly what was measured.
  - Forecast: always on with the tutorial trail in levels 1-3; a rationed held lens from
    level 4 (4 / 3 / 2 s); undo doesn't refund it.
  - Reveal windows translate slots with the flow; only deformation costs.
  - Undo = rewind to the start of the last stroke. No early reveal, no fast-forward.
  - 15 levels in the order of `levels.md`; mouse + keyboard only; Forward+ (the Web export uses
    Compatibility, since browsers can't run Forward+).
- **Tunable** (change freely when tests or bot data justify it): every number. Numbers live
  in `data/balance.tres` and the level JSON files. Record each change in the balance notes in
  `game-design.md`.
- **Open** (listed at the end of `game-design.md`): build the bracketed default. If the
  build forces a choice, take the default and note it in `idea.md`.

## Non-negotiables
- **One clock, pure wind, pure score.** `FlightSim` alone advances time; `WindField.at()`
  and `Legibility.score()` are pure; `scripts/sim/` is node-free and deterministic; views
  and bots only read sim state and produce `SimInput`.
- **Phase order:** a phase is done only when its acceptance criteria pass.
- **Verify visually:** after any visible change, capture screenshots (windowed, Forward+,
  `--audio-driver Dummy`) and view the PNGs with Read. Never assume a screen looks right.
- **Silence:** pass `--audio-driver Dummy` to every Godot run, including the exported
  binary. Never play audio files or run any playback command. Audio is checked by file
  analysis only.
- **Run `./check.sh` before every commit** (`./check.sh --slow` from Phase 1 on when a phase
  closes). From Phase 5 on, `./playtime.sh` must keep passing its gate.
- **Scope:** nothing outside `content-catalog.md` and `levels.md` gets built. Content
  additions default to "no", except the depth reserve in `levels.md`, which is pre-approved
  if the play-time gate fails. Cuts follow the pre-approved fallbacks; anything else goes in
  `idea.md` under Open Ideas.

## Working rules
- Godot 4.7.2, typed GDScript, conventions per `architecture.md`. No addons.
- Professional, clean code. No commented-out code, no TODO litter. Comments only for
  constraints the code can't express. Never reference docs, phases or milestones in code.
- All assets are authored as code or text: `_draw()`, a gradient shader, generated sprite
  textures, `MultiMesh` smoke, WAVs from `tools/gen_audio.py` (stdlib only). Fonts: Caveat
  and Nunito from Google Fonts, with OFL licences vendored.
- Player-facing strings live in `data/strings.gd`.
- Scratch output (captures, contact sheets, notes for the next session) goes in `.orch/`,
  which is gitignored and kept between sessions. `.orch/model/` holds the Python design
  model the starting numbers came from.
- Git: commit at meaningful milestones (at least once per completed phase) with a single
  short subject line. No body, no Co-Authored-By trailer. Never commit `idea.md`, planning
  docs outside `docs/`, or `.orch/`. The remote is `origin`
  (github.com/robosnake92/DriftScript, public). Every push to `master` redeploys the Web
  export to https://robosnake92.github.io/DriftScript/ through GitHub Actions. Push only
  when the owner explicitly asks.
- Keep `idea.md` ("Current State", "Next Steps", "Known Issues") updated as work lands, with
  the `Last updated` date. A future session must be able to pick up from it cold.
- If a doc is wrong or out of date with what you built, fix the doc in the same change.

## When to ask the owner
This project runs unattended, so don't block on the owner. Take the bracketed default and
log the choice in `idea.md` under "Decided autonomously (owner to review)". The owner
reserves these decisions:
- **Final title:** [build as "Drift Script"].
- **Licence for the project's own code:** [no LICENSE file].

Everything else: decide using the docs and build.
