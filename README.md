# Boot Man

An original Android-first, offline wave-survival game built with Godot 4.6.3. This repository contains the 2D v0.9 playtest source.
Defend an old farmhouse with flying boots, collect KO coins, and buy better footwear between waves.

## Play from source
Open `project.godot` in Godot 4.6.3, then press F5 to run the game.
On Linux with `godot` on PATH, run `./run-linux.sh`.

- Pick Easy, Medium, Hard, or Insane on the title screen. Difficulty changes horde size, speed, health, damage, and special zombie timing. The setting is saved on your device.
- Touch: drag in the lower half of the screen to move.
- Desktop: WASD / arrow keys or click-drag in the lower half.
- Boots automatically target the closest zombie. All four v0.8 Survival difficulties have quicker, tougher hordes than v0.7. Enemies enter at the top and advance toward the farmhouse. Defend both your own health and the house; a destroyed house ends the run.
- Start in Depot Town and return there between waves. Walk up to the Boot Shop or the Next Wave gate and use the action button (E on desktop). Town also has a faster-healing rest area.
- In Survival, walk to a + pad behind the fence, then tap Build (E on desktop) to spend $14 of in-game cash on an automatic boot launcher. The fence stops enemies until they break through a section. Built launchers and fence damage persist across waves in the run. Walk up to any built launcher and tap Upgrade (E on desktop) to pause the wave and open its workshop. The workshop compares damage, reload, range, and targets before you spend $22 for level 2 or $38 for level 3. Level 3 boots can hit two zombies. This does not change Tower Defense.
- Buy Steel Toe → Spiked Toe → Fire Boot → Lightning Boot. Steel is standard, spikes pierce, fire splashes and burns, and lightning chains to nearby zombies. The bought tier equips immediately for this run. You can still stack separate impact, throw rate, and speed upgrades at the shop.
- At the shop, buy the 3-boot Boot Guard, then upgrade to the 4-boot Iron Ring and the 8-boot Sole Aegis. One orbiting boot blocks one hit; the ring refills at the start of the next wave.
- Pay $22 at the Boot Shop to arm one Chevy Ultimate. In Survival, tap Call Chevy (C on desktop) to drive the square-body for ten seconds. Steer as usual or release the controls and the truck automatically pursues zombies. Any zombie caught by the truck is knocked out, and the driver takes no damage during the run.
- Runners close fast, Tanks take more hits, and Spitters launch dodgeable acid.
- The health bar shows current HP. Health regenerates after 3.6 seconds without taking damage in a wave, and faster in town.
- The battle arenas rotate every three waves: Loading Yard, Cold Storage, Rooftop Relay, Power Substation.
- Pause button / Escape pauses. Losing app focus pauses automatically.
- Best wave and lifetime KOs save locally. Boot upgrades reset per run.

## Tower Defense
Walk down and left in Depot Town to the **Tower Defense** garage and use the action button (E on desktop). Pick Depot Junkyard or Back Forty. Tap a marked pad or clear ground away from the route. Your builder must run to the spot before you can spend scrap on a Boot Launcher, Fire Barrel, or Spark Coil, then send the next wave. Drag on the yard or use WASD / arrows to steer; tap the minimap to jog to another part of the yard. Tap an existing tower and walk into range to see its upgrade cost, level it up, or see how much scrap you still need. Towers can be built or upgraded in the middle of a wave.

Protect the square-body Chevy for ten waves. Scrap is earned by stopping zombies and clearing waves. Tower Defense uses your selected survival difficulty, but keeps its scrap and truck health separate. Going back to town ends the current defense run without changing your survival upgrades or wallet.

## Android build status
The project is configured for portrait touchscreen Android, using Godot's Compatibility renderer.
The v0.9 debug APK uses package `ca.assethub.bootman` and version code 9. Use the same local debug signer as v0.1 to update it in place and retain local progress. The debug APK is for playtesting, not a store release.

To export with Godot 4.6.3:
1. Use the official matching 4.6.3 export templates and configure the Android and Java SDKs in Editor Settings → Export → Android.
2. Create a local `build/` directory, then export the included Android preset as a debug APK. Signing credentials are not included. Keep the package and signer identical to the previous version for an in-place update.
3. On a physical Android device, test installation, touch controls, pause/resume, screen sizing, and saved records. Do not uninstall the current build first if you want to keep its records.

## Android update notice
The Android game makes one anonymous HTTPS request to the public BootMan GitHub releases feed when it starts. Play is available offline. If a newer release includes a matching APK, the title screen offers Update or Later. Update opens that GitHub release in the browser; it does not download or install anything in the background.

## Tests
```
godot --headless --path . --editor --quit
godot --headless --path . --script res://tests/gameplay_test.gd
godot --headless --path . --script res://tests/ui_test.gd
godot --headless --path . --script res://tests/tiers_test.gd
godot --headless --path . --script res://tests/v04_test.gd
godot --headless --path . --script res://tests/td_rules_test.gd
godot --headless --path . --script res://tests/td_test.gd
godot --headless --path . --script res://tests/farm_test.gd
godot --headless --path . --script res://tests/update_test.gd
godot --headless --path . --script res://tests/chevy_test.gd
godot --headless --path . --script res://tests/survival_launcher_test.gd
godot --headless --path . --script res://tests/launcher_workshop_test.gd
```
In a restricted container, point XDG_DATA_HOME/XDG_CACHE_HOME/XDG_CONFIG_HOME at writable directories before running.

## Prototype boundaries
Original vector artwork; no third-party character assets. No accounts, ads, analytics, or purchases. Gameplay is offline; the Android startup update notice is optional and uses only the public GitHub release feed. Sound, bosses, long-term boot unlocks, device performance tuning, and release signing remain future work. Desktop rendering and automated tests do not substitute for a physical-device playtest.
