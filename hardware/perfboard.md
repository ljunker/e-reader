# Perfboard variant

The same KLOTZ, tidied up behind the display and a little smaller.
- **Display:** the Waveshare 4.2" module stays whole: its board, its white PH2.0 socket with the cable that came
  with it, and its four standoffs. It goes in **turned by 180°**, so the socket is at the top.
- **One perfboard:** the FeatherS3[D], the microSD board and the battery sit on it. It lies **between the
  standoffs**, right behind the module.
- **Lid:** screwed to the standoffs, and the tub snaps onto it. No screw bosses and no printed chassis plate any
  more.

|  | Current case ([`cad/`](../cad)) | Perfboard variant ([`cad/perfboard/`](../cad/perfboard)) |
|---|---|---|
| Outside | 93.7 × 119.2 × 17.7 mm | **92.9 × 113.0 × 17.1 mm** |
| Display | module, standoffs, pin header and socket removed | module as it comes, turned by 180° |
| Display connection | wires soldered to the module | the module's own cable in its white socket, Dupont ends cut off |
| Electronics | loose: Feather on a printed plate, SD board on the back shell, two button boards | one perfboard with Feather, SD board and battery; switches in cradles |
| Closing | 4 M2 screws in heat-set inserts | 4 M2.5 screws into the standoffs, snap-on tub |
| Window | centred | centred left to right; 3 mm below the middle top to bottom (the socket needs a margin at the top) |
| Battery | 6 × 50 × 60 mm | 6 × 50 × 60 mm |

Left-handed: the grip, PREV and NEXT are on the left edge seen from the front.

![Front](../docs/img/perfboard-front.png)

## How it sits inside

![Inside, lid off](../docs/img/perfboard-open.png)

![Inside view with all wires](../docs/img/perfboard-layout.svg)

Seen from the back with the lid off (so the grip side is on the **right**):

- **Module:** turned by 180°: its white socket is at the top edge, its flex cable on the narrow side. A standoff
  in each corner.
- **Bottom edge, between the lower standoffs:** the **FeatherS3[D]** (USB-C through the bottom edge) and the
  **microSD board** (slot through the bottom edge). Both sit flat on the perfboard.
- **Beside the Feather:** the **battery**, upright, taped to the perfboard.
- **Grip side:** a 10.4 mm pocket with no module board behind it. The window is centred, so the case is wider
  than the module there. **PREV** and **NEXT** sit in it, low, in cradles on the tub's floor.
- **Top edge:** the white socket with the plug (the 6 mm margin). On its grip side **MENU, OK, BACK**, on its
  narrow side the **power switch**.

The battery sets the depth. The perfboard sits between the standoffs, so the standoffs cost no depth:

![Layer stack](../docs/img/perfboard-stack.svg)

![Exploded](../docs/img/perfboard-exploded.png)

## Wiring

![Perfboard, both sides](../docs/img/perfboard-board.svg)

**The pin map is the one of the main build** ([`firmware/include/pins.h`](../firmware/include/pins.h)). The only
firmware change is the turned picture: build with `pio run -e feathers3d-perfboard` (`-DDISPLAY_TURNED`).

Every wire from outside ends on a **landing pad** (red ring in the diagram):
- **Column 1**, left of the Feather's 12-pin header: BAT+, PREV, NEXT, MENU, OK, EPD BUSY, EPD PWR. A solder
  bridge underneath joins each pad to the Feather pin beside it.
- **Row 20**, just above the Feather: EPD VCC, BACK, EPD CLK, DIN, RST, CS, DC. Enamelled wire underneath runs
  from each pad to its pin on the 16-pin header. Each wire goes left under the Feather to its own column, then
  up, so these never cross.
- **GND rail** on row 22: a bare tinned wire underneath. The GND wires of the display, the buttons and the
  battery end on it.

**Underneath**, enamelled wire (0.2 mm) also runs from the microSD header to the Feather. The SD board's pin
order does not match the Feather's. Six of these wires cross each other: fine for insulated enamelled wire,
and `layout.py` lists them. No wire runs over a pad that is not its own; `layout.py` checks that.

### Cable routes on the component side

| From | Route | To |
|---|---|---|
| Display cable (9 wires) | plugs into the white socket, bends back over it, runs down left of the battery | row 20 (VCC, CLK, DIN, RST, CS, DC), column 1 (BUSY, PWR), GND rail |
| MENU, OK, BACK | from the switches' legs over the module's top edge, then left above the battery | column 1 (MENU, OK), row 20 (BACK), GND rail |
| PREV, NEXT | up the grip pocket, under the battery's overhang, then left above the battery | column 1, GND rail |
| Battery + | from the battery's top-left corner to the power switch's middle leg | |
| Power switch, outer leg | down the channel left of the Feather | BAT+ (column 1, row 5) |
| Battery − | straight down beside the battery | GND rail |

The **channel left of the Feather** (columns 0–1) carries everything that goes to column 1. **Keep the circles
marked "peg" free**: the lid presses there. Stranded wire 0.08 mm² (28–30 AWG).

## Parts

Changes against the [main BOM](BOM.md):

| Part | Qty | Notes |
|---|---|---|
| Waveshare 4.2" e-Paper Module V2 | 1 | as it comes: standoffs, white socket and its cable stay. The 2.54 mm pin header must come off (it is taller than the room behind the module) |
| Perfboard 2.54 mm, FR4, 1.6 mm | 1 | 30 × 31 holes (76.2 × 78.7 mm), from a 100 × 160 mm board; two corner notches |
| Pin header, straight | 28 + 9 pins | pushed through both boards, plastic spacer pulled off; leave out RST, EN, 5V, SCL, SDA, 3V3.2 |
| Tactile switch 3 × 6 mm, 4.3 mm tall, 2 legs, THT | 5 | replace the 6 × 6 mm ones and the two button boards |
| M2.5 × 6 pan-head screws | 4 | into the standoffs (**check the thread** of yours) |
| Enamelled copper wire 0.2 mm, solderable | – | underneath |
| Tinned copper wire 0.5 mm | 4 cm | GND rail |
| Foam pads 2.5 mm | 4–6 | between the module's back and the perfboard |

Not needed any more: heat-set inserts, M2 screws, the two small button boards.

## Build order

1. **Measure** what is marked MEASURE in [`cad/perfboard/params.scad`](../cad/perfboard/params.scad):
   - the standoffs: position from the board's edges, size, thread;
   - the white socket: position along the edge, depth, height, plug length;
   - the SD board's pin order;
   - the 3 × 6 switches.

   Then run `make -C cad/perfboard` (STLs and collision check) and `make -C cad/perfboard png svg`.
2. **Print** the fit test first, then tub, lid and caps ([printing guide](../docs/printing.md#perfboard-variant)). Check that the module fits into the tub and that the lid snaps in.
3. **Perfboard, component side:** Feather and SD board flat on, pins through both boards, soldered from
   underneath. Saw out the two corner notches.
4. **Perfboard, solder side:**
   - Trim the pins to ≤ 0.5 mm.
   - Solder the 7 bridges, the GND rail, then the enamelled wires as in the diagram.
   - Test every connection with the multimeter.
   - **Kapton over the whole side.**
5. **Display cable:** plug it into the white socket, cut it to length, strip the ends and solder them to their
   pads. Flash `feathers3d-perfboard` and try the display on the bench first.
6. **Case:**
   - Caps first: from inside, stem out through the slot, flange against the wall.
   - Then the switches into their cradles in the tub, actuator against the cap, a drop of glue on each. They
     keep the caps in.
   - Solder the switch wires.
   - Put the module in, glass to the front, socket at the top.
   - Add the foam pads, the perfboard between the standoffs, the battery.
7. **Lid:** power switch into its holder, lid on, 4 screws into the standoffs. The lid snaps into the tub. To
   open it, lever at the notch in the bottom edge.

## Not checked yet

- Nothing has been built. Standoff positions, socket size and the module's back parts are estimates.
- The socket's position along the top edge decides where MENU/OK/BACK and the power switch fit. If it sits
  off-centre, move `conn_xc` and the buttons follow the collision check.
- The display cable's bend over the socket (6 mm margin) is estimated from the PH2.0 plug's size.
