# DIY e-reader

A pocket e-reader built around a **Waveshare 4.2" e-Paper Module V2** (400 × 300, black/white + 4 grays),
an **ESP32-S3** (Unexpected Maker FeatherS3[D], 16 MB flash / 8 MB PSRAM), a microSD card and a 3D-printed case.
It reads books in portrait at 300 × 400, sleeps between page turns and runs for weeks on a 1500–2000 mAh LiPo.

![The reader](docs/img/front.png)

| | |
|---|---|
| **Formats** | `.txt`; **EPUB** laid out on the device (bold/italic, headings, pictures, table of contents); **PDF / comics** pre-rendered on your computer with [`xtconvert`](tools/converter) into `.xtp` |
| **Controls** | PREV / NEXT on the grip edge (left, for left hands), MENU / OK / BACK and the power switch on the top edge; long press jumps 10 pages |
| **Getting books on** | microSD card, Wi‑Fi upload page in the browser, USB drive over USB‑C, or straight from an OPDS catalog (Calibre content server, Project Gutenberg …) |
| **Case** | 93 × 113 × 17 mm, parametric OpenSCAD, fits a Bambu A1 mini. The display module goes in as it comes; Feather, microSD board and battery sit on two 5 × 7 cm perfboards behind it |

## Repository
| Folder | What's inside |
|---|---|
| [`hardware/`](hardware) | [Bill of materials](hardware/BOM.md), [wiring and perfboard layout](hardware/wiring.md) |
| [`cad/`](cad) | OpenSCAD case: `params.scad` holds every dimension; `make` exports STLs and runs the collision and print checks, `layout.py` draws the wiring diagrams |
| [`firmware/`](firmware) | PlatformIO project (Arduino on ESP32-S3) |
| [`tools/converter/`](tools/converter) | `xtconvert`: PDF / CBZ / images → `.xtp` |
| [`docs/`](docs) | [Assembly](docs/assembly.md), [printing](docs/printing.md) |

## Quick start
1. Buy the parts in the [BOM](hardware/BOM.md) and wire them per [wiring.md](hardware/wiring.md) (breadboard first).
2. Flash the firmware:
   ```bash
   cd firmware && pio run -t upload
   ```
3. Format a microSD card as FAT32, make a `books/` folder and copy `.epub` and `.txt` files and converted PDFs into it:
   ```bash
   cd tools/converter && uv run xtconvert ~/Downloads/paper.pdf --mode width -o /Volumes/SD/books/
   ```
4. Measure your display module and parts, set the values marked MEASURE in `cad/params.scad`, print the fit test, then the case ([printing.md](docs/printing.md)).
5. Build the perfboard and assemble ([assembly.md](docs/assembly.md)).

## Development
```bash
cd firmware && pio test -e native          # panel model, layout, EPUB, zip, image and .xtp unit tests on your computer
cd tools/converter && uv run pytest        # converter tests
make -C cad                                # STLs + collision and print checks (needs OpenSCAD 2024+)
make -C cad png svg                        # pictures and wiring diagrams for docs/
```

## Simulator
Try the firmware in the browser, without hardware:
```bash
brew install emscripten                 # once (or https://emscripten.org)
cd firmware && pio run -e sim -t serve  # then open http://localhost:8000/
```
`env:sim` compiles everything in `src/` unchanged, with the real GxEPD2, Adafruit GFX and U8g2 libraries
and String/FS from the arduino-esp32 core, to WebAssembly. Only the hardware underneath is simulated (`firmware/sim/`):
- **Display:** an SSD1683 model (`lib/epdsim`) receives GxEPD2's SPI commands and the reader's 4-gray refresh. It holds
  BUSY for the real refresh time and shows full refreshes flashing, like the panel does. "Instant refresh" skips the wait.
- **Buttons:** click the caps or use the keys ← PREV, → NEXT, M MENU, Enter OK, Esc BACK. Holding a button gives a
  long press.
- **microSD and NVS:** kept in the browser's IndexedDB. On first start the card gets the test EPUBs, a short TXT and a
  `wifi.txt`. The side panel lists, adds, downloads and deletes files.
- **Deep sleep:** "Skip 3 min" runs out the idle timer. The panel keeps its picture, and a button reboots the
  firmware with its RTC memory, as on the chip. "Reset" is a cold start.
- **USB-C:** set the cable to Unplugged, Computer or Charger. While the drive is on, the file panel is the computer's
  view, and "Eject" ejects it.
- **Wi‑Fi:** the firmware's own upload page appears in the side panel. A service worker passes its requests to the
  firmware's web server.
- **Online library:** the card gets an `opds.txt` for a demo catalog of the sample books that `serve.py` serves,
  behind Digest login like Calibre (user and password `demo`). The firmware's HTTP requests go through
  `serve.py`'s `/proxy`, so real catalogs (your Calibre server, Gutenberg) work too. "Edit opds.txt" changes the list.
- **Battery:** a simulated MAX17048 on I2C, set with the slider.

Not simulated: light sleep between page turns (a short pause instead), radio, real USB/sector access, RAM/PSRAM limits and the speed of the ESP32-S3 (EPUB conversion is
much faster in the browser).

## EPUB on the device
The first time a book is opened, the reader converts it once into cache files in `/.reader/` on the card
(this takes a few seconds to about a minute with many pictures; the panel shows the progress).
After that, opening, turning pages and changing the font size are as fast as with `.txt` files.
MENU → **Contents** jumps to a chapter.

**Hyphenation:** copy the [`sdcard/hyph/`](sdcard/hyph) folder to the top of the card (`/hyph/de.hyp`, `/hyph/en.hyp`).
Long words are then broken at line ends, so justified lines get even gaps. The language comes from the EPUB's
`dc:language`; for TXT files and EPUBs without it the reader guesses German or English from the text. Other
languages and a card without `/hyph/` still break after hyphens already in a word ("E-Mail-Adresse").
MENU → **Hyphenation** switches it off. Built with `xtconvert hyph` from the hyph-utf8 patterns in
`tools/converter/patterns/`. Updating to this firmware converts each EPUB once more on first open.

**Fonts:** copy the [`sdcard/fonts/`](sdcard/fonts) folder to the top of the card (`/fonts/literata.xff`).
Books are then set in Literata (regular, bold, italic, bold italic) with true quotes and dashes; menus always use the
built-in Inter, which also stands in for books when the card has no fonts. MENU → **Font** switches between the
families in `/fonts/`. Your own TTF/OTF fonts: `xtconvert font` ([tools/converter](tools/converter#fonts)).

Supported: EPUB 2 and 3, chapters in reading order, headings, bold and italic, alignment, blockquotes,
lists, line breaks, page breaks from CSS, JPEG (baseline) and PNG pictures dithered to the panel,
and the table of contents from the nav document or the NCX.
Not supported: DRM-protected books (the reader says so), GIF/SVG and progressive JPEG pictures (left out),
characters outside Latin-1 and the usual punctuation (shown as the nearest Latin letter or `?`), footnote pop-ups.

## Wi‑Fi upload & USB drive
**Wi‑Fi:** put a `wifi.txt` in the top folder of the card, one network per line:
```
# SSID = password   (lines starting with # are ignored)
Zuhause = geheim123
Büro WLAN = pass=word
Gartenhaus =
```
The line is split at the first `=`, so the password may contain `=` or `#`; leave it empty for an open network.
MENU → **Wi‑Fi upload** joins the strongest of these networks and shows the address.
Open `http://ereader.local/` (or the IP shown) in a browser on the same network to upload, replace or delete books;
the screen counts the files that arrive. BACK switches Wi‑Fi off, and so do 10 minutes without a request.

**USB:** plug the reader into a computer with the USB‑C cable. It asks whether to show the card as a USB drive
(OK) or to keep reading (BACK); MENU → **USB drive** offers it again. Copy books into `books/`, eject the drive,
and the reader returns to the library. A charger alone never triggers the question.

The firmware uses its own partition table (`firmware/partitions-16MB.csv`: two 4 MB app slots, TinyUF2, FAT); the first
`pio run -t upload` after updating rewrites it. Saved reading positions stay.

## Online library (OPDS / Calibre)
Browse an OPDS catalog on the reader and download books straight into `books/`. Put an `opds.txt` next to
`wifi.txt` in the top folder of the card, one catalog per line:
```
# Name = URL   (user and password go into the URL; add "insecure" for a self-signed HTTPS server)
Calibre = http://leser:geheim@192.168.1.10:8080/opds
Project Gutenberg = https://www.gutenberg.org/ebooks.opds/
```
MENU → **Online library** joins the Wi‑Fi from `wifi.txt` and opens the catalog (with several, it asks which).
PREV/NEXT move, OK opens a folder or a book, BACK goes up a level and, at the top, switches Wi‑Fi off; MENU
leaves straight away. A book shows its author, size and description; OK downloads it as
`books/<Title> - <Author>.epub` (or `.txt`), and OK again opens it. "More …" at the end of a list loads the next
page. Ten minutes without a button switch Wi‑Fi off.

**Calibre:** start the content server (Preferences → Sharing over the net, or
`calibre-server --listen-on 0.0.0.0 ~/Calibre\ Library`); the catalog is at `http://<computer>:8080/opds`.
With "Require username and password" on, put them into the URL as above (percent-encode `@`, `:` and `/` in
them). Both of Calibre's login methods work (Digest over HTTP, Basic over HTTPS). The reader sends them only to the
catalog's own server, and only after it asks.

Works with OPDS 1.x (Atom) catalogs; EPUB is taken first, then plain text. Books offered only as MOBI, PDF or
AZW are listed but cannot be downloaded. No search (there is no keyboard), and OPDS 2 (JSON) catalogs are not supported.

## Status / roadmap
- [x] Hardware design, wiring, BOM
- [x] Parametric case with collision and print checks; display module as it comes, electronics on two 5 × 7 cm perfboards
- [x] PDF/comic converter and `.xtp` format
- [x] Firmware: display, buttons, SD, deep sleep + wake on any button, library, TXT reader with justified text and cached pagination, `.xtp` viewer, font sizes, saved positions
- [ ] Bring-up on real hardware (FeatherS3[D] pin check, Rev2.2 `PWR` pin, rotation, fuel gauge, card detect polarity)
- [x] Fonts generated from TTFs (`xtconvert font`, loaded from the card), shown in black and white
- [x] Hyphenation (Liang patterns, German and English)
- [x] EPUB (unzip, OPF/spine, XHTML + CSS subset, images, table of contents)
- [x] True 4-gray refresh for `.xtp` pages and the sleep-screen cover (about 5.5 s per refresh)
- [x] Wi‑Fi upload page, USB mass storage
- [x] Online library: OPDS catalogs (Calibre content server) over HTTP and HTTPS
- [ ] Optional KiCad carrier PCB (draft in tag `carrier-pcb-draft`)
