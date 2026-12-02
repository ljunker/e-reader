# Printing the case (Bambu Lab A1 mini)

Three parts and a fit test, all from [`cad/`](../cad). The largest, tub and lid, are 92.9 × 113.0 mm and fit the
A1 mini's 180 × 180 mm plate. Ready-made Bambu Studio projects are in `cad/stl/` (`tub.3mf`, `lid.3mf`,
`buttons.3mf`).

## Before the real print
1. Measure the module and your parts, and update everything marked MEASURE in
   [`cad/params.scad`](../cad/params.scad):
   - **The standoffs:** distance of their centres from the board's edges (`so_inset`), size across flats (`so_af`),
     height (`so_h`), thread (`so_screw`). The lid's screw tubes sit on them.
   - **The white socket:** position along the edge (`conn_xc`), size (`conn_w`, `conn_d`, `conn_h`), and the plug's
     length past the board edge (`plug_l`). The plug sets the top margin.
   - **The 3 × 6 switches** (`sw_l`, `sw_w`, `sw_t`).
   - **The microSD board** (`sd_w`, `sd_l`) and the battery (`bat_w`, `bat_l`, `bat_t`).
2. Run `make -C cad`: it exports the STLs to `cad/stl/` and runs the checks. Besides
   collisions, the checks fail if tub or lid falls apart into separate pieces. `printcheck.py` then slices every
   STL into 0.2 mm layers as it lies on the plate. It fails if an area starts in the air, or rests on less than
   half of itself (a tube held only by a thin ring, a flange standing on a small nub). Ordinary overhangs and
   bridges pass.
   - The lid carries an engraved label, `KLOTZ` by default. Change `label` in `cad/lid.scad` (`""` for
     none), or set it for one build: `make -C cad LABEL="Night Reader"` (no apostrophes or quotes in the
     text).
3. Print **`fit_test.stl`** (about 45 min). It is the tub's front face, the walls up to just past the module board,
   the locating ribs and the five switch cradles. Put the module in, glass first, socket at the top:
   - it must slide in without force;
   - the active area must sit centred left to right in the window (3 mm below the middle top to bottom is
     intended);
   - the cradles at the top and in the grip pocket must clear the board's edges.

   The window comes from estimated panel offsets: adjust `active_edge` (in `params.scad`) or `window_margin`
   (in `tub.scad`), then export again.

   ![Fit test: front face, ribs and switch cradles, seen from the back](img/fit-test.png)

## Bambu Studio settings
| Part | Plate | Orientation | Settings |
|---|---|---|---|
| `tub.stl` | **Textured PEI** (matte front) | front face down, as exported | 0.20 mm Standard, 3 walls, 15 % gyroid, no supports. "Ironing" off. |
| `lid.stl` | Textured PEI | outside face down (export is already flipped), screw tubes and pegs up | 0.20 mm Standard, 3 walls, 15 % gyroid, no supports |
| `buttons.stl` | Smooth or textured | flange down | 0.12 mm Fine, 100 % infill (they are tiny), brim off |
| `fit_test.stl` | Any | face down | 0.20 mm Draft |

- **Material:** PETG rather than PLA. The tub snaps onto the lid, and PETG takes that flexing better.
- **Filament use:** about 40 g for tub, lid and caps, plus about 13 g for the fit test.
- **No supports.** The snap groove in the tub's walls and the slots for caps, card and power switch are short
  bridges or overhangs.
- **Snap fit:** if the tub snaps on too hard or too loosely, change `snap_d` in `params.scad` (0.35 mm; smaller is
  easier) and export the lid again. The tub's groove is 0.1 mm deeper than the bumps, so the tub can stay as it is.
- If button caps stick in their slots, raise `hole_tol` to 0.3–0.35 mm.

## Post-processing
- The 4 M2.5 screws go through the lid straight into the module's standoffs: no heat-set inserts.
- **Caps first, then switches.** A cap goes in from inside: tilt it, push its stem out through the slot until the
  flange lies against the wall. The cradles hold only the back half of a switch and leave the room in front of
  the slot free for this. Then press a 3 × 6 mm switch into each cradle, actuator to the cap, with a drop of
  glue: from now on the switch keeps the cap in. The cradles are thin, so push the switches in, don't press them
  down. `make check` makes sure the cradles stay out of the caps' way in.
- Clean the window edge with a deburring tool if there is elephant foot.
