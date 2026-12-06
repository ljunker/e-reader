include <wiring.scad>

// Rounded rectangle in XY, extruded from z0 to z1.
module rbox(w, h, z0, z1, r = case_r) {
    translate([0, 0, z0]) linear_extrude(z1 - z0)
        offset(r = r) offset(delta = -r) square([w, h]);
}

// Case outline inset by d on every side.
module rbox_inset(d, z0, z1, r = case_r) {
    translate([d, d, 0]) rbox(case_w - 2 * d, case_h - 2 * d, z0, z1, max(r - d, 0.3));
}

// Outer body with a rounded front or back edge. The rounding must stay below the part's
// thickness, or the straight part of the hull has no height and the body is lost.
module case_body(z0, z1, round_front = true, r = edge_r) {
    assert(r < z1 - z0, "edge rounding as thick as the part");
    if (round_front) hull() {
        rbox_inset(r, z0, z0 + eps);
        rbox(case_w, case_h, z0 + r, z1);
    } else hull() {
        rbox(case_w, case_h, z0, z1 - r);
        rbox_inset(r, z1 - eps, z1);
    }
}

// Rounded-end slot, length along Y, extruded along Z.
module oval(l, w, depth) {
    hull() for (dy = [-(l - w) / 2, (l - w) / 2]) translate([0, dy, 0]) cylinder(d = w, h = depth);
}

// ---------- stand-ins (collision check and pictures) ----------
// The module turned by 180°: board, glass, the parts on its back, the four standoffs and the
// white socket with its plug.
module module_dummy() {
    color("darkgreen") translate([mod_x0, mod_y0, mod_z1 - 1.6]) cube([mod_w, mod_h, 1.6]);
    color("whitesmoke") translate([mod_x0 + (mod_w - panel_w) / 2, mod_y0 + (mod_h - panel_h) / 2, mod_z0])
        cube([panel_w, panel_h, mod_t - 1.6]);
    // chips, ZIF socket and the folded flex cable on the back (estimated from photos)
    color("gray") translate([mod_x0 + 10, mod_y0 + 12, mod_z1]) cube([mod_w - 20, mod_h - 24, mod_back_clear]);
    standoffs_dummy();
    socket_dummy();
}

module standoffs_dummy() {
    color("silver") for (p = so_pos) translate([p[0], p[1], mod_z1]) cylinder(d = so_af / cos(30), h = so_h, $fn = 6);
}

module socket_dummy() {
    color("white") translate([conn_xc - conn_w / 2, conn_y1 - conn_d, mod_z1]) cube([conn_w, conn_d, conn_h]);
    color("ivory") translate([conn_xc - conn_w / 2 + 0.5, conn_y1, conn_z - plug_h / 2]) cube([conn_w - 1, plug_l, plug_h]);
}

// A perfboard piece, with a square notch round a bottom standoff it would cover (easy to saw).
module perf_outline(b) {
    difference() {
        translate([b[0], b[1]]) square([b[2] - b[0], b[3] - b[1]]);
        for (p = so_pos) if (p[1] < mod_y0 + mod_h / 2 && p[0] + notch_r > b[0] && p[0] - notch_r < b[2]
                             && p[1] - notch_r < b[3])
            translate([p[0] - notch_r, b[1] - 1]) square([2 * notch_r, p[1] + notch_r - b[1] + 1]);
    }
}

module perf_dummy() {
    color("tan") for (pc = perf_pieces) difference() {
        translate([0, 0, perf_z0]) linear_extrude(perf_t) perf_outline(pc[1]);
        if (len(pc[2]) == 4) for (c = [pc[2][0] : pc[2][1]]) for (r = [pc[2][2] : pc[2][3]])
            translate([hole_x(c), hole_y(r), perf_z0 - 1]) cylinder(d = 1.0, h = perf_t + 2, $fn = 8);
    }
}

module feather_dummy() {
    color("royalblue") translate([feather_x0, feather_y0, feather_z0]) cube([feather_w, feather_l, feather_t]);
    color("silver") translate([feather_x0 + feather_w / 2 - usbc_w / 2, feather_y0 - usbc_overhang, feather_z1]) cube([usbc_w, 7.5, usbc_h]);
    // the module can on top (ESP32-S3 with PSRAM, flash)
    color("lightgray") translate([feather_x0 + 4, feather_y0 + 24, feather_z1]) cube([14, 18, 1.4]);
}

module sd_dummy() {
    color("purple") translate([sd_x0, sd_y0, sd_z0]) cube([sd_w, sd_l, sd_t]);
    color("silver") translate([sd_x0 + sd_w / 2 - sd_sock[0] / 2, sd_y0, sd_z1]) cube(sd_sock);
}

module battery_dummy() {
    color("gold") translate([bat_x0, bat_y0, bat_z0]) cube([bat_w, bat_l, bat_t]);
}

// 3 × 6 mm switch lying on its side; actuator towards +X (side) or +Y (top)
module side_switches_dummy() {
    for (y = side_btn_y) {
        color("black") translate([side_sw_x0, y - sw_w / 2, btn_z - sw_t / 2]) cube([sw_l - 0.8, sw_w, sw_t]);
        color("dimgray") translate([side_sw_x1 - 0.8, y, btn_z]) rotate([0, 90, 0]) cylinder(d = 1.6, h = 0.8);
    }
}

module top_switches_dummy() {
    for (x = top_btn_x) {
        color("black") translate([x - sw_w / 2, top_sw_y0, btn_z - sw_t / 2]) cube([sw_w, sw_l - 0.8, sw_t]);
        color("dimgray") translate([x, top_sw_y1 - 0.8, btn_z]) rotate([-90, 0, 0]) cylinder(d = 1.6, h = 0.8);
    }
}

module buttons_dummy() { side_switches_dummy(); top_switches_dummy(); }

module slide_dummy() {
    b = slide_body;
    y1 = case_h - wall;
    color("black") translate([slide_x - b[0] / 2, y1 - b[1], slide_z - b[2] / 2]) cube(b);
    color("white") translate([slide_x - slide_knob[0] / 2, y1 - eps, slide_z - slide_knob[1] / 2]) cube([slide_knob[0], 5, slide_knob[1]]);
}

// screws from the lid into the standoffs (pictures only)
module screws_dummy() {
    color("silver") for (p = so_pos) translate([p[0], p[1], so_z1 - 3]) {
        cylinder(d = so_screw, h = case_d - so_z1 + 3 - 0.3);
        translate([0, 0, case_d - so_z1 + 3 - 1.8]) cylinder(d = 4.5, h = 1.5);
    }
}

// ---------- wires (pictures only) ----------
module wire(pts, c, d = 0.6) {
    color(c) for (i = [0 : len(pts) - 2]) hull() {
        translate(pts[i]) sphere(d = d, $fn = 8);
        translate(pts[i + 1]) sphere(d = d, $fn = 8);
    }
}

module top_wires() { for (w = top_wires) wire(w[2], w[1], 0.7); }

// underside wires, just below the board
module under_wires() {
    z = perf_z0 - 0.2;
    for (w = under) wire([for (p = w[2]) [hole_x(p[0]), hole_y(p[1]), z]], w[1], w[0] == "GND rail (bare)" ? 0.5 : 0.3);
}
