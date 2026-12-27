# Meridian Flats

A US ranch simulator in Godot 4.8. Play it as an open ranch with no orders, or follow a 17-chapter story. For Windows and Mac, with an older touch version for Android.

![Meridian Flats 0.7.1: the yard, a loaded pickup, a plank cabin, the building book, the dairy corner, pigs, sheep and goats](docs/pictures.jpg)

| Path | What it is |
| --- | --- |
| `main.gd` | Land, buildings, plants, walking, riding, camera, map route, graphics levels |
| `ranch.gd` | Story, money, time, herd, pens, chores, dairy, market, café, building, weather, hunting, saving |
| `vehicle.gd` | One physics model for the pickup, tractor, harvester, ATV and both trailers |
| `wood.gd` | Carrying, loose cargo, felling, saw, building with planks |
| `speed.gd` | Speed test, started from Settings |
| `farm.gd` | Wheat field, cutting, straw, grain tank and pipe |
| `rig.gd` | Walk, trot, canter and people's poses |
| `hud.gd`, `icons.gd` | Key hints, touch controls, market cards, map, settings |
| `shaders/` | Ground, grass, wheat, leaves, mountains, sky, water |
| `src/` | Scripts that generate the models, textures and sounds. Build `thick.so` first: `gcc -O3 -shared -fPIC src/thick.c -o src/thick.so -lm` |
| `test.gd` | Story playthrough, physics and touch checks, pictures |

Open the folder in Godot 4.8 and press Play. PC keys: WASD, Shift, E to act (hold when asked), J ranch book, Space, F torch or headlights, B market, M map, C view, G rifle, V shout, T building book, hold Tab for tools, Q turn or aim, Enter to skip a message.

    godot --headless --path . --fixed-fps 60 -- test=story   # plays all chapters
    godot --headless --path . --fixed-fps 60 -- test=open    # six days of the open ranch
    godot --headless --path . --fixed-fps 60 -- test=wood    # carrying, trees, saw, building
    godot --headless --path . --fixed-fps 60 -- test=goods   # sacks, milk, eggs, loading, selling
    godot --headless --path . --fixed-fps 60 -- test=1       # physics and touch
    godot --headless --path . --fixed-fps 60 -- test=save    # then test=load: restart check
    godot --headless --path . -- bake                        # after changing the heights
    ./shot.sh 12345 phone                                    # pictures, no graphics card needed
    ./export.sh Windows macOS                                # apps into build/

The save is `user://ranch.json`.

## Open ranch

There is no task card or route line. A game hour lasts two minutes. Cows are ready to milk each morning, hens lay before noon, troughs last about a day, and coyotes, storms and café orders come and go. Look at an animal to see its food and water. J opens the ranch book, which lists what is due and marks a place on the map. Wade has paid jobs if you ask him.

## Wood and building

Hold Tab for tools, or press 1 to 4. Fell a tree with the axe, carry or drive the logs to the saw, and nail the planks onto pieces you mark out from the building book (T). Tap E to drop what you carry, hold E to place it. The wrecking bar gives the planks back.

## Goods

Feed sacks, cans of milk and goat milk, egg baskets and boxes of cheese are real things you carry. Beside the pickup, tap E to load the first free place or hold E to choose one. A sack in your arms fills a trough, and cans are poured into the vat in the barn. The store and café take what you bring to town. By phone you sell what is at the ranch, for a little less.

## Graphics

On first start the game checks the graphics chip. Built-in Intel and AMD graphics use the Mobile renderer, Apple and separate cards use Forward+. While playing, `pace()` in `main.gd` lowers the drawing resolution and then the graphics level when frames are slow. Frame rates on real hardware have not been measured yet. Settings has a speed test that takes under a minute and copies its result.

## Licences

See `docs/LICENCES.md`. The bear must be replaced before the game is sold.
