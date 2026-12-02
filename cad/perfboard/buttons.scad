// Button caps: 3 top (MENU, OK, BACK) + 2 side (PREV, NEXT). Print flange-down (as modelled):
// the flange's back is flat, nothing sticks out under it. The flange itself presses the switch,
// which sits cap_travel behind it.
include <common.scad>

module cap_flange(l) { oval(l + 2 * cap_rim + 1, cap_w + 2 * cap_rim, cap_flange_t); }
module cap_stem(l)   { oval(l - hole_tol, cap_w - hole_tol, cap_len); }
module oval_cap(l)   { cap_flange(l); cap_stem(l); }

module side_cap() { oval_cap(side_cap_l); }
module top_cap()  { oval_cap(top_cap_l); }

// Where each cap sits: local +Z points out through its wall.
module at_side_cap(y) { translate([case_w - wall - cap_flange_t, y, btn_z]) rotate([0, 90, 0]) children(); }
module at_top_cap(x)  { translate([x, case_h - wall - cap_flange_t, btn_z]) rotate([-90, 0, 0]) rotate([0, 0, 90]) children(); }

// in place, for the pictures
module caps_placed() {
    for (y = side_btn_y) at_side_cap(y) side_cap();
    for (x = top_btn_x) at_top_cap(x) top_cap();
}

// The room a cap sweeps on its way in: from cap_insert inside the wall out to its place.
// The collision check makes sure the tub leaves it free (checked before the switches go in).
module cap_sweep(l) {
    for (part = [0, 1]) hull() for (dz = [-cap_insert, 0]) translate([0, 0, dz])
        if (part == 0) cap_flange(l); else cap_stem(l);
}
module caps_insertion() {
    for (y = side_btn_y) at_side_cap(y) cap_sweep(side_cap_l);
    for (x = top_btn_x) at_top_cap(x) cap_sweep(top_cap_l);
}

module button_set() {
    p = cap_w + 2 * cap_rim + 4;
    for (i = [0 : 2]) translate([i * p, 0, 0]) top_cap();
    for (i = [0 : 1]) translate([(3 + i) * p, 0, 0]) side_cap();
}

button_set();
