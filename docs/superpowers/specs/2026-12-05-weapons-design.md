# Weapons

The van stops selling stat upgrades (boots, gun, ammo) and sells guns instead. Each gun plays differently, so a van visit is a choice and not just a number going up.

## Rules

- **One gun at a time.** You start with the revolver. Buying a gun swaps it in, and your old one is gone.
- **You keep your gun through deaths.** It goes back to the revolver on a game over or a new run (`Game.reset()`).
- **No stat upgrades.** Boots, gun and ammo are removed completely.

## The guns

Every gun fires your round white shot (`bullett.tscn`). Damage is per shot or pellet. As now, a shot's leftover damage carries on through an enemy it kills (see `bullett.gd`). The rifle is the exception: it never stops at enemies.

| Gun | Price | Damage | Fires every | Shots |
|---|---|---|---|---|
| Revolver | – | 1 | 0.35s | 1, where you aim |
| Akimbo .38s | 10 | 1 each | 0.35s | 2: one where you aim, one straight behind you (180°) |
| Ricochet | 12 | 1 | 0.35s | 1, bounces off the first wall it hits |
| Sawed-off | 15 | 1 per pellet | 0.6s | 5 pellets at −30°, −15°, 0°, 15°, 30° |
| Tommy gun | 20 | 1 | 0.1s | 1, turned a random amount up to 8° either way |
| Scoped rifle | 25 | 6 | 0.5s | 1, goes through every enemy in its line |

- **Shot speed:** 350, like now, except the rifle at 900.
- **Akimbo:** the back shot goes the opposite way to where you aim, diagonals included.
- **Ricochet:**
  - it bounces once, mirrored off the wall's surface (a side wall flips left/right, a top or bottom wall flips up/down);
  - the second wall it hits stops it;
  - it can't hit you;
  - it bounces only off what stops shots now (walls, blockers), not off shootover or the gap, which it flies over as before.
- **Sawed-off:** each pellet is gone after 160 (4 tiles).
- **Rifle:** 6 damage to each enemy it passes through, and it stops at the first wall. It was 4 every 0.9s at first, but the user found it weak after playing (2026-12-05). 4 already killed everything but the stiff, so the long wait between shots was the problem.

## Hollow points

The sawed-off power-up becomes **hollow points**:
- it has the same drop weight (5);
- it lasts 12s;
- every shot or pellet does +2 damage, whatever gun you hold;
- with the rifle, that's 8 to each enemy in the line.

Its icon is the three rounds, `ammo.png`, renamed to `hollow_points.png`.

## The van

The van and the dealer on foot work the same way.

- **Two slots, both guns.** There's no life or trench coat slot. Lives and the coat only come from drops now. The third menu slot comes out of `shop.tscn` and `dealer.tscn`, and the two that are left are centred.
- **The offer:** two different guns you're not holding, picked at random when the van or dealer arrives. They stay the same for that visit. The revolver is never offered.
- **Buying:**
  - the gun swaps in straight away;
  - the slot's price changes to SOLD and can't be bought again;
  - if you can't afford it, the price flashes red, as now.

## The HUD

- Your gun's icon sits under the coin count, in the same column as the item box, lives and coins.
- The revolver uses `gun.png`.

## Art

**Your frames: `sprites/player_guns.png`, 80×64.**
- There's one row per gun: akimbo, sawed-off, tommy gun, rifle.
- Each row has 5 frames of 16×16, in the same columns as your top row in `sheet.png`.
- Each frame is your frame with only the hand and gun pixels redrawn:
  - akimbo: a pistol in each hand. The second one points the other way to where you aim: facing right or left, his other arm reaches back behind him with it;
  - sawed-off: a short double barrel;
  - tommy gun: a stubby gun with its drum showing;
  - rifle: a long barrel past the hand.
- The revolver and the ricochet use your frames in `sheet.png`.

**Icons, 16×16 in `sprites/items/`:**
- **New:** `akimbo.png`, `ricochet.png`, `tommy_gun.png`, `rifle.png`.
- **Reused:** `gun.png` is the revolver, and `sawed_off.png` is the sawed-off.
- **Left alone:** `boots.png` stays, unused.

Every new frame and icon is shown to the user before it goes in.

## Code

- **`scripts/guns.gd` (new):**
  - `GUNS`: one row per gun with price, damage, delay, angles, wander, speed, reach, pierce, bounce and its row in `player_guns.png` (none for the revolver and ricochet). Each row only lists what differs from the revolver;
  - `ORDER`: the guns in the table's order, for F10.
- **`game.gd`:**
  - `gun` becomes the gun's name, `"revolver"` after `reset()`;
  - `boots` and `ammo` are removed;
  - in `DROPS`, `sawed_off` becomes `hollow_points`.
- **`Player.gd`:**
  - `shoot()` fires the gun's shots from its row, with +2 damage during hollow points;
  - `fire_delay()` is the gun's delay;
  - `current_speed()` loses the boots;
  - a `show_gun()` puts the gun's frames on the `top` sprite. It's called on `_ready()`, when you buy a gun, and on F10.
- **`bullett.gd`:**
  - takes `speed`, `reach`, `pierce` and `bounce` from the player (`reach`, not `range`, which is a GDScript function);
  - frees itself after `reach`;
  - doesn't stop at enemies with `pierce`;
  - with `bounce`, reflects once off the wall it hit. It finds the surface by casting a ray along its last step against the layer that stops shots.
- **`shop.gd`:**
  - `UPGRADES` and `EXTRAS` are removed;
  - `show_offers()` picks the two guns once;
  - `buy()` swaps `Game.gun`, calls the player's `show_gun()` and marks the slot SOLD;
  - `slots()` returns two.
- **`powerups.gd`:** `sawed_off` becomes `hollow_points` in `DURATIONS`.
- **`hud.tscn` / `hud.gd`:** a gun icon under coins, updated every frame like the item icon.
- **`debug_keys.gd`:** F10 swaps you to the next gun in `ORDER`, only when run from the editor like the other F-keys. F8 is Godot's stop button.

## To check after playing

- **Damage is lower late in the game.** A fully upgraded revolver used to do 4 damage every 0.2s (20 a second). The tommy gun, the strongest here, does about 10. Boss fights may run long, so the Duelist rematch's 100 HP may need lowering.
- **Prices are a first guess.**

## Testing

Headless test scripts, one check each:

- **Each gun:** shot count and directions (akimbo's back shot on a diagonal too), damage, fire delay, and the shot speed.
- **Sawed-off:** pellets are gone after 160.
- **Rifle:** it goes through a line of three enforcers and does 6 to each, then stops at a wall.
- **Ricochet:**
  - it bounces once off a side wall and once off a top wall, the right way;
  - the second wall stops it;
  - it flies over shootover.
- **Tommy gun:** every shot is within 8° of the aim.
- **Hollow points:** +2 for 12s with any gun, then gone.
- **The van:**
  - two different guns, neither the one you hold, never the revolver;
  - buying takes the coins, swaps your gun and shows SOLD;
  - a sold slot can't be bought again;
  - the price flashes when you can't afford it;
  - the same for the dealer on foot.
- **Your gun:** it stays through a death and is the revolver after `Game.reset()`.
- **The HUD:** the icon matches your gun.
- **F10:** cycles through every gun.
