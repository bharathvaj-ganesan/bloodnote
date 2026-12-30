// Bloodnote's small AppKit shim: only what `ui.WindowHost` does not offer.
//
// - turns ui's floating panel into an ordinary note card (level, Spaces, corners, edge resizing)
// - reports trackpad gesture phases, menu commands and system changes through one small queue
// - builds the menu bar from data, opens links, asks a yes/no question
// - downloads one small file at a time over macOS's own TLS (Blood's isn't audited yet)
//
// Everything runs on the main thread. After queuing, the shim posts one `UI_EV_HOTKEY` with id
// `BN_WAKE` so Blood's event loop takes a turn and drains the queue with `bn_next`.
#import <AppKit/AppKit.h>
#include <math.h>
#include <stdint.h>
#include <string.h>

void *blood_mac_nswindow(uint64_t host);
uint64_t blood_ui_post_event(uint64_t host, uint64_t kind, uint64_t mods, int64_t a, int64_t b);

enum { UI_EV_HOTKEY_KIND = 11, BN_WAKE = 9000 };
// Kinds read by `bloodnote.native.Event`. Keep in step with src/native.blood.
enum {
    BN_EV_SCROLL = 1,   // a = gesture phase bits, x/y = deltas in points
    BN_EV_COMMAND = 2,  // a = command number of a menu item
    BN_EV_APPEARANCE = 3, // a = 1 when the system is dark
    BN_EV_FRAME = 4,    // the note window moved or changed size
    BN_EV_ACTIVE = 5,   // a = 1 when the app became active, 0 when it stopped being so
    BN_EV_FETCHED = 6,  // a download ended; a = 1 when its bytes wait in bn_fetched
};

typedef struct { uint32_t kind; int32_t a; double x, y; } BnEvent;

static uint64_t g_host = 0;
static BnEvent g_queue[256];
static uint32_t g_head = 0, g_count = 0;
static bool g_wake_sent = false;
static bool g_translucent = false;
static bool g_take_scroll = true;
static NSMenu *g_menu_open = nil;

static NSWindow *win_of(uint64_t host) { return host ? (__bridge NSWindow *)blood_mac_nswindow(host) : nil; }

static void push(uint32_t kind, int32_t a, double x, double y) {
    if (g_count > 0) {
        BnEvent *last = &g_queue[(g_head + g_count - 1) % 256];
        // Frames only matter once, and two moves of one gesture add up.
        if (kind == BN_EV_FRAME && last->kind == kind) goto wake;
        if (kind == BN_EV_SCROLL && last->kind == kind && last->a == a) { last->x += x; last->y += y; goto wake; }
    }
    if (g_count == 256) { g_head = (g_head + 1) % 256; g_count--; }
    g_queue[(g_head + g_count++) % 256] = (BnEvent){ kind, a, x, y };
wake:
    if (!g_wake_sent && g_host) {
        g_wake_sent = true;
        blood_ui_post_event(g_host, UI_EV_HOTKEY_KIND, 0, BN_WAKE, 0);
    }
}

// Takes the oldest event; returns 0 when there is none.
uint64_t bn_next(double *out, uint64_t cap) {
    if (cap < 4) return 0;
    if (g_count == 0) { g_wake_sent = false; return 0; }
    BnEvent e = g_queue[g_head];
    g_head = (g_head + 1) % 256;
    g_count--;
    out[0] = e.kind; out[1] = e.a; out[2] = e.x; out[3] = e.y;
    return 1;
}

@interface BnTarget : NSObject
@end
@implementation BnTarget
- (void)command:(NSMenuItem *)item { push(BN_EV_COMMAND, (int32_t)item.tag, 0, 0); }
- (void)frame:(NSNotification *)n { (void)n; push(BN_EV_FRAME, 0, 0, 0); }
- (void)appearance:(NSNotification *)n {
    (void)n;
    // The new value is only readable after this notification has been handled.
    dispatch_async(dispatch_get_main_queue(), ^{
        NSString *v = [[NSUserDefaults standardUserDefaults] stringForKey:@"AppleInterfaceStyle"];
        push(BN_EV_APPEARANCE, [v isEqualToString:@"Dark"] ? 1 : 0, 0, 0);
    });
}
- (void)active:(NSNotification *)n { (void)n; push(BN_EV_ACTIVE, 1, 0, 0); }
- (void)inactive:(NSNotification *)n { (void)n; push(BN_EV_ACTIVE, 0, 0, 0); }
@end
static BnTarget *g_target = nil;

static int32_t phase_bits(NSEventPhase p) {
    return (p & NSEventPhaseBegan ? 1 : 0) | (p & NSEventPhaseChanged ? 2 : 0)
         | (p & (NSEventPhaseEnded | NSEventPhaseCancelled) ? 4 : 0) | (p & NSEventPhaseMayBegin ? 8 : 0);
}

// ui's event loop answers scroll events itself and drops their gesture phase on the way to
// `on_input`, but the page must know when the fingers lift. This view lies over the note and is
// there for scroll events only: every other hit test falls through to ui's own view.
@interface BnScrollView : NSView
@end
@implementation BnScrollView
- (NSView *)hitTest:(NSPoint)p {
    return g_take_scroll && NSApp.currentEvent.type == NSEventTypeScrollWheel && NSPointInRect(p, self.frame) ? self : nil;
}
- (BOOL)acceptsFirstResponder { return NO; }
- (void)scrollWheel:(NSEvent *)e {
    double unit = e.hasPreciseScrollingDeltas ? 1.0 : 40.0;
    int32_t bits = phase_bits(e.phase) | (phase_bits(e.momentumPhase) << 4) | (e.hasPreciseScrollingDeltas ? 256 : 0);
    push(BN_EV_SCROLL, bits, e.scrollingDeltaX * unit, e.scrollingDeltaY * unit);
}
@end
static BnScrollView *g_scroll = nil;

// Scroll events go to the note (1) or to ui's own scrolling lists (0).
void bn_take_scroll(uint64_t on) { g_take_scroll = on != 0; }

static void apply_card(NSWindow *w) {
    NSView *root = w.contentView;
    root.wantsLayer = YES;
    root.layer.cornerRadius = 10.0;
    root.layer.cornerCurve = kCACornerCurveContinuous;
    root.layer.masksToBounds = YES;
    root.layer.borderWidth = 0.5;
    root.layer.borderColor = [NSColor colorWithWhite:0.5 alpha:0.25].CGColor;
    [w invalidateShadow];
}

// Makes the window of `host` the note card, and starts reporting its events.
uint64_t bn_attach(uint64_t host) {
    NSWindow *w = win_of(host);
    if (!w) return 0;
    @autoreleasepool {
        g_host = host;
        if (!g_target) {
            g_target = [BnTarget new];
            NSNotificationCenter *nc = [NSNotificationCenter defaultCenter];
            [nc addObserver:g_target selector:@selector(frame:) name:NSWindowDidMoveNotification object:w];
            [nc addObserver:g_target selector:@selector(frame:) name:NSWindowDidResizeNotification object:w];
            [nc addObserver:g_target selector:@selector(active:) name:NSApplicationDidBecomeActiveNotification object:nil];
            [nc addObserver:g_target selector:@selector(inactive:) name:NSApplicationDidResignActiveNotification object:nil];
            [[NSDistributedNotificationCenter defaultCenter] addObserver:g_target selector:@selector(appearance:)
                name:@"AppleInterfaceThemeChangedNotification" object:nil];
        }
        if (!g_scroll) {
            g_scroll = [[BnScrollView alloc] initWithFrame:w.contentView.bounds];
            g_scroll.autoresizingMask = NSViewWidthSizable | NSViewHeightSizable;
            [w.contentView addSubview:g_scroll];
        }
        w.level = NSNormalWindowLevel;
        w.collectionBehavior = NSWindowCollectionBehaviorMoveToActiveSpace | NSWindowCollectionBehaviorFullScreenAuxiliary;
        w.styleMask |= NSWindowStyleMaskMiniaturizable;
        w.hasShadow = YES;
        w.animationBehavior = NSWindowAnimationBehaviorUtilityWindow;
        apply_card(w);
    }
    return 1;
}

// Puts the note above other apps' windows, or back among them.
void bn_set_pinned(uint64_t host, uint64_t on) {
    win_of(host).level = on ? NSFloatingWindowLevel : NSNormalWindowLevel;
}

// Puts the caret's window in front on the Space the person is looking at.
void bn_focus(uint64_t host) {
    @autoreleasepool {
        NSWindow *w = win_of(host);
        if (!w) return;
        if (w.miniaturized) [w deminiaturize:nil];
        [NSApp unhide:nil];
        [w makeKeyAndOrderFront:nil];
        [NSApp activateIgnoringOtherApps:YES];
    }
}

// Gives the keyboard back to the app that had it before.
void bn_yield(void) { @autoreleasepool { [NSApp hide:nil]; } }

uint64_t bn_is_key(uint64_t host) { NSWindow *w = win_of(host); return w && w.isVisible && w.isKeyWindow && NSApp.isActive; }
void bn_minimize(uint64_t host) { [win_of(host) miniaturize:nil]; }

// Window frame in global points with the origin at the bottom left: x, y, w, h.
uint64_t bn_frame(uint64_t host, double *out, uint64_t cap) {
    NSWindow *w = win_of(host);
    if (!w || cap < 4) return 0;
    NSRect r = w.frame;
    out[0] = r.origin.x; out[1] = r.origin.y; out[2] = r.size.width; out[3] = r.size.height;
    return 1;
}

// Sets the frame, first moved onto a screen when `clamp` and none shows it.
void bn_set_frame(uint64_t host, double x, double y, double w, double h, uint64_t clamp) {
    @autoreleasepool {
        NSWindow *win = win_of(host);
        if (!win) return;
        NSRect r = NSMakeRect(x, y, w, h);
        if (clamp) {
            bool seen = false;
            for (NSScreen *s in NSScreen.screens) {
                NSRect hit = NSIntersectionRect(s.visibleFrame, r);
                if (hit.size.width > 60 && hit.size.height > 60) seen = true;
            }
            if (!seen) {
                NSRect s = (NSScreen.mainScreen ?: NSScreen.screens.firstObject).visibleFrame;
                r.origin = NSMakePoint(NSMidX(s) - w / 2, NSMidY(s) - h / 2);
            }
        }
        [win setFrame:r display:YES];
        [win invalidateShadow];
    }
}

// Pointer in global points, and whether the left button is down.
uint64_t bn_pointer(double *out, uint64_t cap) {
    if (cap < 2) return 0;
    NSPoint p = NSEvent.mouseLocation;
    out[0] = p.x; out[1] = p.y;
    return NSEvent.pressedMouseButtons & 1;
}

// Hands a drag that began in the note to AppKit, so Spaces and window tiling work.
void bn_drag_window(uint64_t host) {
    @autoreleasepool {
        NSWindow *w = win_of(host);
        if (!w || !(NSEvent.pressedMouseButtons & 1)) return;
        NSEvent *e = [NSEvent mouseEventWithType:NSEventTypeLeftMouseDown location:w.mouseLocationOutsideOfEventStream
            modifierFlags:0 timestamp:NSProcessInfo.processInfo.systemUptime windowNumber:w.windowNumber
            context:nil eventNumber:0 clickCount:1 pressure:1.0];
        [w performWindowDragWithEvent:e];
    }
}

// Two-way diagonal resize pointers, which ui.PointerCursor does not have. 0 = falling, 1 = rising.
void bn_cursor_diagonal(uint64_t rising) {
    if (@available(macOS 15.0, *)) {
        NSCursorFrameResizePosition p = rising ? NSCursorFrameResizePositionTopRight : NSCursorFrameResizePositionBottomRight;
        [[NSCursor frameResizeCursorFromPosition:p inDirections:NSCursorFrameResizeDirectionsAll] set];
    }
}

uint64_t bn_system_dark(void) {
    NSString *v = [[NSUserDefaults standardUserDefaults] stringForKey:@"AppleInterfaceStyle"];
    return [v isEqualToString:@"Dark"];
}

static NSString *text_of(const uint8_t *s, uint64_t n) {
    return [[NSString alloc] initWithBytes:s length:n encoding:NSUTF8StringEncoding] ?: @"";
}

uint64_t bn_resources(uint8_t *out, uint64_t cap) {
    @autoreleasepool {
        NSData *d = [NSBundle.mainBundle.resourcePath dataUsingEncoding:NSUTF8StringEncoding];
        if (!d || d.length > cap) return 0;
        memcpy(out, d.bytes, d.length);
        return d.length;
    }
}

// The PostScript name of the system's monospaced or proportional font; `face`: 1 bold, 2 italic.
uint64_t bn_system_font(uint64_t mono, uint64_t face, uint8_t *out, uint64_t cap) {
    @autoreleasepool {
        NSFontWeight weight = face & 1 ? NSFontWeightBold : NSFontWeightRegular;
        NSFont *f = mono ? [NSFont monospacedSystemFontOfSize:15 weight:weight] : [NSFont systemFontOfSize:15 weight:weight];
        // Asked for by its traits, the proportional italic answers with a name that can't be used.
        if (!mono && face & 2) {
            f = [NSFont fontWithName:face & 1 ? @".AppleSystemUIFontBoldItalic" : @".AppleSystemUIFontItalic" size:15] ?: f;
        } else if (face & 2) {
            NSFontDescriptorSymbolicTraits traits = f.fontDescriptor.symbolicTraits | NSFontDescriptorTraitItalic;
            f = [NSFont fontWithDescriptor:[f.fontDescriptor fontDescriptorWithSymbolicTraits:traits] size:15] ?: f;
        }
        NSData *d = [f.fontName dataUsingEncoding:NSUTF8StringEncoding];
        if (!d || d.length > cap) return 0;
        memcpy(out, d.bytes, d.length);
        return d.length;
    }
}

// Ascent, descent, x-height and width of a 0 at `size` points, whether all characters are as wide,
// and how far a d reaches up and a g down. `spec` is a file when it has a slash, else a PostScript name. Returns 0 when there is no
// such font: macOS would quietly use another one.
uint64_t bn_font_shape(const uint8_t *spec, uint64_t n, double size, double *out, uint64_t cap) {
    if (cap < 7) return 0;
    @autoreleasepool {
        NSString *name = [[NSString alloc] initWithBytes:spec length:n encoding:NSUTF8StringEncoding];
        if (!name) return 0;
        CTFontRef font = NULL;
        if ([name containsString:@"/"]) {
            NSArray *all = CFBridgingRelease(CTFontManagerCreateFontDescriptorsFromURL((__bridge CFURLRef)[NSURL fileURLWithPath:name]));
            if (all.count) font = CTFontCreateWithFontDescriptor((__bridge CTFontDescriptorRef)all[0], size, NULL);
        } else {
            NSFont *f = [NSFont fontWithName:name size:size];
            if (f) font = (CTFontRef)CFBridgingRetain(f);
        }
        if (!font) return 0;
        UniChar chars[4] = { '0', 'i', 'd', 'g' };
        CGGlyph g[4] = { 0 };
        CTFontGetGlyphsForCharacters(font, chars, g, 4);
        CGSize w[4];
        CGRect box[4];
        CTFontGetAdvancesForGlyphs(font, kCTFontOrientationHorizontal, g, w, 4);
        CTFontGetBoundingRectsForGlyphs(font, kCTFontOrientationHorizontal, g, box, 4);
        out[0] = CTFontGetAscent(font);
        out[1] = CTFontGetDescent(font);
        out[2] = CTFontGetXHeight(font);
        out[3] = w[0].width;
        out[4] = fabs(w[0].width - w[1].width) < 0.01 ? 1 : 0;
        out[5] = CGRectGetMaxY(box[2]);
        out[6] = -CGRectGetMinY(box[3]);
        CFRelease(font);
        return 1;
    }
}

static NSData *g_fetched = nil;

// Downloads `url` in the background: no cookies, no cache, nothing sent but the request itself.
void bn_fetch(const uint8_t *url, uint64_t n) {
    @autoreleasepool {
        NSURL *u = [NSURL URLWithString:text_of(url, n)];
        NSURLSessionConfiguration *c = NSURLSessionConfiguration.ephemeralSessionConfiguration;
        c.timeoutIntervalForRequest = 15;
        c.timeoutIntervalForResource = 30;
        c.HTTPShouldSetCookies = NO;
        c.URLCache = nil;
        NSURLSession *s = [NSURLSession sessionWithConfiguration:c];
        void (^end)(NSData *) = ^(NSData *d) {
            dispatch_async(dispatch_get_main_queue(), ^{ g_fetched = d; push(BN_EV_FETCHED, d ? 1 : 0, 0, 0); });
        };
        if (!u) { end(nil); return; }
        [[s dataTaskWithURL:u completionHandler:^(NSData *d, NSURLResponse *r, NSError *e) {
            bool ok = !e && [r isKindOfClass:NSHTTPURLResponse.class] && ((NSHTTPURLResponse *)r).statusCode == 200;
            end(ok ? d : nil);
        }] resume];
        [s finishTasksAndInvalidate];
    }
}

// Hands the downloaded bytes over once; 0 when there are none or they don't fit.
uint64_t bn_fetched(uint8_t *out, uint64_t cap) {
    NSData *d = g_fetched;
    g_fetched = nil;
    if (!d || d.length > cap) return 0;
    memcpy(out, d.bytes, d.length);
    return d.length;
}

uint64_t bn_open_url(const uint8_t *s, uint64_t n) {
    @autoreleasepool {
        NSURL *u = [NSURL URLWithString:text_of(s, n)];
        return u && [[NSWorkspace sharedWorkspace] openURL:u];
    }
}

uint64_t bn_reveal(const uint8_t *s, uint64_t n) {
    @autoreleasepool { return [[NSWorkspace sharedWorkspace] openURL:[NSURL fileURLWithPath:text_of(s, n) isDirectory:YES]]; }
}

// Asks before something that removes notes. Bit 0: confirmed. Bit 1: "don't ask again" ticked.
uint64_t bn_confirm(const uint8_t *title, uint64_t tn, const uint8_t *body, uint64_t bn,
                    const uint8_t *yes, uint64_t yn, uint64_t suppress) {
    @autoreleasepool {
        NSAlert *a = [NSAlert new];
        a.messageText = text_of(title, tn);
        a.informativeText = text_of(body, bn);
        [a addButtonWithTitle:text_of(yes, yn)].hasDestructiveAction = YES;
        [a addButtonWithTitle:@"Cancel"];
        a.showsSuppressionButton = suppress != 0;
        a.window.level = NSModalPanelWindowLevel;
        NSModalResponse r = [a runModal];
        return (r == NSAlertFirstButtonReturn ? 1 : 0) | (a.suppressionButton.state == NSControlStateValueOn ? 2 : 0);
    }
}

// Menu bar, built from data. Edit's own Undo..Select All items stay ui's; more are added below them.
void bn_menu_begin(const uint8_t *title, uint64_t n) {
    @autoreleasepool {
        NSString *t = text_of(title, n);
        NSMenuItem *top = [NSApp.mainMenu itemWithTitle:t];
        for (NSMenuItem *i in NSApp.mainMenu.itemArray) if ([i.submenu.title isEqualToString:t]) top = i;
        if (!top) {
            top = [NSMenuItem new];
            top.submenu = [[NSMenu alloc] initWithTitle:t];
            NSInteger at = NSApp.mainMenu.numberOfItems;
            for (NSMenuItem *i in NSApp.mainMenu.itemArray)
                if ([i.submenu.title isEqualToString:@"Window"]) at = [NSApp.mainMenu indexOfItem:i];
            [NSApp.mainMenu insertItem:top atIndex:at];
        }
        g_menu_open = top.submenu;
    }
}

void bn_menu_clear(void) { [g_menu_open removeAllItems]; }
void bn_menu_separator(void) { [g_menu_open addItem:[NSMenuItem separatorItem]]; }

// `mods` bits: 1 Command, 2 Shift, 4 Option, 8 Control. `at` below 0 adds at the end.
void bn_menu_item(const uint8_t *title, uint64_t n, uint32_t key, uint32_t mods, int32_t command, int32_t at) {
    @autoreleasepool {
        NSString *k = @"";
        if (key) { unichar c = (unichar)key; k = [NSString stringWithCharacters:&c length:1]; }
        NSMenuItem *i = [[NSMenuItem alloc] initWithTitle:text_of(title, n) action:@selector(command:) keyEquivalent:k];
        i.keyEquivalentModifierMask = (mods & 1 ? NSEventModifierFlagCommand : 0) | (mods & 2 ? NSEventModifierFlagShift : 0)
            | (mods & 4 ? NSEventModifierFlagOption : 0) | (mods & 8 ? NSEventModifierFlagControl : 0);
        i.target = g_target;
        i.tag = command;
        if (at < 0) [g_menu_open addItem:i]; else [g_menu_open insertItem:i atIndex:at];
    }
}

void bn_menu_check(int32_t command, uint64_t on) {
    for (NSMenuItem *top in NSApp.mainMenu.itemArray) {
        NSMenuItem *i = [top.submenu itemWithTag:command];
        if (i) i.state = on ? NSControlStateValueOn : NSControlStateValueOff;
    }
}

// Behind-window material under the note. `opacity` is how much of the card colour stays, 0..1.
void bn_translucent(uint64_t host, uint64_t on, uint64_t dark) {
    @autoreleasepool {
        NSWindow *w = win_of(host);
        if (!w) return;
        g_translucent = on != 0;
        for (NSView *v in w.contentView.subviews) {
            if ([v isKindOfClass:[NSVisualEffectView class]]) {
                NSVisualEffectView *e = (NSVisualEffectView *)v;
                e.hidden = !on;
                if (on) {
                    e.frame = w.contentView.bounds;
                    e.autoresizingMask = NSViewWidthSizable | NSViewHeightSizable;
                    e.material = NSVisualEffectMaterialHUDWindow;
                    e.state = NSVisualEffectStateActive;
                    e.appearance = [NSAppearance appearanceNamed:dark ? NSAppearanceNameVibrantDark : NSAppearanceNameVibrantLight];
                }
            } else if ([v isMemberOfClass:[NSView class]]) {
                v.hidden = on != 0; // ui's opaque backing
            }
        }
        apply_card(w);
    }
}

// Test input: AppKit events like those of a trackpad, mouse and keyboard, for this app only.
void bn_fake_scroll(uint64_t host, double dx, double dy, uint64_t phase, uint64_t momentum) {
    @autoreleasepool {
        NSWindow *w = win_of(host);
        if (!w) return;
        CGEventRef e = CGEventCreateScrollWheelEvent2(NULL, kCGScrollEventUnitPixel, 2, (int32_t)lround(dy), (int32_t)lround(dx), 0);
        if (!e) return;
        CGEventSetIntegerValueField(e, kCGScrollWheelEventIsContinuous, 1);
        CGEventSetIntegerValueField(e, kCGScrollWheelEventScrollPhase, (int64_t)phase);
        CGEventSetIntegerValueField(e, kCGScrollWheelEventMomentumPhase, (int64_t)momentum);
        NSEvent *n = [NSEvent eventWithCGEvent:e];
        CFRelease(e);
        if (n) [g_scroll scrollWheel:n];
    }
}

void bn_fake_mouse(uint64_t host, uint32_t kind, double x, double y, uint32_t mods, uint64_t clicks) {
    @autoreleasepool {
        NSWindow *w = win_of(host);
        if (!w) return;
        NSEventType t = kind == 0 ? NSEventTypeMouseMoved : kind == 1 ? NSEventTypeLeftMouseDown
            : kind == 2 ? NSEventTypeLeftMouseDragged : NSEventTypeLeftMouseUp;
        NSEventModifierFlags f = (mods & 1 ? NSEventModifierFlagCommand : 0) | (mods & 2 ? NSEventModifierFlagShift : 0)
            | (mods & 4 ? NSEventModifierFlagOption : 0) | (mods & 8 ? NSEventModifierFlagControl : 0);
        NSEvent *e = [NSEvent mouseEventWithType:t location:NSMakePoint(x, w.frame.size.height - y) modifierFlags:f
            timestamp:NSProcessInfo.processInfo.systemUptime windowNumber:w.windowNumber context:nil eventNumber:0
            clickCount:(NSInteger)clicks pressure:kind == 1 ? 1.0 : 0.0];
        [NSApp postEvent:e atStart:NO];
    }
}

void bn_fake_key(uint64_t host, const uint8_t *chars, uint64_t n, uint32_t keycode, uint32_t mods) {
    @autoreleasepool {
        NSWindow *w = win_of(host);
        if (!w) return;
        NSEventModifierFlags f = (mods & 1 ? NSEventModifierFlagCommand : 0) | (mods & 2 ? NSEventModifierFlagShift : 0)
            | (mods & 4 ? NSEventModifierFlagOption : 0) | (mods & 8 ? NSEventModifierFlagControl : 0);
        NSString *s = text_of(chars, n);
        for (int up = 0; up < 2; up++) {
            NSEvent *e = [NSEvent keyEventWithType:up ? NSEventTypeKeyUp : NSEventTypeKeyDown location:NSZeroPoint modifierFlags:f
                timestamp:NSProcessInfo.processInfo.systemUptime windowNumber:w.windowNumber context:nil characters:s
                charactersIgnoringModifiers:s isARepeat:NO keyCode:(unsigned short)keycode];
            [NSApp postEvent:e atStart:NO];
        }
    }
}

// Text from an input method: still being composed, or committed.
void bn_fake_ime(uint64_t host, const uint8_t *text, uint64_t n, uint64_t commit) {
    @autoreleasepool {
        for (NSView *v in win_of(host).contentView.subviews) {
            if (![v conformsToProtocol:@protocol(NSTextInputClient)]) continue;
            NSView<NSTextInputClient> *c = (NSView<NSTextInputClient> *)v;
            NSString *s = text_of(text, n);
            NSRange none = NSMakeRange(NSNotFound, 0);
            if (commit) [c insertText:s replacementRange:none];
            else [c setMarkedText:s selectedRange:NSMakeRange(s.length, 0) replacementRange:none];
            NSRect r = [c firstRectForCharacterRange:NSMakeRange(0, 0) actualRange:NULL];
            fprintf(stderr, "candidates at %.0f %.0f\n", r.origin.x - v.window.frame.origin.x, NSMaxY(v.window.frame) - r.origin.y);
            return;
        }
    }
}

// One line about the window, for scripts.
void bn_log(uint64_t host) {
    NSWindow *w = win_of(host);
    NSRect f = w.frame;
    fprintf(stderr, "window %.0f %.0f %.0f %.0f key %d visible %d hidden %d level %ld\n", f.origin.x, f.origin.y, f.size.width, f.size.height,
        w.isKeyWindow, w.isVisible, NSApp.isHidden, (long)w.level);
    NSCursor *c = NSCursor.currentCursor;
    fprintf(stderr, "pointer %s\n", c == NSCursor.pointingHandCursor ? "hand" : c == NSCursor.IBeamCursor ? "text" : c == NSCursor.arrowCursor ? "arrow" : "other");
}
