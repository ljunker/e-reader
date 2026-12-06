// Wiring as data: used by the 3D views (common.scad) and by
// layout.py, which draws the SVG diagrams from the same numbers.
// The firmware's pin map is in firmware/include/pins.h.
include <params.scad>

// ---------- perfboard grid: [column, row]; column 0 at the narrow side, row 0 at the bottom ----------
// Seen from the back (lid off) column 0 is on the left; seen from the front on the right.
// The pieces are in params.scad (perf_pieces): board A has columns 1–18, board B columns 19–30.

// Pins on the grid: [col, row, label, kind]. kind: "f12" / "f16" Feather header, "sd" microSD
// header; a trailing "x" (f12x, f16x) marks a Feather pin that is not soldered into the board.
function fkind(k, label) = len([for (u = f_unused) if (u == label) 1]) > 0 ? str(k, "x") : k;
f16 = [for (i = [0 : 15]) [f16_col, f16_row(i), pins16[i], fkind("f16", pins16[i])]];
f12 = [for (i = [0 : 11]) [f12_col, f12_row(i), pins12[i], fkind("f12", pins12[i])]];
sdh = [for (i = [0 : 8]) [sd_pin_col0 + i, sd_pin_row, sd_pins[i], "sd"]];
// holes cut away by the notch round the bottom-left standoff
notched = [[1, 0], [1, 1]];

// Landing pads: every wire from outside ends on one of them or on the GND rail.
// Column 1, left of the 12-pin header, joined to the pin beside it by a solder bridge;
// row 20, just above the Feather, joined to the 16-pin header by enamelled wire underneath.
// [col, row, wire, Feather pin]
landings = [
    [1, 5,  "BAT+",      "BAT"],
    [1, 8,  "PREV",      "11"],
    [1, 9,  "NEXT",      "10"],
    [1, 10, "MENU",      "7"],
    [1, 12, "OK",        "1"],
    [1, 13, "EPD BUSY",  "38"],
    [1, 14, "EPD PWR",   "33"],
    [3, 20, "EPD VCC",   "3V3"],
    [4, 20, "BACK",      "0"],
    [6, 20, "EPD CLK",   "SCK"],
    [7, 20, "EPD DIN",   "MO"],
    [8, 20, "EPD RST",   "MI"],
    [9, 20, "EPD CS",    "RX"],
    [11, 20, "EPD DC",   "TX"],
];
rail_row = 22;
rail = [for (c = [1 : 11]) [c, rail_row]];

// ---------- underside: enamelled wire (0.2 mm), solder bridges, GND rail ----------
// [label, colour, [[col,row], …], net] — Manhattan paths over hole centres. layout.py checks
// that none runs over a pad of another net and none shares a stretch with another; it counts
// the crossings (enamelled wire may cross).
under = concat(
    // 16-pin header → row 20: each wire goes left under the Feather to its own lane, then up.
    // A lower pin takes a lane further left, so these never cross.
    [["3V3 → EPD VCC",  "red",       [[10, 3], [3, 3], [3, 20]], "3V3"],
     ["IO0 → BACK",     "tomato",    [[10, 4], [4, 4], [4, 20]], "0"],
     ["GND → rail",     "black",     [[10, 5], [5, 5], [5, rail_row]], "GND"],
     ["SCK → EPD CLK",  "royalblue", [[10, 12], [6, 12], [6, 20]], "SCK"],
     ["MO → EPD DIN",   "dodgerblue",[[10, 13], [7, 13], [7, 20]], "MO"],
     ["MI → EPD RST",   "orchid",    [[10, 14], [8, 14], [8, 20]], "MI"],
     ["RX → EPD CS",    "mediumpurple", [[10, 15], [9, 15], [9, 20]], "RX"],
     ["TX → EPD DC",    "plum",      [[10, 16], [11, 16], [11, 20]], "TX"],
     ["GND rail (bare)", "dimgray",  [[1, rail_row], [11, rail_row]], "GND"]],
    // microSD → 16-pin header (and DET round the bottom, then up under the Feather to the 12-pin
    // header). The SD board's pin order and the Feather's do not match, so some of these cross
    // (enamelled wire). D1 and D2 start on board B and cross the seam to A.
    [["SD 3V → 3V3",    "red",       [[12, 6], [12, 3], [10, 3]], "3V3"],
     ["SD GND → GND",   "black",     [[13, 6], [13, 5], [10, 5]], "GND"],
     ["SD CLK → 17",    "orange",    [[14, 6], [14, 4], [11, 4], [11, 6], [10, 6]], "17"],
     ["SD SI/CMD → 18", "yellowgreen", [[16, 6], [16, 7], [10, 7]], "18"],
     ["SD SO/D0 → 14",  "goldenrod", [[15, 6], [15, 8], [10, 8]], "14"],
     ["SD D1 → 12",     "steelblue", [[19, 6], [19, 9], [10, 9]], "12"],
     ["SD D2 → 6",      "slateblue", [[20, 6], [20, 10], [10, 10]], "6"],
     ["SD CS/D3 → 5",   "mediumseagreen", [[17, 6], [17, 11], [10, 11]], "5"],
     ["SD DET → 3",     "teal",      [[18, 6], [18, 1], [6, 1], [6, 11], [2, 11]], "3"]],
    // landing pad in column 1 ↔ 12-pin header pin beside it
    [for (l = landings) if (l[0] == 1) [str(l[2], " bridge"), "silver", [[1, l[1]], [2, l[1]]], l[3]]]
);

// ---------- top side: stranded wires from the parts to the board ----------
function H(c, r, dz = 0.3) = [hole_x(c), hole_y(r), perf_z1 + dz];
lz = perf_z1 + 1.0;                       // wires lying on the perfboard
hz = so_z1 + 1.0;                         // wires over the module's socket and parts
chan_x = hole_x(0) + 1.0;                 // channel left of the Feather (board A's margin), down to column 1
side_pin_x = side_sw_x0 - 0.8;            // switch legs point inwards
top_pin_y  = top_sw_y0 - 0.8;
strip_y = bat_y0 + bat_l + 6;             // wires from the buttons run left above the battery
// display cable: plug, bend back over the socket, then down to its pad
function cab(i, k) = [
    [conn_pin_x(i), conn_y1 + plug_l, conn_z],
    [conn_pin_x(i), conn_y1 + plug_l + cable_bend - 0.4, conn_z + 2.6],
    [conn_pin_x(i), conn_y1 - conn_d - 1.0, hz],
    [conn_pin_x(i), conn_y1 - conn_d - 3.0 - 0.5 * k, hz - 0.8]];
function to_land(c, r, k) = c == 1
    ? [[chan_x - 0.3 * k, strip_y - 6 - 0.5 * k, lz + 0.4], [chan_x - 0.3 * k, hole_y(r) + 1.2, lz], H(1, r)]
    : [[hole_x(c), strip_y - 6 - 0.5 * k, lz + 0.4], H(c, r)];
// down to the GND rail between two columns (side -1: left of column c, +1: right of it), clear of the
// display wire that comes down column c to its pad in row 20; into the rail's hole only at the end
function to_rail(c, side) = [[hole_x(c) + side * pitch / 2, hole_y(rail_row + 1), lz], H(c, rail_row)];
// off a top switch's leg and over the module board's top edge
function up(x) = [[x, top_pin_y, btn_z], [x, mod_y0 + mod_h + 0.3, btn_z + 3.2]];
sl_pin = function (k) [slide_x + (k - 1) * 4.7, case_h - wall - slide_body[1] - 2.0, slide_z];   // k = 0, 1, 2

top_wires = [
    // display cable (9 wires, Dupont ends cut off)
    ["EPD VCC",  "red",          concat(cab(0, 0), to_land(3, 20, 0))],
    ["EPD GND",  "black",        concat(cab(1, 1), [[hole_x(10), strip_y - 7, lz + 0.4], H(10, rail_row)])],
    ["EPD DIN",  "dodgerblue",   concat(cab(2, 2), to_land(7, 20, 2))],
    ["EPD CLK",  "royalblue",    concat(cab(3, 3), to_land(6, 20, 3))],
    ["EPD CS",   "mediumpurple", concat(cab(4, 4), to_land(9, 20, 4))],
    ["EPD DC",   "plum",         concat(cab(5, 5), to_land(11, 20, 5))],
    ["EPD RST",  "orchid",       concat(cab(6, 6), to_land(8, 20, 6))],
    ["EPD BUSY", "violet",       concat(cab(7, 7), to_land(1, 13, 0))],
    ["EPD PWR",  "pink",         concat(cab(8, 8), to_land(1, 14, 1))],
    // MENU / OK / BACK: off the switches' legs, over the board's top edge, left above the battery
    ["MENU", "gold",   concat(up(top_btn_x[0] - 1.3), [[top_btn_x[0] - 1.3, mod_y0 + mod_h, hz - 2],
                               [top_btn_x[2] - 6, mod_y0 + mod_h, hz - 2], [top_btn_x[2] - 6, strip_y + 1.0, lz + 1.2],
                               [chan_x + 0.9, strip_y + 1.0, lz + 1.2]], to_land(1, 10, 2))],
    ["OK",   "orange", concat(up(top_btn_x[1] - 1.3), [[top_btn_x[1] - 1.3, strip_y + 1.6, lz + 1.2],
                               [chan_x + 1.2, strip_y + 1.6, lz + 1.2]], to_land(1, 12, 3))],
    ["BACK", "tomato", concat(up(top_btn_x[2] - 1.3), [[top_btn_x[2] - 1.3, strip_y + 2.2, lz + 1.2],
                               [hole_x(4), strip_y + 2.2, lz + 1.2]], to_land(4, 20, 7))],
    ["GND MENU–OK–BACK", "black", [[top_btn_x[0] + 1.3, top_pin_y, btn_z], [top_btn_x[0] + 1.3, top_pin_y - 0.5, btn_z + 1.5],
                               [top_btn_x[2] + 1.3, top_pin_y - 0.5, btn_z + 1.5], [top_btn_x[2] + 1.3, top_pin_y, btn_z]]],
    ["GND top buttons", "black", concat(up(top_btn_x[1] + 1.3), [[top_btn_x[1] + 1.3, strip_y + 2.8, lz + 1.2],
                               [hole_x(9) + pitch / 2, strip_y + 2.8, lz + 1.2]], to_rail(9, 1))],
    // PREV / NEXT: up the grip pocket under the battery's edge, left above the battery
    ["PREV", "lightgray", concat([[side_pin_x, side_btn_y[0] - 1.3, btn_z], [side_pin_x - 1.4, side_btn_y[0] - 1.3, btn_z + 1],
                               [side_pin_x - 1.4, strip_y - 0.6, btn_z + 1], [side_pin_x - 4, strip_y - 0.6, lz + 1.2],
                               [chan_x + 0.3, strip_y - 0.6, lz + 1.2]], to_land(1, 8, 4))],
    ["NEXT", "white",     concat([[side_pin_x, side_btn_y[1] - 1.3, btn_z], [side_pin_x - 2.2, side_btn_y[1] - 1.3, btn_z + 1],
                               [side_pin_x - 2.2, strip_y - 1.2, btn_z + 1], [side_pin_x - 4.8, strip_y - 1.2, lz + 1.2],
                               [chan_x + 0.6, strip_y - 1.2, lz + 1.2]], to_land(1, 9, 5))],
    ["GND PREV–NEXT", "black", [[side_pin_x, side_btn_y[0] + 1.3, btn_z], [side_pin_x - 0.6, side_btn_y[0] + 1.3, btn_z + 1.8],
                               [side_pin_x - 0.6, side_btn_y[1] + 1.3, btn_z + 1.8], [side_pin_x, side_btn_y[1] + 1.3, btn_z]]],
    ["GND side buttons", "black", concat([[side_pin_x, side_btn_y[0] + 1.3, btn_z], [side_pin_x - 3.0, side_btn_y[0] + 1.3, btn_z + 1],
                               [side_pin_x - 3.0, strip_y - 1.8, btn_z + 1], [side_pin_x - 5.6, strip_y - 1.8, lz + 1.2],
                               [hole_x(8) + pitch / 2, strip_y - 1.8, lz + 1.2]], to_rail(8, 1))],
    // power: battery + to the switch's middle leg, outer leg down the channel to BAT+
    ["BAT+ battery → switch", "red", [[bat_x0 + 2, bat_y0 + bat_l, bat_z0 + 3], [bat_x0 + 2, bat_y0 + bat_l + 1.5, lz + 1.6],
                               [sl_pin(1)[0], sl_pin(1)[1] - 3, lz + 1.6], sl_pin(1)]],
    ["BAT+ switch → board", "darkred", concat([sl_pin(0), [sl_pin(0)[0], sl_pin(0)[1] - 3, lz + 1.8],
                               [chan_x + 1.5, strip_y + 3.4, lz + 1.8]], to_land(1, 5, 6))],
    ["BAT− battery → rail", "black", concat([[bat_x0 + 5, bat_y0 + bat_l, bat_z0 + 3], [bat_x0 + 5, bat_y0 + bat_l + 1.0, lz + 1.4],
                               [hole_x(11) - pitch / 2, bat_y0 + bat_l + 1.0, lz + 1.4]], to_rail(11, -1))],
];

// Lid pegs press here (keep these spots free of wires): [x, y, z of the surface, diameter]
pegs = [
    [feather_x0 + feather_holes[2][0], feather_y0 + feather_holes[2][1], feather_z1, 4],   // Feather, far-end mounting hole
    [sd_x0 + sd_w - 2.5, sd_y0 + sd_l - 4.5, sd_z1, 3],                                    // microSD board, beside the socket
    [hole_x(5), hole_y(23), perf_z1, 3],                                                   // board A, top row, between the display wires
];

// Everything layout.py needs, echoed as one JSON-like line.
module export_layout() {
    echo(LAYOUT = [
        ["case", case_w, case_h, case_d, wall, case_r],
        ["module", mod_x0, mod_y0, mod_w, mod_h, win_x0, win_y0, active_w, active_h, pocket_x0],
        ["standoffs", so_pos, so_af / sqrt(3)],
        ["socket", conn_xc, conn_y1, conn_w, conn_d, plug_l],
        ["perf", perf_x0, perf_y0, pitch, notched],
        ["pieces", perf_pieces],
        ["feather", feather_x0, feather_y0, feather_w, feather_l, usbc_w, usbc_overhang],
        ["sd", sd_x0, sd_y0, sd_w, sd_l, sd_sock[0], sd_sock[1]],
        ["battery", bat_x0, bat_y0, bat_w, bat_l, bat_t],
        ["side_buttons", side_sw_x0, side_sw_x1, sw_w, side_btn_y],
        ["top_buttons", top_sw_y0, top_sw_y1, sw_w, top_btn_x],
        ["slide", slide_x, slide_body, case_h - wall],
        ["pins", concat(f16, f12, sdh)],
        ["landings", landings],
        ["rail", rail_row, 1, 11],
        ["under", under],
        ["top", top_wires],
        ["pegs", pegs],
        ["stack", front_t, mod_t, mod_back_clear, perf_t, mod_gap, feather_t, usbc_h, lid_t, case_d,
                  bat_t, so_h, conn_h, btn_z, sw_t, split_z, sd_t, sd_sock[2], lip_h],
    ]);
}
