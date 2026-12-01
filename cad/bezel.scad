// Front bezel: front face with the display window, side walls up to split_z,
// locating ribs for the display module, heat-set insert bosses. All buttons sit in the back shell.
// Print face-down (as modelled, z = 0 on the bed) on the textured PEI plate. No supports.
include <common.scad>

module window_cut() {
    x0 = mod_x0 + active_off_x - window_margin;
    y0 = mod_y0 + active_off_y - window_margin;
    w = active_w + 2 * window_margin;
    h = active_h + 2 * window_margin;
    translate([x0, y0, -eps]) cube([w, h, front_t + 2 * eps]);
    // 45° chamfer towards the viewer
    hull() {
        translate([x0, y0, window_chamfer]) cube([w, h, eps]);
        translate([x0 - window_chamfer, y0 - window_chamfer, -eps])
            cube([w + 2 * window_chamfer, h + 2 * window_chamfer, eps]);
    }
}

// Ribs that locate the display module in X/Y; gaps keep it removable.
module display_ribs() {
    rib_t = 1.2;
    rib_h = mod_z1 - front_t;
    z0 = front_t - eps;
    x0 = mod_x0 - gap;  x1 = mod_x0 + mod_w + gap;
    y0 = mod_y0 - gap;  y1 = mod_y0 + mod_h + gap;
    for (f = [0.15, 0.6]) {
        translate([x0 - rib_t, y0 + f * mod_h, z0]) cube([rib_t, 0.25 * mod_h, rib_h]);
        translate([x1, y0 + f * mod_h, z0]) cube([rib_t, 0.25 * mod_h, rib_h]);
    }
    for (f = [0.2, 0.6]) {
        translate([x0 + f * mod_w, y0 - rib_t, z0]) cube([0.2 * mod_w, rib_t, rib_h]);
        translate([x0 + f * mod_w, y1, z0]) cube([0.2 * mod_w, rib_t, rib_h]);
    }
}

module bosses() {
    for (p = screw_pos) translate([p[0], p[1], front_t - eps])
        cylinder(d = boss_d, h = split_z - front_t + eps);
}

module bezel() {
    handed() {
        difference() {
            union() {
                difference() {
                    case_body(0, split_z);
                    rbox_inset(wall, front_t, split_z + eps);
                    window_cut();
                }
                display_ribs();
                bosses();
            }
            for (p = screw_pos) translate([p[0], p[1], split_z - insert_l]) cylinder(d = insert_d, h = insert_l + 1);
        }
    }
}

bezel();
