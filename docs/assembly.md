# Assembly

Time: about 2–3 hours plus printing.

![The finished reader](img/front.png)

**You need:** the parts from the [bill of materials](../hardware/BOM.md), the printed case ([printing.md](printing.md)),
a soldering iron, flush cutters, calipers, a multimeter and a heat-set insert tip (or the soldering iron at ~220 °C).

The 3D pictures below come straight from the CAD model and follow `cad/params.scad`
(for example `left_handed`). After changing the model, run `make -C cad steps` to redraw them.
In every picture the part you add in that step is **orange** (printed parts) or shown in its own colour (electronics).
Steps 1–7 of section 4 are seen **from the back**, because the reader is built lying face-down.

---

## 1. Breadboard bring-up (before soldering anything permanently)

Wire everything with jumper wires first. The pin names are the same as in [wiring.md](../hardware/wiring.md)
and [`firmware/include/pins.h`](../firmware/include/pins.h).

> ⚠️ Check every pin against the FeatherS3[D] pinout card ([feathers3.io](https://feathers3.io)) before soldering.

**Display:**

![Display to FeatherS3[D] wiring](img/wiring-display.svg)

1. Wire the display to the board as shown above.
2. `cd firmware && pio run -t upload && pio device monitor`
   (if the upload does not find the board: hold BOOT, tap RESET, release BOOT, try again; once the buttons are wired, BACK works as BOOT)
3. Without an SD card you should see **"Storage: No microSD card"** on the display. That proves SPI, `PWR`, `BUSY` and rotation.
   - Upside down? Change `DISPLAY_ROTATION_PORTRAIT` in `firmware/include/config.h` (1 ↔ 3).
   - Nothing happens and the log shows "Busy Timeout": check `BUSY` and `PWR` (Rev2.2 needs `PWR` high).

**microSD breakout:**

![microSD breakout to FeatherS3[D] wiring](img/wiring-sd.svg)

4. Add the SD breakout and the buttons (section 3), then put a card with `/books/*.txt` in it. The library should appear.
   The breakout's DET pin goes to pin 3: without a card the reader says "No microSD card", with an unreadable one "Cannot read the microSD card".

**Power:**

![Battery, slide switch and FeatherS3[D]](img/wiring-power.svg)

5. Plug in the battery. The % in the header comes from the board's MAX17048 fuel gauge; `--%` means the firmware found none (check the serial log).
   A `+` after the percentage means USB-C supplies power (pin 34 senses 5 V).

---

## 2. Prepare the display module

- Unscrew the four corner standoffs with their screws: the case holds the module by its edges, and the
  6 mm standoffs would not fit behind it.
- Desolder the white side-entry connector and the straight pin header if fitted (both 6 mm tall; the case
  leaves `mod_back_clear` = 2.5 mm behind the board). Solder thin silicone wires directly to the pads in the
  board strip that goes to the **top** of the case.
- Stick 1 mm foam tape on the back of the board where the chassis feet press (near the corners).
  Keep the feet off the flex cable on the grip side.
- Leave the wires about 12 cm long; they leave the board at its top edge and run around the chassis plate
  to the Feather.

---

## 3. Button boards

![Front and side button boards, solder side](img/wiring-buttons.svg)

- **Front:** a strip of perfboard (≈ 44 × 10 mm) with 3 tactile switches 16 mm apart, switches facing the front.
  Seen from the front they read **MENU · OK · BACK** from left to right; from the solder side it is the other way round.
- **Side:** a strip (≈ 55 × 6 mm) with 2 switches, **PREV** upper and **NEXT** lower, at the distance printed by
  `echo(side_btn_y)` in OpenSCAD (default ≈ 24.7 mm). It sits on the grip edge: left with `left_handed = true`
  in `params.scad`, right with `false`. It is held by the back shell, behind the chassis plate, so the case is
  no wider than the display board.
- One common GND wire per board, one signal wire per button. Use two diagonally opposite legs of each switch.

---

## 4. Case

### Step 1 – Heat-set inserts into the bezel

![Step 1: bezel face-down with the four inserts](img/step-1.png)

1. Lay the bezel face-down on a clean, soft cloth.
2. Press the 4 M2 heat-set inserts into the corner bosses (~220 °C for PLA, ~245 °C for PETG), slightly below flush.

**Check:** the inserts sit straight; a screw turns in by hand.

### Step 2 – Button caps

![Step 2: button caps in their holes](img/step-2.png)

1. Drop the 3 round caps into the holes above the window, flange inwards.
   (The 2 oval side caps go into the back shell in step 6.)

**Check:** every cap moves freely. If one sticks, raise `hole_tol` to 0.3–0.35 mm and reprint the caps.

### Step 3 – Front button board

![Step 3: front button board in its slotted posts](img/step-3.png)

1. Slide the front board into the two slotted posts, switches towards the caps. It rests on the two spacers.

**Check:** press each cap — you feel and hear a click, and the cap springs back.

### Step 4 – Display

![Step 4: display face-down onto the ribs](img/step-4.png)

1. Remove the panel's protective film if you like (or leave it on until the end).
2. Lay the display face-down between the ribs, **pads with the wires at the top**, the panel's flex cable on the
   grip side (left seen from the front with `left_handed = true`).
3. Lead its wires out at the top, past the front button board.

**Check:** the active area is centred in the window (the fit test from [printing.md](printing.md) told you this already).

### Step 5 – Chassis, FeatherS3[D] and battery

![Step 5: chassis plate with FeatherS3[D] and battery](img/step-5.png)

1. Screw the FeatherS3[D] onto the chassis standoffs (3 × M2 × 4 self-tapping; the board has holes at both USB-C corners and one at the far end), **USB-C towards the bottom edge**.
2. Put the battery into its pocket, leads towards the board. Kapton tape between battery and anything sharp.
3. Wire everything (sections 1 and 3); the display's and the front board's wires come around the plate's top edge.
4. Place the chassis onto the display: its feet rest on the foam tape, the tongue under the board rests on the front face.

**Check:** no wire lies under a foot or between the plate and the display.

### Step 6 – Back shell: side buttons, microSD and power switch

![Step 6: back shell, inside up, with side buttons, microSD breakout and slide switch](img/step-6.png)

The back shell is shown turned over, inside up.

1. Put the 2 oval caps into the slots on the grip edge, flange inwards, and slide the side board into its posts
   behind them, switches towards the caps, PREV at the top. Wire it to the Feather before the shell goes on.
2. Stick the SD breakout onto its posts (double-sided tape), **card slot towards the bottom edge**, against the back stop.
3. Push the slide switch into its holder at the top edge, lever through the slot.
4. Solder the switch in series with battery + (see the power diagram in section 1).

**Check:** both side caps click and spring back; a card slides in through the slot in the bottom edge and clicks into the socket.

### Step 7 – Close the case

![Step 7: back shell on, four screws](img/step-7.png)

1. Turn the back shell over and put it onto the bezel; the lip goes inside the bezel wall. Tuck in all wires.
2. Fit the 4 × M2 × 8 screws. Tighten gently — the pegs in the back shell press the chassis and the display forward.

**Check:** the seam is closed all round, USB-C and the SD slot line up with their openings.

---

## 5. First start

![The finished reader from the front](img/front.png)

Slide the power switch on. The library appears. Long-press NEXT/PREV to jump 10 entries/pages.
After 3 minutes without input the reader sleeps; any button wakes it.
