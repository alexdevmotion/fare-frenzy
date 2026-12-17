# Fare Frenzy

[**▶ Play now in your browser**](https://alexdevmotion.github.io/fare-frenzy/)

[![The Last Shift in Port Sol](docs/launch.webp)](https://alexdevmotion.github.io/fare-frenzy/)

[Download the game](https://github.com/alexdevmotion/fare-frenzy/releases/tag/v1.0.0) · [Watch the gameplay reel](https://github.com/alexdevmotion/fare-frenzy/releases/download/v1.0.0/Fare-Frenzy.mp4) · [Quick start](docs/START.txt)

**Port Sol has one day left before every left turn needs a subscription.** You're driving the last independent cab. A courier has petitions, a chef has lunch for the city council, and a radio DJ needs to put the vote on air. Get all six locals where they're going before Tollstar turns on its gates.

Fare Frenzy is a single-player 3D arcade driving game built in Godot 4.8. The whole city runs locally, from the beach wheel to the east-side wind farm. Cross the plazas for shortcuts, launch off the painted ramps and take a break in the garage between shifts.

## Play in your browser

Open [Fare Frenzy on GitHub Pages](https://alexdevmotion.github.io/fare-frenzy/) in a WebGL 2 browser. Allow the game to finish loading, then select **Last Shift**. Browser saves are local to the current browser profile. Desktop saves are separate.

## Play offline

Extract the [release](https://github.com/alexdevmotion/fare-frenzy/releases/tag/v1.0.0) for your system. Open **Fare Frenzy.app** on macOS, **Fare-Frenzy.exe** on Windows or the executable for your CPU on Linux. Keep the Windows executable and `.pck` file together. The Mac app is ad hoc signed for local use and has no Apple notarization. The Windows executable is unsigned.

| [On the boardwalk](docs/boardwalk.webp) | [The first passenger](docs/jo.webp) |
| --- | --- |
| ![Find the gold ring by the seafront](docs/boardwalk.webp) | ![Jo needs a ride to Mango Market](docs/jo.webp) |

## First fare

Choose **Last Shift → Start Shift**. Jo is waving just up the street. Accelerate toward the gold ring, brake inside it and watch Jo hop aboard. Follow the mint arrows to Mango Market. The meter starts after boarding. The city map pauses the clock.

| Mode | Goal |
| --- | --- |
| **Last Shift** | Finish six connected fares. Each rider has a deadline. Retry the current leg with all previous payouts intact, or resume a saved shift from the title. |
| **Rush Hour** | Start with 135 seconds. Pick any of six waiting riders. A delivery adds 5, 7 or 9 seconds. A late rider cancels, and the shift keeps going. |
| **Free Ride** | Explore with no clock. Pick your next rider or ignore the fares and practice jumps. |

Stop at any offered ring to accept that fare. **Next Rider** changes the highlighted pickup in Rush Hour and Free Ride. The route recalculates when you leave it. On the map, red chevrons mark launch ramps.

## Controls

| Action | Keyboard | Gamepad |
| --- | --- | --- |
| Accelerate | W or ↑ | RT or A |
| Brake, then hold to reverse | S or ↓ | LT or B |
| Steer | A / D or ← / → | Left stick or D-pad |
| Handbrake drift | Space while steering | X while steering |
| Boost | Shift or X | RB |
| Next rider | E | LB |
| Horn | F | Press left stick |
| Reset car on route | R | Y |
| Near / far camera | C | D-pad up |
| Look behind | Hold Q | — |
| City map | Tab | View / Back |
| Pause or resume | Esc or P | Start |
| Menu navigation | Arrows or WASD, Enter to select | Left stick or D-pad, A to select, B to return |
| Handbook | H | Pause → How to Play |
| Change song | V | — |
| Mute | M | Pause → Sound |
| Full screen | F11 | — |

Menus also support mouse and touch. Tap the minimap or pause icon during a drive. On touchscreens, play in landscape and hold the on-screen arrows and pedals together. The pause menu can hide the road arrows and reduce camera shake, tilt and particle effects.

## Driving the Sol 86

![Launching off a seafront ramp in Port Sol](docs/pier.webp)

- **Brake early.** The pickup and drop-off sensors accept a grounded cab below about 36 km/h. Boost can take the cab past 170 km/h.
- **Carry a slide.** At speed, steer and hold the handbrake for about half a second. Release it and straighten the car to accelerate out of the corner.
- **Work the meter.** Close passes, long slides and clean landings refill boost. With a rider aboard, chain tricks within four seconds to build tips up to a 5× multiplier. A collision breaks the chain. Quick fares with at most one bump can earn gold.
- **Try the seafront jump.** After picking up Jo, stay on the beach side of Sunrise Strip and look for the striped ramp by the Ferris wheel.

In **Garage**, drag the [Sol 86](docs/sol-86.webp) to turn it. Select any of six finishes, then choose **Done** or press **Esc**. Paint is free. Radio Sol cycles through *Pier Pressure*, *Night Ferry* and *No Small Print*. Press **V** while driving to skip ahead.

| [Port Sol Customs](docs/customs.webp) | [Sunset on Unity Beach](docs/sunset.webp) |
| --- | --- |
| ![The turquoise cab on the garage turntable](docs/customs.webp) | ![A handbrake turn on the way to Radio Pier](docs/sunset.webp) |

Story progress, best scores, paint, radio and driving preferences are stored locally in Godot's `user://port_sol.json`. Restarting Last Shift clears the current story checkpoint. The other modes leave it alone.

## Run from source

Use the standard Godot **4.8** editor. Import `project.godot` and press **F5**, or run these commands from the repository root with the Godot executable available as `godot`.

```sh
godot --headless --path . --import
godot --path .
```

The project uses the Compatibility renderer, GodotPhysics3D and a 60 Hz simulation. It includes all meshes or mesh-building code, art, fonts and sounds. There are no add-ons or runtime downloads. For a desktop export, install the matching Godot templates and select a preset in **Project → Export**.

### Build the browser game

With the matching Godot web export templates installed, run the following from the project root.

```sh
mkdir -p build/web
godot --headless --path . --export-release Web build/web/index.html
```

The Web preset uses single-threaded WebAssembly. GitHub Pages serves the exported files from the root of the `gh-pages` branch. Serve the directory over HTTP for local testing.

### Build the release

The optional [package tool](tools/package.py) runs Godot, includes the notices and quick-start sheet, and checks each ZIP archive. Use Python 3.10+ and matching Godot templates. Choose `macos`, `windows`, `linux` or `linux-arm64` to build one target. Build the universal Mac app on a Mac with `codesign`.

```sh
python3 tools/package.py all
```

Artifacts land in `dist/`. Set the `GODOT` environment variable or pass `--godot /path/to/godot` to the Python tools if needed.

### Automated checks

Run **`python3 tools/check.py`** for the complete test suite. It imports the project, checks navigation, physics, user input, saves, the garage and radio, then drives eleven repeatable playthroughs. To run individual tests, use the commands below.

The headless tests use isolated or disabled saves. Run the import command once on a clean checkout before running them.

```sh
godot --headless --path . --script res://tests/rules.gd
godot --headless --path . --script res://tests/city.gd
godot --headless --path . --script res://tests/controls.gd -- --test
godot --headless --path . --script res://tests/customs.gd
godot --headless --path . --fixed-fps 60 --script res://tests/pilot.gd -- --auto
```

These cover all ordered pairs of stops, fare timing, rewards, retries, the eight ramps, wall impacts and recovery, menu and driving input, the garage, radio and save restoration. The last command drives the full campaign through ordinary steering, throttle and brake inputs in live traffic. Append `--trace` to print routes and maneuvers, `--rush` to run a timed shift or `--free` to drive six untimed fares.

### Watch a drive

```sh
godot --path . --fixed-fps 60 -- --auto --scene=drive
godot --path . --fixed-fps 60 -- --auto --scene=jump
godot --path . --fixed-fps 60 -- --auto --scene=drift
godot --path . --fixed-fps 60 -- --auto --scene=drop
```

These presets start at the first pickup, on the approach to a launch ramp, before a sunset handbrake turn and near Mango Market respectively. Add `--leg=2` through `--leg=6` to the drive preset to test a later checkpoint. Press a key or gamepad button to take over. Demo sessions never overwrite a save.

For the [trailer](tools/reel.py), run `python3 tools/reel.py` on a desktop with Godot and FFmpeg including libx264. This opens a game window for each take. Godot records at 1080p and 60 fps in a temporary project. The edit keeps the live street sounds and uses one continuous take of *Pier Pressure*. Run `python3 tools/reel.py --takes build/takes` to edit existing AVI files again.

### Project guide

| Area | Source |
| --- | --- |
| City layout, destinations, dialogue, routes and ramp specs | [streets.gd](scripts/streets.gd) |
| Fare rules and scoring | [dispatch.gd](scripts/dispatch.gd) |
| Cab, camera, traffic and lights | [taxi.gd](scripts/taxi.gd), [chase.gd](scripts/chase.gd), [fleet.gd](scripts/fleet.gd), [signals.gd](scripts/signals.gd) |
| Scenery and geometry | [city.gd](scripts/city.gd), [districts.gd](scripts/districts.gd), [promenade.gd](scripts/promenade.gd), [batch.gd](scripts/batch.gd) |
| Menus, input and street guides | [main.gd](scripts/main.gd), [interface.gd](scripts/interface.gd), [beacons.gd](scripts/beacons.gd) |
| Models, illustrations and audio | [Art](art/), [riders](docs/riders.webp), [illustration notes](docs/illustrations.md), [audio](audio/), [recording notes](docs/audio.md), [composition source](tools/compose.py) |

The bundled Barlow and Barlow Condensed fonts use the SIL Open Font License. See the [Barlow](fonts/barlow-license.txt) and [Barlow Condensed](fonts/barlowcondensed-license.txt) notices. Godot's [license](licenses/Godot.txt) and [third-party notices](licenses/Godot-third-party.txt) are included.
