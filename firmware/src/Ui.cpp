#include "Ui.h"

#include <algorithm>

#include "Display.h"
#include "Fonts.h"
#include "Http.h"
#include "Net.h"
#include "Power.h"
#include "Progress.h"
#include "UsbDrive.h"
#include "WifiShare.h"
#include "config.h"

Ui ui;

static constexpr int ROW_H = 26;
static constexpr int LIST_TOP = 40;
// Library row: title on one or two lines, the format and progress right below.
static constexpr int BOOK_TITLE_Y = 18;   // baseline of the first title line
static constexpr int BOOK_LINE_H = 18;    // between two title lines
static constexpr int BOOK_META_DY = 16;   // last title baseline to the format line
static constexpr int BOOK_ROW_PAD = 8;    // below the format line

// ---------- drawing helpers ----------

static void batteryLabel(char* out, size_t n) {
    int p = power::batteryPercent();
    const char* usb = power::usbPowered() ? "+" : "";   // + while USB-C supplies power (charging)
    if (p < 0) snprintf(out, n, "--%%%s", usb);
    else snprintf(out, n, "%d%%%s", p, usb);
}

// Cut a UTF-8 string until it fits into maxW pixels in the current font.
static void fitText(String& s, int maxW) {
    auto& t = display.text();
    while (s.length() > 1 && t.getUTF8Width(s.c_str()) > maxW) {
        int n = s.length() - 1;
        while (n > 0 && (uint8_t(s[n]) & 0xC0) == 0x80) n--;   // keep characters whole
        s.remove(n);
    }
}

// Battery symbol (16 × 8) ending at `right`, bottom on `baseline`.
void Ui::drawBattery(int right, int baseline) {
    auto& g = display.gfx();
    int x = right - 16, y = baseline - 8;
    g.drawRect(x, y, 14, 8, GxEPD_BLACK);
    g.fillRect(x + 14, y + 2, 2, 4, GxEPD_BLACK);
    int p = power::batteryPercent();
    if (p > 0) g.fillRect(x + 2, y + 2, std::max(1, std::min(p, 100) * 10 / 100), 4, GxEPD_BLACK);
}

void Ui::drawHeader(const char* title) {
    auto& t = display.text();
    t.setFont(fonts::uiBold());
    t.drawUTF8(MARGIN_X, 24, title);
    char bat[8];
    batteryLabel(bat, sizeof bat);
    int right = display.width() - MARGIN_X;
    drawBattery(right, 22);
    t.setFont(fonts::small());
    t.drawUTF8(right - 20 - t.getUTF8Width(bat), 22, bat);
    display.gfx().drawFastHLine(MARGIN_X, 31, display.width() - 2 * MARGIN_X, GxEPD_BLACK);
}

void Ui::updateChapters() {
    chapterPages_.clear();
    if (!book_) return;
    for (const auto& c : book_->toc()) chapterPages_.push_back(book_->pageOf(c.pos));
}

// Bottom line: chapter (or book) title on the left; pages left in the
// chapter, page number and battery on the right; above it a progress bar
// with a tick at every top-level chapter.
void Ui::drawStatus() {
    auto& t = display.text();
    auto& g = display.gfx();
    t.setFont(fonts::small());
    int y = display.height() - 5;
    int right = display.width() - MARGIN_X;
    uint32_t n = book_->pageCount(), page = book_->page();
    const auto& toc = book_->toc();
    progress::Chapter ch = progress::locate(chapterPages_, page, n);

    drawBattery(right, y);
    char info[40];
    if (toc.empty()) {
        snprintf(info, sizeof info, "%lu / %lu", (unsigned long)page + 1, (unsigned long)n);
    } else if (ch.pagesLeft == 0) {
        snprintf(info, sizeof info, "end of chapter \xc2\xb7 %lu / %lu", (unsigned long)page + 1, (unsigned long)n);
    } else {
        snprintf(info, sizeof info, "%lu left \xc2\xb7 %lu / %lu", (unsigned long)ch.pagesLeft,
                 (unsigned long)page + 1, (unsigned long)n);
    }
    int iw = t.getUTF8Width(info);
    t.drawUTF8(right - 22 - iw, y, info);

    String title = ch.index >= 0 ? toc[ch.index].title : book_->title();
    fitText(title, right - 22 - iw - 8 - MARGIN_X);
    t.drawUTF8(MARGIN_X, y, title.c_str());

    // progress bar: dotted track, solid part read so far, chapter ticks
    int w = display.width() - 2 * MARGIN_X;
    int y0 = display.height() - STATUS_H + 2;
    for (int x = 0; x < w; x += 3) g.drawPixel(MARGIN_X + x, y0 + 1, GxEPD_BLACK);
    int filled = n > 1 ? int(int64_t(w) * page / (n - 1)) : w;
    g.fillRect(MARGIN_X, y0, filled, 2, GxEPD_BLACK);
    if (n > 1 && int(chapterPages_.size()) * 3 < w) {
        for (size_t i = 0; i < chapterPages_.size(); i++) {
            if (toc[i].level != 0 || chapterPages_[i] == 0) continue;
            int x = MARGIN_X + int(int64_t(w) * chapterPages_[i] / (n - 1));
            g.drawFastVLine(x, y0 - 1, 4, GxEPD_BLACK);
        }
    }
}

// ---------- screens ----------

void Ui::begin(const String& storageError) {
    storageError_ = storageError;
    if (storageError.length()) {
        showMessage("Storage", storageError + "\n\nInsert a FAT32 card with books in /books and restart.");
        return;
    }
    reloadBooks("");
    showLibrary(true);
}

void Ui::reloadBooks(const String& selectPath) {
    books_ = storage::listBooks(storage::sortRecent());
    sel_ = 0;
    for (int i = 0; i < int(books_.size()); i++)
        if (books_[i].path == selectPath) sel_ = i;
}

// The title on up to two lines that fit w pixels, broken at a space.
// Needs fonts::ui() set. Returns the number of lines.
static int splitTitle(const String& name, int w, String& first, String& second) {
    auto& t = display.text();
    first = name;
    second = "";
    if (t.getUTF8Width(first.c_str()) <= w) return 1;
    int cut = -1;
    for (int k = first.indexOf(' '); k > 0; k = first.indexOf(' ', k + 1)) {
        if (t.getUTF8Width(first.substring(0, k).c_str()) > w) break;
        cut = k;
    }
    if (cut > 0) {
        second = first.substring(cut + 1);
        first.remove(cut);
    }
    fitText(first, w);
    fitText(second, w);
    return second.length() ? 2 : 1;
}

static int bookRowHeight(int lines) { return BOOK_TITLE_Y + (lines - 1) * BOOK_LINE_H + BOOK_META_DY + BOOK_ROW_PAD; }

static int bookTitleWidth() { return display.width() - 2 * MARGIN_X; }

int Ui::bookRowH(int i) {
    String first, second;
    display.text().setFont(fonts::ui());
    return bookRowHeight(splitTitle(books_[i].name, bookTitleWidth(), first, second));
}

int Ui::drawBookRow(int i, int y, bool selected) {
    const BookEntry& b = books_[i];
    auto& g = display.gfx();
    auto& t = display.text();
    uint16_t fg = selected ? GxEPD_WHITE : GxEPD_BLACK;
    int x = MARGIN_X;

    t.setFont(fonts::ui());
    String first, second;
    int lines = splitTitle(b.name, bookTitleWidth(), first, second);
    int h = bookRowHeight(lines);
    if (selected) g.fillRect(MARGIN_X - 4, y, display.width() - 2 * MARGIN_X + 8, h - 2, GxEPD_BLACK);
    t.setForegroundColor(fg);
    t.drawUTF8(x, y + BOOK_TITLE_Y, first.c_str());
    if (lines == 2) t.drawUTF8(x, y + BOOK_TITLE_Y + BOOK_LINE_H, second.c_str());

    const char* kind = b.kind == BookKind::Xtp ? "PDF" : b.kind == BookKind::Epub ? "EPUB" : "TXT";
    char meta[32];
    if (b.lastRead == 0) snprintf(meta, sizeof meta, "%s \xc2\xb7 new", kind);
    else if (b.percent >= 100) snprintf(meta, sizeof meta, "%s \xc2\xb7 finished", kind);
    else snprintf(meta, sizeof meta, "%s \xc2\xb7 %u%%", kind, b.percent);
    int my = y + BOOK_TITLE_Y + (lines - 1) * BOOK_LINE_H + BOOK_META_DY;
    t.setFont(fonts::small());
    t.drawUTF8(x, my, meta);
    if (b.lastRead && b.percent < 100) {   // small progress bar after the text
        int bx = x + t.getUTF8Width(meta) + 8, by = my - 5, bw = 40;
        g.drawRect(bx, by, bw, 5, fg);
        g.fillRect(bx, by, bw * b.percent / 100, 5, fg);
    }
    t.setForegroundColor(GxEPD_BLACK);
    return h;
}

void Ui::showLibrary(bool full) {
    screen_ = Screen::Library;
    display.setPortrait(true);
    display.clear();
    drawHeader("Library");
    auto& t = display.text();
    t.setFont(fonts::ui());
    if (books_.empty()) {
        t.drawUTF8(MARGIN_X, LIST_TOP + 30, "No books found.");
        t.drawUTF8(MARGIN_X, LIST_TOP + 60, "Copy .txt, .epub or .xtp");
        t.drawUTF8(MARGIN_X, LIST_TOP + 82, "files to /books on the card.");
        display.show(full);
        return;
    }
    // Rows differ in height (one or two title lines), so pages are filled
    // from the top of the list: find the page that holds the selection.
    int room = display.height() - LIST_TOP - 20, n = int(books_.size());
    int first = 0, used = 0;
    for (int i = 0; i < sel_; i++) {
        used += bookRowH(i);
        if (used + bookRowH(i + 1) > room) {
            first = i + 1;
            used = 0;
        }
    }
    for (int i = first, y = LIST_TOP; i < n && y + bookRowH(i) <= LIST_TOP + room; i++)
        y += drawBookRow(i, y, i == sel_);
    char foot[48];
    snprintf(foot, sizeof foot, "%d / %d", sel_ + 1, int(books_.size()));
    t.setFont(fonts::small());
    t.drawUTF8(MARGIN_X, display.height() - 6, foot);
    const char* right = storage::sortRecent() ? "recently read" : "by title";
    t.drawUTF8(display.width() - MARGIN_X - t.getUTF8Width(right), display.height() - 6, right);
    display.show(full);
}

void Ui::drawList(int count, int sel, const std::function<void(int, String&, int&, const char*&)>& item) {
    auto& t = display.text();
    t.setFont(fonts::ui());
    int perPage = (display.height() - LIST_TOP - 24) / ROW_H;
    int first = (sel / perPage) * perPage;
    for (int i = first; i < count && i < first + perPage; i++) {
        String label;
        int indent = 0;
        const char* tag = nullptr;
        item(i, label, indent, tag);
        int y = LIST_TOP + (i - first) * ROW_H;
        if (i == sel) {
            display.gfx().fillRect(MARGIN_X - 4, y, display.width() - 2 * MARGIN_X + 8, ROW_H - 2, GxEPD_BLACK);
            t.setForegroundColor(GxEPD_WHITE);
        }
        int tagW = tag ? t.getUTF8Width(tag) + 8 : 0;
        fitText(label, display.width() - 2 * MARGIN_X - tagW - indent);
        t.drawUTF8(MARGIN_X + indent, y + ROW_H - 8, label.c_str());
        if (tag) t.drawUTF8(display.width() - MARGIN_X - tagW + 8, y + ROW_H - 8, tag);
        t.setForegroundColor(GxEPD_BLACK);
    }
    char foot[32];
    snprintf(foot, sizeof foot, "%d / %d", sel + 1, count);
    t.setFont(fonts::small());
    t.drawUTF8(MARGIN_X, display.height() - 6, foot);
}

void Ui::showToc() {
    screen_ = Screen::Toc;
    display.setPortrait(true);
    display.clear();
    drawHeader("Contents");
    const auto& toc = book_->toc();
    drawList(int(toc.size()), tocSel_, [&toc](int i, String& label, int& indent, const char*&) {
        label = toc[i].title;
        indent = std::min<int>(toc[i].level, 4) * 14;
    });
    display.show(true);
}

void Ui::actContents() {
    // preselect the chapter the reader is in
    const auto& toc = book_->toc();
    uint32_t pos = book_->position();
    tocSel_ = 0;
    for (int i = 0; i < int(toc.size()); i++)
        if (toc[i].pos <= pos) tocSel_ = i;
    showToc();
}

void Ui::composeReader() {
    uint32_t page = book_->page();
    int slot = pages_.find(page);
    if (slot >= 0) {
        display.loadFrame(frames_[slot]);
    } else {
        display.clear();
        book_->render();
        keepFrame(page);   // becomes the previous page after NEXT
    }
    // The status line is drawn fresh: battery and chapter must be current.
    if (!book_->fullScreen()) drawStatus();
}

void Ui::showReader(bool full) {
    screen_ = Screen::Reader;
    composeReader();
    display.show(full);
}

void Ui::keepFrame(uint32_t page) {
    int slot = pages_.claim(page, book_->page());
    if (!display.saveFrame(frames_[slot])) pages_.release(slot);
}

// One page per call, from Ui::poll(), so a button pressed meanwhile waits for
// one page at most. Leaves the drawing buffer holding that page, not the one
// on screen: whoever draws next starts with clear() or composeReader().
void Ui::prerender() {
    uint32_t current = book_->page(), page;
    if (!pages_.wanted(current, book_->pageCount(), page)) return;
    book_->goTo(int32_t(page));
    display.clear();
    book_->render();
    keepFrame(page);
    book_->goTo(int32_t(current));
}

void Ui::showMessage(const String& title, const String& text) {
    screen_ = Screen::Message;
    display.setPortrait(true);
    display.clear();
    drawHeader(title.c_str());
    auto& t = display.text();
    t.setFont(fonts::ui());
    drawWrapped(text, LIST_TOP + 24, display.height());
    display.show(true);
}

int Ui::drawWrapped(const String& text, int y, int maxY, int lineH) {
    auto& t = display.text();
    int start = 0;
    while (start <= int(text.length()) && y <= maxY) {
        int nl = text.indexOf('\n', start);
        String line = text.substring(start, nl < 0 ? text.length() : nl);
        // naive wrap at word boundaries
        while (line.length() && y <= maxY) {
            int cut = line.length();
            while (cut > 0 && t.getUTF8Width(line.substring(0, cut).c_str()) > display.width() - 2 * MARGIN_X) {
                int sp = line.lastIndexOf(' ', cut - 1);
                cut = sp > 0 ? sp : cut - 1;
            }
            if (cut == 0) cut = 1;
            t.drawUTF8(MARGIN_X, y, line.substring(0, cut).c_str());
            y += lineH;
            line = line.substring(cut);
            line.trim();
        }
        if (nl < 0) break;
        if (nl == start) y += 8;   // blank line = paragraph gap
        start = nl + 1;
    }
    return y;
}

void Ui::showMenu() {
    if (screen_ != Screen::Menu) {
        beforeMenu_ = screen_;
        menuSel_ = 0;
    }
    screen_ = Screen::Menu;
    menu_.clear();
    uint8_t fs = storage::fontSize();
    if (beforeMenu_ == Screen::Reader) {
        if (!book_->fullScreen()) {
            menu_.push_back({String("Font size: ") + fonts::sizeName(fs) + "  (smaller)", &Ui::actFontSmaller});
            menu_.push_back({String("Font size: ") + fonts::sizeName(fs) + "  (larger)", &Ui::actFontLarger});
        }
    }
    if (beforeMenu_ != Screen::Reader || !book_->fullScreen())
        menu_.push_back({String("Font: ") + fonts::family(), &Ui::actFont});
    if (beforeMenu_ == Screen::Reader) {
        if (!book_->toc().empty()) menu_.push_back({"Contents", &Ui::actContents});
        menu_.push_back({"Go to start", &Ui::actToStart});
        menu_.push_back({"Library", &Ui::actLibrary});
    } else {
        menu_.push_back({storage::sortRecent() ? "Sort: recently read" : "Sort: by title", &Ui::actSort});
        menu_.push_back({"Rescan card", &Ui::actRescan});
    }
    if (beforeMenu_ != Screen::Reader || !book_->fullScreen())
        menu_.push_back({storage::hyphenate() ? "Hyphenation: on" : "Hyphenation: off", &Ui::actHyphenation});
    menu_.push_back({storage::sleepCover() ? "Sleep screen: cover" : "Sleep screen: page", &Ui::actSleepScreen});
    if (storageError_.isEmpty() && catalog::configured()) menu_.push_back({"Online library", &Ui::actCatalog});
    if (storageError_.isEmpty()) menu_.push_back({"Wi-Fi upload", &Ui::actWifi});
    if (usbdrive::available() && usbdrive::hostConnected()) menu_.push_back({"USB drive", &Ui::actUsb});
    menu_.push_back({"Sleep now", &Ui::actSleep});

    display.setPortrait(true);
    display.clear();
    drawHeader("Menu");
    auto& t = display.text();
    t.setFont(fonts::ui());
    for (int i = 0; i < int(menu_.size()); i++) {
        int y = LIST_TOP + i * ROW_H;
        if (i == menuSel_) {
            display.gfx().fillRect(MARGIN_X - 4, y, display.width() - 2 * MARGIN_X + 8, ROW_H - 2, GxEPD_BLACK);
            t.setForegroundColor(GxEPD_WHITE);
        }
        t.drawUTF8(MARGIN_X, y + ROW_H - 8, menu_[i].label.c_str());
        t.setForegroundColor(GxEPD_BLACK);
    }
    t.setFont(fonts::small());
    t.drawUTF8(MARGIN_X, display.height() - 6, "PREV/NEXT move, OK select, BACK close");
    display.show();
}

// ---------- actions ----------

void Ui::openSelected() {
    if (books_.empty()) return;
    String err;
    book_ = openBook(books_[sel_], err);
    if (!book_) {
        showMessage("Cannot open", books_[sel_].name + "\n\n" + err);
        return;
    }
    storage::markOpened(book_->path());
    book_->restore(storage::loadPosition(book_->path()));
    pages_.clear();
    updateChapters();
    showReader(true);
}

void Ui::savePosition() {
    if (book_)
        storage::savePosition(book_->path(), book_->position(), progress::percent(book_->page(), book_->pageCount()));
}

void Ui::closeBook() {
    savePosition();
    book_.reset();
    pages_.clear();
    display.setPortrait(true);
}

void Ui::turn(int delta) {
    uint32_t before = book_->page();
    book_->goTo(int32_t(before) + delta);
    if (book_->page() == before) return;
    if (++turnsSinceSave_ >= 10 || book_->page() + 1 == book_->pageCount()) {
        savePosition();
        turnsSinceSave_ = 0;
    }
    showReader();
}

void Ui::relayoutBook() {
    book_->relayout();
    pages_.clear();
    updateChapters();
    showReader(true);
}

void Ui::actFontSmaller() {
    uint8_t s = storage::fontSize();
    if (s > 0) storage::setFontSize(s - 1);
    relayoutBook();
}

void Ui::actFontLarger() {
    uint8_t s = storage::fontSize();
    if (s + 1 < fonts::kSizes) storage::setFontSize(s + 1);
    relayoutBook();
}

void Ui::actToStart() {
    book_->goTo(0);
    showReader(true);
}

void Ui::actLibrary() {
    String path = book_ ? book_->path() : String();
    closeBook();
    reloadBooks(path);
    showLibrary(true);
}

void Ui::actFont() {
    fonts::nextFamily();
    if (beforeMenu_ != Screen::Reader) {
        showMenu();
        return;
    }
    relayoutBook();
}

void Ui::actRescan() {
    fonts::begin();   // the card's /fonts may have changed
    reloadBooks("");
    showLibrary(true);
}

void Ui::actSleep() { sleepRequested_ = true; }

bool Ui::takeSleepRequest() {
    bool r = sleepRequested_;
    sleepRequested_ = false;
    return r;
}

void Ui::actSort() {
    storage::setSortRecent(!storage::sortRecent());
    reloadBooks(books_.empty() ? String() : books_[sel_].path);
    showMenu();
}

void Ui::actSleepScreen() {
    storage::setSleepCover(!storage::sleepCover());
    showMenu();
}

void Ui::actHyphenation() {
    storage::setHyphenate(!storage::hyphenate());
    if (beforeMenu_ != Screen::Reader) {
        showMenu();
        return;
    }
    relayoutBook();
}

void Ui::back() {
    if (book_) showReader(true);
    else showLibrary(true);
}

void Ui::showText(const char* title, const char* const* lines, int n, const char* hint) {
    display.setPortrait(true);
    display.clear();
    drawHeader(title);
    auto& t = display.text();
    t.setFont(fonts::ui());
    int y = LIST_TOP + 24;
    for (int i = 0; i < n; i++) {
        if (!lines[i]) { y += 10; continue; }   // nullptr = gap
        String l = lines[i];
        fitText(l, display.width() - 2 * MARGIN_X);
        t.drawUTF8(MARGIN_X, y, l.c_str());
        y += 22;
    }
    t.setFont(fonts::small());
    t.drawUTF8(MARGIN_X, display.height() - 6, hint);
}

// ---------- Wi-Fi upload ----------

void Ui::actWifi() {
    closeBook();
    screen_ = Screen::Wifi;
    const char* lines[] = {"Connecting to Wi-Fi ...", nullptr, "Networks come from", WIFI_FILE " on the card."};
    showText("Wi-Fi upload", lines, 4, "");
    display.show(true);
    String err;
    if (!wifishare::start(err)) {
        screen_ = Screen::Library;
        showMessage("Wi-Fi", err);
        return;
    }
    showWifi();
}

void Ui::showWifi() {
    screen_ = Screen::Wifi;
    String net = "Network: " + wifishare::network();
    String addr = wifishare::address();
    String count = String("Received: ") + wifishare::filesReceived() + " file" + (wifishare::filesReceived() == 1 ? "" : "s");
    String last = wifishare::lastFile();
    const char* lines[] = {net.c_str(), nullptr, "Open in a browser:", addr.c_str(), "http://ereader.local/",
                           nullptr, count.c_str(), last.c_str()};
    showText("Wi-Fi upload", lines, last.length() ? 8 : 7, "BACK stops Wi-Fi");
    display.show();
}

void Ui::actWifiStop() {
    wifishare::stop();
    actRescan();
}

// ---------- USB drive ----------

void Ui::showUsbAsk() {
    screen_ = Screen::UsbAsk;
    const char* lines[] = {"Connected to a computer.", nullptr, "Show the card as a", "USB drive?"};
    showText("USB", lines, 4, "OK: USB drive   BACK: keep reading");
    display.show(true);
}

void Ui::actUsb() {
    closeBook();
    usbdrive::enable();
    showUsb();
}

void Ui::showUsb() {
    screen_ = Screen::Usb;
    const char* lines[] = {"The card is a USB drive now.", nullptr, "Copy books into /books,", "then eject the drive.",
                           nullptr, "The reader is paused", "until then."};
    showText("USB drive", lines, 7, "BACK: stop (eject first!)");
    display.show(true);
}

void Ui::actUsbStop() {
    String err;
    if (!usbdrive::disable(err)) {
        storageError_ = err;
        showMessage("Storage", err + "\n\nRestart the reader.");
        return;
    }
    actRescan();
}

void Ui::poll() {
    if (catalogActive_) {
        if (millis() - catalogInput_ > WIFI_IDLE_MS) leaveCatalog();
        return;
    }
    if (wifishare::active()) {
        wifishare::loop();
        if (screen_ == Screen::Wifi && wifishare::takeChanged()) showWifi();
        if (millis() - wifishare::lastRequestMs() > WIFI_IDLE_MS) actWifiStop();
        return;
    }
    if (usbdrive::active()) {
        if (usbdrive::ejected() || !usbdrive::hostConnected()) actUsbStop();
        return;
    }
    if (screen_ != Screen::UsbAsk && storageError_.isEmpty() && usbdrive::takeHostArrived()) {
        showUsbAsk();
        return;
    }
    if (screen_ == Screen::Reader && book_) prerender();
}

bool Ui::busy() const { return catalogActive_ || wifishare::active() || usbdrive::active() || screen_ == Screen::UsbAsk; }

bool Ui::idle() const {
    if (busy()) return false;
    uint32_t page;
    return !(screen_ == Screen::Reader && book_ && pages_.wanted(book_->page(), book_->pageCount(), page));
}

// ---------- online library (OPDS) ----------

static String sizeText(uint32_t bytes) {
    char s[16];
    if (bytes >= 1048576) snprintf(s, sizeof s, "%.1f MB", bytes / 1048576.0);
    else snprintf(s, sizeof s, "%lu KB", (unsigned long)((bytes + 1023) / 1024));
    return s;
}

void Ui::actCatalog() {
    closeBook();
    String err;
    if (!catalog::readList(catalogs_, err)) {
        showMessage("Online library", err);
        return;
    }
    screen_ = Screen::CatalogMsg;
    const char* lines[] = {"Connecting to Wi-Fi ...", nullptr, "Networks come from", WIFI_FILE " on the card."};
    showText("Online library", lines, 4, "");
    display.show(true);
    if (!net::join(err)) {
        showMessage("Wi-Fi", err);
        return;
    }
    catalogActive_ = true;
    catalogInput_ = millis();
    catalogSel_ = 0;
    catalogSaved_ = "";
    if (catalogs_.size() == 1) {
        enterCatalog(0);
        return;
    }
    showCatalogPick();
}

void Ui::showCatalogPick() {
    screen_ = Screen::CatalogPick;
    feedLoaded_ = false;
    display.setPortrait(true);
    display.clear();
    drawHeader("Online library");
    drawList(int(catalogs_.size()), catalogSel_, [this](int i, String& label, int&, const char*&) {
        label = catalogs_[i].name.c_str();
    });
    display.show(true);
}

void Ui::enterCatalog(int i) {
    catalog::use(catalogs_[i]);
    trail_.clear();
    feedLoaded_ = false;
    openFeed(catalogs_[i].url, true);
}

void Ui::catalogStatus(const String& text) {
    auto& t = display.text();
    int h = 16;
    display.gfx().fillRect(0, display.height() - h, display.width(), h, GxEPD_WHITE);
    t.setFont(fonts::small());
    t.drawUTF8(MARGIN_X, display.height() - 6, text.c_str());
    display.show();
}

bool Ui::openFeed(const std::string& url, bool push) {
    catalogStatus("Loading ...");
    opds::Feed f;
    String err;
    if (!catalog::load(url, f, err)) {
        showCatalogMsg(err);
        return false;
    }
    if (push) {
        if (!trail_.empty()) trail_.back().sel = feedSel_;
        trail_.push_back({url, 0});
        if (trail_.size() > 12) trail_.erase(trail_.begin());
    }
    feed_ = std::move(f);
    feedSel_ = 0;
    feedLoaded_ = true;
    onCard_.assign(feed_.entries.size(), false);
    for (size_t i = 0; i < feed_.entries.size(); i++) onCard_[i] = catalog::onCard(feed_.entries[i]);
    showCatalog();
    return true;
}

void Ui::feedBack() {
    if (trail_.size() < 2) {
        if (catalogs_.size() > 1) showCatalogPick();
        else leaveCatalog();
        return;
    }
    int sel = trail_[trail_.size() - 2].sel;
    std::string url = trail_[trail_.size() - 2].url;
    if (!openFeed(url, false)) return;
    trail_.pop_back();
    int rows = int(feed_.entries.size()) + (feed_.next.empty() ? 0 : 1);
    feedSel_ = std::min(sel, std::max(0, rows - 1));
    showCatalog();
}

void Ui::showCatalog() {
    screen_ = Screen::Catalog;
    display.setPortrait(true);
    display.clear();
    String title = feed_.title.empty() ? String(catalogs_[catalogSel_].name.c_str()) : String(feed_.title.c_str());
    display.text().setFont(fonts::uiBold());
    fitText(title, display.width() - 2 * MARGIN_X - 70);
    drawHeader(title.c_str());
    int count = int(feed_.entries.size());
    if (count == 0 && feed_.next.empty()) {
        display.text().setFont(fonts::ui());
        display.text().drawUTF8(MARGIN_X, LIST_TOP + 30, "Nothing here.");
        display.text().setFont(fonts::small());
        display.text().drawUTF8(MARGIN_X, display.height() - 6, "BACK: up");
        display.show(true);
        return;
    }
    drawList(count + (feed_.next.empty() ? 0 : 1), feedSel_, [this, count](int i, String& label, int&, const char*& tag) {
        if (i == count) {
            label = "More ...";
            return;
        }
        const opds::Entry& e = feed_.entries[i];
        label = e.title.c_str();
        if (!e.download.empty()) tag = onCard_[i] ? "on card" : e.type == "text/plain" ? "TXT" : "EPUB";
        else if (e.otherFormat) tag = "-";
        else tag = ">";
    });
    display.show(true);
}

void Ui::showCatalogBook() {
    screen_ = Screen::CatalogBook;
    const opds::Entry& e = feed_.entries[feedSel_];
    display.setPortrait(true);
    display.clear();
    drawHeader("Book");
    auto& t = display.text();
    int bottom = display.height() - 22;
    t.setFont(fonts::uiBold());
    int y = drawWrapped(e.title.c_str(), LIST_TOP + 22, LIST_TOP + 22 + 2 * 22, 22);
    t.setFont(fonts::ui());
    if (!e.author.empty()) y = drawWrapped(e.author.c_str(), y, y, 20);
    String info;
    if (e.download.empty()) info = "Not offered as EPUB or text";
    else info = String(e.type == "text/plain" ? "TXT" : "EPUB") + (e.size ? " \xc2\xb7 " + sizeText(e.size) : String()) +
                (onCard_[feedSel_] ? " \xc2\xb7 on the card" : "");
    t.setFont(fonts::small());
    y = drawWrapped(info, y + 4, y + 4, 18);
    if (catalogNote_.length()) {
        t.setFont(fonts::uiBold());
        y = drawWrapped(catalogNote_, y + 6, y + 6 + 3 * 20);
    }
    if (!e.summary.empty()) {
        display.gfx().drawFastHLine(MARGIN_X, y, display.width() - 2 * MARGIN_X, GxEPD_BLACK);
        t.setFont(fonts::small());
        drawWrapped(e.summary.c_str(), y + 18, bottom - 8, 17);
    }
    t.setFont(fonts::small());
    const char* hint = e.download.empty() ? "BACK: list"
                       : onCard_[feedSel_] ? "OK: read   MENU: load again   BACK: list"
                                           : "OK: download   BACK: list";
    t.drawUTF8(MARGIN_X, display.height() - 6, hint);
    display.show(true);
}

void Ui::showCatalogMsg(const String& text) {
    screen_ = Screen::CatalogMsg;
    display.setPortrait(true);
    display.clear();
    drawHeader("Online library");
    display.text().setFont(fonts::ui());
    drawWrapped(text, LIST_TOP + 24, display.height() - 30);
    display.text().setFont(fonts::small());
    display.text().drawUTF8(MARGIN_X, display.height() - 6, "Any button: back");
    display.show(true);
}

void Ui::downloadSelected() {
    const opds::Entry& e = feed_.entries[feedSel_];
    uint32_t lastDraw = 0;
    int lastStep = -1;
    auto progress = [&](uint32_t done, int32_t total) {
        // a partial refresh takes a few hundred ms: at most every 10 % or 256 KB, and once a second
        int step = total > 0 ? int(uint64_t(done) * 10 / uint32_t(total)) : int(done / 262144);
        if (step == lastStep || (lastStep >= 0 && millis() - lastDraw < 1000)) return;
        lastStep = step;
        lastDraw = millis();
        String s = "Downloading " + sizeText(done);
        if (total > 0) s += " of " + sizeText(uint32_t(total)) + " (" + String(int(uint64_t(done) * 100 / uint32_t(total))) + " %)";
        catalogStatus(s);
    };
    String path, err;
    if (catalog::download(e, path, err, progress)) {
        onCard_[feedSel_] = true;
        catalogSaved_ = path;
        catalogNote_ = "Saved as " + path.substring(path.lastIndexOf('/') + 1);
    } else {
        catalogNote_ = err;
    }
    catalogInput_ = millis();
    showCatalogBook();
}

void Ui::catalogOk() {
    int count = int(feed_.entries.size());
    if (feedSel_ == count) {
        // next page: replaces this one in the trail, BACK goes up, not to the previous page
        std::string next = feed_.next;
        if (openFeed(next, false) && !trail_.empty()) trail_.back().url = next;
        return;
    }
    if (feedSel_ < 0 || feedSel_ >= count) return;
    const opds::Entry& e = feed_.entries[feedSel_];
    if (!e.download.empty() || e.otherFormat) {
        catalogNote_ = "";
        showCatalogBook();
    } else if (!e.nav.empty()) {
        openFeed(e.nav, true);
    }
}

void Ui::leaveCatalog(const String& selectPath) {
    catalogActive_ = false;
    feed_ = opds::Feed();
    onCard_.clear();
    trail_.clear();
    feedLoaded_ = false;
    http::forget();
    net::leave();
    reloadBooks(selectPath.length() ? selectPath : catalogSaved_);
}

void Ui::handleCatalog(const ButtonEvent& e) {
    catalogInput_ = millis();
    int step = e.longPress ? 10 : 1;
    switch (screen_) {
        case Screen::CatalogPick: {
            int n = int(catalogs_.size());
            switch (e.button) {
                case Btn::Next: catalogSel_ = std::min(n - 1, catalogSel_ + step); showCatalogPick(); break;
                case Btn::Prev: catalogSel_ = std::max(0, catalogSel_ - step); showCatalogPick(); break;
                case Btn::Ok: enterCatalog(catalogSel_); break;
                case Btn::Back: case Btn::Menu: leaveCatalog(); showLibrary(true); break;
                default: break;
            }
            break;
        }
        case Screen::Catalog: {
            int rows = int(feed_.entries.size()) + (feed_.next.empty() ? 0 : 1);
            switch (e.button) {
                case Btn::Next: if (rows) { feedSel_ = std::min(rows - 1, feedSel_ + step); showCatalog(); } break;
                case Btn::Prev: if (rows) { feedSel_ = std::max(0, feedSel_ - step); showCatalog(); } break;
                case Btn::Ok: catalogOk(); break;
                case Btn::Back: feedBack(); if (!catalogActive_) showLibrary(true); break;
                case Btn::Menu: leaveCatalog(); showLibrary(true); break;
                default: break;
            }
            break;
        }
        case Screen::CatalogBook: {
            const opds::Entry& b = feed_.entries[feedSel_];
            bool have = onCard_[feedSel_];
            if (e.button == Btn::Back) {
                showCatalog();
            } else if (e.button == Btn::Ok && have) {
                String path = catalog::pathFor(b);
                leaveCatalog(path);
                if (!books_.empty() && books_[sel_].path == path) openSelected();
                else showLibrary(true);
            } else if ((e.button == Btn::Ok && !b.download.empty()) || (e.button == Btn::Menu && have)) {
                downloadSelected();
            }
            break;
        }
        case Screen::CatalogMsg:
            if (feedLoaded_) showCatalog();
            else if (catalogActive_ && catalogs_.size() > 1) showCatalogPick();
            else {
                leaveCatalog();
                showLibrary(true);
            }
            break;
        default:
            break;
    }
}

// ---------- input ----------

void Ui::handle(const ButtonEvent& e) {
    if (e.button == Btn::None) return;
    switch (screen_) {
        case Screen::Library:
            if (books_.empty() && e.button != Btn::Menu) return;
            switch (e.button) {
                case Btn::Next: sel_ = (sel_ + (e.longPress ? 10 : 1)) % int(books_.size()); showLibrary(); break;
                case Btn::Prev: sel_ = (sel_ - (e.longPress ? 10 : 1) + 10 * int(books_.size())) % int(books_.size()); showLibrary(); break;
                case Btn::Ok: openSelected(); break;
                case Btn::Menu: showMenu(); break;
                default: break;
            }
            break;
        case Screen::Reader:
            switch (e.button) {
                case Btn::Next: turn(e.longPress ? 10 : 1); break;
                case Btn::Prev: turn(e.longPress ? -10 : -1); break;
                case Btn::Menu: case Btn::Ok: showMenu(); break;
                case Btn::Back: actLibrary(); break;
                default: break;
            }
            break;
        case Screen::Menu:
            switch (e.button) {
                case Btn::Next: menuSel_ = (menuSel_ + 1) % int(menu_.size()); showMenu(); break;
                case Btn::Prev: menuSel_ = (menuSel_ + int(menu_.size()) - 1) % int(menu_.size()); showMenu(); break;
                case Btn::Ok: (this->*menu_[menuSel_].action)(); break;
                case Btn::Back: case Btn::Menu:
                    if (beforeMenu_ == Screen::Reader && book_) showReader(true); else showLibrary(true);
                    break;
                default: break;
            }
            break;
        case Screen::Toc: {
            int n = int(book_->toc().size());
            switch (e.button) {
                case Btn::Next: tocSel_ = std::min(n - 1, tocSel_ + (e.longPress ? 10 : 1)); showToc(); break;
                case Btn::Prev: tocSel_ = std::max(0, tocSel_ - (e.longPress ? 10 : 1)); showToc(); break;
                case Btn::Ok:
                    book_->restore(book_->toc()[tocSel_].pos);
                    savePosition();
                    showReader(true);
                    break;
                case Btn::Back: showMenu(); break;
                case Btn::Menu: showReader(true); break;
                default: break;
            }
            break;
        }
        case Screen::Message:
            if (storageError_.length()) return;   // nothing to go back to
            back();
            break;
        case Screen::Wifi:
            if (e.button == Btn::Back) actWifiStop();
            break;
        case Screen::UsbAsk:
            if (e.button == Btn::Ok) {
                actUsb();
            } else if (e.button == Btn::Back) {
                usbdrive::decline();
                back();
            }
            break;
        case Screen::Usb:
            if (e.button == Btn::Back) actUsbStop();
            break;
        case Screen::CatalogPick:
        case Screen::Catalog:
        case Screen::CatalogBook:
        case Screen::CatalogMsg:
            handleCatalog(e);
            break;
    }
}

// ---------- sleep / resume ----------

bool Ui::prepareSleep() {
    savePosition();
    if (storage::sleepCover() && storageError_.isEmpty()) {
        const BookEntry* e = nullptr;
        if (book_) {
            for (const auto& b : books_)
                if (b.path == book_->path()) e = &b;
        } else if (screen_ == Screen::Library && !books_.empty()) {
            e = &books_[sel_];
        }
        if (e && covers::drawFull(*e)) {
            display.show(true);
            return true;
        }
    }
    if (book_) {
        // the buffer may hold a page drawn in advance: draw the current one again
        if (screen_ != Screen::Reader) showReader(true);
        else composeReader();
        // small "sleeping" mark in the status line so the device does not look frozen
        if (!book_->fullScreen()) {
            display.gfx().fillRect(display.width() / 2 - 30, display.height() - STATUS_H + 4, 60, STATUS_H - 4, GxEPD_WHITE);
            display.text().setFont(fonts::small());
            display.text().drawUTF8(display.width() / 2 - 22, display.height() - 5, "sleeping");
            display.show();
        }
    } else {
        display.setPortrait(true);
        display.clear();
        display.text().setFont(fonts::uiBold());
        display.text().drawUTF8(MARGIN_X, display.height() / 2, "Sleeping");
        display.text().setFont(fonts::ui());
        display.text().drawUTF8(MARGIN_X, display.height() / 2 + 26, "Press any button to wake up.");
        display.show(true);
    }
    return false;
}

void Ui::redraw() {
    if (screen_ == Screen::Reader && book_) showReader(true);
    else showLibrary(true);
}

const char* Ui::openPath() const { return book_ ? book_->path().c_str() : ""; }
uint32_t Ui::openPosition() const { return book_ ? book_->position() : 0; }

bool Ui::resume(const char* path, uint32_t position) {
    reloadBooks(path);
    if (books_.empty() || books_[sel_].path != path) return false;
    String err;
    book_ = openBook(books_[sel_], err);
    if (!book_) return false;
    book_->restore(position);
    pages_.clear();
    updateChapters();
    screen_ = Screen::Reader;
    return true;
}
