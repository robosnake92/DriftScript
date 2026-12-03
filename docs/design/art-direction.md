# Art Direction — Drift Script

## Style
A wide pastel sky over a thin strip of ground, a tiny vector plane, soft smoke and a crowd of
dots. Calm, airy, a little hand-made: the UI reads like a pilot's field notebook (ruled
cards, handwritten headings, small pencil-grey numbers). Everything is authored as code:
gradients in a shader, smoke as soft sprites in a `MultiMeshInstance2D`, the plane, motes,
bands and crowd in `_draw()`, and a radial-falloff sprite texture generated at startup from an
`Image`. No bitmap assets except the two fonts.

## Screen layout (1280×720)
```
 y 0   ┌──────────────────────────────────────────────────────────────┐
       │ HUD: word · gust strip (now → reveal, moments) · countdown   │  0-36
 y 40  │   airspace (x 20-1260): sky gradient, shear bands + labels,  │
       │   thermal columns, motes, reading frame, smoke, plane         │
 y 560 │                                                    lens bar   │
 y 600 ├──────────────────────────────────────────────────────────────┤
       │ ground strip: crowd dots                                      │  600-720
       └──────────────────────────────────────────────────────────────┘
```
The 40 px between airspace and ground (560-600) is a soft horizon haze.

## Palette
| Role | Colour | Use |
|---|---|---|
| `col_smoke` | `#FFF8EE` | All smoke |
| `col_smoke_shadow` | `#4A5A78` at alpha 0.22 | Shadow pass under smoke, offset (1.5, 2) px |
| `col_plane` | `#D9483B` | Plane body |
| `col_plane_trim` | `#2E3440` | Plane outline, prop |
| `col_ink` | `#33404F` | UI text, outlines on cards |
| `col_paper` | `#FBF6EA` | Cards (briefing, result, menus) |
| `col_rule` | `#C9D6E3` | Notebook rules on cards |
| `col_frame` | `#33404F` at alpha 0.35 | Reading-frame dashed boxes, ghost letters (alpha 0.18) |
| `col_marker` | `#F2A541` | Forecast marker, forecast trail, lens bar |
| `col_band_east` | `#FFFFFF` at alpha 0.07 | Shear bands blowing east (alternate with west) |
| `col_band_west` | `#2E3440` at alpha 0.05 | Shear bands blowing west |
| `col_thermal` | `#FFE3B0` at alpha 0.18 | Thermal columns and chevrons (chevrons alpha 0.7; lower values vanish on the pastel sky) |
| `col_mote` | `#FFFFFF` at alpha 0.45 | Wind motes |
| `col_hit` | `#4CA86B` | Covered samples on the overlay |
| `col_gap` | `#D9534F` | Gap samples on the overlay |
| `col_stray` | `#F08A6C` | Off-letter smoke in a slot region |
| `col_star` | `#F2C14E` | Stars |
| `col_crowd` | `#3B3F52`, `#7A5C61`, `#5C7A6B`, `#8A7A55` | Crowd dots (seeded pick) |
Sky gradients and ground colours per level are in `content-catalog.md` → Skies.

## Signature presentation: the reveal
The moment the word forms is the game's reward (pillar 5). Rules:
- From 3 s before each reveal moment, the countdown grows and the HUD fades to 40% alpha.
  Nothing else changes; the smoke is the show.
- At the moment: `sfx_reveal_chime`, the crowd group looks up, the reading-frame boxes fade
  out for 0.6 s so the smoke reads alone.
- After the last moment: the sky freezes, then the score overlay fades in over 0.4 s.

## Smoke rendering
- One `MultiMeshInstance2D` with an instance per particle, a 64×64 radial-falloff texture
  (generated at startup: alpha = (1 − d²)², d normalised), drawn at diameter `2.6 × r(age)`.
- **Blend: normal (mix) alpha, not additive.** Additive smoke washes out to white on
  pastel skies and loses the letter edges. The shadow pass (a second MultiMesh drawn first,
  `col_smoke_shadow`, offset 1.5, 2 px) keeps letters readable on the light morning sky.
- Per-instance alpha follows the fade in `game-design.md` (1.0 → 0.45 over 90 s).
- The view uploads instance data from the sim's particle arrays each frame and never keeps
  its own particle state.

## Wind readability
- **Motes:** 220 small dots (radius 1.5) spread over the airspace, advected by the same wind
  function at render rate, respawned at a random airspace position (view-only RNG) when they
  leave the airspace or reach 6 s age. Each draws a tail along its velocity, 0.5 s of travel long (up to 22 px), so a still frame shows which band is faster.
- **Shear bands:** between consecutive knots with different `u`, draw nothing; for each
  constant-`u` region draw a full-width band tinted east/west, with a label at x 28: an arrow
  (→ / ←) and `abs(u)` rounded, in `font_ui` 15 px, `col_ink` alpha 0.7. Base-only levels draw
  one label at the top-left.
- **Thermals:** a vertical soft column (width 2σ) in `col_thermal`, chevrons (^) rising at the
  lift speed, label `↑ <lift>` at the column top.
- **Gust strip:** in the HUD, a 600×18 px strip, left = take-off, right = last reveal moment, so gusts keep their place while the playhead moves along it.
  Gusts are bumps whose height is the gust strength; the arrow inside shows direction. Reveal
  moments are small ticks with a crowd glyph. A playhead shows now.

## Plane
A 22 px long top-down silhouette in `_draw()`: fuselage, wings, tail, a spinning 2-blade prop
(alternating line every 2 frames). Rotated to the heading. A faint shadow on the ground strip
directly below (x only), so the plane reads as above the town.

## Reading frame
Dashed boxes (4 px dash, 4 px gap) around every slot, with the target glyph drawn as a 3 px
stroke in `col_frame` alpha 0.18. In window levels a small arrow at each slot shows the
slot's drift over the window.

## Forecast
- The marker: a 9 px ring in `col_marker` with a 2 px dot.
- Levels 1-3: the forecast trail, dotted (2 px dots every 6 px) in `col_marker` alpha 0.6.
- Lens: the marker and its 1 s tail; the lens bar (120×8 px) at the bottom right of the
  airspace drains as it's used.

## Crowd
120 dots (radius 3) in clusters on the ground strip, colours from the crowd palette by seed.
Reactions per `game-design.md`. Simple: no limbs, no faces.

## Score overlay
Samples as 3 px dots (`col_hit` / `col_gap`), stray smoke tinted `col_stray`, smoke outside all
regions at 35% alpha. Under each letter: a 70×6 px score bar and two small lines of text (skipped
where they would overlap another letter's slot, as on the top line of two-line words).
Moment icons in window levels: five crowd glyphs with a score number each; the selected one is
underlined.

## Typography
| Font | Role | Sizes |
|---|---|---|
| Caveat (`font_hand`) | Titles, the word on the briefing card, result headline, end screen | 64 / 44 / 32 |
| Nunito (`font_ui`) | HUD, buttons, labels, numbers | 22 / 17 / 15 |
Vendored from Google Fonts with `OFL.txt` (URLs in `environment.md`).

## Title screen
The title "DRIFT SCRIPT" is written in smoke from the glyph templates (no wind), drawn with
the smoke renderer over `sky_morning`, while a few motes drift past. The plane loops slowly
under it. Buttons are notebook cards.

## Audio
Feedback only; no music. All sounds come from `tools/gen_audio.py` (Python stdlib: `wave`,
`struct`, `math`, `random` with a fixed seed). Verified from files, never by listening.

| ID | Recipe | Length | Target RMS |
|---|---|---|---|
| `sfx_engine_loop` | 92 Hz saw + 184 Hz sine, low-passed (one-pole), slow 6 Hz amplitude wobble 10%; loop seam matched | 2.0 s | −24 dBFS |
| `sfx_smoke_loop` | pink-ish noise (filtered white), band-limited, soft | 1.5 s | −30 dBFS |
| `sfx_reveal_chime` | two sines 784 + 1175 Hz, exp decay 0.6 s | 0.8 s | −20 dBFS |
| `sfx_cheer` | noise bursts (claps: 25 ms decays at seeded times, density ramps up) + a filtered "crowd" noise swell | 2.5 s | −18 dBFS |
| `sfx_applause_light` | sparse claps, 12 per second | 1.5 s | −24 dBFS |
| `sfx_murmur` | low band-passed noise with 3 Hz amplitude wobble | 1.5 s | −28 dBFS |
| `sfx_ui_click` | 1.2 kHz sine blip, 30 ms | 0.05 s | −22 dBFS |

Peak ≤ −1 dBFS everywhere. Loops: |last − first sample| ≤ 2% of full scale. Buses: Master,
SFX. Settings control the Master volume.
