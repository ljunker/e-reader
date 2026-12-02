// Lid: the back of the reader. Four screws go through it into the module's standoffs, so
// module, perfboard and lid form one pack; a lip with snap bumps holds the tub on it. Pegs
// press the Feather, the microSD board and the perfboard; a holder takes the power switch.
// Print outside face down (the Makefile turns it over), no supports.
include <common.scad>

label = "KLOTZ";
label_size = 6;
label_depth = 0.4;

tube_d = 5.5;
head_d = 4.8;  head_h = 1.6;   // counterbore for the screw heads (M2.5 pan head), from the back
// The counterbore goes through the lid plate into the tube, so the tube flares out where it
// meets the plate: the ring left round the counterbore holds the tube on.
flare_d = 7.5;  flare_h = 2.0;
assert((flare_d - head_d) / 2 >= 1.0, "ring round the screw-head counterbore too thin");

module lip() {
    difference() {
        rbox_inset(wall + tol, split_z - lip_h, split_z + eps);
        rbox_inset(wall + tol + lip_t, split_z - lip_h - 1, split_z + 1);
        // the USB-C receptacle reaches up to the lip
        translate([feather_x0 + feather_w / 2 - usbc_w / 2 - 1.5, -1, 0]) cube([usbc_w + 3, wall + lip_t + 2, case_d]);
    }
    // snap bumps on the outside of the lip: two per long side, one per short side,
    // clear of the button slots and the ports
    bump = [6, snap_d, 0.6];
    for (y = [30, 85]) {
        translate([wall + tol - snap_d, y - bump[0] / 2, snap_z - bump[2] / 2]) cube([snap_d + eps, bump[0], bump[2]]);
        translate([case_w - wall - tol - eps, y - bump[0] / 2, snap_z - bump[2] / 2]) cube([snap_d + eps, bump[0], bump[2]]);
    }
    translate([62 - bump[0] / 2, wall + tol - snap_d, snap_z - bump[2] / 2]) cube([bump[0], snap_d + eps, bump[2]]);
    translate([28 - bump[0] / 2, case_h - wall - tol - eps, snap_z - bump[2] / 2]) cube([bump[0], snap_d + eps, bump[2]]);
}

// tubes down onto the standoffs
module screw_tubes() {
    for (p = so_pos) translate([p[0], p[1], 0]) {
        translate([0, 0, so_z1 + tol]) cylinder(d = tube_d, h = split_z - so_z1 - tol + eps);
        translate([0, 0, split_z - flare_h]) cylinder(d1 = tube_d, d2 = flare_d, h = flare_h + eps);
    }
}

module screw_holes() {
    for (p = so_pos) translate([p[0], p[1], 0]) {
        cylinder(d = so_screw + 0.3, h = case_d + 1);
        translate([0, 0, case_d - head_h]) cylinder(d = head_d, h = head_h + 1);
    }
}

module pegs_on_lid() {
    for (p = pegs) translate([p[0], p[1], p[2] + tol]) cylinder(d = p[3], h = split_z - p[2] - tol + eps);
}

// Stop at the battery's top edge (the battery is taped to the perfboard): takes the push when
// a USB-C plug or a card goes in. Clear of the display cable and the battery leads.
module perf_stop() {
    translate([44, bat_y0 + bat_l + tol, perf_z1]) cube([12, 1.2, split_z - perf_z1 + eps]);
}

module slide_holder() {
    b = slide_body;
    y1 = case_h - wall;
    translate([slide_x - b[0] / 2 - tol - 1.2, y1 - b[1] - tol - 1.2, slide_z - b[2] / 2])
        difference() {
            cube([b[0] + 2 * tol + 2.4, b[1] + tol + 1.2, split_z - slide_z + b[2] / 2 + eps]);
            translate([1.2, 1.2, -1]) cube([b[0] + 2 * tol, b[1] + tol + 1, b[2] + 1]);
            // legs and wires leave towards the board
            translate([1.2 + 1.5, -1, -1]) cube([b[0] + 2 * tol - 3, 3, b[2] - 1.5]);
        }
}

module lid() {
    difference() {
        union() {
            case_body(split_z, case_d, round_front = false, r = lid_t / 2);
            lip();
            screw_tubes();
            pegs_on_lid();
            perf_stop();
            slide_holder();
        }
        screw_holes();
        // the USB-C receptacle reaches the lid's edge
        translate([feather_x0 + feather_w / 2 - usbc_w / 2 - 1, -1, split_z - 1]) cube([usbc_w + 2, wall + 0.6, usbc_z + usbc_h / 2 + 0.8 - split_z + 1]);
        if (label != "")
            translate([case_w / 2, case_h / 2, case_d - label_depth])
                linear_extrude(label_depth + 1)
                    text(label, size = label_size, font = "Liberation Sans:style=Bold", halign = "center", valign = "center");
    }
}

print = false;
if (print) translate([case_w, 0, case_d]) rotate([0, 180, 0]) lid();
else lid();
