// Perfboard variant with the Waveshare module: closed, exploded, opened (lid off, wires shown).
//   view = "closed" | "exploded" | "open"
use <tub.scad>
use <lid.scad>
use <buttons.scad>
include <common.scad>

view = "open";
explode = 18;

module board_pack(wires = true) {
    perf_dummy(); feather_dummy(); sd_dummy(); battery_dummy();
    if (wires) { top_wires(); under_wires(); }
}

if (view == "closed") {
    module_dummy();
    color("dimgray") tub();
    color("dimgray") lid();
    color("dimgray") caps_placed();
} else if (view == "exploded") {
    color("dimgray") tub();
    color("dimgray") caps_placed();
    buttons_dummy();
    translate([0, 0, explode * 0.5]) module_dummy();
    translate([0, 0, explode * 1.2]) board_pack(false);
    translate([0, 0, explode * 2.2]) { slide_dummy(); color("gray", 0.9) lid(); screws_dummy(); }
} else if (view == "open") {
    color("dimgray") tub();
    color("dimgray") caps_placed();
    module_dummy(); buttons_dummy(); slide_dummy();
    board_pack();
}
