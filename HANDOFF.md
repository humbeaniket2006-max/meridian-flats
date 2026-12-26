# Meridian Flats: handoff

For whoever continues this project, person or AI assistant. Written 26 December 2026.

## Start here in a new Claude account

1. Connect GitHub in the new account, so Claude can push to the repo.
2. Open a new chat, attach this file, and paste:

> Continue my game Meridian Flats. Read HANDOFF.md first, then clone https://github.com/humbeaniket2006-max/meridian-flats and carry on from "Next steps". PC is the main version. Keep code compact, tell me what you did not check, and do not start paid GPU jobs without asking.

3. For Colab or browser work, install Claude in Chrome in that account too. The complete model notebook is `src/tools/colab-models.ipynb` in this repo.

## What the game is

An original 3D open-world US ranch simulator, inspired by the ranch-sim genre. It has its own name, story, characters, map and art. Never copy another game's models, logos or footage, and never use real tractor brands or liveries.

- Engine: Godot 4.8, GDScript. Main target: PC (Intel Mac with Iris graphics first, then M1 MacBook Air).
- The game picks its graphics level to suit the machine. Intel uses the Mobile renderer, M1 uses Forward+.
- Two modes: Open ranch (no missions, own pace, ranch book on J) and Story (Wade guides you, with a bank deadline).
- The phone version (Android, 0.3) is older. The browser version (Three.js) is finished and stays as it is.

## State

| Part | State |
| --- | --- |
| Open ranch, story, market, milking, cheese, eggs, hunting, vehicles, harvest, building, saves | Working |
| Pig, sheep, goats, hens, rooster | Sculpted in code, done in 0.5 |
| Barn inside: stalls, loft, lamps, daylit windows | Done in 0.6 |
| Rancher, Wade, cow (4 coats), horse | New TripoSG models, painted and in the game. Done in 0.6 |
| Windows and Mac apps the owner has | 0.6, with everything above except the last tidy-up of the rancher and black cow |

Never checked on real hardware: frame rate, sound, mouse feel, and how the automatic graphics level behaves. The owner has not reported trying any PC build yet.

Tests on this version, 26 December 2026: story 48 of 48, controls 38 of 38, open ranch 14 of 14, load 2 of 2, new game 4 of 4. On the packaged Windows game: story 48 of 48.

## Next steps

1. **More animals, in progress.** Give the pig, sheep, goat, hen, rooster, buck and coyote the same treatment as the cow and horse. The notebook has the cells ready:
   - Cell 8 makes four pictures of each animal. It was running when work stopped, so its files may be gone. Rerun it (about 6 minutes) and pick one clear side view per animal.
   - Cell 9 makes shapes, paints them and packs everything. Fill in `PICK`, for example `PICK = {'pig11': 'a pink yorkshire pig', 'sheep12': 'a cream wool ewe'}`, then run it. Allow about 4 minutes per animal. It is not tested yet.
   - Then add a function per animal in `src/fit.py`, like `horse()`. The bone positions to match are in `src/npz/<name>.json`. `beast()` is tuned for cow size, so fit small animals enlarged and scale them down at the end. Birds need their own two-leg version.
2. Known faults in the rancher: the jacket hem is a little torn on his left, there is a small dark patch beside his right hand, and the hat and cheeks have blotches in close-up.
3. The 0.6 apps were built before the last tidy-up of the rancher and the black cow. Build again after the new animals.
4. Ask the owner to play on the Intel Mac with Chrome closed and send a screenshot of Settings. If "drawing at" drops to 50% and it is still slow, add a lighter level below Low.
5. After a change, run all the tests below, look at it with `./shot.sh`, raise the version in `export_presets.cfg`, and build with `./export.sh Windows macOS`.
6. Later ideas: attach built apps to a GitHub release, building with planks by hand, and a round baler.

## Run, test, picture, build

```
godot --path .                                              # play
godot --headless --path . --import                          # after changing models or textures
godot --headless --path . --fixed-fps 60 -- test=story      # 48 checks
godot --headless --path . --fixed-fps 60 -- test=1 phone    # 38 checks
godot --headless --path . --fixed-fps 60 -- test=open       # 14 checks
godot --headless --path . --fixed-fps 60 -- test=save       # 0 checks is normal; then:
godot --headless --path . --fixed-fps 60 -- test=load       # 2 checks
godot --headless --path . --fixed-fps 60 -- test=new        # 4 checks
./shot.sh C lite "tier=2"                                   # pictures in /tmp/s (make that folder first)
./export.sh Windows macOS                                   # apps in build/
```

Picture letters: 0 title, 1 and 2 market, 3 milking, 4 pens, 5 night, 6 storm, 7 build, 8 rifle, 9 cheese and eggs, S screens, C close-ups of people and animals, O open ranch, B barn inside, Z tour. The second word is `lite` (Intel look) or `full` (M1 look, very slow without a GPU).

## Files

| File | Holds |
| --- | --- |
| `main.gd` | World, player, camera, materials, graphics levels |
| `ranch.gd` | Rules: animals, jobs, clock, weather, trade, open and story modes |
| `hud.gd` | Screens, menus, touch controls |
| `vehicle.gd`, `farm.gd`, `rig.gd` | Driving, crops, bones and walking |
| `test.gd` | Tests and picture viewpoints |
| `src/fit.py` | TripoSG shapes and painted views to rigged, textured models. Reads `src/tripo/` |
| `src/glb.py hand cow horse` | Turns those into `models/*.glb` |
| `src/creatures.py`, `src/simplify.mjs` | Sculpted animals |
| `src/barnin.py` | Barn inside. Run with `PYTHONPATH=src` |
| `src/tools/` | Small helpers: picture sheets, model previews, notebook unpacker |
| `docs/LICENCES.md` | What can be sold |

To rebuild the people, cow and horse: `python3 src/fit.py && python3 src/glb.py hand cow horse`, then import. It needs numpy, scipy, opencv, numba, trimesh, embreex, xatlas and fast-simplification. Running `src/glb.py` with no names also needs the older web project, which is not in this repo. You only need that to change the buildings or vehicles.

## Making more models in Colab

**Use `src/tools/colab-models.ipynb` from this repo** (in Colab: File, Upload notebook, then pick a T4 GPU). The copy in Google Drive is missing the later cells. Cells, in order: 1 pictures (SDXL), 2 view them, 3 shapes (TripoSG), 4 pack shapes, 5 paint six sides (MV-Adapter), 6 closer head pass, 7 pack all views, 8 and 9 more animals (see Next steps). On the free T4:

- Shapes and painting do not fit in memory together. Restart the session between cells 3 and 5.
- Colab hides outputs once a notebook gets big. Clear old outputs, then run cell 7, save, and download the notebook. `src/tools/unpack.py <notebook>` extracts the files.
- Painted views are 0, 90, 180 and -90 degrees, top, bottom. `outlines()` in `src/fit.py` checks this.

UniRig was considered for skeletons and not used. The game's own skeleton already drives every animation, and the new models fit it well.

## Rules that save time

- In GDScript, a one-line `if` or `for` followed by an indented line is a parse error.
- Clamp lerp factors. Tests run with large time steps.
- Harmless in tests: "Basis must be normalized" in `test=open`, and a `create_timer` null error in `test=new`.
- The Android signing key was never put in this repo and does not move with it. A new account can make a new key. Phones must then uninstall the old app first, which deletes its saves.

## What the owner has asked for

- Realistic graphics at Farming Simulator 14 level or better, real physics, smooth play.
- An open world to play at your own pace, not a string of missions and messages.
- The horse stays in the stable until ridden. No dog following the player.
- Compact code. Honest testing. Little GPU use, and no paid jobs without asking.
- Pushing the game to the public GitHub repo is approved.
