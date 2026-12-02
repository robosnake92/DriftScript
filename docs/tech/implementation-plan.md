# Implementation Plan — Drift Script

Phased build order for autonomous implementation, from bootstrap to a complete, playable
game with a Linux release export. There is no owner playtest gate: every phase ends in
criteria Claude checks alone (headless tests with numbers, bot runs, captures viewed with
Read).

Each phase has acceptance criteria, and a phase is done when they pass. Don't start a phase
until the previous one is done; later phases assume the earlier systems can be trusted.
Commit at least once per completed phase (single-line subject, no trailer).

Read first: `CLAUDE.md` → `idea.md` → `docs/design/game-design.md` →
`docs/design/content-catalog.md` → `docs/design/levels.md` →
`docs/design/art-direction.md` → `docs/tech/architecture.md` → `docs/tech/environment.md` →
this file.

---

## Phase 0 — Bootstrap, wind, smoke and verification harness
- Verify the toolchain per `environment.md` (`godot --version`, the templates directory).
- The repo exists on branch `master` with no commits. `.gitignore` is already written.
  Add `.orch/.gdignore`.
- Hand-write `project.godot`: name "Drift Script", Forward+, 1280×720, stretch
  `canvas_items` / `keep`, physics 30 ticks/s, main scene `scenes/main.tscn` (a placeholder
  until Phase 5), autoloads `GameFlow`, `Sfx`, `DebugCapture`. Input actions from the GDD
  controls table: `smoke` (LMB, Space), `lens` (RMB, Shift), `undo` (Z), `restart` (R),
  `pause` (Esc), `moment_prev` (Left, A), `moment_next` (Right, D).
- Folder layout per `architecture.md`. Vendor the fonts and OFL files (`environment.md`).
- `Balance` + `data/balance.tres` with every tunable in `architecture.md`.
- `LevelDef`, `LevelLoader` (JSON shape, wind cap, characters; the rest of the validation
  arrives with the systems it checks), `WindField` (base, shear, thermals, explicit and
  generated gusts via `GustSchedule`), `SmokeField`, `PlaneState`, `SimInput`, `SimEvent`,
  and `FlightSim` with plane, emission, advection and the clock (no scoring yet: the
  outcome is `FINISHED` at the reveal with no result).
- Test fixtures `data/levels/lvl_00_calm.json` and `lvl_00_mixed.json` (catalog).
- `flight_scene.gd` with `sky_view`, `smoke_view` (shadow + smoke MultiMeshes) and
  `plane_view`; the mouse drives it.
- `tests/run_all.gd` with `ErrorCollector`, `tests/test_case.gd`, and:
  - `test_wind.gd`: base returns (u, v) exactly; shear at a knot equals the knot value, at
    the midpoint between knots equals the mean (smoothstep at 0.5); above/below the range
    equals the end knots; thermal lift at the centre and mid-column equals `−lift`, is
    `−lift × e⁻¹` at x_c ± σ, and is 0 outside top/bottom; a gust equals full strength at
    its midpoint and 0 at both ends; generated gusts with the same seed are identical and
    respect `min_gap`.
  - `test_plane.gd`: 1 s straight flight covers 100 ± 0.01 px; a 180° reversal takes
    10 ticks (0.333 s) ± 1; the heading holds inside the deadzone; at the airspace edge the
    plane slides and never leaves the rect.
  - `test_smoke.gd`: 30 particles per second of smoke; in base wind (12, 0) a particle
    emitted at t = 1 is displaced by 12 × (T − 1) ± 0.01 px at T; in pure shear the y of
    every particle is unchanged; a 900-tick scripted input gives identical particle arrays
    on two runs.
  - `test_loader.gd`: both fixtures load with no errors; a word with a lowercase letter, a
    wind over the cap and malformed JSON each give an error.
- `./check.sh` per `architecture.md`. Prove it fails: temporarily add a test with
  `check(false)` and a script with a parse error; confirm a non-zero exit each time; remove
  both.
- `DebugCapture` and `CliArgs`, with `--level`, `--at` and a temporary `--script-input
  zigzag` (a hard-coded smoke zigzag, removed once bots exist). `tools/contact_sheet.sh`.
- `bench_sim.gd`: advection timing for 2760 particles on `lvl_00_mixed`.
- Initial commit.

**Accept:**
- `./check.sh` exits 0; the two deliberate-failure checks exit non-zero.
- `bench_sim.gd` reports advection ≤ 8 ms per tick for 2760 particles; the number is
  recorded in `architecture.md`.
- `godot --audio-driver Dummy -- --capture --level lvl_00_mixed --script-input zigzag --at 10
  --out .orch/shots/p0_smoke.png` writes a PNG. Claude views it and confirms: the sky
  gradient, a soft smoke zigzag with a visible shadow pass, older smoke wider than newer
  smoke, smoke bent by the wind, and the plane at the end of the trail.
- `git log` shows the initial commit.

## Phase 1 — Spike: scoring, solver and bots (riskiest unknown)
Question: can a deterministic solver write every kind of field to 3★ while the naive and
null bots fail, and does the score track legibility rather than noise?
- `Glyphs` (`data/glyphs.json` from the catalog table), `WordLayout`, `Reveal` (moments,
  window seeds), `Legibility` (reports per `architecture.md`), `Forecast`.
- `FlightSim` scores at each moment and produces `LegibilityResult`.
- `SolverPlanner` (exact and first-order), `SolverBot`, `NaiveBot`, `NullBot`, `RandomBot`,
  sloppy mode, `BotRunner`, `bot_report.gd`.
- `scripts/tools/score_sheet.gd` (headless, CPU `Image`): renders a moment's report (samples
  green/red, particles white/coral) for a level and bot to a PNG.
- Five spike fixtures in `data/levels/` (test-only, listed in the catalog as
  `lvl_00_spike_*`): `steady` (HELLO, base (15,0), T 36),
  `shear` (FAIR, shear [(200,18),(300,6)], T 34), `thermal` (RISE, base (12,0) + thermal
  (700,60,25,80,560), T 36), `gust` (GUSTY, base (10,0) + gusts (8,4,30,0), (18,3,−20,8),
  (27,4,25,−6), T 40), `window` (ENCORE, base (8,0) + shear [(150,3),(450,−3)], T 44, W 6).
  Origins and starts as in `levels.md` for the matching words.
- Tests:
  - `test_glyphs.gd`: 26 glyphs; template lengths match the catalog check values; every
    point inside [0, 4.3] × [0, 6.3].
  - `test_legibility.gd` (hand-computed): particles placed exactly on every sample of `H`
    → C = 1, P = 1, score 1; smoke only in the region margin → C = 0, P = 0; half the samples
    covered and no stray → 0.5; on-letter particles plus an equal count of stray particles
    in the region → P = 0.5; no particles → 0; particles outside every region don't change
    the score; overlapping regions assign by nearest centre; window slot offsets in uniform
    wind equal the advected centre displacement.
  - `test_forecast.gd`: on `lvl_00_mixed`, 50 emission points land within 2 px of the
    simulated particle at the first moment.
  - `test_slow_spike.gd`: on all five spike fixtures, solver ≥ 0.85, null = 0, naive < 0.45,
    sloppy ≥ 0.45, heuristic ≥ 0.45 on all except `thermal`; solver run twice gives an
    identical legibility; plans stay inside the airspace; no plan is `late`.
- Benchmarks in `bench_sim.gd`: solver planning time per fixture.

**Accept:**
- `./check.sh --slow` exits 0. The bot table for the five fixtures is copied into the GDD
  balance notes.
- Planning ≤ 20 s per fixture, recorded in `architecture.md`.
- `score_sheet.gd` PNGs for `steady` × solver and `steady` × naive (`.orch/shots/p1_*.png`),
  viewed with Read: the solver sheet shows mostly green samples and white smoke shaped like
  HELLO; the naive sheet shows red samples and smoke off to the side.
- **Fallback (pre-approved):** if the solver can't reach 0.85 on a fixture after fixing
  bugs, first lower that fixture's wind speeds, then raise `stroke_tol` to 16 and
  `cover_slack` to 8 (global), then raise `turn_rate_deg` to 720°/s. If the
  sloppy or heuristic bot fails, raise tolerances in the same order. Record each step and
  the numbers in the balance notes.

## Phase 2 — Player flight, reveal, forecast and the score overlay
- `flight_scene.gd` complete for single-reveal levels: briefing card → take off (clock
  starts) → flight → reveal sequence (art direction: HUD fade, chime cue, frame fade) →
  score overlay → result panel (Next / Retry / Level select; Next and Level select can go
  to a placeholder until Phase 5). `restart` works any time before the result.
- `frame_view` (dashed slots, ghost letters), `crowd_view` (look-up and reactions),
  `forecast_view` (marker, tutorial trail in `full` mode, lens marker + tail when `lens` is
  held), `hud` (word, countdown; gust strip comes in Phase 3), `score_overlay`,
  `result_panel`, `briefing_card`. `UiStyle` with fonts and palette.
- `Strings` with every ID used so far.
- Capture flags `--bot`, `--screen briefing|result`, `--lens` implemented; the temporary
  `--script-input` is removed.
- Tests:
  - `test_overlay_truth.gd`: for the solver and naive runs on `lvl_00_spike_steady`, the
    overlay's green, red, coral and dimmed sets equal the report's covered, gap, off-letter
    and outside-region sets (compare the data the overlay draws from, not pixels).
  - `test_flight_flow.gd`: take-off starts the clock at 0; `step()` after the outcome is a
    no-op; smoke input after the first moment emits nothing; restart gives a fresh sim with
    t = 0 and no particles; the result's stars match the thresholds at 0.449/0.45/0.65/0.80.
  - `test_feel.gd` (measurable feel proxies): with the cursor 300 px away at 90° to the
    heading, the plane is heading at the cursor within 0.20 s; with the cursor moving along
    a 120 px square at plane speed, 6 ticks ahead of the plane, the plane's path deviates
    from the square by ≤ 12 px; the marker updates at ≥ 10 Hz.

**Accept:**
- `./check.sh` exits 0.
- Captures viewed with Read (and one sentence each in `idea.md`):
  - `p2_briefing.png`: the card with word, framing line, reveal time and lens.
  - `p2_flight.png` (`lvl_00_spike_steady`, solver, `--at 15`): sky, reading frame with
    ghost letters, smoke, plane, countdown, crowd, forecast marker and tutorial trail.
  - `p2_lens.png` (`lvl_00_spike_shear`, solver, `--at 10 --lens`): the marker with its
    tail.
  - `p2_result_solver.png`: overlay with mostly green samples, 3 stars, per-letter bars.
  - `p2_result_null.png`: 0 stars, `str_result_0`, all samples red.

## Phase 3 — Wind visualisation, reveal windows, lens budget, undo, pause
- `wind_view`: motes, shear bands with labels, thermal columns with chevrons and labels.
- HUD gust strip with gust bumps, reveal-moment ticks and the playhead; lens bar.
- Reveal windows end to end: moment ticks, frame drift arrows, per-moment look-ups, moment
  icons on the overlay, `moment_prev` / `moment_next`, overlay opening on the worst moment.
- Lens budget (drains while held, not refunded by undo, refilled by restart), `full` mode
  unchanged.
- Undo snapshots per `architecture.md`.
- Pause menu (Resume, Restart, Level select, Settings, Quit to title); the sim doesn't step
  while paused. `settings_menu` (master volume, fullscreen) is built here; its persistence
  arrives with `GameFlow` in Phase 5.
- `LevelLoader` validation completed: window deformation budget, frame inside the sky,
  framing string present, Must rules that are static.
- Tests:
  - `test_lens.gd`: a 4 s budget drains in 120 ticks of held lens; the lens is off once
    empty; undo leaves the budget; restart refills it; `full` never drains.
  - `test_undo.gd`: stroke A, stroke B, undo → state equals the snapshot taken when B
    began (tick, plane, particle arrays); undo twice → before A; undo with no snapshots is
    a no-op; undo after the first moment is ignored; snapshots cap at 32.
  - `test_window.gd`: moments are 5, first = T, last = T + W, sorted, ≥ 0.5 s apart, identical
    for the same seed; the result's legibility is the mean of moment scores.
  - `test_loader.gd` extended: a window level breaking the deformation budget, a frame
    outside the sky and a missing framing string each give an error.

**Accept:**
- `./check.sh` exits 0 and `./check.sh --slow` exits 0.
- Captures viewed with Read: `p3_shear.png` (`lvl_00_spike_shear` mid-flight: bands and labels
  readable, motes visibly faster in the faster band), `p3_thermal.png` (column, chevrons,
  smoke rising), `p3_gust_strip.png` (strip with three gusts and the playhead),
  `p3_window_result.png` (window overlay with five moment icons), `p3_pause.png`.

## Phase 4 — Levels 1-8, audio and the proving case
- Author `lvl_05_kites` first, as the **proving case**: full JSON per `levels.md`, framing
  line and hint, and every Must rule passing through the bot table. Then levels 1-4 and 6-8.
- `data/level_order.json` (all 15 IDs; levels 9-15 may be missing files until Phase 5, and
  the loader test skips missing ones only in this phase).
- `tools/gen_audio.py` generates every catalog sound; `Sfx` plays them from `SimEvent`s
  and result stars (engine loop during flight, smoke loop while smoke is on).
- Briefing card shows `str_hint_NN` where one exists.
- Tests:
  - `test_levels_static.gd`: every authored level loads with zero errors and satisfies the
    static Must rules.
  - `test_slow_levels.gd`: for every authored level, the Must rules 1-7 of `levels.md` via
    `BotRunner`. It prints the bot table.
  - `test_audio_files.gd` (reads WAV bytes, never plays): every catalog sound exists as
    44.1 kHz 16-bit mono; peak ≤ −1 dBFS; RMS within ±4 dB of the art-direction target;
    loop seams ≤ 2% of full scale.
  - `test_strings.gd`: framing lines and hints ≤ 70 characters; every level has a framing
    line.

**Accept:**
- `./check.sh --slow` exits 0. The bot table for levels 1-8 is copied into the GDD balance
  notes along with any tuning changes.
- Captures viewed with Read, combined into `.orch/shots/p4_levels.png` with
  `tools/contact_sheet.sh`: one solver mid-flight shot per level `p4_lvl_01.png` …
  `p4_lvl_08.png`, plus `p4_lvl_05_result.png`. Each shows the level's wind features and
  the smoke forming the word.

## Phase 5 — Levels 9-15, menus, progress, end screen and `playtime.sh`
- Author levels 9-15 per `levels.md`, framing lines and hints.
- Title screen (smoke-letter logo via `SmokeText`), level select (5×3 cards, best stars,
  linear unlock), settings reachable from the title and saved, end screen (total stars, thank-you
  line in smoke), `GameFlow` scene changes and persistence; result panel's Next goes to
  the next level's briefing; after `lvl_15_finale` passes, Next goes to the end screen.
- `playtime.sh` and `scripts/tools/playtime.gd` per the contract in `architecture.md`.
- Tests:
  - `test_progress.gd`: level 1 unlocked on a fresh state; 0★ unlocks nothing; 1★ unlocks
    the next; best stars never decrease; round-trip through `user://test_progress.cfg`;
    `game_complete()` only when all 15 have ≥ 1★.
  - `test_flow_softlock.gd`: for every progress state reachable by passing levels in order
    (16 states), some level is playable or the game is complete; from every screen (title,
    select, briefing, flight, pause, settings, result, end), a sequence of button presses
    leads back to the title (instantiate the screens headless and emit button signals).
  - `test_slow_levels.gd` now covers all 15 levels.
  - `test_slow_fuzz.gd`: `bot_random` with 3 seeds per level: every run reaches `FINISHED`,
    no NaN positions, the particle count stays ≤ `max_particles`, no script errors.
  - `test_slow_playthrough.gd`: (a) **win:** the solver plays the whole game through
    `Progress` and reaches `game_complete()`; (b) **loss:** the null bot on level 1 fails,
    level 2 stays locked and `game_complete()` is false.

**Accept:**
- `./check.sh --slow` exits 0. The full 15-level bot table goes into the GDD balance notes.
- `./playtime.sh` exits 0 and its last line is JSON with `cleared: true` and
  `bot_seconds × 1.5 ≥ 675` (i.e. `bot_seconds ≥ 450`). Copy the line into `idea.md`.
  If it falls short, build the `levels.md` depth reserve in priority order until it passes.
- `levels.md` content budget table matches the authored `T + W` values.
- Captures viewed with Read: `p5_title.png` (smoke title legible), `p5_select.png`
  (`--progress 7`: 7 passed cards with stars, card 8 open, 9-15 locked), `p5_finale.png`
  (two-line phrase forming mid-flight), `p5_finale_result.png`, `p5_end.png`,
  `p5_settings.png`, plus one mid-flight shot per level 9-15 in a contact sheet
  `p5_levels.png`.

## Phase 6 — Polish, export and final verification
- Polish limited to what the docs specify: the reveal sequence timing, crowd reactions, the
  motes' tails, the plane shadow, and the overlay text layout. Re-capture and compare.
- Make sure every string on screen comes from `Strings` and fits its box at 1280×720 (check
  in captures).
- `export_presets.cfg` "Linux" preset: x86_64, release, embedded PCK,
  `include_filter="data/*.json,data/levels/*.json"`, output
  `export/linux/drift_script.x86_64`.
- Export: `godot --headless --audio-driver Dummy --export-release "Linux"
  export/linux/drift_script.x86_64`.
- Exported-build smoke tests:
  1. `export/linux/drift_script.x86_64 --audio-driver Dummy --quit-after 600` exits 0 with
     no `SCRIPT ERROR` / `ERROR:` lines.
  2. `export/linux/drift_script.x86_64 --audio-driver Dummy -- --capture --level
     lvl_15_finale --bot solver --at 60 --out "$PWD/.orch/shots/p6_export.png"` (absolute
     path; `res://` is read-only in an export) writes a PNG showing sky, smoke and frame.
     This proves the export loads glyphs and level JSON.

**Accept:**
- `./check.sh --slow` exits 0; `./playtime.sh` still passes the gate (line copied into
  `idea.md`).
- `export/linux/drift_script.x86_64` exists; smoke test 1 passes; smoke test 2's PNG viewed
  with Read is not blank.
- `p6_final_sheet.png`: a contact sheet of title, briefing, a shear level mid-flight, a
  window result, a 0★ result and the end screen, viewed with Read.
- `idea.md` status is "Complete"; final commit made.

---

## Risk register
1. **Inversion too hard to be fun.** Phase 1 (spike gates) and Phases 4-5 (Must rules 4-5
   per level). Levers: lens budgets, per-level wind, then `stroke_tol` / `cover_slack`.
2. **Forecast trivialises it.** Lens rationed from level 4; naive bot must fail 4-15.
   Lever: smaller budgets.
3. **Unfair-feeling score.** Overlay truth test (Phase 2), solver ≥ 0.85, sloppy ≥ 1★.
   Lever: thresholds in `balance.tres`.
4. **Window levels unreadable.** Deformation budget in the loader (Phase 3), solver aims at
   the window midpoint. Lever: shorter `W`, gentler shear.
5. **GDScript too slow.** Phase 0 advection benchmark, Phase 1 solver benchmark. Levers in
   `architecture.md`.
6. **Play-time gate.** Budget 678 s vs 450 s needed; `playtime.sh` from Phase 5; depth
   reserve pre-approved.
7. **Capture pipeline breaks.** Verified with Forward+ on a probe. If it breaks, try
   `--display-driver x11`, then `wayland`, and log it in `environment.md`.
8. **Export misses JSON.** Phase 6 smoke test 2 catches it; the lever is `include_filter`.

## Decisions reserved for the owner
- **Final title.** [Build as "Drift Script"; the title string lives in `data/strings.gd`
  and `project.godot` only.]
- **Licence for the project's own code.** [No LICENSE file. Fonts keep their OFL files.]
