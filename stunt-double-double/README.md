# Stunt Double Double

A pixel-art action puzzle game in Godot 4.6. Faded action star Chet Lavender has been cloned by a broke
film studio, because clones are cheaper than insurance. Every take you finish or fail replays beside you
in the next one, so your past selves hold the gates, draw the fire and occasionally run you over.

## The puzzle stages

Each stage is a shot, and it is finished when **every** Chet is standing in the final frame together.

- **Top view** ignores height. Platforms that touch on the map connect, however far apart they are in height.
- **Side view** ignores depth. Platforms that line up connect, whatever lane they are in. Jumping works here.
- **Marks** hold a set piece up while someone stands on them. A piece never drops while someone is on it.
- **Heads are platforms**, in the side view.
- **Dot**, the script supervisor, turns up when nothing has improved for a while: first with the next step, then with a ghost
  that shows it. She works from `levels/hints.json`, the solver's answer for every possible position.
- **The Adjuster** insures one Chet and wants the rest gone. He walks anywhere that touches on the floor plan, cannot
  cross what only lines up, and only notices Chets who move. Land on his hat to stun him.

All footage plays from the same clock. Pick any Chet to carry on from where his footage ends.

| Key | Action |
| --- | --- |
| Arrows / WASD, Space | Move, jump |
| Q | Swap camera |
| 1 2 3 | Change Chet |
| C (hold) | Tilt the set and look around, with time paused |
| F (hold) | Speed up while waiting |
| H | Ask Dot. Press again to be shown |
| Z / R | Rewind a little / reshoot this Chet from the start |
| N / P | Next or previous stage |
| G on the title | The Getaway, the first prototype |

## Working on it

- `levels/stages.json`: the stages. `python3 tools/solve.py --write` checks that each can be solved, and needs both cameras and every Chet
- `scripts/stage_sim.gd`, `stage_view.gd`, `stage_hud.gd`, `stage.gd`: rules, picture, display and flow of the stages
- `godot --headless --path . -s tests/stages_test.gd`: plays every stage in the game itself
- `scripts/sim.gd` and `main.gd`: the rules and flow of The Getaway
- `scripts/level.gd`: the map, heights, marks, gates and traffic
- `scripts/world_view.gd`, `scripts/side_view.gd`: the two cameras
- `tools/make_art.py`, `tools/make_audio.py`: draw every sprite and synthesise every sound (Pillow, NumPy)
- `godot --headless --path . --import`, then `godot --headless --path . -s tests/playthrough.gd`: a bot plays the scene and checks the rules
- `GODOT=/path/to/godot tools/build_web.sh`: browser build, in `build/site`
