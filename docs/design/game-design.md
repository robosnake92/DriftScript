# Game Design Document — Drift Script (working title)

## One-line pitch
You skywrite words for a crowd while a visible wind smears your smoke, so you write every
letter pre-distorted and let the wind carry it into shape by the moment they look up.

## Design pillars
1. **The wind is the pen's other hand.** Every level is a word plus a known flow field. The
   skill is authoring a path that the flow turns into the word. Systems that don't feed that
   act (combat, fuel, collectibles) don't exist.
2. **Predictable, never random-feeling.** The wind is deterministic and drawn on screen. Any
   seeded randomness (gust timing, reveal moments) is shown before it matters. A player who
   reads the screen must be able to predict drift without trial and error; the heuristic bot
   is the proof.
3. **Earlier smoke drifts longer.** Smoke laid at time `t` drifts for `reveal − t` seconds.
   The first letters need the most correction, the last letters the least. This slope is in
   every word and is what the tutorial teaches first.
4. **Short attempts, cheap retries.** An attempt is 26-96 s. Restart is instant, and undo
   rewinds to the start of the last stroke. Failure costs half a minute, not a lecture.
5. **The payoff is watching it form.** The last seconds before the reveal, when the smear
   slides into letters, are the reward. Nothing skips or hides them.

## What this game is NOT
- Not a flight sim. The plane has one speed, no throttle, no stall, no altitude; wind never
  pushes the plane.
- Not an acrobatics game. No loops, rolls or tricks.
- Not a drawing sandbox. There is no free-draw mode and no level editor.
- Not a story game. Each level has one framing line.
- Not a reflex game. Nothing hurts you mid-flight; the only judgement is at the reveal.

## Genre neighbours
- **Skywriter Academy, Swoop-de-loop, Cloud Posting, Skywriter:** skywriting toys. We take
  the joy of watching smoke letters form. We refuse hard flight controls and acrobatics.
- **Swipe the Flow, daWindci:** wind as a steering puzzle. Here the wind never steers you; it
  edits what you already wrote.
- **Real skywriting:** pilots offset early letters upwind. That's the premise, and the
  tutorial's first lesson.

---

## Core loop
- **Moment (seconds):** steer the plane with the mouse, hold to lay smoke, glance at the wind
  bands, the gust strip and the reveal countdown, and judge how far this stroke will drift.
- **Attempt (26-96 s):** briefing card → take off → write → watch the drift → reveal →
  score overlay and stars. The attempt always lasts exactly until the reveal (or the end of
  the reveal window). There is no early reveal and no fast-forward (pillar 5).
- **Level:** retry until ≥ 1 star (pass, unlocks the next level) or chase 3 stars.
- **Session:** 15 levels in a fixed order with linear unlock. Best stars per level are saved.
  An end screen follows level 15.
- **Loss:** an attempt below the 1-star threshold fails ("The crowd squints."). There are no
  lives and no game over; retrying is the whole cost.

## Controls (mouse + keyboard)
| Action | Input | Notes |
|---|---|---|
| Steer | Mouse position | The plane turns toward the cursor at a capped rate and flies at a fixed speed. Not an input action. |
| `smoke` | Left mouse (hold) / Space (hold) | Smoke is laid every tick while held. |
| `lens` | Right mouse (hold) / Shift (hold) | Forecast lens, levels 4-15 only (see Forecast). |
| `undo` | Z | Rewind to the moment the last smoke stroke began. |
| `restart` | R | New attempt, immediately. |
| `pause` | Esc | Pause menu. |
| `moment_prev` / `moment_next` | Left / Right arrow (also A / D) | Cycle reveal moments on the score overlay (window levels). |
| Confirm | Left click on buttons / Enter (`ui_accept`) | Briefing "Take off", score "Next" / "Retry". |

No gamepad. Mouse is required. Keyboard-only play is out of scope (see `idea.md` → Open
Ideas).

---

## The sky
- Screen 1280×720. The **airspace** is the rect x 20-1260, y 40-560 (tunable per level). The
  ground strip with the crowd is y 600-720. Coordinates are pixels, y down.
- Time runs from `t = 0` (take off) to `t_end` = the reveal time `T` (single reveal) or the end
  of the reveal window `T + W`. The sim tick is 1/30 s (`sim_hz` 30). All game time is sim
  time.

## The plane
- Speed 100 px/s, constant (`plane_speed`, tunable). The wind never moves the plane.
- Each tick the plane turns toward the cursor by at most `turn_rate_deg` 540°/s × dt (tunable),
  then moves `plane_speed × dt` along its heading. Minimum turn radius is therefore
  100 / 9.42 ≈ 10.6 px, and a 180° reversal takes 0.33 s. That's the "slightly sluggish pen".
- If the cursor is within `cursor_deadzone` 6 px of the plane, the heading holds (no jitter).
- The plane is clamped inside the airspace: a move that would leave it is clamped per axis,
  so the plane slides along the edge. The cursor itself is free.
- Start: each level gives a start position and heading. The plane is already airborne.

## Smoke
- While `smoke` is held, the sim emits one particle per tick at the plane's position after
  its move: 30 particles/s, 3.3 px apart at full speed.
- A particle stores its position and emission time `t_e`. Each tick every particle is
  advected by the wind (midpoint RK2, dt = 1/30 s).
- Radius grows with age: `r = smoke_r0 + smoke_growth × age` = 5 + 0.2 × age px (tunable).
  Alpha fades from 1.0 to `smoke_alpha_min` 0.45 over `smoke_fade_s` 90 s (visual only;
  scoring uses radius, not alpha).
- Particles are never removed during an attempt. A hard cap of `max_particles` 4000 exists
  as a safety bound: at the cap, emission stops. No catalog level comes near it (the
  finale's maximum is 92 s × 30 = 2760).
- A **stroke** is a run of consecutive ticks with smoke on.
- Smoke is disabled from the first reveal moment on: the plane keeps flying, but `smoke`
  does nothing.

## Wind
The wind is a pure function `w(x, y, t)` built from the level's components, summed:
1. **Base:** a constant vector `(u, v)` px/s.
2. **Shear:** a list of knots `(y, u)` sorted by y. Between two knots, `u` blends with
   smoothstep; above the first knot and below the last it is constant. Shear is horizontal
   only, so smoke in pure shear stays at its altitude.
3. **Thermals:** columns `{x, sigma, lift, top, bottom}`. Vertical velocity
   `−lift × exp(−((x − x_c)/sigma)²) × f(y)`, where `f` ramps from 0 to 1 over 40 px inside
   `top` and `bottom` and is 0 outside. Smoke in a thermal rises and stretches.
4. **Gusts:** pulses `{t0, dur, u, v}`. Inside `[t0, t0 + dur]` add `(u, v) × sin²(π(t − t0)/dur)`.
   Gusts are uniform in space. A level either lists gusts explicitly or gives a gust seed
   plus ranges; the schedule is generated once at load and is identical every attempt.

Wind speeds stay well under the plane speed: |w| ≤ 40 px/s anywhere, ever (validated by the
level loader). This keeps every target reachable.

**Readability (all visible during flight):**
- Drifting **motes**, advected by the same wind function, show the flow everywhere.
- **Shear bands:** tinted bands between knots, with a label at the left edge: an arrow and
  the speed (`→ 18`). Speeds are shown in px/s, labelled "kn" (flavour only; 1 "kn" = 1 px/s).
- **Thermals:** a soft vertical column with rising chevrons; lift shown as `↑ 25`.
- **Gust strip:** a timeline along the top from take-off to the reveal, with a moving playhead. Each gust is a bump at its
  time with an arrow for its direction and strength. A gust is visible from take-off, so the
  player can plan for it.
- **Reveal countdown:** large, always on screen.

## The word and the reading frame
- Each level has a word (uppercase A-Z, spaces allowed, `|` for a line break in the finale).
- Glyphs use the stroke templates in `content-catalog.md`: polylines on a 4×6 grid. One grid
  unit is `glyph_unit` 20 px, so a glyph is 80×120 px. Letter pitch is 110 px (30 px gap).
  Line pitch is 160 px. A space is one empty column.
- The **reading frame** is the set of letter slots at the reveal: each slot is the glyph box
  at `origin + (column × pitch, line × line_pitch)`. During flight the slots are drawn as
  dashed boxes with the target letters as faint outlines. The player always knows what to
  write and where it must end up.
- **Lettering:** print (the capitals above, default) or cursive (joined lowercase, set in
  Settings). A layout copies its templates when it is built, so switching mid-level takes
  effect from the next attempt. Levels, wind and star thresholds are the same in both; every
  Must rule in `levels.md` holds for both letterings (`test_slow_levels.gd` runs both).
  Progress and stars are shared between the two.

## Reveal and scoring
### Reveal moments
- **Single reveal** (levels 1-11): one moment at `T`.
- **Reveal window** (levels 12-15): `K` = 5 moments in `[T, T + W]`. The first is `T`, the
  last is `T + W`, and the middle three are drawn from the level seed (uniform, sorted,
  at least 0.5 s apart). Moments are listed on the briefing card and marked on the gust strip.
- At each moment the crowd reads the sky. In a window the reading frame moves with the air:
  each slot is translated by the advection of its own centre from `T` to the moment. Uniform
  drift therefore costs nothing; only deformation (shear, thermal stretch) does.

### Legibility of one letter at one moment (all distances in px, all tunable)
1. **Samples:** the glyph's strokes, placed in the slot, resampled every `score_sample_spacing`
   6 px (endpoints included).
2. **Region:** the slot box expanded by `slot_margin_x` 15 and `slot_margin_y` 20. A particle
   belongs to the region if it lies inside. If two regions contain it, it belongs to the slot
   with the nearest centre. Smoke outside every region is ignored.
3. **Coverage `C`:** the fraction of samples that have at least one particle within
   `r(age) + cover_slack` (6) of them.
4. **Precision `P`:** the fraction of the region's particles that lie within `stroke_tol` 14
   of the nearest glyph segment. `P` = 0 if the region has no particles.
5. **Letter score** = `C × P`.

### Word score
- Moment score = mean of letter scores (spaces excluded).
- Attempt **legibility** = mean of moment scores (one moment in single-reveal levels).
- **Stars:** legibility ≥ 0.45 → 1★ (pass), ≥ 0.65 → 2★, ≥ 0.80 → 3★. Global defaults in
  `balance.tres`; a level may override them (none does at the start).
- Edge cases: an attempt with no smoke scores 0. Legibility is clamped to [0, 1]. NaN can't
  arise (division only by sample counts > 0 and by region counts, guarded).

### Score overlay (explainable scoring)
After the reveal the sky freezes at the displayed moment and draws exactly what was measured:
- each target glyph as a faint outline in its slot;
- every sample as a dot: **green** if covered, **red** if a gap;
- particles within tolerance in normal smoke colour; particles in a region but off-letter
  tinted **coral** ("stray smoke"); smoke outside all regions dimmed;
- under each letter: its score bar and `C` and `P` as "covered 92% · on-letter 88%" (on two-line words the captions are skipped for a letter whose caption box would overlap another slot, so they never cover the line below);
- the legibility, stars, and the line for the result (`str_result_*`).
In a window level, a row of 5 crowd icons shows each moment's score; `moment_prev` /
`moment_next` cycle the displayed moment. The overlay opens on the worst moment.

## Forecast
**Decision.** The forecast marker shows where smoke released now will sit at the reveal
(the first reveal moment). It is the tutorial tool in levels 1-3 and a rationed lens after.
- **Levels 1-3 (`lens: "full"`):** the marker is always on, and the **forecast trail** (the
  marker's positions on every tick that smoke was on) is drawn as a faint dotted line. With
  it, steady-wind levels are tracing, which is what a tutorial should be: it teaches that
  early strokes land further downwind.
- **Levels 4-15 (`lens: <seconds>`):** holding `lens` shows the marker and a 1 s tail of the
  marker's recent positions. It drains a per-attempt budget: 4 s (levels 4-7), 3 s (8-11),
  2 s (12-15). Nothing persists after release. **Undo does not refund the lens**; restart does.

**Why a rationed lens and not the alternatives.** A permanent marker turns every level into
tracing, which kills the puzzle. A preview only before take-off gives one fact about one
point and then nothing, which turns shear and thermal levels into trial and error (against
pillar 2). Showing the wind only, with no marker at all, is the late-game goal, but jumping
straight to it from a tutorial with a marker is a cliff. A small budget lets the player
calibrate their mental model where it's least certain (a thermal edge, the moment before a
gust) while most of the writing still has to be planned. The budget shrinks as the player
learns.

The marker is computed by forward integration (RK4, `forecast_dt` 0.2 s) from the plane's
position at the current time to the first reveal moment. It must agree with the actual
particle's position at the reveal within 2 px (tested).

## Undo and restart
- At every smoke-on transition the sim stores a snapshot of its state (tick, plane, smoke
  particles, lens budget left is *not* restored). Up to 32 snapshots, oldest dropped.
- `undo` restores the latest snapshot and removes it, so repeated undos walk back stroke by
  stroke. Undo with no snapshot does nothing. Undo is unavailable after the reveal.
- `restart` builds a fresh sim (full lens budget).
- Bots never use undo or restart.

## The crowd
- 120 dots (tunable) on the ground strip, placed from the level seed in loose clusters.
- During flight they mill (tiny horizontal drift, view only).
- At each reveal moment a group of dots "looks up" (brighten and lift 2 px). After the final
  moment they react by stars: 0★ a few dots shrug (drop 1 px, dim); 1★ polite (a third bob);
  2★ most bob; 3★ a wave runs left to right. Purely visual; driven by the result.

## Level flow and screens
- **Title** (smoke-letter logo, Start / Continue, Level select, Settings, Quit).
- **Level select:** 15 cards in a 5×3 grid; best stars (shared by both letterings) and the
  best legibility per lettering ("Print 90%", "Cursive 84%", from any finished attempt,
  passed or not; the selected lettering is drawn bold); locked cards greyed.
  Level 1 is always unlocked; a level unlocks when the previous has ≥ 1★.
- **Briefing card:** level number, word, framing line, reveal time (and window), wind
  summary (component icons), lens budget, "Take off".
- **Flight:** sky, motes, bands, thermals, reading frame, smoke, plane, crowd, HUD
  (countdown, gust strip, lens bar, word).
- **Result:** the score overlay plus a panel: Next (if passed), Retry, Level select.
- **Pause:** Resume, Restart, Level select, Settings, Quit to title.
- **Settings:** master volume, fullscreen, cursive lettering. (Stored in
  `user://settings.cfg`; headless test and tool runs ignore the file.)
- **End screen** after level 15 passes: total stars out of 45 and a thank-you line written
  in smoke. Then back to the title.

## Difficulty curve
| Levels | New idea | Lens |
|---|---|---|
| 1-3 | Steady wind; earlier letters drift further; a vertical component | full |
| 4-7 | Shear: drift depends on altitude; letters can be split across bands | 4 s |
| 8-11 | Thermals (rising smoke, stretch) and seeded gust pulses | 3 s |
| 12-15 | Reveal windows (stay readable over time) and mixed fields; finale phrase | 2 s |

Per-level specs are in `levels.md`. The proxies that keep the curve fair are listed under
Risks and in the implementation plan.

## Theme
A small-town summer air show, one season from first show to farewell. Each level is a sky
at a different time of day. Theme is flavour only: no system depends on it.

---

## Risks
1. **Inverting the advection is too hard to be fun.** Measured by bots, not hope: the
   heuristic bot (uses only what the screen shows, first-order drift) must reach 1★ on every
   level marked first-order in `levels.md` (no thermals, no vertical drift through shear), and the sloppy bot (solver 0.5 s late with a 6 px wobble) must
   reach 1★ on every level. Levers, in order: raise lens budgets, lower wind speeds in the
   failing level, raise `stroke_tol` and `cover_slack`. Phase 1 tests the scoring and bots on
   prototype fields; Phases 4-5 enforce them per level.
2. **The marker trivialises it.** The lens is rationed from level 4. If the lens is used
   up and the level still passes for the naive bot, the wind isn't doing anything: the naive
   bot must fail every level from 4 (and is expected to fail 1-3).
3. **Score feels unfair.** The overlay draws exactly the measured samples and particles. A
   test checks that the overlay's green/red/coral sets equal the scorer's sets. The solver
   must score ≥ 0.85 everywhere (clearly above 3★).
4. **Reveal windows unreadable by construction.** A deformation budget: in window levels, the
   horizontal wind difference across any slot's height stays ≤ 3 px/s during the window
   (validated by the loader). The prototype model showed 8 px/s across 100 px drops the
   window's edge moments to 0.61.
5. **GDScript performance** (advecting ≤ 2760 particles at 30 Hz, the solver's back
   trajectories, the forecast). Budgets and levers in `architecture.md`; Phase 0 and 1
   benchmarks.
6. **Play time short.** The content budget in `levels.md` totals 682 s of bot time (gate
   needs ≥ 450 s). A depth reserve is pre-approved.

## Open questions (build the default in brackets)
- Should passing require 1★ or 2★? [1★.]
- Should the forecast trail in levels 1-3 be toggleable? [No, always on.]
- Should the overlay offer a "replay drift" animation of the attempt? [No; the frozen
  overlay is enough. Parked in Open Ideas.]
- Smoke colour per level? [Single warm white, `col_smoke`; levels differ only by sky.]
- Should stars below the best be shown on retry? [Show the attempt's stars and "Best: n★".]

## Balance notes
Record each tuning change to `data/balance.tres` or a level file here, with its date and the
data behind it (bot scores before and after). Starting values come from the design model
(`.orch/model/`, 2026-12-01): solver 0.88-0.98 on steady, shear, thermal, gust and window
prototypes; naive ≤ 0.17 under any wind; sloppy 0.63-0.93.

### Phase 1 spike (2026-12-01)
Bot scores on the five spike fixtures with the starting balance (no tuning needed; the
pre-approved fallbacks were not used). Solver threshold 0.85; naive must stay below 0.45;
sloppy and heuristic must reach 0.45 (heuristic excepted on `thermal`).

| Fixture | Solver | Heuristic | Sloppy | Naive | Null | Random |
|---|---|---|---|---|---|---|
| `lvl_00_spike_steady` HELLO | 0.97 | 0.97 | 0.85 | 0.13 | 0.00 | 0.14 |
| `lvl_00_spike_shear` FAIR | 0.94 | 0.94 | 0.77 | 0.10 | 0.00 | 0.21 |
| `lvl_00_spike_thermal` RISE | 0.91 | 0.40 | 0.74 | 0.02 | 0.00 | 0.04 |
| `lvl_00_spike_gust` GUSTY | 0.96 | 0.96 | 0.81 | 0.09 | 0.00 | 0.16 |
| `lvl_00_spike_window` ENCORE | 0.94 | 0.94 | 0.90 | 0.25 | 0.00 | 0.17 |

The first-order heuristic fails `thermal` as designed (the lens exists for that case).

### Levels 1-8 (2026-12-03)
Bot scores with the starting balance. Two origin changes: KITES x 590 → 620 and BRAVO x 620 →
680, because the solver's plan left the airspace (rule 6) at the table values. No other tuning.
Audio is generated by `tools/gen_audio.py`; the audio test checks the files.

| Level | Solver | Heuristic | Sloppy | Naive | Null |
|---|---|---|---|---|---|
| 1 `lvl_01_sky` SKY | 0.94 | 0.94 | 0.98 | 0.06 | 0.00 |
| 2 `lvl_02_hello` HELLO | 0.97 | 0.97 | 0.85 | 0.13 | 0.00 |
| 3 `lvl_03_wave` WAVE | 0.95 | 0.95 | 0.91 | 0.03 | 0.00 |
| 4 `lvl_04_fair` FAIR | 0.94 | 0.94 | 0.77 | 0.10 | 0.00 |
| 5 `lvl_05_kites` KITES (origin 620) | 0.88 | 0.88 | 0.79 | 0.25 | 0.00 |
| 6 `lvl_06_picnic` PICNIC | 0.88 | 0.88 | 0.82 | 0.32 | 0.00 |
| 7 `lvl_07_bravo` BRAVO (origin 680) | 0.91 | 0.42 | 0.83 | 0.07 | 0.00 |
| 8 `lvl_08_rise` RISE | 0.91 | 0.40 | 0.74 | 0.02 | 0.00 |

### Levels 9-15 (2026-12-03)
Bot scores with the authored files. The table values broke Must rules 6 and 7, so four levels were
retuned (each re-run through `test_slow_levels` until every rule held):
- SUMMER: shear knots `[(150,14),(350,6)]` → `[(150,12),(350,5)]` and thermal lift 18 → 14. At the
  table values the solver plan left the airspace (x −18 and y 567 at the thermal).
- HOORAY: origin x 420 → 440 (plan reached x 19.5).
- THANKS: origin x 520 → 570 (plan reached x −2; at 520-550 the flown plane touched x 20).
- FINALE: `T` 92 → 96 (last smoke tick 91.7 s against a limit of 91.5 s). End time 100 s.

| Level | Solver | Heuristic | Sloppy | Naive | Null |
|---|---|---|---|---|---|
| 9 `lvl_09_float` FLOAT | 0.91 | 0.23 | 0.86 | 0.01 | 0.00 |
| 10 `lvl_10_gusty` GUSTY | 0.96 | 0.96 | 0.81 | 0.09 | 0.00 |
| 11 `lvl_11_summer` SUMMER (shear 12/5, lift 14) | 0.95 | 0.57 | 0.86 | 0.11 | 0.00 |
| 12 `lvl_12_encore` ENCORE | 0.94 | 0.94 | 0.90 | 0.25 | 0.00 |
| 13 `lvl_13_hooray` HOORAY (origin 440) | 0.98 | 0.97 | 0.97 | 0.26 | 0.00 |
| 14 `lvl_14_thanks` THANKS (origin 570) | 0.97 | 0.64 | 0.94 | 0.10 | 0.00 |
| 15 `lvl_15_finale` SEE YOU / NEXT YEAR (T 96) | 0.96 | 0.97 | 0.93 | 0.17 | 0.00 |

`./playtime.sh`: `{"bot_seconds":682.0,"cleared":true}` (gate 450).

**2026-12-05, cursive lettering.** Owner request from player feedback. No level, wind or
threshold changed. Cursive glyphs tuned until every Must rule holds in both letterings: taller
x-height (PICNIC naive 0.47 → 0.36), clockwise o and rounded r/s (BRAVO solver 0.82 → 0.85,
SKY 0.84 → 0.85), solver start delay when the plan nears the airspace edge (KITES, ENCORE,
FINALE left the airspace). Cursive bot table (solver / heuristic / sloppy / naive / null):

| Level | Solver | Heuristic | Sloppy | Naive | Null |
|---|---|---|---|---|---|
| 1 SKY | 0.85 | 0.85 | 0.82 | 0.15 | 0.00 |
| 2 HELLO | 0.98 | 0.98 | 0.79 | 0.13 | 0.00 |
| 3 WAVE | 0.92 | 0.92 | 0.87 | 0.00 | 0.00 |
| 4 FAIR | 0.89 | 0.88 | 0.65 | 0.08 | 0.00 |
| 5 KITES | 0.89 | 0.89 | 0.76 | 0.05 | 0.00 |
| 6 PICNIC | 0.93 | 0.93 | 0.94 | 0.36 | 0.00 |
| 7 BRAVO | 0.85 | 0.37 | 0.81 | 0.00 | 0.00 |
| 8 RISE | 0.95 | 0.28 | 0.80 | 0.00 | 0.00 |
| 9 FLOAT | 0.92 | 0.12 | 0.81 | 0.00 | 0.00 |
| 10 GUSTY | 0.86 | 0.86 | 0.91 | 0.17 | 0.00 |
| 11 SUMMER | 0.87 | 0.46 | 0.77 | 0.05 | 0.00 |
| 12 ENCORE | 0.90 | 0.90 | 0.79 | 0.28 | 0.00 |
| 13 HOORAY | 0.90 | 0.87 | 0.84 | 0.34 | 0.00 |
| 14 THANKS | 0.88 | 0.50 | 0.84 | 0.03 | 0.00 |
| 15 FINALE | 0.88 | 0.88 | 0.89 | 0.26 | 0.00 |

Print scores are unchanged by the solver delay. SKY and BRAVO sit at the 0.85 solver margin.
