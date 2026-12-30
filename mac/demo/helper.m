// What the demo needs and the bridge doesn't have: test images, clipboards of its own, and a stand-in
// for the person who clicks, drags and changes the appearance. The person's clipboard isn't touched.
#import <AppKit/AppKit.h>
#import <Quartz/Quartz.h>
#import <UniformTypeIdentifiers/UniformTypeIdentifiers.h>

static NSString *str(const uint8_t *p, size_t n) { return [[NSString alloc] initWithBytes:p length:n encoding:NSUTF8StringEncoding]; }

static NSData *picture(NSString *text, NSBitmapImageFileType type) {
    NSBitmapImageRep *rep = [[NSBitmapImageRep alloc] initWithBitmapDataPlanes:NULL pixelsWide:1200 pixelsHigh:400 bitsPerSample:8
        samplesPerPixel:4 hasAlpha:YES isPlanar:NO colorSpaceName:NSDeviceRGBColorSpace bytesPerRow:0 bitsPerPixel:0];
    [NSGraphicsContext saveGraphicsState];
    NSGraphicsContext.currentContext = [NSGraphicsContext graphicsContextWithBitmapImageRep:rep];
    [NSColor.whiteColor set];
    NSRectFill(NSMakeRect(0, 0, 1200, 400));
    [text drawInRect:NSMakeRect(60, 40, 1080, 320)
        withAttributes:@{NSFontAttributeName : [NSFont systemFontOfSize:64], NSForegroundColorAttributeName : NSColor.blackColor}];
    [NSGraphicsContext restoreGraphicsState];
    return [rep representationUsingType:type properties:@{}];
}

// kind: 0 PNG, 1 JPEG, 2 GIF, 3 BMP (which the bridge refuses)
int32_t bloodnote_demo_picture(const uint8_t *path, size_t n, const uint8_t *text, size_t tn, uint32_t kind) {
    NSBitmapImageFileType types[] = {NSBitmapImageFileTypePNG, NSBitmapImageFileTypeJPEG, NSBitmapImageFileTypeGIF, NSBitmapImageFileTypeBMP};
    return [picture(str(text, tn), types[kind]) writeToFile:str(path, n) atomically:YES];
}

// Puts `text` on a clipboard of the demo's own, with an extra type when `marker` isn't empty.
void bloodnote_demo_copy(const uint8_t *board, size_t n, const uint8_t *text, size_t tn, const uint8_t *marker, size_t mn) {
    NSPasteboard *b = [NSPasteboard pasteboardWithName:str(board, n)];
    NSPasteboardItem *item = [NSPasteboardItem new];
    [item setString:str(text, tn) forType:NSPasteboardTypeString];
    [item setString:[NSString stringWithFormat:@"{\\rtf1 %@}", str(text, tn)] forType:NSPasteboardTypeRTF];
    if (mn) [item setString:@"" forType:str(marker, mn)];
    [b clearContents];
    [b writeObjects:@[ item ]];
}

void bloodnote_demo_copy_picture(const uint8_t *board, size_t n, const uint8_t *text, size_t tn) {
    NSPasteboard *b = [NSPasteboard pasteboardWithName:str(board, n)];
    [b clearContents];
    [b setData:picture(str(text, tn), NSBitmapImageFileTypePNG) forType:NSPasteboardTypePNG];
}

void bloodnote_demo_free_board(const uint8_t *board, size_t n) { [[NSPasteboard pasteboardWithName:str(board, n)] releaseGlobally]; }

// Changes only this app's appearance, not the person's.
void bloodnote_demo_appearance(uint32_t dark) {
    NSApp.appearance = [NSAppearance appearanceNamed:dark ? NSAppearanceNameDarkAqua : NSAppearanceNameAqua];
}

static NSWindow *status_window(void) {
    for (NSWindow *w in NSApp.windows) if ([w.className containsString:@"StatusBar"]) return w;
    return nil;
}

// Sends a click to the menu bar item without moving the person's mouse. When a menu opens, its
// first entry is chosen.
int32_t bloodnote_demo_click(uint32_t right) {
    NSWindow *w = status_window();
    if (!w) return 0;
    static id watcher;
    if (!watcher) watcher = [NSNotificationCenter.defaultCenter addObserverForName:NSMenuDidBeginTrackingNotification object:nil queue:nil
        usingBlock:^(NSNotification *note) {
            NSMenu *menu = note.object;
            NSTimer *t = [NSTimer timerWithTimeInterval:0.4 repeats:NO block:^(NSTimer *timer) {
                (void)timer;
                [menu cancelTrackingWithoutAnimation];
                [menu performActionForItemAtIndex:0];
            }];
            [NSRunLoop.currentRunLoop addTimer:t forMode:NSRunLoopCommonModes];
        }];
    NSEventType types[2] = {right ? NSEventTypeRightMouseDown : NSEventTypeLeftMouseDown, right ? NSEventTypeRightMouseUp : NSEventTypeLeftMouseUp};
    for (int i = 0; i < 2; i++) {
        [NSApp postEvent:[NSEvent mouseEventWithType:types[i] location:NSMakePoint(NSWidth(w.frame) / 2, NSHeight(w.frame) / 2)
            modifierFlags:0 timestamp:NSProcessInfo.processInfo.systemUptime windowNumber:w.windowNumber context:nil eventNumber:i clickCount:1 pressure:1]
            atStart:NO];
    }
    return 1;
}

int32_t bloodnote_demo_policy(void) { return (int32_t)NSApp.activationPolicy; }

@interface DemoDrag : NSObject
@property(strong) NSPasteboard *draggingPasteboard;
@property(weak) NSWindow *draggingDestinationWindow;
@property NSPoint draggingLocation;
@end
@implementation DemoDrag
@end

// Drops the image files at `path`, one a line, on the first `ui` window, through the calls that AppKit would make.
int32_t bloodnote_demo_drop(const uint8_t *path, size_t n) {
    NSPasteboard *b = [NSPasteboard pasteboardWithUniqueName];
    [b clearContents];
    NSMutableArray *files = [NSMutableArray array];
    for (NSString *one in [str(path, n) componentsSeparatedByString:@"\n"]) [files addObject:[NSURL fileURLWithPath:one]];
    [b writeObjects:files];
    DemoDrag *drag = [DemoDrag new];
    drag.draggingPasteboard = b;
    int32_t done = 0;
    for (NSWindow *w in NSApp.windows) {
        drag.draggingDestinationWindow = w;
        drag.draggingLocation = NSMakePoint(40, NSHeight(w.contentView.frame) - 30); // 40, 30 from the top left
        id<NSDraggingDestination> target = (id)w; // the window, to see that it hands the drag to its delegate
        if (![w.delegate respondsToSelector:@selector(performDragOperation:)]) continue;
        done = [target draggingEntered:(id)drag] == NSDragOperationCopy;
        [target draggingExited:(id)drag];
        done = done && [target draggingEntered:(id)drag] == NSDragOperationCopy && [target performDragOperation:(id)drag];
        break;
    }
    [b releaseGlobally];
    return done;
}

// A JPEG as a phone writes it: lying on its side, with a place, a camera and a comment in it.
int32_t bloodnote_demo_photograph(const uint8_t *path, size_t n) {
    NSBitmapImageRep *rep = [NSBitmapImageRep imageRepWithData:picture(@"A photograph", NSBitmapImageFileTypePNG)];
    CGImageDestinationRef to = CGImageDestinationCreateWithURL((CFURLRef)[NSURL fileURLWithPath:str(path, n)], (CFStringRef)UTTypeJPEG.identifier, 1, NULL);
    CGImageDestinationAddImage(to, rep.CGImage, (CFDictionaryRef)@{
        (id)kCGImagePropertyOrientation : @6,
        (id)kCGImagePropertyGPSDictionary : @{(id)kCGImagePropertyGPSLatitude : @48.2, (id)kCGImagePropertyGPSLatitudeRef : @"N"},
        (id)kCGImagePropertyExifDictionary : @{(id)kCGImagePropertyExifUserComment : @"private words"},
        (id)kCGImagePropertyTIFFDictionary : @{(id)kCGImagePropertyTIFFMake : @"private camera"},
    });
    int32_t ok = CGImageDestinationFinalize(to);
    CFRelease(to);
    return ok;
}

// How many private things an image file says: a place, a comment, a camera.
int32_t bloodnote_demo_private(const uint8_t *bytes, size_t n) {
    CGImageSourceRef source = CGImageSourceCreateWithData((CFDataRef)[NSData dataWithBytes:bytes length:n], NULL);
    if (!source) return -1;
    NSDictionary *info = CFBridgingRelease(CGImageSourceCopyPropertiesAtIndex(source, 0, NULL));
    CFRelease(source);
    return (info[(id)kCGImagePropertyGPSDictionary] != nil) + (info[(id)kCGImagePropertyExifDictionary][(id)kCGImagePropertyExifUserComment] != nil)
        + (info[(id)kCGImagePropertyTIFFDictionary][(id)kCGImagePropertyTIFFMake] != nil);
}

// Whether Quick Look is open with a file that is there. Closes it.
int32_t bloodnote_demo_preview(void) {
    if (!QLPreviewPanel.sharedPreviewPanelExists) return 0;
    QLPreviewPanel *panel = QLPreviewPanel.sharedPreviewPanel;
    NSURL *file = panel.dataSource ? [panel.dataSource previewPanel:panel previewItemAtIndex:0].previewItemURL : nil;
    int32_t shown = panel.visible && [NSFileManager.defaultManager fileExistsAtPath:file.path];
    [panel orderOut:nil];
    return shown;
}

int32_t bloodnote_demo_pdf_has(const uint8_t *path, size_t n, const uint8_t *text, size_t tn) {
    PDFDocument *doc = [[PDFDocument alloc] initWithURL:[NSURL fileURLWithPath:str(path, n)]];
    return [doc.string containsString:str(text, tn)] ? (int32_t)doc.pageCount : 0;
}
