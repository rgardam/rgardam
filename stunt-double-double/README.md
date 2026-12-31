# Stunt Double Double

A pixel-art action puzzle game in Godot 4.6. Faded action star Chet Lavender has been cloned by a broke
film studio, because clones are cheaper than insurance. Every take you finish or fail replays beside you
in the next one, so your past selves hold the gates, draw the fire and occasionally run you over.

## Two cameras

- **Crane cam** (top-down): choose your lane, drive, see the whole set. No jumping.
- **Dolly cam** (side-on): see height, jump over cars and laser bolts, climb crates, cross rooftops. You can
  only move along the lane Chet was standing in when you swapped.

## Controls

| Key | Action |
| --- | --- |
| Arrows / WASD | Move, drive |
| Q | Swap camera |
| Space | Roll (crane), jump (dolly), handbrake (car) |
| E | Get in or out of a car. At speed, he bails out |
| R | Call cut: end the take, and leave this Chet where he stands |
| M | Mute |

Touch screens get a thumb stick on the left and buttons on the right.

## Scene 1: The Getaway

Six Chets, 75 seconds of film per take. Hold both marks, take the last reel from the yard, and drive it out
of the north gate.

## Working on it

- `scripts/sim.gd`: all the rules, stepped 60 times a second without engine physics so replays stay exact
- `scripts/level.gd`: the map, heights, marks, gates and traffic
- `scripts/world_view.gd`, `scripts/side_view.gd`: the two cameras
- `tools/make_art.py`, `tools/make_audio.py`: draw every sprite and synthesise every sound (Pillow, NumPy)
- `godot --headless --path . --import`, then `godot --headless --path . -s tests/playthrough.gd`: a bot plays the scene and checks the rules
- `GODOT=/path/to/godot tools/build_web.sh`: browser build, in `build/site`
