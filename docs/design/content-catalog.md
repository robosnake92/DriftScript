# Content Catalog — Canonical IDs

Canonical IDs for every piece of content. File names, code, data and tests use these IDs
exactly. New content is added here first. All numbers are starting values, tuned through
`data/balance.tres` and the level files, with changes logged in the GDD's balance notes.

## Glyphs
One hand-authored template per letter. Coordinates are on a 4×6 grid, x right, y **down**,
top-left of the glyph box at (0, 0). Each glyph is a list of strokes; each stroke is a
polyline. The builder copies this table into `data/glyphs.json` verbatim (as
`{"A": [[[0,6],[2,0],[4,6]], ...], ...}`) and `test_glyphs.gd` checks it against the totals
below. The ID of the letter `A` is `glyph_a`, and so on.

| ID | Strokes |
|---|---|
| `glyph_a` | (0,6)(2,0)(4,6) · (0.67,4)(3.33,4) |
| `glyph_b` | (0,6)(0,0)(2.8,0)(3.6,0.7)(3.6,2.3)(2.8,3)(0,3) · (2.8,3)(3.8,3.8)(3.8,5.2)(3,6)(0,6) |
| `glyph_c` | (4,1)(3,0)(1,0)(0,1)(0,5)(1,6)(3,6)(4,5) |
| `glyph_d` | (0,0)(0,6)(2.5,6)(4,4.5)(4,1.5)(2.5,0)(0,0) |
| `glyph_e` | (4,0)(0,0)(0,6)(4,6) · (0,3)(3,3) |
| `glyph_f` | (4,0)(0,0)(0,6) · (0,3)(3,3) |
| `glyph_g` | (4,1)(3,0)(1,0)(0,1)(0,5)(1,6)(3,6)(4,5)(4,3.5)(2.2,3.5) |
| `glyph_h` | (0,0)(0,6) · (4,0)(4,6) · (0,3)(4,3) |
| `glyph_i` | (1,0)(3,0) · (2,0)(2,6) · (1,6)(3,6) |
| `glyph_j` | (1.5,0)(3.5,0)(3.5,4.8)(2.5,6)(1,6)(0,4.8) |
| `glyph_k` | (0,0)(0,6) · (4,0)(0,3.5) · (1.5,2.6)(4,6) |
| `glyph_l` | (0,0)(0,6)(4,6) |
| `glyph_m` | (0,6)(0,0)(2,3.5)(4,0)(4,6) |
| `glyph_n` | (0,6)(0,0)(4,6)(4,0) |
| `glyph_o` | (1,0)(3,0)(4,1)(4,5)(3,6)(1,6)(0,5)(0,1)(1,0) |
| `glyph_p` | (0,6)(0,0)(3,0)(4,0.8)(4,2.4)(3,3.2)(0,3.2) |
| `glyph_q` | (1,0)(3,0)(4,1)(4,5)(3,6)(1,6)(0,5)(0,1)(1,0) · (2.5,4.5)(4.2,6.3) |
| `glyph_r` | (0,6)(0,0)(3,0)(4,0.8)(4,2.4)(3,3.2)(0,3.2) · (1.8,3.2)(4,6) |
| `glyph_s` | (4,0.8)(3.2,0)(0.8,0)(0,0.8)(0,2.2)(0.8,3)(3.2,3)(4,3.8)(4,5.2)(3.2,6)(0.8,6)(0,5.2) |
| `glyph_t` | (0,0)(4,0) · (2,0)(2,6) |
| `glyph_u` | (0,0)(0,5)(1,6)(3,6)(4,5)(4,0) |
| `glyph_v` | (0,0)(2,6)(4,0) |
| `glyph_w` | (0,0)(1,6)(2,2.5)(3,6)(4,0) |
| `glyph_x` | (0,0)(4,6) · (4,0)(0,6) |
| `glyph_y` | (0,0)(2,3)(4,0) · (2,3)(2,6) |
| `glyph_z` | (0,0)(4,0)(0,6)(4,6) |

`·` separates strokes. Stroke direction in the table is the default; the solver may reverse
a stroke. Template lengths in grid units (check values for the test, ±0.01): I, L, T 10.00;
O 17.66; B 22.14; mean over all 26 letters 15.61. `glyph_q`'s tail pokes 0.3 units outside
the box; that's intended and inside the slot margin.

### Cursive glyphs
The cursive lettering (Settings → Cursive lettering) uses joined lowercase templates in
`data/glyphs_cursive.json`, keyed by the same uppercase letters. They are generated, not
hand-copied: `tools/gen_cursive_glyphs.py` holds each letter as path data (lines and cubic
curves) and flattens it. Every letter's first stroke runs from (-0.75, 3.015) to (4.75, 3.015),
half way into the 30 px gap on each side, so neighbours
meet and the word reads as one joined line; i and j dots and the t and x crosses are separate
short strokes. Baseline 4.5, x-height top 1.8, descenders to 6.0. The x-height is deliberately
tall: with a short one the bodies sat inside a single shear band on PICNIC and the
wind-ignoring naive bot passed (0.47). The o is drawn clockwise and the r and s shoulders are
rounded, because a reversal sharper than the plane's turn cap leaves stray smoke. In a layout,
the lead-out of a letter with no letter after it is trimmed at the box edge; lead-ins are
kept as the run-up into the first letter. `test_glyphs.gd` checks the joins and bounds.

## Levels
Order is fixed by `data/level_order.json`. Full specs in `levels.md`.

| # | ID | Word | Sky |
|---|---|---|---|
| 1 | `lvl_01_sky` | SKY | `sky_morning` |
| 2 | `lvl_02_hello` | HELLO | `sky_morning` |
| 3 | `lvl_03_wave` | WAVE | `sky_noon` |
| 4 | `lvl_04_fair` | FAIR | `sky_noon` |
| 5 | `lvl_05_kites` | KITES | `sky_afternoon` |
| 6 | `lvl_06_picnic` | PICNIC | `sky_afternoon` |
| 7 | `lvl_07_bravo` | BRAVO | `sky_golden` |
| 8 | `lvl_08_rise` | RISE | `sky_noon` |
| 9 | `lvl_09_float` | FLOAT | `sky_afternoon` |
| 10 | `lvl_10_gusty` | GUSTY | `sky_overcast` |
| 11 | `lvl_11_summer` | SUMMER | `sky_golden` |
| 12 | `lvl_12_encore` | ENCORE | `sky_golden` |
| 13 | `lvl_13_hooray` | HOORAY | `sky_dusk` |
| 14 | `lvl_14_thanks` | THANKS | `sky_dusk` |
| 15 | `lvl_15_finale` | SEE YOU / NEXT YEAR | `sky_night` |

Test-only fixtures (in `data/levels/`, never in `level_order.json`):
| ID | Purpose |
|---|---|
| `lvl_00_calm` | No wind, word `HI`, T 12. Scoring and flight tests. |
| `lvl_00_mixed` | Every wind component at once, word `AZ`, T 24. Wind, forecast and solver tests. |
| `lvl_00_spike_steady` | HELLO, base (15,0), T 36. Solver spike. |
| `lvl_00_spike_shear` | FAIR, shear [(200,18),(300,6)], T 34. Solver spike. |
| `lvl_00_spike_thermal` | RISE, base (12,0) + thermal (700,60,25,80,560), T 36. Solver spike. |
| `lvl_00_spike_gust` | GUSTY, base (10,0) + gusts (8,4,30,0), (18,3,−20,8), (27,4,25,−6), T 40. Solver spike. |
| `lvl_00_spike_window` | ENCORE, base (8,0) + shear [(150,3),(450,−3)], T 44, W 6. Solver spike. |

Fixtures use `sky_noon`, lens 4 (`"full"` for `lvl_00_calm` and `lvl_00_spike_steady`), and the origin and start of the level with the same word in
`levels.md` (`lvl_00_calm`: origin (560,200), start (60,300); `lvl_00_mixed`: origin
(600,200), start (60,300), wind base (8,0), shear [(150,6),(400,−2)], thermal
(500,50,15,80,560), gust (10,3,20,0)). `framing` for fixtures is `str_frame_00`
("Test sky.").

Depth-reserve levels (`lvl_r1_*` …) are listed in `levels.md` → Depth reserve and get added
here only if the play-time gate fails.

## Wind components
| ID | JSON key | Parameters |
|---|---|---|
| `wind_base` | `base` | `[u, v]` px/s |
| `wind_shear` | `shear` | `[[y, u], …]` knots, y ascending |
| `wind_thermal` | `thermals` | `[{x, sigma, lift, top, bottom}, …]` |
| `wind_gust` | `gusts` | explicit `[{t0, dur, u, v}, …]` or generated `{seed, count, t_min, t_max, min_gap, dur:[a,b], u:[a,b], v:[a,b]}` |

## Bots
| ID | Behaviour |
|---|---|
| `bot_solver` | Back-advects every target sample from the reveal (window midpoint in window levels), plans a flyable path, flies it. |
| `bot_null` | Never lays smoke; cursor stays at the start position. |
| `bot_naive` | Writes the glyphs undistorted at the reading-frame positions, in order, at plane speed. |
| `bot_heuristic` | Like the solver, but predicts drift first-order: the particle for target point q is assumed to drift by ∫ w(q, τ) dτ from emission to the reveal, with the wind sampled at q only and never updated as it moves. That's what a player can read off the screen (band labels, gust strip). |
| `bot_sloppy` | The solver's plan, executed 0.5 s late with a 6 px sinusoidal cursor wobble. |
| `bot_random` | Seeded random cursor and smoke toggles (soft-lock and fuzz tests). |

## Skies
Gradient stops (top → horizon) and the ground colour. Smoke stays `col_smoke` everywhere;
every sky keeps `col_smoke` (`#FFF8EE`) at a WCAG contrast ratio ≥ 1.3:1 against its top and
mid stops, where reading frames sit (tested on the colour values). Measured at design time:
morning 1.66 / 1.33, noon 2.06 / 1.58, afternoon 2.18 / 1.57, overcast 2.01 / 1.59,
golden 2.34 / 1.51, dusk 4.64 / 2.75, night 11.04 / 6.08. The smoke's shadow pass (see
`art-direction.md`) carries the rest.

| ID | Top | Mid | Horizon | Ground |
|---|---|---|---|---|
| `sky_morning` | `#9EC9E8` | `#C9DDEB` | `#F4DCC8` | `#8FA77A` |
| `sky_noon` | `#7FB6E0` | `#A9CDEA` | `#DCEBF2` | `#86A86E` |
| `sky_afternoon` | `#86AFD6` | `#B5CCE3` | `#EAD9C2` | `#8CA36B` |
| `sky_overcast` | `#A6B4C2` | `#BFC9D2` | `#D6DADC` | `#7D9172` |
| `sky_golden` | `#8EA6CF` | `#E8C7A8` | `#F6C98E` | `#8A8F5C` |
| `sky_dusk` | `#5F6FA3` | `#B48CA6` | `#F0A982` | `#5F6E55` |
| `sky_night` | `#2B3566` | `#5A5A8C` | `#C78A8A` | `#3E4A44` |

## Sounds
Generated by `tools/gen_audio.py` (stdlib only) into `assets/audio/<id>.wav`, 44.1 kHz,
16-bit, mono. Levels in `art-direction.md`.

| ID | Loop | Trigger |
|---|---|---|
| `sfx_engine_loop` | yes | During flight; pitch fixed. |
| `sfx_smoke_loop` | yes | While smoke is on. |
| `sfx_reveal_chime` | no | Each reveal moment. |
| `sfx_cheer` | no | Result ≥ 2★. |
| `sfx_applause_light` | no | Result 1★. |
| `sfx_murmur` | no | Result 0★. |
| `sfx_ui_click` | no | Buttons. |

## Fonts
| ID | Font | Role |
|---|---|---|
| `font_hand` | Caveat (variable, wght) | Headings, word on the briefing card, end screen |
| `font_ui` | Nunito (variable, wght) | HUD, buttons, numbers |

## Strings
All player-facing text lives in `data/strings.gd` (`Strings`). IDs:
- `str_title`, `str_start`, `str_continue`, `str_level_select`, `str_settings`, `str_quit`,
  `str_resume`, `str_restart`, `str_quit_title`, `str_take_off`, `str_next`, `str_retry`,
  `str_back`, `str_volume`, `str_fullscreen`.
- `str_reveal_in`, `str_window`, `str_lens`, `str_lens_full`, `str_covered`, `str_on_letter`,
  `str_best`, `str_legibility`, `str_moment`.
- `str_result_0` "The crowd squints.", `str_result_1` "Polite applause.", `str_result_2`
  "The crowd cheers.", `str_result_3` "Perfect lettering!".
- `str_end_title`, `str_end_stars` ("%d / 45 stars"), `str_end_thanks`.
- `str_frame_<level number>` (two digits): one framing line per level, ≤ 70 characters. Text
  in `levels.md`. `str_frame_00` ("Test sky.") serves every test fixture.
- `str_hint_<level number>`: one teaching hint for levels 1-5, 8, 10 and 12, ≤ 70
  characters, shown on the briefing card. Text in `levels.md`.
