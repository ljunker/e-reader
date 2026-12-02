// Tub: front face with the window, all four walls, ribs that locate the module board, the
// cradles for the five switches (on the floor, beside the module) and a groove near the top
// edge for the lid's snap bumps. Ports and button slots go through the walls.
// Print face-down (as modelled) on the textured plate. No supports.
include <common.scad>

window_margin  = 0.6;
window_chamfer = 1.2;

module window_cut() {
    x0 = win_x0 - window_margin;
    y0 = win_y0 - window_margin;
    w = active_w + 2 * window_margin;
    h = active_h + 2 * window_margin;
    translate([x0, y0, -eps]) cube([w, h, front_t + 2 * eps]);
    hull() {
        translate([x0, y0, window_chamfer]) cube([w, h, eps]);
        translate([x0 - window_chamfer, y0 - window_chamfer, -eps]) cube([w + 2 * window_chamfer, h + 2 * window_chamfer, eps]);
    }
}

// rounded slot through the bottom wall (y = 0)
module bottom_port(x, z, w, h) {
    translate([x, -1, z]) rotate([-90, 0, 0])
        linear_extrude(wall + 2) offset(r = h / 2 - 0.01) offset(delta = -(h / 2 - 0.01)) square([w, h], center = true);
}

module button_slots() {
    for (y = side_btn_y) translate([case_w - wall - eps, y, btn_z]) rotate([0, 90, 0])
        oval(side_cap_l + hole_tol, cap_w + hole_tol, wall + 2 * eps);
    for (x = top_btn_x) translate([x, case_h - wall - eps, btn_z]) rotate([-90, 0, 0]) rotate([0, 0, 90])
        oval(top_cap_l + hole_tol, cap_w + hole_tol, wall + 2 * eps);
}

module snap_groove() {
    difference() {
        rbox_inset(wall - snap_d - 0.1, snap_z - 0.4, snap_z + 0.4);
        rbox_inset(wall, snap_z - 1, snap_z + 1);
    }
}

// The walls locate the module on the bottom and narrow side; ribs do it on the grip side
// (towards the pocket) and the top (towards the margin), clear of the switches and the plug.
module module_ribs() {
    rib = 1.2;
    z0 = front_t - eps;  h = mod_z1 - front_t;
    for (y = [mod_y0 + 12, mod_y0 + mod_h - 22])
        translate([mod_x0 + mod_w + gap, y, z0]) cube([rib, 10, h]);
    for (x = [mod_x0 + 2])   // further right the cradle seats of MENU / OK / BACK do it
        translate([x, mod_y0 + mod_h + gap, z0]) cube([6, rib, h]);
}

// Cradle for a switch lying on its side, actuator +X, back face at x = 0: a seat it rests on,
// side walls, and a stop behind its lower half (the legs stay free above it). It holds only the
// back of the switch: in front of it, up to the wall, stays free so the cap can go in from inside
// first (cap_insert); the switch is pressed in afterwards and keeps the cap in place.
module cradle() {
    z_seat = btn_z - sw_t / 2;
    side_t = 1.0;  back_t = 1.0;
    w = sw_w / 2 + tol + side_t;
    reach = sw_l + cap_travel - cap_insert;   // switch back face → where the cap's room starts
    assert(reach >= 1.0, "switch cradle too short to hold the switch");
    translate([-back_t, -w, front_t - eps]) cube([back_t + reach, 2 * w, z_seat - front_t + eps]);
    for (s = [-1, 1]) translate([-back_t, s > 0 ? sw_w / 2 + tol : -w, front_t - eps])
        cube([back_t + reach, side_t, btn_z + sw_t / 2 - 0.3 - front_t]);
    translate([-back_t, -w, front_t - eps]) cube([back_t, 2 * w, btn_z - 0.8 - front_t]);
}

module switch_cradles() {
    for (y = side_btn_y) translate([side_sw_x0, y, 0]) cradle();
    for (x = top_btn_x) translate([x, top_sw_y0, 0]) rotate([0, 0, 90]) cradle();
}

module tub() {
    difference() {
        union() {
            difference() {
                case_body(0, split_z);
                rbox_inset(wall, front_t, split_z + eps);
            }
            module_ribs();
            switch_cradles();
        }
        window_cut();
        snap_groove();
        // USB-C and microSD in the bottom wall, open to the top edge where they reach it
        bottom_port(feather_x0 + feather_w / 2, usbc_z, usbc_w + 2.0, usbc_h + 1.6);
        bottom_port(sd_x0 + sd_w / 2, sd_slot_z, sd_slot_w, sd_slot_h);
        translate([sd_x0 + sd_w / 2, -1, sd_slot_z]) rotate([-90, 0, 0]) cylinder(d = 8, h = wall / 2 + 1);
        // power switch lever in the top wall
        translate([slide_x - slide_slot_w / 2, case_h - wall - 1, slide_z - slide_slot_h / 2]) cube([slide_slot_w, wall + 2, slide_slot_h]);
        button_slots();
        // fingernail notch to lift the lid, bottom edge on the grip side
        translate([66, -1, split_z - 1.0]) cube([6, wall + 2, 2]);
    }
}

tub();
