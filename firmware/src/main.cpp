// DIY e-reader — Unexpected Maker FeatherS3[D] + Waveshare 4.2" V2 e-paper.
#include <Arduino.h>
#include <esp_sleep.h>

#include "Buttons.h"
#include "Display.h"
#include "Fonts.h"
#include "Power.h"
#include "Storage.h"
#include "Ui.h"
#include "UsbDrive.h"
#include "config.h"

// Survives deep sleep: which book was open and where.
RTC_DATA_ATTR static char rtcPath[160];
RTC_DATA_ATTR static uint32_t rtcPos;
RTC_DATA_ATTR static bool rtcCover;   // the panel shows the cover, not the page

static Buttons buttons;
static uint32_t lastActivity;

static void goToSleep() {
    strlcpy(rtcPath, ui.openPath(), sizeof rtcPath);
    rtcPos = ui.openPosition();
    rtcCover = ui.prepareSleep();
    power::deepSleep();
}

void setup() {
    Serial.begin(115200);
    power::begin();
    buttons.begin();

    bool fromSleep = esp_sleep_get_wakeup_cause() == ESP_SLEEP_WAKEUP_EXT1;
    Btn wakeButton = fromSleep ? Buttons::fromWakeMask(esp_sleep_get_ext1_wakeup_status()) : Btn::None;

    display.begin(!fromSleep);
    String err;
    storage::begin(err);
    fonts::begin();
    usbdrive::begin();

    if (fromSleep && rtcPath[0] && err.isEmpty() && ui.resume(rtcPath, rtcPos)) {
        // If the panel still shows the page we fell asleep on, a page-turn
        // button turns the page right away; otherwise the page comes back.
        if (!rtcCover && (wakeButton == Btn::Next || wakeButton == Btn::Prev)) ui.handle({wakeButton, false});
        else ui.redraw();
    } else {
        ui.begin(err);
    }
    lastActivity = millis();
}

void loop() {
    ButtonEvent e = buttons.poll();
    if (e.button != Btn::None) {
        lastActivity = millis();
        ui.handle(e);
    }
    ui.poll();
    if (ui.busy()) lastActivity = millis();   // no sleep while Wi-Fi or the USB drive is on
    uint32_t idleFor = millis() - lastActivity;
    if (ui.takeSleepRequest() || (idleFor > SLEEP_AFTER_MS && !buttons.anyDown())) goToSleep();

    // Between page turns: light sleep until a button, USB power or the deep-
    // sleep timeout. With USB power the drive and serial console need the
    // CPU awake, and a held button needs polling for debounce and long press.
    if (ui.idle() && !buttons.anyDown() && !power::usbPowered() && idleFor < SLEEP_AFTER_MS)
        power::lightSleep(SLEEP_AFTER_MS - idleFor);
    else
        delay(5);
}
