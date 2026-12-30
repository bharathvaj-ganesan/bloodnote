// C interface between host.blood and bloodnote_mac.m. Text goes in as UTF-8 (pointer, length).
//
// Nothing here waits for slow work: a slow call returns a job number at once and reports later with
// a BN_EVENT_DONE event. Calls that touch AppKit must come from the main thread.
#pragma once
#include <stddef.h>
#include <stdint.h>

// Keep these numbers in step with `error_from` in host.blood.
enum {
    BN_OK = 0,
    BN_ERR_WRONG_THREAD = -1,
    BN_ERR_NOT_STARTED = -2,
    BN_ERR_INVALID = -3,
    BN_ERR_NO_IMAGE = -4,
    BN_ERR_BAD_IMAGE = -5,
    BN_ERR_NO_TEXT = -6,
    BN_ERR_TOO_LARGE = -7,
    BN_ERR_NOT_PERMITTED = -8,
    BN_ERR_NO_APP = -9,
    BN_ERR_FILE = -10,
    BN_ERR_NO_BUNDLE = -11,
    BN_ERR_NO_WINDOW = -12,
    BN_ERR_FAILED = -13,
};

enum {
    BN_EVENT_STATUS_CLICK = 1,  // value: 0 left button, 1 right button (only without a menu)
    BN_EVENT_MENU_ITEM = 2,     // id: the menu item's id
    BN_EVENT_CLIP_TEXT = 3,     // text
    BN_EVENT_CLIP_SKIPPED = 4,  // value: BN_SKIP_*
    BN_EVENT_URL = 5,           // text, or code BN_ERR_TOO_LARGE
    BN_EVENT_APPEARANCE = 6,    // value: 1 dark, 0 light
    BN_EVENT_DRAG_OVER = 7,
    BN_EVENT_DRAG_LEFT = 8,
    BN_EVENT_DROPPED = 9,       // id: the job that the drop started, value and aux: where, x and y in points
                                // from the window's top left, code: 1 for further files of the same drop
    BN_EVENT_DONE = 10,         // id: job, code, value: BN_DONE_*, aux, text (result or error message)
};

enum { BN_SKIP_SECRET = 0, BN_SKIP_NOT_TEXT = 1, BN_SKIP_TOO_LARGE = 2 };
enum { BN_DONE_TEXT = 1, BN_DONE_SAVED = 2, BN_DONE_SENT = 3, BN_DONE_OPENED = 4, BN_DONE_LOGIN = 5,
       BN_DONE_PICTURE = 6,     // aux: see BN_PICTURE_AUX, text: 32 letters of name, then the file's bytes
       BN_DONE_PIXELS = 7 };    // text: rows of 8-bit sRGB RGBA, alpha not multiplied in
// w and h in pixels, how many of them to a point, and 1 for a JPEG or 0 for a PNG
#define BN_PICTURE_AUX(w, h, scale, jpeg) ((uint64_t)(w) | (uint64_t)(h) << 24 | (uint64_t)(scale) << 48 | (uint64_t)(jpeg) << 56)
enum { BN_CLIP_TEXT = 1, BN_CLIP_IMAGE = 2, BN_CLIP_FILES = 4, BN_CLIP_DENIED = 8 };
enum { BN_LOGIN_READ = 0, BN_LOGIN_ON = 1, BN_LOGIN_OFF = 2 };

typedef struct {
    uint32_t kind;
    int32_t code;
    uint64_t id;
    uint64_t value;
    uint64_t aux;
    uint64_t text_len;
} BnEvent;

int32_t bloodnote_mac_start(void); // a descriptor that is readable while events wait, or BN_ERR_*
void bloodnote_mac_stop(void);
int32_t bloodnote_mac_next(BnEvent *out);                 // 1 and an event, or 0
uint64_t bloodnote_mac_text(uint8_t *out, size_t cap);    // the text of the event `next` last gave

uint64_t bloodnote_mac_recognize_file(const uint8_t *path, size_t path_len);
uint64_t bloodnote_mac_recognize_clipboard(const uint8_t *board, size_t board_len);
uint64_t bloodnote_mac_recognize_bytes(const uint8_t *bytes, size_t bytes_len);
int32_t bloodnote_mac_accept_drops(uint32_t as_text); // what a dropped image becomes: its text, or a picture

// Pictures for a note. Importing decodes, turns upright, scales down to 4096 pixels a side and writes
// a new PNG or JPEG, so nothing of the original's metadata is left.
uint64_t bloodnote_mac_import_file(const uint8_t *path, size_t path_len);
uint64_t bloodnote_mac_import_clipboard(const uint8_t *board, size_t board_len, uint64_t index);
// An imported picture as w by h pixels to draw.
uint64_t bloodnote_mac_pixels(const uint8_t *bytes, size_t bytes_len, uint32_t w, uint32_t h);
// The same at once, for running without a window: BN_OK and the result as `bloodnote_mac_text` gives it.
int32_t bloodnote_mac_import_file_now(const uint8_t *path, size_t path_len, uint64_t *aux, size_t aux_len, uint64_t *text_len, size_t text_len_len);
int32_t bloodnote_mac_pixels_now(const uint8_t *bytes, size_t bytes_len, uint32_t w, uint32_t h);
int32_t bloodnote_mac_show_picture(const uint8_t *bytes, size_t bytes_len, const uint8_t *name, size_t name_len, uint32_t quiet);

// What is on the clipboard: BN_CLIP_* flags, how many image files, the change count, and the length of
// its text, which `bloodnote_mac_text` gives.
int32_t bloodnote_mac_clipboard_look(const uint8_t *board, size_t board_len, uint64_t *out, size_t cap);
// Puts text, or with `bytes` a picture, on the clipboard. The change count, or below 0 an error.
int64_t bloodnote_mac_copy(const uint8_t *board, size_t board_len, const uint8_t *text, size_t text_len,
                           const uint8_t *bytes, size_t bytes_len);
// A menu at the pointer: titles split by line breaks, `-` for a separator. The line chosen, or -1.
int32_t bloodnote_mac_popup(const uint8_t *titles, size_t titles_len);

int32_t bloodnote_mac_watch_clipboard(uint32_t on, const uint8_t *board, size_t board_len);
int32_t bloodnote_mac_skip_clipboard(void);

int32_t bloodnote_mac_set_policy(uint32_t in_dock);
int32_t bloodnote_mac_menu_clear(void);
int32_t bloodnote_mac_menu_add(uint32_t id, const uint8_t *title, size_t title_len, uint32_t flags);
int32_t bloodnote_mac_status_show(const uint8_t *image, size_t image_len, const uint8_t *symbol, size_t symbol_len,
                                  const uint8_t *tip, size_t tip_len);
int32_t bloodnote_mac_status_hide(void);
int32_t bloodnote_mac_status_frame(double *out, size_t cap); // item x y w h, then its screen's usable x y w h

uint64_t bloodnote_mac_write_file(const uint8_t *path, size_t path_len, const uint8_t *bytes, size_t bytes_len);
// Pictures of the next PDF, in the order of the U+FFFC characters that stand for them in its text.
void bloodnote_mac_pdf_picture(const uint8_t *bytes, size_t bytes_len, double points_wide);
uint64_t bloodnote_mac_write_pdf(const uint8_t *path, size_t path_len, const uint8_t *title, size_t title_len,
                                 const uint8_t *text, size_t text_len);
uint64_t bloodnote_mac_send_to_notes(const uint8_t *title, size_t title_len, const uint8_t *html, size_t html_len,
                                     uint32_t describe_only);
uint64_t bloodnote_mac_open_url(const uint8_t *url, size_t url_len);

uint64_t bloodnote_mac_login_item(uint32_t change);
int32_t bloodnote_mac_is_dark(void);
