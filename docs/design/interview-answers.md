# Interview answers (answered without the owner)

This project was planned by an unattended pipeline. The owner was not available, so every
interview question was answered from the vetted pitch, the vetting brief, the scope and the
owner profile. Decisions that would normally be the owner's are also logged in `idea.md`
under "Decided autonomously (owner to review)".

Numbers quoted here come from a stdlib Python model of the wind, smoke, solver and scoring
built before the docs were written (`.orch/model/`, scratch, not in git). They are starting
values; the builder tunes them through `data/balance.tres`.

## Round 1: the pitch
**What is it?** A 2D skywriting puzzle. You get a word and a reveal time. A small plane
follows the mouse at a fixed speed; holding the button lays smoke. A visible,
deterministic wind field moves every smoke particle. At reveal time the crowd reads the sky,
and the score is how legible the word is. You write every letter pre-distorted so the wind
carries it into shape. Smoke laid earlier drifts longer, so the first letters need the most
correction.

**What should it feel like?** Drawing with a slightly sluggish pen while doing a little
mental arithmetic about the weather, then the payoff of watching the smear slide into a
clean word as the crowd looks up.

**Closest games.** Skywriter Academy, Swoop-de-loop, Cloud Posting and Skywriter (skywriting
toys: we take the joy of watching letters form, and refuse acrobatics and hard flight
controls). Swipe the Flow and daWindci (wind as a steering puzzle: we use wind as the thing
you author against, not a force on the plane).

**Already settled.** Everything in the vetting brief: cursor-following plane with a turn
cap, mouse-button smoke, no throttle, no 3D, 15 levels, A-Z only, one stroke template per
letter, seeded determinism, scoring explainable by an overlay.

## Round 2: frame
| Question | Answer | Why |
|---|---|---|
| Target | Complete, playable game with a Linux release export. No Steam work. | Pipeline stage instructions. |
| Platform and input | PC, mouse-first, keyboard for secondary actions. No gamepad. | The core verb is pointing. A gamepad virtual cursor is extra work for a worse version of the same verb; the owner profile prefers cutting features. Logged for review. |
| Engine | Godot 4.7.2, typed GDScript, 2D, Forward+. | Proven by the owner's previous pipeline game on this machine (Forward+ captures work, Compatibility captures were blank). |
| Size | 15 levels, ~15 minutes first play. 26-96 s per attempt. | Vetted scope. Content budget in `levels.md` totals 678 s of bot time. |

## Round 3: the loop
- **Moment (seconds):** steer the plane, toggle smoke, glance at the wind bands and the
  countdown, judge how far this stroke will drift.
- **Attempt (26-96 s):** briefing card (word, framing line, wind summary) → fly → smoke
  drifts → reveal → score overlay (matched, gaps, stray smoke) → stars.
- **Level:** retry until at least 1 star (pass) or chase 3 stars. Restart is instant. Undo
  rewinds the sim to the moment the last smoke stroke began.
- **Session:** 15 levels in a linear unlock; best stars saved; an end screen after level 15.
- **Fail state:** an attempt below the 1-star threshold fails ("the crowd squints"). No
  lives, no game over. Retrying is the whole loss cost.
- **Economy:** none. Stars are a score, not a currency.

**Push-back recorded:** the "undo" in the brief is implemented as a rewind, because removing
smoke while the clock keeps running would break the one rule the game teaches (smoke laid
at time t drifts for reveal − t seconds).

## Round 4: edges and tone
- **Not** a flight sim, not an acrobatics game, not a drawing sandbox, not a story game.
- **Tone:** gentle, sunny, small-town air show. One framing line per level, no characters.
- **Art:** code-authored. Pastel gradient sky per level (time of day), soft additive smoke
  sprites, a tiny vector plane, crowd as dots on a ground strip, field-notebook UI.
- **Audio:** feedback only, five generated sounds plus an engine loop. No music. No
  `audio-direction.md`; audio lives in `art-direction.md`.
- **Story:** none beyond the framing lines. No `narrative.md`.

## Round 5: content
- Canonical IDs: 26 glyphs (`glyph_a` … `glyph_z`), 15 levels (`lvl_01_sky` …
  `lvl_15_finale`), wind component types, sounds, sky palettes, strings. All in
  `content-catalog.md`; level specs in `levels.md`.
- Glyph templates are hand-authored polylines on a 4×6 grid, written into the catalog as
  data so the builder copies them verbatim.

## Round 6: risk and ownership
- **Riskiest unknown:** inverting the advection is too hard to be fun, or the forecast marker
  makes it trivial. Retired by: the forecast marker policy (decided below), the readability
  proxies (heuristic bot that only uses what the screen shows must reach 1 star on every
  level marked first-order in `levels.md`), the sloppy bot (late and wobbly solver) must reach 1 star
  everywhere, and the naive bot must fail every level from 2 on.
- **Second risk:** score fairness. Retired by the scoring spec (coverage × precision, an
  overlay that draws exactly what was measured) and the threshold table checked by bots.
- **Forecast marker decision:** always on in levels 1-3; from level 4 it is a held "forecast
  lens" with a per-attempt budget in seconds (4 s in levels 4-7, 3 s in 8-11, 2 s in
  12-15). Rationale in `game-design.md` → "Forecast lens".
- **Pre-approved fallback** if the proxies say the game is too hard: raise lens budgets,
  then lower wind speeds per level, then widen the stroke tolerance. If too easy: lower
  lens budgets. Order recorded in `game-design.md` → Risks.
- **Owner-reserved decisions:** final title [build as "Drift Script"], licence for the
  project's own code [no LICENSE file]. Nothing else.
- **Human playtest:** none. Feel is checked through measured proxies (turn radius, lag from
  cursor to heading, scoring tolerance vs sloppy bot).
