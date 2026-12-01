// =====================================================================
//  E-reader case: every dimension in one place.
//  Coordinates (portrait, looking at the BACK of the reader, the way it lies
//  face-down on the bench during assembly):
//    X → right, Y → up (0 = bottom edge), Z → towards you (0 = front face).
//  Seen from the screen side, X therefore points to the LEFT.
//  All values in mm.
//
//  !!! MEASURE YOUR DISPLAY MODULE WITH CALIPERS AND FIX THE "disp_*" VALUES !!!
//  Defaults come from Waveshare's drawing (driver board 103.0 × 78.5,
//  raw panel 90.1 × 77.0 × 1.18, active area 84.8 × 63.6) and from photos of
//  the module (offsets estimated, ± 1–2 mm): print fit_test.stl first.
// =====================================================================

$fn = 48;

// ---------- printer ----------
tol        = 0.20;   // clearance for parts that slide into each other
hole_tol   = 0.25;   // extra on holes for button caps

// ---------- display module (portrait orientation) ----------
mod_w        = 78.5;  // board width  (landscape height)
mod_h        = 103.0; // board height (landscape width)
mod_pcb_t    = 1.6;
panel_w      = 77.0;
panel_h      = 90.1;
panel_t      = 1.2;
mod_t        = 4.0;   // panel + tape + board, measured on the module
panel_tape   = mod_t - panel_t - mod_pcb_t;   // adhesive layer between panel and board
// Panel position on the board, from the board's bottom-left corner (seen from
// the back). The board sticks out ~6.5 mm past the glass at the top and the
// bottom; the pin pads are in the top strip, the side-entry connector in the
// bottom one. The panel's wide inactive strip (~12 mm, where its flex cable
// leaves and folds to the back) is on the long side at high X, the grip side.
panel_off_x  = (mod_w - panel_w) / 2;
panel_off_y  = (mod_h - panel_h) / 2;
// Active (visible pixel) area, from the board's bottom-left corner.
active_w     = 63.6;
active_h     = 84.8;
active_edge  = 1.5;   // inactive glass on the narrow long side (low X); estimated
active_off_x = panel_off_x + active_edge;
active_off_y = panel_off_y + (panel_h - active_h) / 2;
// Height of the tallest part on the back of the display board (chips, the
// flex cable's ZIF socket). The 6 mm side-entry connector, the pin header and
// the four 6 mm corner standoffs (with their screws) must come off.
mod_back_clear = 2.5;

window_margin = 0.6;  // extra opening around the active area
window_chamfer = 1.2; // 45° chamfer on the front edge of the window

// ---------- handedness ----------
// true: grip and PREV/NEXT on the LEFT edge (seen from the screen), for holding
// the reader in the left hand. The layout below is written for this version
// (grip at high X = left from the front); false mirrors everything at
// X = case_w / 2 (see handed() in common.scad), only the engraved label is kept
// readable. The firmware needs no change: PREV stays the upper side button,
// NEXT the lower one.
left_handed = true;

// ---------- label engraved on the back ----------
// Any text; "" for none. Also settable at build time: make LABEL="My reader".
// Keep it short enough to fit the back (≈ 90 mm wide at size 7).
label       = "KLOTZ";
label_size  = 7;      // cap height in mm
label_font  = "Liberation Sans";
label_depth = 0.4;    // engraving depth

// ---------- case ----------
wall         = 2.0;   // side wall
front_t      = 1.6;   // front face thickness
back_t       = 1.6;   // back face thickness
gap          = 0.4;   // gap around the display module
bottom_margin = 5.7;  // space below the display: the bottom screw bosses (wall + bottom_margin ≥ screw_inset + boss_d / 2 + 0.2)
// space above the display: as much as below, so the window sits in the middle vertically too.
// At least ≈ 5.3: the top button board and its ribs must stay clear of the battery pocket.
top_margin   = bottom_margin;
spine        = 0;     // extra width on the grip side; 0: the side buttons sit behind the display
// extra width on the narrow side (low X, right from the front), so the window sits in the
// middle: the panel's wide inactive strip already gives the grip side a broad bezel
narrow_pad   = max(0, mod_w + spine - 2 * active_off_x - active_w);
case_r       = 6;     // corner radius (plan view)
edge_r       = 1.2;   // rounding of the front edge

case_w = wall + narrow_pad + gap + mod_w + gap + spine + wall;
case_h = wall + bottom_margin + gap + mod_h + gap + top_margin + wall;
case_d = 17.7;

split_z = 7.8;        // bezel is z ∈ [0, split_z], back shell is z ∈ [split_z, case_d]
lip_h   = 2.0;        // alignment lip of the back shell reaching into the bezel
lip_t   = 1.0;

// display module position (bottom-left of the board)
mod_x0 = wall + narrow_pad + gap;
mod_y0 = wall + bottom_margin + gap;
mod_z0 = front_t + panel_t + panel_tape;   // front of the display board
mod_z1 = mod_z0 + mod_pcb_t;         // back of the display board

// ---------- screws (M2 + heat-set inserts in the bezel) ----------
insert_d    = 3.2;
insert_l    = 4.0;
boss_d      = 6.0;
screw_d     = 2.3;
screw_head_d = 4.2;
screw_head_h = 1.4;
screw_inset = wall + boss_d / 2 - 0.5;
screw_pos = [
    [screw_inset,           screw_inset],
    [case_w - screw_inset,  screw_inset],
    [screw_inset,           case_h - screw_inset],
    [case_w - screw_inset,  case_h - screw_inset],
];

// ---------- buttons ----------
sw_body     = 6.0;   // 6×6 tactile switch
sw_h        = 5.0;   // total height incl. actuator
perf_t      = 1.6;
cap_flange_t = 1.0;
cap_travel  = 0.3;   // pre-load gap between cap and switch

// MENU / OK / BACK on the top edge, centred over the window, next to the power
// switch (switches face +Y). Like the side buttons they sit in the back shell, on a
// board hanging from the back face, at the same depth (side_btn_z).
// Left to right seen from the screen: power switch, MENU, OK, BACK (X points left
// from the front). The right-handed (mirrored) case swaps them; wire by position, see wiring.md.
top_btn_pitch = 14;
top_cap_l   = 9.0;   // oval caps: length (X) × side_cap_w (Z)
top_btn_cx  = mod_x0 + active_off_x + active_w / 2;
top_btn_x   = [top_btn_cx + top_btn_pitch, top_btn_cx, top_btn_cx - top_btn_pitch];   // MENU, OK, BACK
tbb_y1 = case_h - wall - cap_flange_t - cap_travel - sw_h;   // front of the top board
tbb_w  = 2 * top_btn_pitch + 12;                             // board length along X

// side page-turn buttons on the grip edge at high X (switches face +X).
// They sit behind the chassis plate, held by the back shell, so the case is no
// wider than the display board.
side_btn_y   = [mod_y0 + 0.62 * mod_h, mod_y0 + 0.38 * mod_h];  // PREV, NEXT
side_cap_w   = 5.0;   // oval caps: width (Z) × length (Y)
side_cap_l   = 14.0;
side_flange  = 0.6;   // flange around the oval cap (Z), 2 mm along Y
sbb_x1 = case_w - wall - cap_flange_t - cap_travel - sw_h;   // front of the side board
sbb_h  = 0.38 * mod_h + 16;   // board length along Y

// ---------- chassis plate (sits behind the display) ----------
plate_t   = 1.5;
plate_z0  = mod_z1 + mod_back_clear;
plate_z1  = plate_z0 + plate_t;

// side board, between the chassis plate and the back
sbb_z0 = plate_z1 + 0.4;
sbb_z1 = case_d - back_t - 0.2;
side_btn_z = (plate_z1 + case_d - back_t) / 2;

// ---------- electronics ----------
// Unexpected Maker FeatherS3[D], from UM's STEP model (series_d/3d models):
// 51.3 mm long (52.3 mm with the USB-C receptacle), 2.5 mm holes 2.54 mm in
// at both USB-end corners, one more at the far end on the side of the
// 16-pin header (RST … TX), which faces +x with the components up.
feather_w = 22.86;
feather_l = 51.26;
feather_t = 1.6;
feather_holes = [[2.54, 2.54], [feather_w - 2.54, 2.54], [feather_w - 2.54, feather_l - 2.54]];
feather_standoff_h = 1.5;
feather_x0 = mod_x0 + 1;          // over the display, where the chassis plate is
feather_y0 = wall + tol;          // USB-C at the bottom edge
feather_z0 = plate_z1 + feather_standoff_h;   // underside of the Feather PCB
usbc_w = 9.4;  usbc_h = 3.4;      // receptacle on top of the Feather, centred on its short edge
usbc_overhang = 1.1;              // how far the receptacle sticks out past the board edge
usbc_z = feather_z0 + feather_t + usbc_h / 2;

// Adafruit 4682 microSD breakout (measure!). Mounted upside-down on standoffs
// of the back shell, socket facing the front, above the front button board.
sd_w = 25.5;  sd_l = 18.0;  sd_t = 1.6;
sd_standoff_h = 1.0;
sd_x0 = case_w - screw_inset - boss_d / 2 - 0.5 - sd_w;   // next to the bottom screw tube on the grip side
sd_y0 = wall + tol;                // card slot at the bottom edge
sd_z1 = case_d - back_t - sd_standoff_h;   // back of the SD PCB
sd_z0 = sd_z1 - sd_t;                      // front of the SD PCB (socket side)
sd_slot_w = 14.0;  sd_slot_h = 2.6;
sd_slot_z = sd_z0 - 1.0;

// LiPo, lying crosswise: lengthwise it would reach under the front button board
bat_w = 60;  bat_l = 50;  bat_t = 6;
bat_x0 = mod_x0 + (mod_w - bat_w) / 2 - 1.25;   // clear of the side board's posts
bat_y0 = feather_y0 + feather_l + 2;   // above the Feather

// slide switch on the TOP edge (bottom edge is full: USB-C, microSD).
// Large 1P2T switch (see BOM): body 12.7 × 6.6 mm, about 8.2 mm tall
// without the 5 mm lever (13.2 mm with it). MEASURE YOURS and fix slide_body / slide_knob.
// Its pins point into the case towards the battery: cut them to ≈ 2.5 mm.
slide_body = [12.7, 8.2, 6.6];  // x (along the edge), y (into the case), z (thickness)
slide_knob = [4.0, 3.0];        // lever cross-section: x, z
slide_travel = 4.0;             // lever travel along x
slide_x  = case_w - screw_inset - (boss_d + 1.5) / 2 - 1.2 - 2 * tol - slide_body[0] / 2;   // clear of the corner screw tube
slide_slot_w = slide_knob[0] + slide_travel + 0.6;
slide_slot_h = slide_knob[1] + 0.6;
slide_z  = case_d - back_t - slide_body[2] / 2 - 0.2;

