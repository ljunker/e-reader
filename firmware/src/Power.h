#pragma once
#include <Arduino.h>

namespace power {
// Sets up the on-board pins and finds the MAX17048 fuel gauge.
void begin();
int batteryMv();           // cell voltage, -1 if no monitor answers
int batteryPercent();      // 0..100, -1 if unknown
bool usbPowered();         // 5 V on USB-C (computer or charger)
// Light sleep until a button goes down, 5 V appears on USB-C or `maxMs`
// pass. RAM, PSRAM, open files and millis() carry on; waking takes well under
// a millisecond. Only while nothing is running: no USB, no button held.
void lightSleep(uint32_t maxMs);
// Powers the display down and enters deep sleep; any button wakes the device.
[[noreturn]] void deepSleep();
}  // namespace power
