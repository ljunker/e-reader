// Quick fit test (~30 min on an A1 mini): the tub's front face, the walls up to just past the
// module board, the ribs and the switch cradles. Drop the module in (standoffs on, socket at the
// top): it must slide in without force, the active area must sit centred left to right in the
// window, and the cradles must clear the module board's edges.
use <tub.scad>
include <common.scad>

intersection() {
    tub();
    translate([-1, -1, -1]) cube([case_w + 2, case_h + 2, 1 + mod_z1 + 0.6]);
}
