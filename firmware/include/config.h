#pragma once

// The panel's flex cable (its wide inactive strip) is on the grip side of the
// case: left seen from the front with left_handed = true in cad/params.scad,
// which is GxEPD2 rotation 3. Right-handed case: 1 and 0.
// If the picture is upside down, swap 3 <-> 1 (and 2 <-> 0).
// DISPLAY_TURNED (env feathers3d-perfboard): the module is built in turned by 180° (cad/perfboard,
// its socket at the top), which puts the flex cable on the narrow side: 1 and 0.
#ifdef DISPLAY_TURNED
#define DISPLAY_ROTATION_PORTRAIT  1
#define DISPLAY_ROTATION_LANDSCAPE 0
#else
#define DISPLAY_ROTATION_PORTRAIT  3
#define DISPLAY_ROTATION_LANDSCAPE 2
#endif

// Full refresh after this many fast (partial) refreshes to clear ghosting.
#define FULL_REFRESH_EVERY 6

// Idle time before deep sleep.
#define SLEEP_AFTER_MS (3UL * 60UL * 1000UL)

// Reading layout
#define MARGIN_X      12
#define MARGIN_TOP    8
#define STATUS_H      18   // status line at the bottom
#define PARA_INDENT   16

#define BOOKS_DIR "/books"
#define STATE_DIR "/.reader"

// Wi-Fi upload page: networks to try, one "SSID = password" per line.
#define WIFI_FILE       "/wifi.txt"
#define WIFI_CONNECT_MS (20UL * 1000UL)        // give up joining after this
#define WIFI_IDLE_MS    (10UL * 60UL * 1000UL) // switch Wi-Fi off after this long without a request

// Online library: OPDS catalogs, one "Name = URL" per line.
#define OPDS_FILE "/opds.txt"
