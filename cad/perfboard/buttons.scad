// Button caps: 3 top (MENU, OK, BACK) + 2 side (PREV, NEXT). Print flange-down (as modelled).
include <common.scad>

protrude = 0.8;   // how far a cap stands out of the case
flange = 0.8;     // flange around the oval, behind the wall

module oval_cap(l) {
    oval(l + 2 * flange + 1, cap_w + 2 * flange, cap_flange_t);
    oval(l - hole_tol, cap_w - hole_tol, cap_flange_t + wall + protrude);
    translate([0, 0, -cap_travel + 0.05]) cylinder(d = 2, h = cap_travel);   // nub, 0.05 mm short of the switch
}

module side_cap() { oval_cap(side_cap_l); }
module top_cap()  { oval_cap(top_cap_l); }

// in place, for the pictures
module caps_placed() {
    for (y = side_btn_y) translate([case_w - wall - cap_flange_t, y, btn_z]) rotate([0, 90, 0]) side_cap();
    for (x = top_btn_x) translate([x, case_h - wall - cap_flange_t, btn_z]) rotate([-90, 0, 0]) rotate([0, 0, 90]) top_cap();
}

module button_set() {
    p = cap_w + 2 * flange + 4;
    for (i = [0 : 2]) translate([i * p, 0, cap_travel]) top_cap();
    for (i = [0 : 1]) translate([(3 + i) * p, 0, cap_travel]) side_cap();
}

button_set();
