# Levels — Drift Script

Fifteen hand-authored levels, each a JSON file in `data/levels/<id>.json` (format in
`architecture.md`). Order is fixed by `data/level_order.json`. All numbers are starting
values from the design model (`.orch/model/levels.py`, 2026-12-01); the builder tunes
placements, wind and times until every **Must** rule holds, and logs changes in the GDD's
balance notes.

## Rules for every level (Must)
1. **Solver:** `bot_solver` scores ≥ 0.85 (3★ threshold 0.80 plus margin).
2. **Null:** `bot_null` scores 0 and fails.
3. **Naive:** `bot_naive` fails (< 0.45) on levels 4-15. On levels 1-3 its score is reported
   (expected to fail too; the model gave ≤ 0.10).
4. **Sloppy:** `bot_sloppy` reaches ≥ 1★ (≥ 0.45).
5. **Heuristic:** on levels marked *first-order* below, `bot_heuristic` reaches ≥ 1★. On the
   others its score is reported only (thermals and sinking air through shear move smoke
   between bands; that's what the lens is for).
6. **Airspace:** every tick of the solver's plan is inside the airspace (x 20-1260,
   y 40-560), checked on the plan and on the flown plane positions.
7. **Writing ends in time:** the solver's last smoke tick is ≤ first reveal moment − 0.5 s.
   Smoke is disabled from the first reveal moment on.
8. **Wind cap:** |w| ≤ 40 px/s at every point of the airspace at every tick (loader check on
   a 40 px grid at 1 s steps).
9. **Window deformation budget** (levels 12-15): during the window, the horizontal wind
   difference between the top and bottom of every slot is ≤ 3 px/s (loader check).
10. **Reading frame inside the sky:** every slot box lies inside x 40-1240, y 60-540 at the
   first reveal moment.
11. Every level's framing line exists in `Strings` and is ≤ 70 characters.

## Level table
`O` = origin (top-left of the first glyph at the reveal), `S` = plane start (heading east
unless noted). Winds: base `(u, v)`; shear knots `[(y, u)…]`; thermals `(x, σ, lift, top,
bottom)`; gusts `(t0, dur, u, v)`. Lens: `full` or seconds. *FO* = first-order (rule 5).

| # | ID | Word | Reveal T | Window W | O | S | Wind | Lens | FO | Model solver / heur / sloppy / naive |
|---|---|---|---|---|---|---|---|---|---|---|
| 1 | `lvl_01_sky` | SKY | 26 | 0 | (720,140) | (60,300) | base (12,0) | full | yes | .96 / .96 / .98 / .10 |
| 2 | `lvl_02_hello` | HELLO | 36 | 0 | (650,150) | (60,300) | base (15,0) | full | yes | .89 / .89 / .84 / .10 |
| 3 | `lvl_03_wave` | WAVE | 32 | 0 | (660,280) | (60,200) | base (10,5) | full | yes | .94 / .94 / .91 / .03 |
| 4 | `lvl_04_fair` | FAIR | 34 | 0 | (650,170) | (60,300) | shear [(200,18),(300,6)] | 4 | yes | .95 / .95 / .90 / .12 |
| 5 | `lvl_05_kites` | KITES | 42 | 0 | (620,190) | (60,300) | shear [(140,−8),(220,14),(380,14),(440,−6)] | 4 | yes | .89 / .89 / .80 / .22 |
| 6 | `lvl_06_picnic` | PICNIC | 46 | 0 | (500,200) | (60,300) | shear [(120,15),(260,5),(400,5),(470,12)] | 4 | yes | .86 / .86 / .74 / .26 |
| 7 | `lvl_07_bravo` | BRAVO | 46 | 0 | (680,230) | (60,200) | base (0,4) + shear [(150,16),(350,−4)] | 4 | no | .96 / .42 / .72 / .07 |
| 8 | `lvl_08_rise` | RISE | 36 | 0 | (650,200) | (60,300) | base (12,0) + thermal (700,60,25,80,560) | 3 | no | .96 / .41 / .75 / .03 |
| 9 | `lvl_09_float` | FLOAT | 42 | 0 | (620,220) | (60,300) | base (10,0) + thermals (500,50,22,60,560), (950,60,18,60,560) | 3 | no | .93 / .24 / .82 / .01 |
| 10 | `lvl_10_gusty` | GUSTY | 40 | 0 | (650,150) | (60,300) | base (10,0) + gusts (8,4,30,0), (18,3,−20,8), (27,4,25,−6) | 3 | yes | .96 / .96 / .90 / .17 |
| 11 | `lvl_11_summer` | SUMMER | 48 | 0 | (600,180) | (60,300) | shear [(150,12),(350,5)] + thermal (800,60,14,60,560) + gusts (12,4,20,0), (30,3,−15,0) | 3 | no | .91 / .55 / .92 / .08 |
| 12 | `lvl_12_encore` | ENCORE | 44 | 6 | (470,160) | (60,300) | base (8,0) + shear [(150,3),(450,−3)] | 2 | yes | .89 / .89 / .85 / .22 |
| 13 | `lvl_13_hooray` | HOORAY | 46 | 6 | (440,170) | (60,300) | base (6,0) + shear [(150,3),(450,−3)] + gusts (10,4,20,0), (26,4,−15,5) | 2 | yes | .92 / .93 / .75 / .27 |
| 14 | `lvl_14_thanks` | THANKS | 46 | 6 | (570,170) | (60,300) | base (10,0) + shear [(150,2),(450,−2)] + thermal (1050,60,10,60,560) | 2 | no | .93 / .68 / .88 / .12 |
| 15 | `lvl_15_finale` | SEE YOU\|NEXT YEAR | 96 | 4 | (150,90) | (1220,300), heading west | base (−6,0) + shear [(100,2),(500,−2)] + gusts (20,4,−15,0), (50,4,12,0) | 2 | yes | .96 / .97 / .93 / .17 |

Notes from the model, for the builder:
- HOORAY (x 440) and THANKS (x 570) origins moved right in the build for rule 6; SUMMER's top shear speed and thermal lift were lowered (see the GDD balance notes).
- BRAVO and SUMMER origins were moved right (BRAVO +60 px; SUMMER to x 600, capped by rule 10) after their solver plans left
  the airspace (x −46, −24); re-check rule 6 first on these two.
- The finale ran out of writing time at T 88 (rule 7), and again at T 92 in the build (last smoke 91.7 s), hence T 96. Line 2 sits 160 px below
  line 1. The wind blows west so left-to-right writing stays inside the airspace.
- PICNIC is the tightest solver margin (.86). Its lever is the top band speed.
- Gusts are explicit here for reproducibility. Levels 10, 11, 13 and 15 may switch to the
  generated form (`seed` + ranges) only if the explicit schedule is copied into the balance
  notes with the resulting bot scores.
- Window levels (12-15) use 5 moments: `T`, three seeded, `T + W`. Their seed is the level
  number × 1000 + 7.

## Framing lines and hints
| # | `str_frame_NN` | `str_hint_NN` |
|---|---|---|
| 1 | First show of the season. A steady breeze off the hills. | Smoke drifts until the reveal. Start your first letter upwind. |
| 2 | The mayor wants a proper greeting. | The orange ring shows where smoke laid now will be at the reveal. |
| 3 | Sinking air over the lake this morning. | The wind can push down too. Write a little high. |
| 4 | The fair's opening. Two layers of wind today. | Bands drift at different speeds. Hold right mouse to peek ahead. |
| 5 | Kite-flying contest below. The wind turns with height. | The lens runs out. Save it for where you're least sure. |
| 6 | Long word, long lunch on the lawn. | — |
| 7 | The band strikes up. The air is settling. | — |
| 8 | A warm field makes the air rise. | Thermals lift smoke. Write low inside them. |
| 9 | Two thermals and a lazy breeze. | — |
| 10 | Gusts on the gust strip, right on schedule. | Gusts are on the strip at the top. Plan for their timing. |
| 11 | High summer. Everything at once. | — |
| 12 | The crowd wants more. They'll look up whenever they like. | The word must read for the whole window, not one moment. |
| 13 | Fireworks later; letters first. | — |
| 14 | Say it to the volunteers. | — |
| 15 | Last show of the season. Make it count. | — |

## Content budget (play time)
The level always runs until its last reveal moment, whatever the player does, so the bot's
clear time is the sum of the level end times (`T + W`); the solver clears each level on the
first attempt. Menus and briefing cards are excluded (an efficient player clicks through).

| Levels | End times (s) | Subtotal |
|---|---|---|
| 1-3 | 26, 36, 32 | 94 |
| 4-7 | 34, 42, 46, 46 | 168 |
| 8-11 | 36, 42, 40, 48 | 166 |
| 12-15 | 50, 52, 52, 100 | 254 |
| **Total** | | **682 s** |

Gate: `bot_seconds × 1.5 ≥ 0.75 × 15 min = 675 s` → needs `bot_seconds ≥ 450`. Planned 682
gives 1023 s, 152% of the gate (114% of the 15-minute target); `./playtime.sh` measures 682. Human estimate: 1.8 attempts
per level on average → ~20 min plus menus.

If tuning changes a level's `T` or `W`, recompute this table and keep the total ≥ 600 s
(margin for later cuts).

## Depth reserve
Pre-approved extra levels, built **only** if `./playtime.sh` fails the gate (or the total
above drops below 450 s). Build them in this order and insert each at the listed position in
`data/level_order.json` (after the named level); add them to `content-catalog.md` first.
Each one follows every Must rule. Total 372 s (55% of the plan).

| Priority | ID | After | Word | T + W | Wind idea | Lens |
|---|---|---|---|---|---|---|
| 1 | `lvl_r1_breeze` | `lvl_03_wave` | BREEZE | 44 | base (14,−4) (rising air) | full |
| 2 | `lvl_r2_layers` | `lvl_06_picnic` | LAYERS | 46 | 3-band shear with a reversal through the middle of the letters | 4 |
| 3 | `lvl_r3_updraft` | `lvl_09_float` | UPDRAFT | 50 | base (8,0) + three thermals of different lift | 3 |
| 4 | `lvl_r4_squall` | `lvl_10_gusty` | SQUALL | 46 | base (6,0) + four gusts including one vertical | 3 |
| 5 | `lvl_r5_bandstand` | `lvl_11_summer` | BANDSTAND | 60 | shear + thermal + gusts, letter unit 18 px | 3 |
| 6 | `lvl_r6_twilight` | `lvl_14_thanks` | TWILIGHT | 56 + 6 | window, base (−8,0), mild shear | 2 |
| 7 | `lvl_r7_lanterns` | `lvl_r6_twilight` | LANTERNS | 58 + 6 | window, gusts + weak thermal | 2 |

Framing lines for reserve levels are written when they're built (≤ 70 characters, same tone).
