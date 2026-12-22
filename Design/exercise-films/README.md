# Exercise films

One looping film for each of the catalogue's 47 exercises: a grey, faceless athlete, the working muscles in red, on
plain paper. 1280×720, 30 fps, silent. They ship as `Resources/Films/exercise-<id>.mp4` with a `.jpg` poster, and
`ExerciseVideoAsset` finds them by the exercise's number.

| File | What it does |
|---|---|
| `export-gym3d.mjs` | Exports the equipment from gym3d as plain meshes, moving parts included |
| `body.py`, `muscles.py`, `athlete.py` | Shape the athlete, draw the muscles on him, save `athlete.npz` |
| `pose.py` | Puts hands, feet, hips and spine where a film asks, and reports any hand or foot that cannot reach |
| `films.py` | The 47 exercises: positions, muscles, camera, tempo |
| `studio.py`, `render.py` | Materials, light, camera; draws the frames |
| `make.sh` | Draws the films and writes the mp4 and poster |

```bash
git clone https://github.com/devteamdrew/gym3d <work>/dl/gym3d
node export-gym3d.mjs <work>/dl/gym3d <folder with node_modules> <work>/gear
blender -b --factory-startup --python athlete.py -- <work>/mh <work>/athlete.npz
./make.sh <work>            # all of them, about half an hour on an M-series Mac
./make.sh <work> 0025       # only one
```

To check a pose first: `blender -b --factory-startup --python render.py -- <work> 0025 --stills 0,.5,1`.

## Sources

- Equipment: [gym3d](https://github.com/devteamdrew/gym3d), MIT, © 2026 devteamdrew (`GYM3D-LICENSE.txt`). The pull-up
  bar, dip bars, calf machine, table and rowing seat are not in gym3d and are drawn in `films.py`.
- Body: [MakeHuman](https://github.com/makehumancommunity/makehuman) base mesh and targets, CC0. Muscles are Azm's own.
- MoveKit was the reference for the look only. None of its media is used here.
