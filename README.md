# Meridian Flats

A US ranch simulator in Godot 4.8. Play it as an open ranch with no orders, or follow a 17-chapter story. For Windows and Mac, with an older touch version for Android.

<p>
  <a href="https://github.com/humbeaniket2006-max/meridian-flats/releases/latest/download/MeridianFlats-Setup.exe"><img src="docs/download-windows.svg" width="300" alt="Download for Windows"></a>
  <a href="https://github.com/humbeaniket2006-max/meridian-flats/releases/latest/download/MeridianFlats-Mac.dmg"><img src="docs/download-mac.svg" width="300" alt="Download for Mac"></a>
</p>

**Windows:** open the downloaded file, press Next, then Install. The game gets an icon on the desktop and in the Start menu. **Mac:** open the downloaded file and drag the game into Applications.

The game has no paid signature, so the system asks first. On Windows press "More info", then "Run anyway". On a Mac open the game once, then allow it under System Settings, Privacy & Security, "Open Anyway". The first start can take a few minutes. [All versions and notes](https://github.com/humbeaniket2006-max/meridian-flats/releases/latest)

![Meridian Flats: the barn, cattle by the windpump, sunset, inside the barn, the yard and the pickup](docs/pictures.jpg)

![Wheat, sunflowers in bloom and dried, and corn](docs/new-crops.jpg)

The Bluestem Café is a place you can walk into, open or lit up at night. Windows in the house, store and coop have rooms behind them.

![The café by day, at night, inside and at the counter](docs/new-cafe.jpg)

New in 0.9.9: Wade moves like a person. He breathes and shifts while he stands, looks around, talks with his hands, nods when you take a job and waves when you first come by in the morning. Your rancher breathes and shifts too when he stands still with empty hands.

New in 0.9.8: no two boards of a cabin look alike, corners have corner boards, and sun shines through the leaves of the trees instead of leaving them black. From a hill or from above the meadow keeps one colour, without a round edge where the grass ends. Grazing animals bend their necks in two places and reach the grass with their mouths, so throat and jaw can be seen.

New in 0.9.7: the cattle and every other four-legged animal put their hooves down and leave them there until the next step, uphill, downhill and in turns. They walk, trot and gallop in the right order of hooves, shoulders and hips rise over the leg that stands, and the head nods along. The herd sets off, stops and turns more slowly, as heavy animals do. The feet of eleven animals no longer stretch when they move.

New in 0.9.6: the rancher walks on his own two feet. A boot stays where it lands until the next step, also on slopes, in circles and at a run, and his arms swing against his legs. He bends down for what he lifts, his hands lie under it, and buckets, fuel cans and egg baskets hang from one hand. What he carries has weight: it swings a little, bumps into walls and never gets stuck. Logs have real cut ends.

New in 0.9.5: a new ranch begins with a short lesson from Wade: feed, water, hay, the pickup, the market and the ranch book. After it nothing tells you what to do. Animals without food or water fall ill after a day or two and die after two to four. The browser page lists the system requirements, is as sharp as your screen, and has a lighter picture for Intel graphics.

New in 0.9.4: a proper installer for Windows and a disk image for Mac, and the installed game opens full screen (F11 switches). A new icon, and a new start: the ranch at sunrise behind a full menu. The rancher has a whole jacket: a clean hem, closed sleeves and his own hands.

New in 0.9.3: the shadows and gloss that were painted into the skins of the animals and people are gone, so the light of the game shapes them. A Windows version is built and started on Windows for every change. Published versions are on the [Releases page](https://github.com/humbeaniket2006-max/meridian-flats/releases).

New in 0.9.2: darker, denser woods, calmer colours with more haze, a reshaped sheep with real-looking wool, and a clean shadow under the hat.

New in 0.9.1: the Bluestem Café has two specials a day. It pays 30 to 80% over the usual price for a limited amount of eggs, milk, goat milk, boxed cheese or vegetables. Look at the board outside the café, or in the ranch book.

New in 0.9.0: a working garden. Plant six kinds of vegetable, carry water from the well in a bucket, pick crates and sell them, and repair the feed hopper by the grain bins so it grinds your grain and fills the troughs near it. 0.8.7 brought smoother movement on foot, with crouching and climbing over fences. 0.8.6 brought a white farmhouse with a proper porch, and trim, gutters, lamps and tools on the barn, hen house, stable, hog hut and store. 0.8.5 brought long soft grass, real twigs on the firs and pines, a tent camp, horse jumps, and new feed sacks, milk cans and kitchen things; 0.8.4 brought diner furniture, food and a jukebox to the café, and a new quad bike.

![Ranch house, barn, general store and hen house](docs/new-buildings.jpg)

![Grass before and after, the tent camp and the kitchen table](docs/new-grass.jpg)

![Counter, jukebox, booths and Dale behind the counter](docs/new-diner.jpg)

The ranch house is open too: living room, kitchen and a bedroom you can sleep in. Outside there is a vegetable garden, a well, beehives and a campfire.

![Living room, kitchen, bedroom and garden](docs/new-house.jpg)

![New in 0.8.3: bull and boars, ram, billy, lamb and kids, foal, fox, barn cat, wild turkey and people in town](docs/new-in-0.8.3.jpg)

![New in 0.8.2: a compost spreader, and paint for the barn, house, hen house and shelter](docs/new-in-0.8.2.jpg)

![New in 0.8.1: cultivator, seed drill, sunflowers, corn, the box truck and the lit store](docs/new-in-0.8.1.jpg)

![New in 0.8.0: moose, bear and wolf, the rebuilt pickup, Walt, calves, the storekeeper and piglets](docs/new-in-0.8.jpg)

| Path | What it is |
| --- | --- |
| `main.gd` | Land, buildings, plants, walking, riding, camera, map route, graphics levels |
| `ranch.gd` | Story, money, time, herd, pens, chores, dairy, market, café, building, weather, hunting, saving |
| `vehicle.gd` | One physics model for the pickup, tractor, harvester, ATV and both trailers |
| `wood.gd` | Carrying, loose cargo, felling, saw, building with planks |
| `dealer.gd`, `radio.gd` | Used machine lot, box truck, paint, three radio stations |
| `fuel.gd` | Fuel tanks, pump, fuel can, setting vehicles upright, shop hours |
| `speed.gd` | Speed test, started from Settings |
| `farm.gd` | The field in four plots: cultivator, seed drill, compost spreader, wheat, corn, sunflower, cutting, grain tank and pipe |
| `rig.gd` | Walk, trot, canter and people's poses |
| `hud.gd`, `icons.gd` | Key hints, touch controls, market cards, map, settings |
| `shaders/` | Ground, grass, wheat, leaves, mountains, sky, water |
| `src/` | Scripts that generate the models, textures and sounds. Build `thick.so` first: `gcc -O3 -shared -fPIC src/thick.c -o src/thick.so -lm` |
| `check.sh`, `mac.sh`, `.github/workflows/mac.yml` | Every push to a pull request builds the Mac app, runs all checks, and starts the app on an M1 Mac. Its pictures are on the branch `mac-pictures`. The Intel Mac there has a simulated graphics card that cannot draw, so it only starts the app and runs the checks |
| `test.gd` | Story playthrough, physics and touch checks, pictures |

Open the folder in Godot 4.8 and press Play. PC keys: WASD, Shift, Space to jump or climb a fence, Ctrl to crouch, E to act (hold when asked), J ranch book, F torch or headlights, B market, M map, C view, G rifle, V shout, T building book, hold Tab for tools, Q turn or aim, N radio, 1 to 4 tools in a vehicle, Enter to skip a message.

    godot --headless --path . --fixed-fps 60 -- test=story   # plays all chapters
    godot --headless --path . --fixed-fps 60 -- test=open    # six days of the open ranch
    godot --headless --path . --fixed-fps 60 -- test=wood    # carrying, trees, saw, building
    godot --headless --path . --fixed-fps 60 -- test=goods   # sacks, milk, eggs, loading, selling
    godot --headless --path . --fixed-fps 60 -- test=fuel    # pump, can, upright, shop hours
    godot --headless --path . --fixed-fps 60 -- test=field   # soil, sowing, growing, cutting
    godot --headless --path . --fixed-fps 60 -- test=care    # compost, bank loans, painting buildings, animal health, two-key milking
    godot --headless --path . --fixed-fps 60 -- test=keys    # every keyboard shortcut
    godot --headless --path . --fixed-fps 60 -- test=dealer  # box truck, paint, radio
    godot --headless --path . --fixed-fps 60 -- test=young   # calves, piglets, chicks, wildlife
    godot --headless --path . --fixed-fps 60 -- test=kin     # bull, boar, ram, billy, lambs, kids, foal, townspeople
    ./check.sh                                                      # all groups, one summary
    godot --headless --path . --fixed-fps 60 -- test=1       # physics and touch
    godot --headless --path . --fixed-fps 60 -- test=save    # then test=load: restart check
    godot --headless --path . -- bake                        # after changing the heights
    ./shot.sh 12345 phone                                    # pictures, no graphics card needed
    ./export.sh Windows macOS                                # apps into build/

The save is `user://ranch.json`.

## Open ranch

There is no task card or route line. A game hour lasts two minutes. Cows are ready to milk each morning, hens lay before noon, troughs last about a day, and coyotes, storms and café orders come and go. Look at an animal to see its food and water. J opens the ranch book, which lists what is due and marks a place on the map. Wade has paid jobs if you ask him.

## Wood and building

Hold Tab for tools, or press 1 to 5. With the paint brush in hand the mouse wheel picks a colour. Fell a tree with the axe, carry or drive the logs to the saw, and nail the planks onto pieces you mark out from the building book (T). Tap E to drop what you carry, hold E to place it. The wrecking bar gives the planks back.

## Goods

Feed sacks, cans of milk and goat milk, egg baskets and boxes of cheese are real things you carry. Beside the pickup, tap E to load the first free place or hold E to choose one. A sack in your arms fills a trough, and cans are poured into the vat in the barn. The store and café take what you bring to town. By phone you sell what is at the ranch, for a little less.

## Graphics

Five levels in Settings: Low, Medium, High, Ultra and Cinematic. Auto picks one and changes it to suit the computer, up to Ultra. Built-in Intel and AMD graphics start with the Mobile renderer, which goes up to High. Apple and separate cards use Forward+, which has all five.

The mountains are eroded terrain with baked snow, rock and forest (`src/range.py`). The forest edge has about 41,000 trees: real geometry close by, photographs of scanned trees beyond (`src/forest.py`, `src/trees.py`). Surfaces, skies, grass and wild plants come from Poly Haven scans (`src/photo.py`). Frame rates on real hardware have not been measured yet. Settings has a speed test that takes under a minute and copies its result.

## Licences

See `docs/LICENCES.md`.

## Browser version

`./web.sh` builds it into `build/web`. Upload that whole folder to any web host; the page needs no special server settings and no sign-in. It uses the light content set and WebGL, so it looks a little simpler than the Mac and Windows apps. Crouch is Z there, because Ctrl+W closes a browser tab. Each player's ranch is saved in their own browser. To try it on your own computer: `python3 -m http.server -d build/web`, then open http://localhost:8000. Opening `index.html` by double click does not work.
