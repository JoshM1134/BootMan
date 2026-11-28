# Boot Man

An original Android-first, offline wave-survival game built with Godot 4.6.3. This repository contains the 2D v0.5 playtest source.
Throw boots at zombies, collect KO coins, and buy better footwear between waves.

## Play from source
Open `project.godot` in Godot 4.6.3, then press F5 to run the game.
On Linux with `godot` on PATH, run `./run-linux.sh`.

- Pick Easy, Medium, Hard, or Insane on the title screen. Difficulty changes horde size, speed, health, damage, and special zombie timing. The setting is saved on your device.
- Touch: drag in the lower half of the screen to move.
- Desktop: WASD / arrow keys or click-drag in the lower half.
- Boots automatically target the closest zombie.
- Start in Depot Town and return there between waves. Walk up to the Boot Shop or the Next Wave gate and use the action button (E on desktop). Town also has a faster-healing rest area.
- Buy Steel Toe → Spiked Toe → Fire Boot → Lightning Boot. Steel is standard, spikes pierce, fire splashes and burns, and lightning chains to nearby zombies. The bought tier equips immediately for this run. You can still stack separate impact, throw rate, and speed upgrades at the shop.
- At the shop, buy the 3-boot Boot Guard, then upgrade to the 4-boot Iron Ring and the 8-boot Sole Aegis. One orbiting boot blocks one hit; the ring refills at the start of the next wave.
- Runners close fast, Tanks take more hits, and Spitters launch dodgeable acid.
- The health bar shows current HP. Health regenerates after 3.6 seconds without taking damage in a wave, and faster in town.
- The battle arenas rotate every three waves: Loading Yard, Cold Storage, Rooftop Relay, Power Substation.
- Pause button / Escape pauses. Losing app focus pauses automatically.
- Best wave and lifetime KOs save locally. Boot upgrades reset per run.

## Tower Defense
Walk down and left in Depot Town to the **Tower Defense** garage and use the action button (E on desktop). Pick Depot Junkyard or Back Forty. Tap a marked pad, spend scrap on a Boot Launcher, Fire Barrel, or Spark Coil, then send the next wave. Tap an existing tower to see its range and upgrade it up to level three. Towers can be built or upgraded in the middle of a wave.

Protect the square-body Chevy for ten waves. Scrap is earned by stopping zombies and clearing waves. Tower Defense uses your selected survival difficulty, but keeps its scrap and truck health separate. Going back to town ends the current defense run without changing your survival upgrades or wallet.

## Android build status
The project is configured for portrait touchscreen Android, using Godot's Compatibility renderer.
The v0.5 debug APK uses package `ca.assethub.bootman` and version code 5. Use the same local debug signer as v0.1 to update it in place and retain local progress. The debug APK is for playtesting, not a store release.

To export with Godot 4.6.3:
1. Use the official matching 4.6.3 export templates and configure the Android and Java SDKs in Editor Settings → Export → Android.
2. Create a local `build/` directory, then export the included Android preset as a debug APK. Signing credentials are not included. Keep the package and signer identical to the previous version for an in-place update.
3. On a physical Android device, test installation, touch controls, pause/resume, screen sizing, and saved records. Do not uninstall the current build first if you want to keep its records.

## Tests
```
godot --headless --path . --editor --quit
godot --headless --path . --script res://tests/gameplay_test.gd
godot --headless --path . --script res://tests/ui_test.gd
godot --headless --path . --script res://tests/tiers_test.gd
godot --headless --path . --script res://tests/v04_test.gd
godot --headless --path . --script res://tests/td_rules_test.gd
godot --headless --path . --script res://tests/td_test.gd
```
In a restricted container, point XDG_DATA_HOME/XDG_CACHE_HOME/XDG_CONFIG_HOME at writable directories before running.

## Prototype boundaries
Original vector artwork; no third-party character assets. No server, accounts, ads, analytics, purchases, or network connection. Sound, bosses, long-term boot unlocks, device performance tuning, and release signing remain future work. Desktop rendering and automated tests do not substitute for a physical-device playtest.
