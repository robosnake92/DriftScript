# Dev Environment & Toolchain — verified 2026-12-01

The dev machine: CachyOS / Arch Linux, kernel 7.3.0-4-cachyos, Wayland session with
XWayland at `DISPLAY=:0` (`WAYLAND_DISPLAY=wayland-1`). The build runs inside a sandbox, and
only the project directory persists. This is a rolling-release system and versions drift; if
anything behaves oddly, re-verify with the commands shown.

## Verified present
| Tool | Version / location | Used for |
|---|---|---|
| Godot | 4.7.2.stable.arch_linux.ed1daf0bf (`godot --version`) | everything; the CLI is the whole workflow |
| Godot export templates | `~/.local/share/godot/export_templates/4.7.2.stable/` (contains `linux_release.x86_64`) | Linux export |
| Vulkan device | Vulkan 1.4.354, Forward+, Intel Graphics (MTL) | windowed captures |
| Python | 3.14.8 (`python3`), stdlib only; **numpy not installed** | `tools/gen_audio.py`, WAV analysis |
| ImageMagick | 7.1.2-35 (`magick`) | contact sheets |
| ffmpeg | n9.0.2 | optional audio inspection (never playback) |
| git | 2.56.0 | version control (repo exists, branch `master`, no commits) |
| curl | 8.23.0 | font download |
| CPU | 14 threads | |

Measured this session:
- A windowed Forward+ run of a probe project (`.orch/probe/`) drew 2000 soft sprites in a
  `MultiMeshInstance2D` over a flat sky and saved `get_viewport().get_texture().get_image()`
  after 30 `_process` frames; the PNG was correct.
- GDScript midpoint RK2 advection of 2520 particles under a mixed wind: 6.0 ms per tick,
  headless.
- Google Fonts raw URLs (below) answered HTTP 200.

## Gaps
- numpy isn't available, and Arch Python is externally managed. Keep Python tools to the
  stdlib (`wave`, `struct`, `math`, `random`). Don't pip install.
- No root-only gaps for this project. Anything that ever needs root is asked of the owner as
  `sudo pacman -Syu <pkg>`; never run it.

## Godot CLI gotchas
Carried over from the owner's previous Godot projects (pinball, roomba2 and the previous
pipeline game), plus what was checked here.
1. **Import cache:** after creating the project or adding/changing any asset, run
   `godot --headless --audio-driver Dummy --import` before tests or captures. `check.sh`
   does this.
2. **Custom CLI args** go after a `--` separator: `godot -- --capture --out x.png`. Read them
   with `OS.get_cmdline_user_args()`.
3. **Silent runs, always:** pass `--audio-driver Dummy` to every Godot invocation, headless
   or windowed, including the exported binary. Never play audio files.
4. **`--headless` can't render.** Use it for imports, tests, bots and `playtime.sh`.
   Captures need a normal windowed run, which opens a window for a few seconds and exits by
   itself.
5. **Capture timing:** capture from a node's `_process` after N frames (count frames, then
   read the viewport texture). In `-s` SceneTree scripts run windowed, awaiting
   `process_frame` in `_initialize()` and `RenderingServer.frame_post_draw` hung on this
   machine in the previous project.
6. **Renderer:** Forward+ only on desktop. Compatibility produced blank captures before. The
   Web export uses Compatibility through the `rendering_method.web` override.
7. **The editor is never required.** `project.godot` and `.tscn` files are written by hand;
   `--headless --import` generates `.godot/`.
8. **Autoloads in `-s` scripts:** a script run with `-s` compiles before autoloads exist, so
   anything it preloads must not name an autoload. Shared helpers are plain `class_name`
   classes.
9. **`_initialize()` runs before autoloads join the tree.** The test runner awaits one
   `process_frame` first (works headless).
10. **GDScript lambdas capture locals by value.** Counters updated in a lambda live in an
    Array or Dictionary.
11. **Freed objects and typed code:** passing a freed object to a typed parameter logs an
    error, which fails the run. Check `is_instance_valid` first.
12. **Non-resource files in exports:** `data/*.json` and `data/levels/*.json` must be in the
    export preset's `include_filter`, or the exported game can't load glyphs or levels.
13. **Export:** `godot --headless --audio-driver Dummy --export-release "Linux"
    export/linux/drift_script.x86_64`. Smoke test:
    `export/linux/drift_script.x86_64 --audio-driver Dummy --quit-after 600` must exit 0 with
    no `SCRIPT ERROR` / `ERROR:` lines.
14. **`JSON.parse_string` logs an engine error on bad input**, which fails the test run. Use
    `JSON.new().parse(text)` and check the returned code.
15. **Keep `.orch/` out of the import scan:** put a `.gdignore` in `.orch/` (Phase 0), so
    captures and the probe project there aren't imported.
16. **Audio playing at exit leaks:** quitting while an `AudioStreamPlayer` plays logged
    `ERROR: n resources still in use at exit` in the previous project. `Sfx._exit_tree`
    stops every player and waits 100 ms before freeing them.
17. **Freed nodes in deferred lambdas** log `Lambda capture at index 0 was freed`. Capture a
    `WeakRef`.
18. **`PackedVector2Array` stores 32-bit floats.** Determinism holds run to run on this
    machine; tests compare positions with a 1e-3 px tolerance where a value passes through a
    packed array, and exactly where it doesn't.
19. **Variable fonts:** Caveat and Nunito ship as `[wght]` variable TTFs. Load with
    `FontFile` and pick weights with `FontVariation` (`variation_opentype = {"wght": 700}`).
20. **Web export:** `godot --headless --audio-driver Dummy --export-release "Web" export/web/index.html`.
    The preset uses the no-threads template (`variant/thread_support=false`), because GitHub
    Pages can't send the COOP/COEP headers a threaded build needs. To test silently, serve a
    copy whose `index.html` has `"args":["--audio-driver","Dummy"]` in `GODOT_CONFIG`.
21. **Deploy:** `.github/workflows/deploy-web.yml` runs on every push to `master` (and by
    hand via `workflow_dispatch`): it downloads Godot and the export templates (checksummed,
    cached per version), runs `./check.sh`, exports the "Web" preset and deploys it to
    GitHub Pages at https://robosnake92.github.io/DriftScript/. A failing check blocks the
    deploy. When upgrading Godot, bump `GODOT_VERSION` in the workflow too.

## External fetches
- Fonts from the Google Fonts GitHub repo via curl, vendored with their OFL licences:
  - `https://raw.githubusercontent.com/google/fonts/main/ofl/caveat/Caveat%5Bwght%5D.ttf`
    and `https://raw.githubusercontent.com/google/fonts/main/ofl/caveat/OFL.txt`
  - `https://raw.githubusercontent.com/google/fonts/main/ofl/nunito/Nunito%5Bwght%5D.ttf`
    and `https://raw.githubusercontent.com/google/fonts/main/ofl/nunito/OFL.txt`
  Save as `assets/fonts/Caveat-Variable.ttf`, `assets/fonts/Nunito-Variable.ttf`,
  `assets/fonts/OFL-Caveat.txt`, `assets/fonts/OFL-Nunito.txt`.
- Nothing else: no third-party assets, addons or plugins. Export templates are installed.

## Exported binary in the sandbox
The sandbox has no X11, so the exported binary logs `ERROR: X11 Display is not available`
before falling back to Wayland; that line fails the "no `ERROR:` lines" smoke test. Pass
`--display-driver wayland` to the exported binary for smoke test 1.
Run the exported binary through the wrapper (`GODOT_BINARY=$PWD/export/linux/drift_script.x86_64
godot --audio-driver Dummy --display-driver wayland ...`). Launched directly from a shell with
output redirected, it hung while loading the sky shader in three of three runs on 2026-12-03;
the same command through the wrapper exited 0 every time.
