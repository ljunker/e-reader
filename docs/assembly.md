# Assembly

Time: about 3–4 hours plus printing.

![The finished reader](img/front.png)

**You need:** the parts from the [bill of materials](../hardware/BOM.md), the printed case ([printing.md](printing.md)),
a soldering iron, flush cutters, a fine saw, calipers and a multimeter.

The 3D pictures and diagrams come straight from the CAD model in [`cad/`](../cad). After changing the model, run
`make -C cad png svg` to redraw them.

## How it is built

- **Display:** the Waveshare 4.2" module stays whole: its board, its white PH2.0 socket with the cable that came
  with it, and its four standoffs. It goes in **turned by 180°**, so the socket is at the top.
- **Perfboard:** two 5 × 7 cm boards (18 × 24 holes). The FeatherS3[D] and most of the microSD board sit on
  board A, the battery on board B beside it. They lie **between the standoffs**, right behind the module.
- **Case:** a tub (front face, window, walls, switch cradles) and a lid. The lid is screwed to the standoffs, and
  the tub snaps onto it. Outside: **92.9 × 113.0 × 17.1 mm**.

Left-handed: the grip, PREV and NEXT are on the left edge seen from the front.

![Inside, lid off](img/open.png)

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

![Layer stack](img/stack.svg)

![Exploded](img/exploded.png)

---

## 1. Breadboard bring-up (before soldering anything permanently)

Wire everything with jumper wires first. The pin names are the same as in [wiring.md](../hardware/wiring.md)
and [`firmware/include/pins.h`](../firmware/include/pins.h). The display's cable still has its Dupont ends, so it
plugs straight into the breadboard.

> ⚠️ Check every pin against the FeatherS3[D] pinout card ([feathers3.io](https://feathers3.io)) before soldering.

**Display:**

![Display to FeatherS3[D] wiring](img/wiring-display.svg)

1. Wire the display to the board as shown above.
2. `cd firmware && pio run -t upload && pio device monitor`
   (if the upload does not find the board: hold BOOT, tap RESET, release BOOT, try again; once the buttons are wired, BACK works as BOOT)
3. Without an SD card you should see **"Storage: No microSD card"** on the display. That proves SPI, `PWR`, `BUSY` and rotation.
   The picture is upright when the module's white socket is at the top.
   - Upside down? Change `DISPLAY_ROTATION_PORTRAIT` in `firmware/include/config.h` (1 ↔ 3).
   - Nothing happens and the log shows "Busy Timeout": check `BUSY` and `PWR` (Rev2.2 needs `PWR` high).

**microSD breakout:**

![microSD breakout to FeatherS3[D] wiring](img/wiring-sd.svg)

4. Add the SD breakout and five switches (one leg to the GPIO, the other to GND), then put a card with
   `/books/*.txt` in it. The library should appear.
   The breakout's DET pin goes to pin 3: without a card the reader says "No microSD card", with an unreadable one "Cannot read the microSD card".

**Power:**

![Battery, slide switch and FeatherS3[D]](img/wiring-power.svg)

5. Plug in the battery. The % in the header comes from the board's MAX17048 fuel gauge; `--%` means the firmware found none (check the serial log).
   A `+` after the percentage means USB-C supplies power (pin 34 senses 5 V).

---

## 2. Measure and print

1. **Measure** what is marked MEASURE in [`cad/params.scad`](../cad/params.scad):
   - the standoffs: position from the board's edges, size, thread;
   - the white socket: position along the edge, depth, height, plug length;
   - the SD board's pin order;
   - the 3 × 6 switches.

   Then run `make -C cad` (STLs and checks) and `make -C cad png svg` (pictures and diagrams).
2. **Print** the fit test first, then tub, lid and caps ([printing.md](printing.md)). Check that the module fits
   into the tub and that the lid snaps in.

---

## 3. Prepare the display module

- Leave the standoffs on and the cable in its white socket.
- Desolder the straight 2.54 mm pin header if fitted: it is taller than the room behind the module.

---

## 4. Perfboard

![Perfboard, both sides](img/perfboard.svg)

The landing pads, the wires underneath and the cable routes are described in
[wiring.md → Perfboard](../hardware/wiring.md#perfboard).

1. **Cut the boards.** Measure one first: if it is not 50 × 70 mm, set `perf_size` in `cad/params.scad` and run
   `make -C cad check svg`.
   - **Board A**, a whole board, long side upright as in the diagram: saw off the strip of pads at the bottom
     short end, 1.3 mm below the first row's centres (that edge goes to the USB-C side). Trim the right long
     edge to 1.1 mm beyond the last column's centres. Saw out the corner notch round the bottom-left standoff
     (two holes of the first column).
   - **Board B**: saw 12 of the 18 columns lengthwise off a second board and file the sawn edge to 1.1 mm beyond
     the centres, so A and B side by side keep the 2.54 mm pitch.
   - **Filler C**: about 17.5 × 13 mm from the rest of the second board (no holes needed).
2. **Component side:** lay A and B side by side, sawn edges together, B's bottom edge about 8 mm higher than A's
   (B's first row level with A's sixth). Feather and SD board flat on, pins through both boards
   (plastic spacer pulled off), soldered from underneath. The SD header goes through A and B and holds them
   together. Leave out the pins RST, EN, 5V, SCL, SDA, 3V3.2. The holes are plated through: use little solder,
   so none rises to the top and lifts the Feather or the SD board.
3. **Solder side:**
   - Trim the pins to ≤ 0.5 mm.
   - Solder the 7 bridges, the GND rail, then the enamelled wires as in the diagram.
   - Test every connection with the multimeter.
   - **Kapton over the whole side.**
4. **Display cable:** plug it into the white socket, cut it to length, strip the ends and solder them to their
   pads. Flash the firmware and try the display on the bench first.

**Check:** the display shows "Storage: No microSD card" with the board on USB.

---

## 5. Case

1. **Caps first:** from inside, tilt each cap and push its stem out through its slot until the flange lies
   against the wall.
2. **Switches:** press a 3 × 6 mm switch into each cradle in the tub, actuator against the cap, with a drop of
   glue. From now on the switch keeps the cap in. The cradles are thin: push the switches in, don't press them down.
3. Solder the switch wires (routes in [wiring.md](../hardware/wiring.md#cable-routes-on-the-component-side)).
4. **Module:** put it in, glass to the front, socket at the top.
5. Add the foam pads on the module's back, boards A and B between the standoffs, filler C above board A
   under the battery's corner, then the battery (double-sided tape on B, A and C). Solder battery − to the GND rail and battery + to the power switch's middle leg.

**Check:** all five caps click and spring back (if one sticks, raise `hole_tol` to 0.3–0.35 mm and reprint the
caps); no wire lies on a circle marked "peg" in the diagram.

---

## 6. Lid

1. Power switch into its holder in the lid, lever through the slot. Solder its outer leg to the BAT+ pad.
2. Lid on, 4 × M2.5 screws into the standoffs. The lid snaps into the tub.
3. To open it again, lever at the notch in the bottom edge.

**Check:** the seam is closed all round, USB-C and the SD slot line up with their openings, a card slides in and
clicks into the socket.

---

## 7. First start

![The finished reader from the front](img/front.png)

Slide the power switch on. The library appears. Long-press NEXT/PREV to jump 10 entries/pages.
After 3 minutes without input the reader sleeps; any button wakes it.

## Not checked yet

- Nothing has been built. Standoff positions, socket size and the module's back parts are estimates.
- The socket's position along the top edge decides where MENU/OK/BACK and the power switch fit. If it sits
  off-centre, move `conn_xc` and the buttons follow the collision check.
- The display cable's bend over the socket (6 mm margin) is estimated from the PH2.0 plug's size.
