# Bill of materials

Prices are rough (EUR, late 2026) and only for orientation.

| # | Part | Qty | Notes | ~€ |
|---|------|-----|-------|----|
| 1 | Waveshare 4.2" e-Paper Module V2 (Rev2.2) | 1 | Already owned. 400×300, SSD1683, B/W + 4 gray, SPI. **As it comes:** its four standoffs, the white PH2.0 socket and the cable that came with it stay. Only the 2.54 mm pin header must come off (it is taller than the room behind the module). | – |
| 2 | **Unexpected Maker FeatherS3[D]** (FS3D-01) | 1 | 16 MB flash, 8 MB QSPI PSRAM, LiPo charger, MAX17048 fuel gauge, 5 V sense, native USB. E.g. Tinytronics (NL), ~21 €. Take the [D], the older FeatherS3 is end of life. | 21 |
| 3 | Adafruit microSD breakout, 3 V only (product 4682) | 1 | Supports SDIO 4-bit (needed for fast USB mass storage) | 4 |
| 4 | microSD card, 4–32 GB, FAT32 | 1 | exFAT also works if FatFs exFAT is enabled | 5 |
| 5 | LiPo, flat, 1500–2000 mAh, ≤ 6 × 50 × 60 mm | 1 | Must have a protection circuit. Its leads are soldered to the perfboard, so the plug can go. | 10 |
| 6 | Perfboard 5 × 7 cm, 18 × 24 holes (2.54 mm), FR4 1.6 mm, double-sided | 2 | Board A: one whole board, trimmed on two edges, one corner notch. Board B (12 × 24 holes) and a filler from the second. Measure yours: `perf_size` in `cad/params.scad` | 1 |
| 7 | Pin header, straight | 28 + 9 pins | pushed through both boards, plastic spacer pulled off; leave out RST, EN, 5V, SCL, SDA, 3V3.2 | 0.5 |
| 8 | Tactile switch 3 × 6 mm, 4.3 mm tall, 2 legs, THT | 5 | PREV, NEXT, MENU, OK, BACK; they sit in cradles in the case | 1 |
| 9 | Slide switch 1P2T (SPDT), body 12.7 × 6.6 mm, 5 mm lever (common 30-pack, e.g. SS12F15 style) | 1 | In series with battery + → hard off. Measure body and lever, set `slide_body` / `slide_knob` in `cad/params.scad`. Cut the pins to ≈ 2.5 mm. | 0.5 |
| 10 | M2.5 × 6 pan-head screws | 4 | through the lid into the module's standoffs (**check the thread** of yours) | 1 |
| 11 | Silicone wire 28–30 AWG (0.08 mm²), several colours | – | buttons, battery, power switch | 3 |
| 12 | Enamelled copper wire 0.2 mm, solderable | – | under the perfboard | 2 |
| 13 | Tinned copper wire 0.5 mm | 4 cm | GND rail under the perfboard | – |
| 14 | Foam pads 2.5 mm | 4–6 | between the module's back and the perfboard | 1 |
| 15 | Kapton tape | – | over the perfboard's solder side | – |
| 16 | Double-sided tape, thin | – | holds the battery on the perfboard | – |
| 17 | Filament: PETG, ~40 g (+ ~13 g for the fit test) | – | Black/dark grey looks best around e-paper. PETG takes the snap fit better than PLA. | 2 |

**Total:** about €52 plus the display you already have.

## Tools
Soldering iron, flush cutters, a fine saw and a file (to cut the perfboard), calipers (needed — measure the
display module before printing), multimeter, 3D printer.

## Alternatives
- **Board:** The Adafruit ESP32-S3 Feather 4 MB / 2 MB PSRAM (5477) has the same footprint; it was used until the FeatherS3[D] (see git history for its pin map). With 4 MB flash there is no room for Wi-Fi OTA, and 2 MB PSRAM limits picture sizes. The Espressif ESP32-S3-DevKitC-1 does not fit: no LiPo charger, and on the N16R8 module the octal PSRAM takes IO35–37. Seeed XIAO ESP32-S3 has too few pins for SDIO + 5 buttons + display.
- **SD in SPI mode:** possible with any microSD breakout and frees two pins (e.g. for card detect), but USB mass storage drops to ~0.5 MB/s, and the firmware only does SDIO so far.
- **The earlier case** (module stripped of standoffs and socket, wires soldered to it, printed chassis plate, two button boards, heat-set inserts) is in the git tag `classic-case`.
