// Button caps. Print flange-down (as modelled). 3 top caps (MENU, OK, BACK) + 2 side caps (PREV, NEXT).
include <common.scad>

protrude = 0.8;   // how far a cap stands out of the case

// Oval cap of length l, modelled lying flat: oval in XY (length along Y), height along Z.
module oval_cap(l) {
    oval(l + 4, side_cap_w + 2 * side_flange, cap_flange_t);
    oval(l - hole_tol, side_cap_w - hole_tol, cap_flange_t + wall + protrude);
    // small nub on the flange's back that presses the switch actuator
    translate([0, 0, -cap_travel]) cylinder(d = 3, h = cap_travel + eps);
}

module side_cap() { oval_cap(side_cap_l); }
module top_cap()  { oval_cap(top_cap_l); }

module button_set() {
    pitch = side_cap_w + 8;
    for (i = [0 : 2]) translate([i * pitch, 0, cap_travel]) top_cap();
    for (i = [0 : 1]) translate([(3 + i) * pitch, 0, cap_travel]) side_cap();
}

button_set();
