# Boot Man art direction
Original vector artwork authored for Boot Man, with no third-party sprites or fonts.

Palette: midnight ink #101f28, abandoned-court teal #28454a, acid lime #c6e65b, workwear orange #f19a48. Character silhouettes use dark outlines, articulated boots and limbs, ground shadows, bobbing movement, and readable faces. Zombies wear blue-purple torn workwear; brute variants are larger. The environment is a weathered paved graveyard court with hand-drawn cracks, weeds, gravestones and caution strips.

`graphics.gd` draws at 720 × 1280 and consumes gameplay entity positions. `assets/icon.svg` is the original launcher icon. All graphics scale without bitmap artifacts. The scene requires no downloads, rendering packages, or image dependencies.

## v0.4 enemies and shields
The original SVG runner, tank, and spitter have different silhouettes and animated
movement in game. The three orbiting boot designs grow from a work boot into an
armored boot and a glowing aegis. The shield ring shows the remaining hits visually.

## Tower Defense
Original Astra-authored SVGs in `assets/td/`: two yard backgrounds, pickup, garage, menu badge, three towers and three attack effects. The game animates the moving enemies and effects and draws the routes, build pads and ranges from the simulation.

## Farmhouse Defense
Astra supplied four new survivor-mode enemy models plus two condition states for the old farmhouse, under `assets/farm/`.

## Boot Shop
Astra redesigned the mobile shop with new garage-sign art in `assets/shop/` and hero cards for the Chevy Ultimate, boot tiers, shield tiers and training. Chevy uses the original square-body truck sprite with new driving effects.
