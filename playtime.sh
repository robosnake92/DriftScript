#!/usr/bin/env bash
# Plays the whole game once with the solver bot and prints one JSON object as the last line:
# {"bot_seconds": <in-game seconds from first input to the win>, "cleared": <bool>}.
cd "$(dirname "$0")" || exit 1
godot --headless --audio-driver Dummy --import >/dev/null 2>&1
godot --headless --audio-driver Dummy -s scripts/tools/playtime.gd
