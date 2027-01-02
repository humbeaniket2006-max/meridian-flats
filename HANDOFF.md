# Meridian Flats: handoff

For whoever continues this project, person or AI assistant. Updated 29 December 2026.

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
| Open ranch, story, market, milking, cheese, eggs, hunting, vehicles, harvest, saves | Working |
| Wood and building (0.7) | Working. Carry and hold-to-place, loose cargo that freezes once settled, axe and falling trees, saw bench, planks, nine plank pieces on a 3 m grid, doors, wrecking bar, building book (T), round tool menu (hold Tab), ranch buildings nailed up from planks. All in `wood.gd` |
| Goods (0.7.1) | Working. Feed sacks, cans of milk and goat milk, egg baskets and boxes of cheese are real things in the same list as planks (`Wood.ITEM`). Tap beside the pickup loads the first free place, hold places by hand. The store and café take what is in town; the phone sells what is at the ranch. Old saves are converted by `unbox()` in `ranch.gd` |
| Speed test (0.7.1) | Settings, "Run the speed test". Three views and 50, 150, 300 loose boxes, under a minute, result copied to the clipboard. `speed.gd` |
| Looks (0.7.2) | New mountains, forest edge, scanned trees, grass, surfaces and skies, longer golden hour, barn light shafts (`shaders/shaft.gdshader`), pebbles, mud after rain, road dust on the pickup, five graphics levels. Not yet done: seasons |
| Rancher, Wade, cow, horse, pig, sheep, goat, hen, rooster, buck, doe, coyote | New painted models, in the game |
| Moose, calf, piglet, chick, wolf, bear, storekeeper, neighbour Walt (0.8.0) | New painted models, in the game. Calves, piglets and chicks are born, stay by a grown one and grow up (`YOUNG`, `looks()`, `grow()` in `ranch.gd`); sows have litters; one bear and three wolves live deep in the timber and run from you |
| Pickup (0.8.0) | Rebuilt by `src/pickup.py`: two-tone paint, rust (`rust` in `shaders/worn.gdshader`), chrome, fluted headlamps |
| Fuel, upright, shop hours (0.8.0) | `fuel.gd`. Pump at the store never closes; a five-gallon can is a real thing; Wade brings three gallons if you are stranded; store and café open 7 to 20 with a wait at the door |
| House and painted objects (0.8.3) | `src/things.py` turns a Kaggle shape and its six painted sides (`src/tripo`) into `models/o-<name>.glb` and `tex/o-<name>.jpg`; `main.thing()` sets one down, `THING` holds how rough and metallic it is, and `"set"` in `data/layout.json` lists them (name, x, z, turn, scale, solid half size, and a height when indoors). `src/house.py` opens the ground floor of `src/npz/house.glb`; upstairs is still closed. `src/veg.py` makes the garden plants, `src/planter.py` the beds. Garden, well, hives and campfire are scenery so far. The farm run (29 December) added feed sack, milk can, bucket, egg basket, pot, honey jar, honeycomb frame, sausages, steak, milking machine, tent, watering can and horse jump; `LAID` turns a model onto its back. The stuffer and the smoker came out wrong again (one leg, a kettle), so build those two by hand. |
| Café and windows (0.8.3) | `src/build.py` holds shared shapes (walls with openings, window frames, bars); `src/cafe.py` builds the café, `src/windows.py` gave the house and coop panes their data and cut real openings in the store front (run once). `shaders/window.gdshader` draws the room, curtains and night lamps behind a pane. Rooms you can enter are listed in `main.rooms`; `worn.gdshader` gives them soft room light and no rain marks or sky shine. A seventh number on a collider in `data/layout.json` tilts it into a ramp (the player cannot climb a step over 10 cm). |
| Café furniture and quad (0.8.4) | 24 painted objects from `src/tools/kaggle-cafe.ipynb`, 60 pieces placed by the list at the end of `src/cafe.py`, which rewrites its own part of `data/layout.json`. In `L.set` a seventh value is an absolute height and means indoors; an eighth means it stands outside after all. Pictures are imported compressed with mipmaps (`importer_defaults` in `project.godot`). `slim()` in `src/things.py` shrinks with meshoptimizer and keeps thin legs; `FIX` repaints what the views got wrong. Menus are written by `chalk()` in `ranch.gd`. `src/things.py quad` cuts the quad's wheels free, `src/bars.py` finds the rider's pose |
| Grass and trees up close (0.8.5) | `tuft()` makes real blades near the camera. `src/trees.py near` hangs scanned twigs on firs and pines (`firn`, `fir2n`, `pinen`), which take over from the far version within `twigs()` metres. `leaf.gdshader` uses plain light on purpose: with `BACKLIGHT`, `diffuse_lambert_wrap` or `AO_LIGHT_AFFECT` whole groups of trees turned black at random in the light version (only seen with the software Vulkan driver used for local pictures; the pictures from GitHub's M1, light and full, are fine. A black tree in a local picture is therefore not proof of a fault: look at the branch `mac-pictures`). |
| Garden, well, feed hopper (0.9.0) | `garden.gd`. `S.beds` holds for each bed the crop (-1 empty), growth 0 to 1 and water 0 to 100. Plants grow only while the soil is damp; rain waters them. The bucket (three pours) fills at the well and also waters the hogs. Q changes what to plant, seeds come from the store, a crate of vegetables is a real thing in `Wood.ITEM`. More beds: building book. The hopper by the grain bins needs $850 of repair, then holds feed (from sacks, or ground from the bins) and fills every feed trough within 55 m by itself; `S.tower` is the sacks in it, -1 while broken. `shaders/veg.gdshader` draws the plants: the built-in cut-out material came out black at the Low level in the software driver (never on GitHub's M1). `mac.sh` now pictures the light version at Low, as an Intel Mac runs it. `./shot.sh J lite "tier=1"` pictures it |
| Skins (0.9.3) | `src/soften.py <name>` takes painted light out of `tex/<name><n>.jpg`. It changes the files in place: run it once after `fit.py` has made that skin anew, never twice |
| Windows (0.9.3) | `.github/workflows/windows.yml` builds the app on Windows and `web/windows.sh` starts it there. Pictures on the branch `windows-pictures`; the app is the artifact `MeridianFlats-Windows`. Publishing a release with a new tag on GitHub adds the Windows and Mac installers to it, after their tests (`.github/publish.sh`). The two buttons in the README open the newest release, so every release needs both |
| Installers (0.9.4) | `pack/windows.iss` (Inno Setup, for one user, no administrator) makes `MeridianFlats-Setup.exe`; `pack/mac.py` (dmgbuild) makes `MeridianFlats-Mac.dmg`. Their pictures and every icon come from `src/pack.py`, which cuts them out of `pack/badge.png` (Aniket's badge, 1 January 2027): the whole badge from 64 pixels up, only the bull's head below that. The workflows install the game from these files before testing it, and remove it again on Windows. The game opens full screen when it is an installed app (`full` in `hud.gd`), F11 switches |
| Lesson (0.9.5) | `tutor.gd`: eight steps with what Wade says, the goal line and when each is done. `S.tut`: -2 not begun, 0 to 7 the step, -1 over. X skips it. Check group `learn` plays all of it |
| Animals die (0.9.5) | `ranch.gd`, `ail()` and `perish()`: health runs out after 60 game hours without food or water (each animal 10% less to 40% more). Strays are left out. A body lies until morning. Not during the lesson |
| Browser page (0.9.5) | `web/shell.html`: system requirements and the Start button; it reads the name of the graphics and passes `lean` for weak ones. `lean` in `main.gd` is the level below Low. The menu shows `tex/menu0-2.jpg` instead of the live ranch (`flat()` in `front.gd`; `flat` tries it on a computer) |
| Walking (0.9.6) | `rig.gd`: `stride()` plants each boot on the ground and bends hip and knee to it, `torso()` and the arms follow, `grip()` puts the palms on what is carried. `models/hand.glb` got ankles, palms and a chest from `src/joints.py` (run last, refuses to run twice). People without ankles keep the old swing, `stroll()`. Check group `gait`: a planted boot may slide 2 cm at most. Pictures: letter `g` |
| Carrying (0.9.6) | `wood.gd`: `held_at()` is the place, `carry()` the springs on the real Jolt body, `raised()` the way up, `grips()` where the palms go, `SIDE` the things held in one hand. More than 42 cm behind, it slips past what it is caught on. Check group `hold`: palms within 2 cm standing and 3 cm walking. Pictures: letter `h`, with `lift` and `what=` |
| Animals' walk (0.9.7) | `rig.gd`: `hooves()` for all four-legged models within 36 m of the camera (22 m with light graphics, `near_()` in `ranch.gd`), the old `quad()` further off. Each hoof is planted in `paws`; the leg lifts when the beat says so or when it runs out of length, and lands no further than it can reach. `src/joints.py` adds `fo`/`ho` (hooves) and `loin`, and gives stuck feet back to their own leg (`STUCK`). `walk_to()` sets how fast an animal gets going and turns. Check group `hooves`: slides under 2 % and body jumps under 3 % of leg length; with `reach` it prints where hooves land. Pictures: letter `b` with `what=` and `v=`, letter `e` in the field |
| Recorded motion (0.9.9) | Mixamo clips for body, chest, head and arms of the two models with jointed arms (`hand.glb`: Wade and the player). `play(name, times)` in `rig.gd` starts one, `acting()` blends it over 0.3 s, `mix_in()` lays it on. Boots stay with `stride()`, and every kind of work ends a clip. `greet()` in `ranch.gd` decides for Wade, `rest_` in `walker.gd` for the player |
| The motion file | `models/moves.res` is **not in this repo and must never be**, nor the .fbx files: Adobe allows them inside a game, not as files to share. It lives in the private repo `meridian-flats-moves`; GitHub's builds fetch it with the secret `MOVES_KEY` (`.github/actions/moves`). Without it the game runs with the older poses, and a release stops with a message. To make it again: `godot --headless --path . -s src/moves.gd -- <folder with tpose.fbx and the clips>`, then put it in the private repo |
| Boards (0.9.8) | `boxes()` in `wood.gd`: each board gets one of the nine boards in `wood.jpg` (`SEAM`), a place along it, a flip and a shade, from a seed made of kind and place, so a building looks the same after loading. `trim()` lays corner boards where finished walls meet. Worked edges only from High up (`fine`, set by `plane()`) |
| Leaves (0.9.8) | `sunlight.gdshaderinc`, used by `leaf.gdshader` (near trees) and `pines.gdshader` (far ones, strength `SHINE`): `glowing` is sun that comes through, strongest towards the sun. Global `sunward` (set in `daylight()`) points to the sun, its length is the strength, so nothing glows at night. `BACKLIGHT` only in Forward+ |
| Meadow from above (0.9.8) | `sward()` in `noise.gdshaderinc` is the colour of standing grass. `terrain.gdshader` takes it from 15 m on and when the camera is more than 4 m up (`see`). `low_sun` makes up for blades that catch low sun. The browser's renderer needs its own factors: `SUNNY`, `LOW`, `UNLIT` at the top of the shader (run with `--rendering-method gl_compatibility` to see them). If grass colours change, compare pictures `top12_12`, `top40_12`, `top12_19` (letter `l`) again |
| Necks (0.9.8) | `src/joints.py` adds `nape` (second bend) and `nose` (moves nothing, tells where the mouth is). `bow_neck()` in `rig.gd` finds the bend that brings the mouth into the grass, `neck_()` applies it. `HORNED`: horns follow the head. Pictures: letter `N` with `what=` |
| Cow skins (0.9.8) | `src/specks.py` took bits of yellow ear tag out of `cow0-3.jpg`. After `fit.py` has made them anew: `soften.py`, then `specks.py`, each once |
| Light that was tried and left out (0.9.8) | Measured on GitHub's M1. SDFGI at Ultra: about 50 % slower outdoors, and shaded house walls turn black. TAA: moving grass smears. FSR 2: grass turns gritty. SSIL at High: about 4 % slower and no visible gain. Letter `U` with `lights=` compares them again |
| Start screen (0.9.4) | `front.gd`: `SHOTS` is the film behind the menu (six camera moves, each with its own hour), `layout()`, `draw()`, `key()` and `tap()` are the menu. While it runs the ranch's clock and storm are set aside in `kept`, and `leave()` gives them back. The browser shows finished pictures instead, and has no sun shadows at all (`shadows=1` turns them on). Measured on GitHub's M1, 1 January 2027 (branch `start-probe`): Chrome lost the graphics card in 4 to 6 of 6 visits when the player walked off soon after loading, and in 0 of 6 with sun shadows off. Leaving out half the casters, a smaller shadow picture or hard edges did not help. `web/shell.html` still opens the page again if it happens. Pictures: `shot=0` (`film=0,3` takes some of them, `still=1` also without the menu). `pack/dawn.jpg` is such a still; `src/pack.py` makes the loading picture and the installer art from it |
| Rancher's body (0.9.4) | `carve()` in `src/fit.py` cuts both arms free as solids along `SLOT`, so sleeve, jacket, hand and thigh keep closed walls; `clean()` in `hand()` paints what no source picture shows. To rebuild: `python3 src/fit.py hand && python3 src/soften.py hand && python3 src/glb.py hand && python3 src/untear.py hand`. It also needs manifold3d and scikit-image. Always all four: softening twice darkens the skin |
| Looks (0.9.2) | `belt()` in `src/forest.py` adds 2,001 young trees where the woods meet the ranch; run it only after `plant()`, because it adds to `data/forest.bin`. `sheep()` in `src/fit.py` sinks the hood of wool behind the head, `fleece()` paints the wool. The wide sun (`light_angular_distance`) is only used at the two highest levels of the full version: below that it drew a dot pattern on faces |
| Café specials (0.9.1) | `specials()` in `ranch.gd` picks two of `WANTS` each morning. `S.special` holds what, times the price, and how many it still takes. Shown on the board outside (`write_board()`), in the ranch book and at the till. They do not lower the market price. `test=special`, pictures `./shot.sh E lite "tier=1"` |
| Tools made by hand (0.9.0) | `src/handmade.py`: sausage filler, bee smoker, the inside of the well. Only scenery so far; sausages and beekeeping come later |
| On foot (0.8.7) | `walker.gd` moves the player: speed builds up and dies away, steps up to 38 cm, jump with a little forgiveness, climbing over anything between 42 and 155 cm (Space while walking at it), crouch (Ctrl; deer notice you from about half as far). `rig.gd` blends poses for the player only (`soft`) and sets each boot on the ground. `./shot.sh M lite` pictures all of it. `cloth.gdshader` is a copy of `coat` that also draws the inside of the jacket; `src/untear.py` cuts the threads between hand and jacket in `hand.glb`. |
| Building trim (0.8.6) | `src/trim.py` makes `trim-<name>.glb` for house, barn, coop, shelter, hog hut and store: corner boards, gutters, brackets, battens, lamps, tools. `main.inst()` hangs it on every building in `TRIM`, also ones the player builds. `clamp()` around `COLOR` in `worn` and `leaf` stops white dots on thin far edges. |
| First start | The Mac app's graphics code is prepared while building (`shader_baker`), so it must be built on a Mac. GitHub's M1 still needed 344 s for the first picture and 14 s after that. Real Macs are not measured. |
| Field work (0.8.1) | `farm.gd`. Four plots of 124 x 120 m. The field picture holds one cell per half metre: red standing, green straw, blue soil (half worked, full sown), alpha crop (1 wheat, .66 corn, .33 sunflower). `S.plots` is how far each has grown, `S.crops` what is in it. Tools are drawn by `src/field.py`, carried by the tractor, folded when lifted. In the tractor: 3 changes the tool, 1 lowers it, 2 changes the seed. Corn is cut from a generated photograph; wheat and sunflower are still drawn until the next Kaggle run brings `ranch-crops.zip` (put the pictures in `src/pictures/crops/` and extend `photos()`). |
| Animal health, two-key milking (0.8.2) | `hp()`, `ail()`, `treat()` and `stroke()` in `ranch.gd`. Health only moves in the open ranch. Below .4 an animal is poorly and gives nothing; care or a $35 tonic brings it back; nothing dies. A tap on E sits you down, A and D in turn milk, holding E is the slow way |
| Compost, loans, building paint (0.8.2) | Compost: `spreader` in `farm.gd`; soil cells go from .5 to .6 in blue, `S.rich` holds how much of each plot is fed (full: 15% more grain), the cultivator uses it up. Loans: `borrow()` and `instalment()` in `ranch.gd`, $2,000 each, $110 a day, five at a time. Paint: tool 5 in `wood.gd`, `coat` in `shaders/worn.gdshader` (w 2 all wood, 3 boards that were red), `S.coat` for buildings, `hue` on plank pieces |
| Box truck, lot, paint, radio (0.8.1) | `dealer.gd`, `radio.gd`, `src/boxtruck.py`, `src/radio.py`. N turns the radio |
| Breeding males, lambs, kids, foal, fox, turkeys, cat, five townspeople (0.8.3) | New painted models, in the game. `SIRE` in `ranch.gd`: a bull or boar brings young 1.8 times as fast, a boar works with one sow, ewes and nannies have young only with a ram or billy (every 72 hours). Lambs and kids are the ewe and nanny kinds with weight from -1 up to 0. The bull rides in the stock trailer (`BIG`). The foal is born on day 4 and stays in the stable (`foal()`). Townspeople stand in `TOWN` and speak from `TALK`. Shop pictures: `src/thumbs.py` |

Never checked on real hardware: frame rate, sound, mouse feel, and how the automatic graphics level behaves. The owner has not reported trying any PC build yet.

## Next steps

The full plan is in the claude.ai Project "ranch sim": `Roadmap 0.7 to 1.0.md` and `playlist-mechanics-and-build-list.md`. Short form:

1. **0.8 is complete.**
2. **0.9 Animals, garden and kitchen.** Males and females as separate animals; health bar; two-key milking; well, feed hopper and beds are done; horse stats and course; greenhouse; meat and kitchen; café specials are done; house inside.
3. **1.0 Danger and life.** Player health, wolves and bear, horse auction, bees, neighbour jobs, tent, winter, cars on the county road.
4. **Models still to make:** cat, bull, lamb, goat kid, foal, June, Ruth, café cook, auctioneer, a second young rancher; then boar, ram, billy goat, fox, turkey. `src/tools/kaggle-models-3.ipynb` makes all of them by itself on Kaggle (GPU T4 x2, internet on, Save Version, Save & Run All) and leaves `ranch-models-2.zip` and `ranch-crops.zip` in the Output tab. It has not been run yet. Put the `.mesh` and `_views.jpg` files in `src/tripo/`. A finished model that already has its own skin goes in as `src/tripo/<name>.npz` and `<name>_skin.jpg`, see `load()` in `src/fit.py`.
5. Looks: near bare ground a cow's shadow is very black and has a jagged edge (seen on the M1, old fault).
6. The owner is asked to run the speed test on the Intel Mac with Chrome closed and paste the result. If "drawing at" drops to 50% and it is still slow, add a lighter level below Low.

Decided: single player only, no dog, no oil, the horse lives in its stable.

## Run, test, picture, build

```
godot --path .                                              # play
godot --headless --path . --import                          # after changing models or textures
godot --headless --path . --fixed-fps 60 -- test=story      # 54 checks
godot --headless --path . --fixed-fps 60 -- test=1 phone    # 38 checks
godot --headless --path . --fixed-fps 60 -- test=open       # 14 checks
godot --headless --path . --fixed-fps 60 -- test=wood       # 32 checks: carrying, trees, saw, building
godot --headless --path . --fixed-fps 60 -- test=save       # 0 checks is normal; then:
godot --headless --path . --fixed-fps 60 -- test=load       # 3 checks
godot --headless --path . --fixed-fps 60 -- test=goods      # 23 checks: sacks, cans, eggs, boxes, loading, selling, a rollover
godot --headless --path . --fixed-fps 60 -- test=speed      # 3 checks
godot --headless --path . --fixed-fps 60 -- test=new        # 4 checks
./shot.sh C lite "tier=2"                                   # pictures in /tmp/s (make that folder first)
./export.sh Windows macOS                                   # apps in build/
```

Picture letters: 0 title, 1 and 2 market, 3 milking, 4 pens, 5 night, 6 storm, 7 build, 8 rifle, 9 cheese and eggs, S screens, C close-ups of people and animals, O open ranch, B barn inside, A all animals, V fixed viewpoints for before and after (`only=yard,barn hour=8.2 tag=_x`), W wood and building, G goods (`only=ui` for the barn and settings alone), Z tour. The second word is `lite` (Intel look) or `full` (M1 look, very slow without a GPU).

## Files

| File | Holds |
| --- | --- |
| `main.gd` | World, player, camera, materials, graphics levels |
| `ranch.gd` | Rules: animals, jobs, clock, weather, trade, open and story modes |
| `hud.gd` | Screens, menus, touch controls |
| `speed.gd` | The speed test |
| `wood.gd` | Loose items, trees, saw, plank buildings, frames of the ranch's own buildings |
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
- In a one-line `if a: b; c`, everything after the colon belongs to the `if`. In a one-line `while` this can hang the game.
- `get_meta(name, null)` still prints an error when the entry is missing. Use `has_meta` first.
- Two chats may work on this repo. Pull before starting and before pushing, and agree which one changes gameplay.
- To remake trees, surfaces or mountains: fetch scans with `src/tools/ph.py` (`m`, `t` or `h` and the asset names, listed in `docs/LICENCES.md`) into `/opt/ph`, then run `src/photo.py`, `src/trees.py`, `src/range.py` with `PYTHONPATH=src`, import, run `src/imports.py`, import again.
- Commit as Aniket <232586165+humbeaniket2006-max@users.noreply.github.com> with Claude as co-author, on a branch, and open a PR. He merges it himself.
- Do not use a second Colab account to get round a limit; Google forbids it. Kaggle is set up for GPU work.
- Clamp lerp factors. Tests run with large time steps.
- Harmless in tests: "Basis must be normalized" in `test=open`, and a `create_timer` null error in `test=new`.
- The Android signing key was never put in this repo and does not move with it. A new account can make a new key. Phones must then uninstall the old app first, which deletes its saves.

## What the owner has asked for

- Realistic graphics at Farming Simulator 14 level or better, real physics, smooth play.
- An open world to play at your own pace, not a string of missions and messages.
- The horse stays in the stable until ridden. No dog following the player.
- Compact code. Honest testing. Little GPU use, and no paid jobs without asking.
- Pushing the game to the public GitHub repo is approved.
