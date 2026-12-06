// The Waveshare 4.2" module stays whole (board, white PH2.0 socket and cable,
// the four 6 mm standoffs), turned by 180° so its socket is at the top. Behind it, between the
// standoffs, perfboard (two 5 × 7 cm boards, cut to three pieces) carries the FeatherS3[D], the
// microSD board and the battery; the lid is screwed to the standoffs and snaps into the tub.
// Window centred left to right.
// All dimensions in mm. Values marked MEASURE are estimates: check them on your parts.
//
// Coordinates as in ../params.scad: z = 0 is the front face, z grows towards the back.
// Seen from the front, +X points LEFT, so high X is the grip side (left hand).
// Seen from the back (lid off), high X is on the right.

$fn = 48;

tol      = 0.20;   // clearance for parts that slide into each other
hole_tol = 0.25;   // extra on holes for button caps
eps      = 0.01;

// ---------- Waveshare 4.2" e-Paper Module V2, turned by 180° ----------
mod_w = 78.5;  mod_h = 103.0;  mod_t = 4.0;      // board; mod_t: glass + tape + board
panel_w = 77.0;  panel_h = 90.1;  panel_t = 1.2;
active_w = 63.6;  active_h = 84.8;
active_edge = 1.5;                               // inactive glass on the panel's narrow side
// Turned by 180°: the panel's wide inactive strip (driver side, flex cable) is now on the
// module's low-X side, the narrow strip on the high-X side.
active_off_x = mod_w - (mod_w - panel_w) / 2 - active_edge - active_w;   // 12.65 from the module's low-X edge
active_off_y = (mod_h - active_h) / 2;
mod_back_clear = 2.5;    // tallest part on the module's back (chips, flex cable's ZIF socket)

// standoffs, one in each corner of the module board. MEASURE: position, size, thread.
so_inset = 3.5;          // centre from the board's edges
so_af    = 5.0;          // hex across flats
so_h     = 6.0;
so_screw = 2.5;          // M2.5
// white PH2.0 socket, 9 pins, side entry, at the module's top edge (after the turn), its
// opening facing outwards. MEASURE: position along the edge, size, plug length.
conn_w = 20.0;  conn_d = 7.0;  conn_h = 6.0;     // socket body: along X, into the board, height
plug_l = 4.5;  plug_h = 4.0;                     // plug sticking out past the board edge
conn_pitch = 2.0;
conn_pins = ["VCC", "GND", "DIN", "CLK", "CS", "DC", "RST", "BUSY", "PWR"];
cable_bend = 1.5;                                // room for the wires to turn back

// ---------- case ----------
wall    = 1.6;
gap     = 0.4;   // around the module board
case_r  = 2.9;   // at most ≈ 3: the module board fills the corners on the narrow side
edge_r  = 1.2;
front_t = 1.6;
lid_t   = 1.2;
top_margin = plug_l + cable_bend;                 // plug and the bend of its wires above the board

mod_x0 = wall + gap;
mod_y0 = wall + gap;
// grip pocket: the same bezel on both sides of the window; no module board behind it
grip_pad = 2 * (mod_x0 + active_off_x) + active_w - (mod_x0 + mod_w + gap + wall);
case_w = mod_x0 + mod_w + gap + grip_pad + wall;  // ≈ 92.9
case_h = mod_y0 + mod_h + gap + top_margin + wall;// ≈ 113
mod_z0 = front_t;                                 // glass against the front face
mod_z1 = front_t + mod_t;                         // back of the module board
win_x0 = mod_x0 + active_off_x;
win_y0 = mod_y0 + active_off_y;
win_cx = win_x0 + active_w / 2;
pocket_x0 = mod_x0 + mod_w + gap;                 // grip pocket: x ∈ [pocket_x0, case_w - wall]

so_pos = [for (sx = [0, 1]) for (sy = [0, 1])
          [mod_x0 + (sx ? mod_w - so_inset : so_inset), mod_y0 + (sy ? mod_h - so_inset : so_inset)]];
so_z1 = mod_z1 + so_h;

conn_xc = mod_x0 + mod_w / 2;
conn_y1 = mod_y0 + mod_h;                         // socket opening flush with the board edge
conn_z  = mod_z1 + conn_h / 2;
function conn_pin_x(i) = conn_xc + (4 - i) * conn_pitch;   // MEASURE: order along the socket

// ---------- perfboard: 5 × 7 cm boards with 18 × 24 holes (2.54 mm, 1.6 mm), between the standoffs ----------
// One hole grid for every piece: hole [c, r] at hole_x(c), hole_y(r); column 0 at the narrow side, row 0 at
// the bottom. Column 0 itself has no board under it any more: the main board starts at column 1.
pitch  = 2.54;
perf_t = 1.6;
perf_holes = [18, 24];                // across × along
perf_size  = [50, 70];                // MEASURE: outline of a whole board
// from the outermost hole's centre to the board's edge (on the long sides; on the short sides, with the pads)
perf_margin = [(perf_size[0] - (perf_holes[0] - 1) * pitch) / 2, (perf_size[1] - (perf_holes[1] - 1) * pitch) / 2];
perf_x0 = 3.92;                       // grid origin: so that the Feather's pins hit the holes
perf_y0 = 3.13;
perf_z0 = mod_z1 + mod_back_clear;    // on foam pads over the module's back
perf_z1 = perf_z0 + perf_t;
seam = 0.2;                           // a sawn edge between two holes stays this far short of the middle
notch_r = so_af / sqrt(3) + 0.5;      // corner notch round the bottom-left standoff
function hole_x(c) = perf_x0 + pitch / 2 + c * pitch;
function hole_y(r) = perf_y0 + pitch / 2 + r * pitch;

// Modules sit flat on the perfboard: header pins through both boards, plastic spacer pulled off.
mod_gap = 0.4;
mods_z0 = perf_z1 + mod_gap;

// ---------- Unexpected Maker FeatherS3[D], lengthwise, USB-C at the bottom edge ----------
feather_w = 22.86;
feather_l = 51.26;
feather_t = 1.6;
usbc_w = 9.4;  usbc_h = 3.4;  usbc_overhang = 1.1;
feather_x0 = hole_x(2) - pitch / 2;           // 12-pin header (BAT … SDA) on column 2, 16-pin on 10
feather_y0 = wall + 0.2 + usbc_overhang;
feather_z0 = mods_z0;
feather_z1 = feather_z0 + feather_t;
usbc_z = feather_z1 + usbc_h / 2;
// mounting holes, from ../params.scad: two at the USB end, one at the far end on the 16-pin side
feather_holes = [[2.54, 2.54], [feather_w - 2.54, 2.54], [feather_w - 2.54, feather_l - 2.54]];
pins16 = ["RST", "3V3", "0", "GND", "17", "18", "14", "12", "6", "5", "SCK", "MO", "MI", "RX", "TX", "3V3.2"];
pins12 = ["BAT", "EN", "5V", "11", "10", "7", "3", "1", "38", "33", "SCL", "SDA"];
f16_col = 10;  f12_col = 2;
function f16_row(i) = i + 2;          // counted from the USB end
function f12_row(i) = i + 5;
// Feather pins not soldered into the perfboard (nothing on them)
f_unused = ["RST", "EN", "5V", "SCL", "SDA", "3V3.2"];

// ---------- microSD breakout (Adafruit 4682), socket up, slot at the bottom edge ----------
sd_w = 25.5;  sd_l = 18.0;  sd_t = 1.6;    // MEASURE
sd_pin_col0 = 12;  sd_pin_row = 6;          // header row along the SD board's top edge
sd_x0 = hole_x(sd_pin_col0) - (sd_w - 8 * pitch) / 2;
sd_y0 = hole_y(sd_pin_row) + pitch / 2 - sd_l;
sd_z0 = mods_z0;
sd_z1 = sd_z0 + sd_t;
sd_sock = [14, 15, 1.9];
sd_slot_w = 14.0;  sd_slot_h = 2.6;
sd_slot_z = sd_z1 + sd_sock[2] / 2;
sd_pins = ["3V", "GND", "CLK", "SO", "SI", "CS", "DET", "D1", "D2"];   // MEASURE: order on your board's silkscreen

// ---------- LiPo, lengthwise beside the Feather, on the perfboard ----------
bat_w = 50;  bat_l = 60;  bat_t = 6;     // 6 × 50 × 60 mm as before, 1500–2000 mAh, with protection circuit
bat_x0 = 34.5;
bat_y0 = sd_y0 + sd_l + 1.1;
bat_z0 = perf_z1;

// ---------- the perfboard pieces: [name, [x0, y0, x1, y1], [first col, last col, first row, last row] or []] ----------
// A: a whole board (columns 1–18, rows 0–23), the pads and holes at the USB end sawn off. Feather, landing pads,
//    GND rail, seven of the nine SD pins.
// B: 12 × 24 holes sawn lengthwise off a second board (columns 19–30, rows 5–28), its sawn edge against A. It
//    carries the battery; its first two columns take the SD board's last two pins (D1, D2), and the SD header,
//    pushed through both boards, keeps A and B on the same grid.
// C: a filler from what is left of the second board, under the battery's corner above A (no holes needed).
perf_a = ["A", [hole_x(1) - perf_margin[0], perf_y0, hole_x(18) + pitch / 2 - seam, hole_y(23) + perf_margin[1]], [1, 18, 0, 23]];
perf_b = ["B", [hole_x(19) - pitch / 2 + seam, hole_y(5) - perf_margin[1], hole_x(30) + perf_margin[0], hole_y(28) + perf_margin[1]], [19, 30, 5, 28]];
perf_c = ["C", [bat_x0, perf_a[1][3] + 2 * seam, perf_a[1][2], bat_y0 + bat_l], []];
perf_pieces = [perf_a, perf_b, perf_c];

// ---------- depth ----------
inner_d = max(bat_z0 + bat_t, usbc_z + usbc_h / 2) + 0.2;
case_d  = inner_d + lid_t;               // ≈ 17.1
split_z = inner_d;                       // tub z ∈ [0, split_z], lid z ∈ [split_z, case_d]

// lid lip with snap bumps, and the matching groove in the tub wall
lip_h = 1.0;  lip_t = 0.8;
snap_d = 0.35;
snap_z = split_z - lip_h / 2;

// ---------- buttons: 3 × 6 mm THT tact switches, lying on their side in cradles on the tub floor ----------
sw_l = 4.3;   // along the actuator, actuator included  (MEASURE)
sw_w = 6.0;   // long side
sw_t = 3.5;   // short side
cap_flange_t = 0.8;
cap_travel   = 0.1;    // gap between a cap's flat back and its switch's actuator
cap_w        = 4.0;    // oval caps: width (Z)
cap_protrude = 0.8;    // how far a cap stands out of the case
cap_rim      = 0.8;    // flange round the oval, behind the wall
cap_len      = cap_flange_t + wall + cap_protrude;
// A cap goes in from inside: it comes from this far inside its place (its stem then clears the
// wall) and slides out through the slot. The switch cradles keep out of that room.
cap_insert   = wall + cap_protrude + 0.3;
side_cap_l   = 12.0;   // PREV / NEXT: length along Y
top_cap_l    = 8.0;    // MENU / OK / BACK: length along X
// The switches sit beside the module board (grip pocket, top margin), so they can sit low.
btn_z = mod_z1 - 0.1;

// PREV / NEXT on the grip edge, in the pocket beside the module, around the window's middle
side_btn_y = [62, 46];                                   // PREV, NEXT
side_sw_x1 = case_w - wall - cap_flange_t - cap_travel;  // actuator tip
side_sw_x0 = side_sw_x1 - sw_l;

// MENU / OK / BACK on the top edge, on the grip side of the socket
top_btn_x = [80, 69, 58];                                // MENU, OK, BACK
top_sw_y1 = case_h - wall - cap_flange_t - cap_travel;
top_sw_y0 = top_sw_y1 - sw_l;

// ---------- power switch (large 1P2T slide switch), top edge, narrow side of the socket ----------
slide_body = [12.7, 8.2, 6.6];   // x (along the edge), y (into the case), z
slide_knob = [4.0, 3.0];
slide_travel = 4.0;
slide_x = 17;
slide_z = mod_z1 + 0.2 + slide_body[2] / 2;   // over the module's top edge
slide_slot_w = slide_knob[0] + slide_travel + 0.6;
slide_slot_h = slide_knob[1] + 0.6;
