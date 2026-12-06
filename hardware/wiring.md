# Wiring

All pin numbers live in [`firmware/include/pins.h`](../firmware/include/pins.h) — change them there, not in code.
The board is the **Unexpected Maker FeatherS3[D]** (16 MB flash, 8 MB PSRAM).
"Board pin" below is the label printed on the board, the GPIO number is in brackets.

> ⚠️ Check every pin against the [FeatherS3[D] pinout card](https://feathers3.io) before soldering.
> On the board itself: SDA (IO8) / SCL (IO9) go to the MAX17048 fuel gauge, IO34 senses 5 V on USB-C,
> IO39 switches LDO2 (RGB LED, second STEMMA QT), IO13 drives the blue LED, IO41 the antenna switch,
> IO4 reads the ambient light sensor. None of these are on the header except SDA/SCL.

The board breaks out 21 GPIOs; SDA and SCL are shared with the fuel gauge, so 19 are left for the
19 signals below. Buttons and card detect sit on RTC GPIOs (IO0–IO21), so any button wakes the reader
from deep sleep. The octal-PSRAM pins of other S3 modules (IO33–IO37) are free on this board.

## Display (Waveshare 4.2" V2, the module's own 9-wire cable)

The cable stays in the module's white PH2.0 socket. On the breadboard its Dupont ends plug straight in; for the
case they are cut off and the wires soldered to the perfboard (see [Perfboard](#perfboard) below).

| Display pin | Board pin | Notes |
|---|---|---|
| VCC | 3V3 | Module accepts 3.3 V or 5 V; use 3.3 V |
| GND | GND | |
| DIN | MO (IO35) | SPI2 |
| CLK | SCK (IO36) | SPI2 |
| CS  | RX (IO44) | Serial goes over native USB, the UART pins are free |
| DC  | TX (IO43) | The ROM boot log toggles it while CS is high; harmless |
| RST | MI (IO37) | MISO is not needed, the display is write-only |
| BUSY | 38 (IO38) | input, high = busy on SSD1683 |
| PWR | 33 (IO33) | Rev2.2 only. High = module powered. Driven low and held before deep sleep. If your header has no PWR pin, leave 33 unconnected. |

## microSD (Adafruit 4682, SDIO 4-bit)

| Breakout | Board pin |
|---|---|
| 3V | 3V3 |
| GND | GND |
| CLK | 17 (IO17) |
| SI / CMD | 18 (IO18) |
| SO / DAT0 | 14 (IO14) |
| DAT1 | 12 (IO12) |
| DAT2 | 6 (IO6) |
| CS / DAT3 | 5 (IO5) |
| DET (card detect) | 3 (IO3) — high with a card, so the reader can tell "no card" from a broken one |

The six SDIO pins are next to each other on the 16-pin header (17 … 5).

## Buttons (active low, internal pull-ups, all RTC GPIOs → can wake from deep sleep)

| Button | Board pin | Position on case |
|---|---|---|
| PREV | 11 (IO11) | grip side (left seen from the front), upper |
| NEXT | 10 (IO10) | grip side, lower |
| MENU | 7 (IO7) | top edge, 1st from the grip side |
| OK   | 1 (IO1) | top edge, 2nd (middle) |
| BACK | 0 (IO0) | top edge, 3rd, next to the display's socket (the power switch is on the socket's other side) |

Each switch: one leg to its GPIO, the other to GND. No external resistors needed.
IO0 is also the board's BOOT button: holding **BACK while pressing RESET** starts the ROM bootloader,
so the firmware can be flashed with the case closed even if the app does not start.

## Power

```
LiPo + ──[slide switch]── board BAT pin (perfboard: BAT+ landing pad)
LiPo − ─────────────────── GND (perfboard: GND rail)
USB-C on the board charges the battery and is the USB mass-storage port.
```

On the breadboard the battery can go into the board's JST connector instead. **Check polarity** first: JST
plugs exist with both.

The charge comes from the on-board **MAX17048** fuel gauge over I2C. It sits on LDO1, which stays on in
deep sleep, so it keeps counting while the reader sleeps. IO34 is high while USB-C supplies 5 V
(computer or charger); the reader shows a `+` after the battery percentage then.

Between page turns the ESP32-S3 sits in **light sleep**: any button (low level) or 5 V on IO34 (high level)
wakes it in well under a millisecond, with RAM, PSRAM and open files intact. It stays awake while a button is
held, a page ahead is still being drawn, Wi-Fi or the USB drive is on, or USB-C supplies power. After 3 minutes
without a button it goes into deep sleep as before.

## Diagram

```
                  ┌────── FeatherS3[D] (USB-C at the top) ──────┐
                  ┤RST                                          │
  Display VCC ────┤3V3                                          │
         BACK ─┤├─┤0                                            │
  Display GND ────┤GND                                       BAT├── (JST via slide switch)
       SD CLK ────┤17                                         EN│
       SD CMD ────┤18                                         5V│
      SD DAT0 ────┤14                                         11├──┤├── PREV
      SD DAT1 ────┤12                                         10├──┤├── NEXT
      SD DAT2 ────┤6                                           7├──┤├── MENU
      SD DAT3 ────┤5                                           3├──── SD DET
  Display CLK ────┤SCK (36)                                    1├──┤├── OK
  Display DIN ────┤MO  (35)                                   38├──── Display BUSY
  Display RST ────┤MI  (37)                                   33├──── Display PWR
  Display CS  ────┤RX  (44)                     fuel gauge   SCL│
  Display DC  ────┤TX  (43)                     fuel gauge   SDA│
                  ┤3V3.2 (LDO2, unused)                         │
                  └─────────────────────────────────────────────┘
```

## Perfboard

In the case, the FeatherS3[D], the microSD board and the battery sit on perfboard right behind the display
module, between its standoffs: two 5 × 7 cm boards with 18 × 24 holes. **Board A** (columns 1–18) carries the
Feather, the landing pads, the GND rail and seven of the nine microSD pins. **Board B** (columns 19–30), sawn off
a second board, lies against it and carries the battery; its first two columns take the SD header's last two
pins (D1, D2). The SD header goes through both boards and keeps them on one grid. A small filler (**C**) from the
rest of the second board fills the gap under the battery's corner above board A. The diagrams are drawn by `make -C cad svg` from the same numbers as the CAD model
(`cad/wiring.scad`).

![Inside view with all wires](../docs/img/layout.svg)

![Perfboard, both sides](../docs/img/perfboard.svg)

Every wire from outside ends on a **landing pad** (red ring in the diagram):
- **Column 1**, left of the Feather's 12-pin header: BAT+, PREV, NEXT, MENU, OK, EPD BUSY, EPD PWR. A solder
  bridge underneath joins each pad to the Feather pin beside it.
- **Row 20**, just above the Feather: EPD VCC, BACK, EPD CLK, DIN, RST, CS, DC. Enamelled wire underneath runs
  from each pad to its pin on the 16-pin header. Each wire goes left under the Feather to its own column, then
  up, so these never cross.
- **GND rail** on row 22: a bare tinned wire underneath. The GND wires of the display, the buttons and the
  battery end on it.

**Underneath**, enamelled wire (0.2 mm) also runs from the microSD header to the Feather. The SD board's pin
order does not match the Feather's, and SD DET runs under the Feather to pin 3. The wires cross in twelve places
(six of them on the DET wire): fine for insulated enamelled wire, and `cad/layout.py` lists them. D1 and D2
cross the seam from board B to board A. No wire runs over a pad that is not its own; `layout.py` checks that.

### Cable routes on the component side

| From | Route | To |
|---|---|---|
| Display cable (9 wires) | plugs into the white socket, bends back over it, runs down left of the battery | row 20 (VCC, CLK, DIN, RST, CS, DC), column 1 (BUSY, PWR), GND rail |
| MENU, OK, BACK | from the switches' legs over the module's top edge, then left above the battery | column 1 (MENU, OK), row 20 (BACK), GND rail |
| PREV, NEXT | up the grip pocket, under the edge of board B, then left above the battery | column 1, GND rail |
| Battery + | from the battery's top-left corner to the power switch's middle leg | |
| Power switch, outer leg | down the channel left of the Feather | BAT+ (column 1, row 5) |
| Battery − | straight down beside the battery | GND rail |

The GND wires of the buttons and battery − run **between two columns**, beside the display wires that come
down to row 20, and turn into their hole in the GND rail only at the end (columns 8, 9, 11).

The **channel left of the Feather** (board A's left margin and column 1) carries everything that goes to column 1. **Keep the circles
marked "peg" free**: the lid presses there. Stranded wire 0.08 mm² (28–30 AWG).
