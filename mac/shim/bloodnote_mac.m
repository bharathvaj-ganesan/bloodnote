// The one Objective-C file of `bloodnote_mac`. See bloodnote_mac.h for the rules.
#import <AppKit/AppKit.h>
#import <CommonCrypto/CommonDigest.h>
#import <CoreServices/CoreServices.h>
#import <CoreText/CoreText.h>
#import <ImageIO/ImageIO.h>
#import <Quartz/Quartz.h>
#import <ServiceManagement/ServiceManagement.h>
#import <UniformTypeIdentifiers/UniformTypeIdentifiers.h>
#import <Vision/Vision.h>
#include <fcntl.h>
#include <objc/runtime.h>
#include <pthread.h>
#include <stdatomic.h>
#include <unistd.h>
#include "bloodnote_mac.h"

#define MAX_TEXT_BYTES (16u * 1024u * 1024u)
#define MAX_CLIP_BYTES (1024u * 1024u)
#define MAX_URL_BYTES (1024u * 1024u)
#define MAX_IMAGE_BYTES (100u * 1024u * 1024u)
#define MAX_IMAGE_PIXELS (100u * 1000u * 1000u)
#define MAX_SIDE 4096.0

// ---------------------------------------------------------------------------------------------
// Events: a locked queue, and a pipe that stays readable while the queue isn't empty.

@interface BnItem : NSObject {
@public
    BnEvent event;
    NSData *text;
}
@end
@implementation BnItem
@end

static pthread_mutex_t g_lock = PTHREAD_MUTEX_INITIALIZER;
static NSMutableArray<BnItem *> *g_queue;
static NSData *g_text; // the text of the event handed out last
static int g_pipe[2] = {-1, -1};
static _Atomic uint64_t g_next_job = 1;

static void post_data(BnEvent event, NSData *data) {
    BnItem *item = [BnItem new];
    item->text = data;
    event.text_len = item->text.length;
    item->event = event;
    pthread_mutex_lock(&g_lock);
    if (g_queue) {
        [g_queue addObject:item];
        if (g_queue.count == 1) (void)write(g_pipe[1], "!", 1);
    }
    pthread_mutex_unlock(&g_lock);
}

static void post(BnEvent event, NSString *text) {
    post_data(event, [text dataUsingEncoding:NSUTF8StringEncoding allowLossyConversion:YES]);
}

static void done(uint64_t job, uint64_t what, uint64_t aux, NSString *text) {
    post((BnEvent){.kind = BN_EVENT_DONE, .id = job, .value = what, .aux = aux}, text);
}

static void failed(uint64_t job, int32_t code, NSString *why) {
    post((BnEvent){.kind = BN_EVENT_DONE, .code = code, .id = job}, why);
}

static uint64_t new_job(void) { return atomic_fetch_add(&g_next_job, 1); }

static void in_background(dispatch_block_t work) {
    dispatch_async(dispatch_get_global_queue(QOS_CLASS_USER_INITIATED, 0), ^{
        @autoreleasepool { work(); }
    });
}

// One after the other, so several pictures arrive in the order they were copied, and only one large
// one is in memory at a time.
static void in_order(dispatch_block_t work) {
    static dispatch_queue_t line;
    static dispatch_once_t once;
    dispatch_once(&once, ^{ line = dispatch_queue_create("bloodnote.pictures", dispatch_queue_attr_make_with_qos_class(DISPATCH_QUEUE_SERIAL, QOS_CLASS_USER_INITIATED, 0)); });
    dispatch_async(line, ^{ @autoreleasepool { work(); } });
}

// nil for text that isn't UTF-8 or holds a NUL, which no path, title or note may contain.
static NSString *string(const uint8_t *p, size_t n) {
    if (n == 0) return @"";
    if (!p || n > MAX_TEXT_BYTES || memchr(p, 0, n)) return nil;
    return [[NSString alloc] initWithBytes:p length:n encoding:NSUTF8StringEncoding];
}

static NSString *absolute_path(const uint8_t *p, size_t n) {
    NSString *path = string(p, n);
    return path.isAbsolutePath ? path : nil;
}

static int32_t ready_on_main(void) {
    if (!NSThread.isMainThread) return BN_ERR_WRONG_THREAD;
    return g_queue ? BN_OK : BN_ERR_NOT_STARTED;
}

int32_t bloodnote_mac_next(BnEvent *out) {
    pthread_mutex_lock(&g_lock);
    BnItem *item = g_queue.firstObject;
    if (item) {
        [g_queue removeObjectAtIndex:0];
        *out = item->event;
        g_text = item->text;
    }
    if (g_queue && g_queue.count == 0) {
        char drain[16];
        while (read(g_pipe[0], drain, sizeof drain) > 0) {}
    }
    pthread_mutex_unlock(&g_lock);
    return item ? 1 : 0;
}

uint64_t bloodnote_mac_text(uint8_t *out, size_t cap) {
    pthread_mutex_lock(&g_lock);
    NSData *text = g_text;
    g_text = nil;
    pthread_mutex_unlock(&g_lock);
    if (!text.length || text.length > cap) return 0;
    memcpy(out, text.bytes, text.length);
    return text.length;
}

// ---------------------------------------------------------------------------------------------
// Text recognition

static void recognize(uint64_t job, CGImageSourceRef source) {
    CGImageRef image = source ? CGImageSourceCreateImageAtIndex(source, 0, NULL) : NULL;
    if (!image) { failed(job, BN_ERR_BAD_IMAGE, @"macOS can't read this image"); return; }
    NSDictionary *info = CFBridgingRelease(CGImageSourceCopyPropertiesAtIndex(source, 0, NULL));
    NSNumber *turned = info[(id)kCGImagePropertyOrientation];
    VNRecognizeTextRequest *request = [VNRecognizeTextRequest new];
    request.recognitionLevel = VNRequestTextRecognitionLevelAccurate;
    request.usesLanguageCorrection = YES;
    request.automaticallyDetectsLanguage = YES;
    VNImageRequestHandler *handler =
        [[VNImageRequestHandler alloc] initWithCGImage:image
                                           orientation:turned ? turned.unsignedIntValue : kCGImagePropertyOrientationUp
                                               options:@{}];
    NSError *error = nil;
    BOOL ok = [handler performRequests:@[ request ] error:&error];
    CGImageRelease(image);
    if (!ok) { failed(job, BN_ERR_FAILED, error.localizedDescription); return; }
    NSMutableArray<NSString *> *lines = [NSMutableArray array];
    for (VNRecognizedTextObservation *seen in request.results) {
        NSString *line = [seen topCandidates:1].firstObject.string;
        if (line.length) [lines addObject:line];
    }
    if (!lines.count) { failed(job, BN_ERR_NO_TEXT, @"no text in this image"); return; }
    done(job, BN_DONE_TEXT, 0, [lines componentsJoinedByString:@"\n"]);
}

// Best first: a picture on the clipboard is often there in several of these.
static NSArray<UTType *> *image_types(void) {
    return @[ UTTypePNG, UTTypeJPEG, UTTypeHEIC, UTTypeHEIF, UTTypeWebP, UTTypeGIF, UTTypeTIFF ];
}

static NSArray<NSString *> *image_type_names(void) {
    NSMutableArray *names = [NSMutableArray array];
    for (UTType *type in image_types()) [names addObject:type.identifier];
    return names;
}

// Checks what the image is before decoding it: kinds the manual lists, one frame, a sane size.
// A source to release, or NULL with `code` and `why`.
static CGImageSourceRef open_image(NSData *data, int32_t *code, NSString **why) {
    if (data.length > MAX_IMAGE_BYTES) { *code = BN_ERR_TOO_LARGE; *why = @"the image file is over 100 MB"; return NULL; }
    *code = BN_ERR_BAD_IMAGE;
    CGImageSourceRef source = CGImageSourceCreateWithData((CFDataRef)data, NULL);
    if (!source) { *why = @"macOS can't read this image"; return NULL; }
    UTType *type = [UTType typeWithIdentifier:(__bridge NSString *)CGImageSourceGetType(source) ?: @""];
    BOOL known = [image_types() containsObject:type] && !([type isEqual:UTTypeGIF] && CGImageSourceGetCount(source) != 1);
    NSDictionary *info = CFBridgingRelease(CGImageSourceCopyPropertiesAtIndex(source, 0, NULL));
    double pixels = [info[(id)kCGImagePropertyPixelWidth] doubleValue] * [info[(id)kCGImagePropertyPixelHeight] doubleValue];
    if (!known) *why = @"only PNG, JPEG, HEIC, TIFF, WebP and still GIF images can be read";
    else if (pixels < 1) *why = @"macOS can't read this image";
    else if (pixels > MAX_IMAGE_PIXELS) { *code = BN_ERR_TOO_LARGE; *why = @"the image is over 100 megapixels"; }
    else { *code = BN_OK; return source; }
    CFRelease(source);
    return NULL;
}

static void recognize_data(uint64_t job, NSData *data) {
    int32_t code; NSString *why = nil;
    CGImageSourceRef source = open_image(data, &code, &why);
    if (!source) { failed(job, code, why); return; }
    recognize(job, source);
    CFRelease(source);
}

static NSData *read_image_file(NSURL *url, int32_t *code, NSString **why) {
    NSNumber *regular = nil, *size = nil;
    NSError *error = nil;
    *code = BN_ERR_FILE;
    // A pipe or a device would block the read forever.
    if (![url getResourceValue:&regular forKey:NSURLIsRegularFileKey error:&error] || !regular.boolValue) {
        *why = error.localizedDescription ?: @"not a file";
        return nil;
    }
    [url getResourceValue:&size forKey:NSURLFileSizeKey error:nil];
    if (size.unsignedLongLongValue > MAX_IMAGE_BYTES) {
        *code = BN_ERR_TOO_LARGE;
        *why = @"the image file is over 100 MB";
        return nil;
    }
    NSData *data = [NSData dataWithContentsOfURL:url options:0 error:&error];
    if (!data) *why = error.localizedDescription;
    return data;
}

static void recognize_url(uint64_t job, NSURL *url) {
    int32_t code; NSString *why = nil;
    NSData *data = read_image_file(url, &code, &why);
    if (data) recognize_data(job, data);
    else failed(job, code, why);
}

uint64_t bloodnote_mac_recognize_bytes(const uint8_t *bytes, size_t len) {
    @autoreleasepool {
        uint64_t job = new_job();
        NSData *data = [NSData dataWithBytes:bytes length:len];
        in_background(^{ recognize_data(job, data); });
        return job;
    }
}

// ---------------------------------------------------------------------------------------------
// Pictures for a note

static CGContextRef canvas(size_t w, size_t h) {
    CGColorSpaceRef srgb = CGColorSpaceCreateWithName(kCGColorSpaceSRGB);
    CGContextRef out = CGBitmapContextCreate(NULL, w, h, 8, w * 4, srgb, (uint32_t)kCGImageAlphaPremultipliedLast | (uint32_t)kCGBitmapByteOrder32Big);
    CGColorSpaceRelease(srgb);
    if (out) CGContextSetInterpolationQuality(out, kCGInterpolationHigh);
    return out;
}

// Upright, and at most `side` pixels wide and high. ImageIO scales while it decodes.
static CGImageRef decoded(CGImageSourceRef source, double side) {
    return CGImageSourceCreateThumbnailAtIndex(source, 0, (CFDictionaryRef)@{
        (id)kCGImageSourceCreateThumbnailFromImageAlways : @YES, (id)kCGImageSourceCreateThumbnailWithTransform : @YES,
        (id)kCGImageSourceThumbnailMaxPixelSize : @(side), (id)kCGImageSourceShouldCache : @NO,
    });
}

static NSData *encoded(CGImageRef image, UTType *type) {
    NSMutableData *out = [NSMutableData data];
    CGImageDestinationRef to = CGImageDestinationCreateWithData((CFMutableDataRef)out, (CFStringRef)type.identifier, 1, NULL);
    if (!to) return nil;
    CGImageDestinationAddImage(to, image, (CFDictionaryRef)@{(id)kCGImageDestinationLossyCompressionQuality : @0.9});
    BOOL ok = CGImageDestinationFinalize(to);
    CFRelease(to);
    return ok ? out : nil;
}

// The picture drawn afresh into plain sRGB and written again: no place, camera, owner, comment, thumbnail
// or name of a display goes along. Photographs become JPEG, what may have sharp edges stays lossless.
static int32_t import_data(NSData *data, uint64_t *aux, NSData **out, NSString **why) {
    int32_t code;
    CGImageSourceRef source = open_image(data, &code, why);
    if (!source) return code;
    UTType *type = [UTType typeWithIdentifier:(__bridge NSString *)CGImageSourceGetType(source)];
    NSDictionary *info = CFBridgingRelease(CGImageSourceCopyPropertiesAtIndex(source, 0, NULL));
    double w = [info[(id)kCGImagePropertyPixelWidth] doubleValue], h = [info[(id)kCGImagePropertyPixelHeight] doubleValue];
    CGImageRef image = decoded(source, fmin(fmax(w, h), MAX_SIDE));
    CFRelease(source);
    *why = @"macOS can't read this image";
    if (!image) return BN_ERR_BAD_IMAGE;
    // Asked of the file: a decoded HEIC has room for alpha even when it is a photograph.
    BOOL jpeg = ![info[(id)kCGImagePropertyHasAlpha] boolValue] && ![@[ UTTypePNG, UTTypeGIF, UTTypeTIFF ] containsObject:type];
    size_t wide = CGImageGetWidth(image), high = CGImageGetHeight(image);
    CGContextRef page = canvas(wide, high);
    if (page) CGContextDrawImage(page, CGRectMake(0, 0, wide, high), image);
    CGImageRelease(image);
    CGImageRef clean = page ? CGBitmapContextCreateImage(page) : NULL;
    CGContextRelease(page);
    NSData *file = clean ? encoded(clean, jpeg ? UTTypeJPEG : UTTypePNG) : nil;
    CGImageRelease(clean);
    if (!file) return BN_ERR_BAD_IMAGE;
    // Screenshots of a Retina display say 144 dots an inch.
    int scale = [info[(id)kCGImagePropertyDPIWidth] doubleValue] >= 119 ? 2 : 1;
    *aux = BN_PICTURE_AUX(wide, high, scale, jpeg);
    uint8_t hash[CC_SHA256_DIGEST_LENGTH];
    CC_SHA256(file.bytes, (CC_LONG)file.length, hash);
    char name[32];
    for (int i = 0; i < 16; i++) { name[2 * i] = (char)('a' + (hash[i] >> 4)); name[2 * i + 1] = (char)('a' + (hash[i] & 15)); }
    NSMutableData *all = [NSMutableData dataWithBytes:name length:sizeof name];
    [all appendData:file];
    *out = all;
    return BN_OK;
}

static void import_job(uint64_t job, NSData *data) {
    uint64_t aux = 0; NSData *out = nil; NSString *why = nil;
    int32_t code = import_data(data, &aux, &out, &why);
    if (code != BN_OK) failed(job, code, why);
    else post_data((BnEvent){.kind = BN_EVENT_DONE, .id = job, .value = BN_DONE_PICTURE, .aux = aux}, out);
}

static void import_url(uint64_t job, NSURL *url) {
    int32_t code; NSString *why = nil;
    NSData *data = read_image_file(url, &code, &why);
    if (data) import_job(job, data);
    else failed(job, code, why);
}

uint64_t bloodnote_mac_import_file(const uint8_t *path, size_t path_len) {
    @autoreleasepool {
        uint64_t job = new_job();
        NSString *file = absolute_path(path, path_len);
        if (!file) failed(job, BN_ERR_INVALID, @"the path must be absolute");
        else in_order(^{ import_url(job, [NSURL fileURLWithPath:file]); });
        return job;
    }
}

static void keep_text(NSData *data) {
    pthread_mutex_lock(&g_lock);
    g_text = data;
    pthread_mutex_unlock(&g_lock);
}

int32_t bloodnote_mac_import_file_now(const uint8_t *path, size_t path_len, uint64_t *aux, size_t aux_len, uint64_t *text_len, size_t text_len_len) {
    @autoreleasepool {
        NSString *file = string(path, path_len), *why = nil; // a script may count from where it runs
        if (!file.length || !aux_len || !text_len_len) return BN_ERR_INVALID;
        int32_t code;
        NSData *data = read_image_file([NSURL fileURLWithPath:file], &code, &why), *out = nil;
        if (!data) return code;
        code = import_data(data, aux, &out, &why);
        keep_text(out);
        *text_len = out.length;
        return code;
    }
}

static NSData *pixels(NSData *file, size_t w, size_t h) {
    if (!w || !h || w > 8192 || h > 8192) return nil;
    CGImageSourceRef source = CGImageSourceCreateWithData((CFDataRef)file, NULL);
    CGImageRef image = source ? decoded(source, (double)(w > h ? w : h)) : NULL;
    if (source) CFRelease(source);
    CGContextRef page = image ? canvas(w, h) : NULL;
    if (page) CGContextDrawImage(page, CGRectMake(0, 0, w, h), image);
    CGImageRelease(image);
    if (!page) return nil;
    uint8_t *p = CGBitmapContextGetData(page);
    for (size_t i = 0; i < w * h * 4; i += 4) {
        uint32_t a = p[i + 3];
        if (a == 0 || a == 255) continue;
        for (size_t c = 0; c < 3; c++) { uint32_t x = (p[i + c] * 255u + a / 2) / a; p[i + c] = (uint8_t)(x > 255 ? 255 : x); }
    }
    NSData *out = [NSData dataWithBytes:p length:w * h * 4];
    CGContextRelease(page);
    return out;
}

uint64_t bloodnote_mac_pixels(const uint8_t *bytes, size_t len, uint32_t w, uint32_t h) {
    @autoreleasepool {
        uint64_t job = new_job();
        NSData *file = [NSData dataWithBytes:bytes length:len];
        in_background(^{
            NSData *out = pixels(file, w, h);
            if (out) post_data((BnEvent){.kind = BN_EVENT_DONE, .id = job, .value = BN_DONE_PIXELS}, out);
            else failed(job, BN_ERR_BAD_IMAGE, @"the picture can't be decoded");
        });
        return job;
    }
}

int32_t bloodnote_mac_pixels_now(const uint8_t *bytes, size_t len, uint32_t w, uint32_t h) {
    @autoreleasepool {
        NSData *out = pixels([NSData dataWithBytes:bytes length:len], w, h);
        keep_text(out);
        return out ? BN_OK : BN_ERR_BAD_IMAGE;
    }
}

uint64_t bloodnote_mac_recognize_file(const uint8_t *path, size_t path_len) {
    @autoreleasepool {
        uint64_t job = new_job();
        NSString *file = absolute_path(path, path_len);
        if (!file) failed(job, BN_ERR_INVALID, @"the path must be absolute");
        else in_background(^{ recognize_url(job, [NSURL fileURLWithPath:file]); });
        return job;
    }
}

static NSPasteboard *pasteboard(const uint8_t *name, size_t len) {
    NSString *s = string(name, len);
    return s.length ? [NSPasteboard pasteboardWithName:s] : NSPasteboard.generalPasteboard;
}

// Since macOS 15.4 a person can forbid an app to read the clipboard. Asked by name, so that older
// SDKs build this too: NSPasteboardAccessBehaviorAlwaysDeny is 3.
static BOOL reading_denied(NSPasteboard *board) {
    if (![board respondsToSelector:NSSelectorFromString(@"accessBehavior")]) return NO;
    return [[board valueForKey:@"accessBehavior"] integerValue] == 3;
}

static NSArray<NSURL *> *image_files(NSPasteboard *board) {
    return [board readObjectsForClasses:@[ NSURL.class ]
                                options:@{
                                    NSPasteboardURLReadingFileURLsOnlyKey : @YES,
                                    NSPasteboardURLReadingContentsConformToTypesKey :
                                        image_type_names(),
                                }];
}

static NSData *image_data(NSPasteboard *board) {
    for (UTType *type in image_types()) {
        NSData *data = [board dataForType:type.identifier];
        if (data.length) return data;
    }
    return nil;
}

static void take_url(uint64_t job, NSURL *url, BOOL as_text) { if (as_text) recognize_url(job, url); else import_url(job, url); }
static void take_data(uint64_t job, NSData *data, BOOL as_text) { if (as_text) recognize_data(job, data); else import_job(job, data); }

// Image `index` of what was copied or dropped.
static void take_board(uint64_t job, NSPasteboard *board, uint64_t index, BOOL as_text) {
    NSArray<NSURL *> *files = image_files(board); // first: a copied file also carries its icon as an image
    NSData *data = files.count ? nil : image_data(board);
    if (index < files.count) in_order(^{ take_url(job, files[index], as_text); });
    else if (data) in_order(^{ take_data(job, data, as_text); });
    else failed(job, BN_ERR_NO_IMAGE, @"there is no image");
}

static uint64_t take_clipboard(const uint8_t *name, size_t len, uint64_t index, BOOL as_text) {
    @autoreleasepool {
        uint64_t job = new_job();
        int32_t ready = ready_on_main();
        if (ready != BN_OK) { failed(job, ready, nil); return job; }
        NSPasteboard *board = pasteboard(name, len);
        if (reading_denied(board)) failed(job, BN_ERR_NOT_PERMITTED, @"reading the clipboard is off in System Settings");
        else take_board(job, board, index, as_text);
        return job;
    }
}

uint64_t bloodnote_mac_recognize_clipboard(const uint8_t *name, size_t len) { return take_clipboard(name, len, 0, YES); }
uint64_t bloodnote_mac_import_clipboard(const uint8_t *name, size_t len, uint64_t index) { return take_clipboard(name, len, index, NO); }

int32_t bloodnote_mac_clipboard_look(const uint8_t *name, size_t len, uint64_t *out, size_t cap) {
    @autoreleasepool {
        int32_t ready = ready_on_main();
        if (ready != BN_OK) return ready;
        if (cap < 4) return BN_ERR_INVALID;
        NSPasteboard *board = pasteboard(name, len);
        uint64_t flags = 0;
        NSData *text = nil;
        NSUInteger files = 0;
        if (reading_denied(board)) flags = BN_CLIP_DENIED;
        else {
            files = image_files(board).count;
            text = [[board stringForType:NSPasteboardTypeString] dataUsingEncoding:NSUTF8StringEncoding allowLossyConversion:YES];
            if (text.length > MAX_TEXT_BYTES) text = nil;
            if (text.length) flags |= BN_CLIP_TEXT;
            if (files) flags |= BN_CLIP_FILES;
            else if ([board availableTypeFromArray:image_type_names()]) flags |= BN_CLIP_IMAGE;
        }
        keep_text(text);
        out[0] = flags;
        out[1] = files;
        out[2] = (uint64_t)board.changeCount;
        out[3] = text.length;
        return BN_OK;
    }
}

// Makes a PNG of a copied JPEG only when an app asks for one: that takes half a second for a large one.
@interface BnLazyPng : NSObject <NSPasteboardItemDataProvider>
@property NSData *file;
@end
@implementation BnLazyPng
- (void)pasteboard:(NSPasteboard *)board item:(NSPasteboardItem *)item provideDataForType:(NSPasteboardType)type {
    (void)board;
    NSData *png = [[NSBitmapImageRep imageRepWithData:self.file] representationUsingType:NSBitmapImageFileTypePNG properties:@{}];
    if (png) [item setData:png forType:type];
}
@end
static NSPasteboard *g_lazy_board; // has a promised PNG of ours while its change count is `g_lazy_change`
static NSInteger g_lazy_change;

// Makes the promised PNG before the app that promised it is gone.
static void keep_promise(void) {
    if (g_lazy_board && g_lazy_board.changeCount == g_lazy_change) (void)[g_lazy_board dataForType:NSPasteboardTypePNG];
    g_lazy_board = nil;
}

int64_t bloodnote_mac_copy(const uint8_t *name, size_t len, const uint8_t *text, size_t text_len, const uint8_t *bytes, size_t bytes_len) {
    @autoreleasepool {
        int32_t ready = ready_on_main();
        if (ready != BN_OK) return ready;
        NSPasteboard *board = pasteboard(name, len);
        [board clearContents];
        if (bytes_len) {
            NSData *file = [NSData dataWithBytes:bytes length:bytes_len];
            BOOL jpeg = file.length > 2 && ((const uint8_t *)file.bytes)[0] == 0xff;
            NSPasteboardItem *item = [NSPasteboardItem new];
            // Every app takes PNG or TIFF, not every one JPEG.
            if (jpeg) {
                BnLazyPng *lazy = [BnLazyPng new];
                lazy.file = file;
                [item setData:file forType:UTTypeJPEG.identifier];
                [item setDataProvider:lazy forTypes:@[ NSPasteboardTypePNG ]];
            } else {
                [item setData:file forType:NSPasteboardTypePNG];
            }
            [board writeObjects:@[ item ]];
            g_lazy_board = jpeg ? board : nil;
            g_lazy_change = board.changeCount;
        } else {
            NSString *s = string(text, text_len);
            if (!s) return BN_ERR_INVALID;
            [board setString:s forType:NSPasteboardTypeString];
        }
        return board.changeCount;
    }
}

// Image drops. `ui` 0.0.25 has no file drops; AppKit asks a window's delegate about them, so these
// methods are added to the delegate class that `ui` made.

static BOOL has_image(NSPasteboard *board) {
    if (image_files(board).count) return YES;
    if ([board availableTypeFromArray:image_type_names()]) return YES;
    for (NSFilePromiseReceiver *promise in [board readObjectsForClasses:@[ NSFilePromiseReceiver.class ] options:nil]) {
        for (NSString *type in promise.fileTypes) {
            if ([[UTType typeWithIdentifier:type] conformsToType:UTTypeImage]) return YES;
        }
    }
    return NO;
}

static NSDragOperation drag_entered(id self, SEL sel, id<NSDraggingInfo> info) {
    (void)self; (void)sel;
    if (!has_image(info.draggingPasteboard)) return NSDragOperationNone;
    post((BnEvent){.kind = BN_EVENT_DRAG_OVER}, nil);
    return NSDragOperationCopy;
}

static void drag_exited(id self, SEL sel, id<NSDraggingInfo> info) {
    (void)self; (void)sel; (void)info;
    post((BnEvent){.kind = BN_EVENT_DRAG_LEFT}, nil);
}

#define MAX_DROPPED 20
static BOOL g_drop_text;

static uint64_t dropped(id<NSDraggingInfo> info, BOOL more) {
    NSView *view = info.draggingDestinationWindow.contentView;
    NSPoint at = [view convertPoint:info.draggingLocation fromView:nil];
    double y = view.isFlipped ? at.y : view.bounds.size.height - at.y;
    uint64_t job = new_job();
    post((BnEvent){.kind = BN_EVENT_DROPPED, .code = more, .id = job, .value = (uint64_t)fmax(at.x, 0), .aux = (uint64_t)fmax(y, 0)}, nil);
    return job;
}

static BOOL drag_performed(id self, SEL sel, id<NSDraggingInfo> info) {
    (void)self; (void)sel;
    NSPasteboard *board = info.draggingPasteboard;
    BOOL as_text = g_drop_text;
    uint64_t job = dropped(info, NO);
    NSUInteger files = image_files(board).count;
    NSFilePromiseReceiver *promise = nil;
    if (!files && !image_data(board)) {
        promise = [board readObjectsForClasses:@[ NSFilePromiseReceiver.class ] options:nil].firstObject;
    }
    if (!promise) {
        take_board(job, board, 0, as_text);
        if (!as_text) for (NSUInteger i = 1; i < files && i < MAX_DROPPED; i++) take_board(dropped(info, YES), board, i, NO);
        return YES;
    }
    // The floating thumbnail of a new screenshot is a promise: the file is written when asked for.
    NSURL *dir = [[NSURL fileURLWithPath:NSTemporaryDirectory()] URLByAppendingPathComponent:NSUUID.UUID.UUIDString];
    NSError *error = nil;
    if (![NSFileManager.defaultManager createDirectoryAtURL:dir withIntermediateDirectories:YES attributes:nil error:&error]) {
        failed(job, BN_ERR_FILE, error.localizedDescription);
        return YES;
    }
    [promise receivePromisedFilesAtDestination:dir options:@{} operationQueue:[NSOperationQueue new]
                                        reader:^(NSURL *url, NSError *why) {
        if (why) failed(job, BN_ERR_FILE, why.localizedDescription);
        else take_url(job, url, as_text);
        [NSFileManager.defaultManager removeItemAtURL:dir error:nil];
    }];
    return YES;
}

// Quick Look asks the responder chain, the window's delegate among it, who fills its panel.

@interface BnPreview : NSObject <QLPreviewPanelDataSource>
@property NSURL *file;
@end
@implementation BnPreview
- (NSInteger)numberOfPreviewItemsInPreviewPanel:(QLPreviewPanel *)panel { (void)panel; return self.file ? 1 : 0; }
- (id<QLPreviewItem>)previewPanel:(QLPreviewPanel *)panel previewItemAtIndex:(NSInteger)index { (void)panel; (void)index; return self.file; }
@end
static BnPreview *g_preview;

static void end_preview(void) {
    if (g_preview.file) [NSFileManager.defaultManager removeItemAtURL:g_preview.file.URLByDeletingLastPathComponent error:nil];
    g_preview = nil;
}

static BOOL panel_accepts(id self, SEL sel, QLPreviewPanel *panel) { (void)self; (void)sel; (void)panel; return g_preview != nil; }
static void panel_begins(id self, SEL sel, QLPreviewPanel *panel) { (void)self; (void)sel; panel.dataSource = g_preview; }
static void panel_ends(id self, SEL sel, QLPreviewPanel *panel) { (void)self; (void)sel; panel.dataSource = nil; end_preview(); }

int32_t bloodnote_mac_show_picture(const uint8_t *bytes, size_t len, const uint8_t *name, size_t name_len, uint32_t quiet) {
    @autoreleasepool {
        int32_t ready = ready_on_main();
        if (ready != BN_OK) return ready;
        NSString *title = string(name, name_len).lastPathComponent;
        if (!title.length) return BN_ERR_INVALID;
        for (NSWindow *window in NSApp.windows) {
            Class cls = [(id)window.delegate class];
            if (!cls || ![NSStringFromClass(cls) isEqualToString:@"UiWinDelegate"]) continue;
            class_addMethod(cls, @selector(acceptsPreviewPanelControl:), (IMP)panel_accepts, "B@:@");
            class_addMethod(cls, @selector(beginPreviewPanelControl:), (IMP)panel_begins, "v@:@");
            class_addMethod(cls, @selector(endPreviewPanelControl:), (IMP)panel_ends, "v@:@");
        }
        end_preview();
        // Quick Look shows files, so the picture is one while the panel is open, readable by this person only.
        NSURL *dir = [[NSURL fileURLWithPath:NSTemporaryDirectory()] URLByAppendingPathComponent:NSUUID.UUID.UUIDString];
        NSURL *file = [dir URLByAppendingPathComponent:title];
        NSFileManager *files = NSFileManager.defaultManager;
        if (![files createDirectoryAtURL:dir withIntermediateDirectories:YES attributes:@{NSFilePosixPermissions : @0700} error:nil]) return BN_ERR_FILE;
        g_preview = [BnPreview new];
        g_preview.file = file;
        if (![[NSData dataWithBytes:bytes length:len] writeToURL:file options:0 error:nil]) { end_preview(); return BN_ERR_FILE; }
        QLPreviewPanel *panel = QLPreviewPanel.sharedPreviewPanel;
        [panel updateController];
        // Nobody in the responder chain while another app is in front.
        if (!panel.currentController) panel.dataSource = g_preview;
        if (quiet) [panel orderFrontRegardless];
        else [panel makeKeyAndOrderFront:nil];
        [panel reloadData];
        return BN_OK;
    }
}

@interface BnPopup : NSObject
@property NSInteger chosen;
@end
@implementation BnPopup
- (void)choose:(NSMenuItem *)item { self.chosen = item.tag; }
@end

int32_t bloodnote_mac_popup(const uint8_t *titles, size_t len) {
    @autoreleasepool {
        int32_t ready = ready_on_main();
        if (ready != BN_OK) return ready;
        BnPopup *target = [BnPopup new];
        target.chosen = -1;
        NSMenu *menu = [NSMenu new];
        NSInteger at = 0;
        for (NSString *title in [string(titles, len) componentsSeparatedByString:@"\n"]) {
            if ([title isEqualToString:@"-"]) [menu addItem:NSMenuItem.separatorItem];
            else {
                NSMenuItem *item = [menu addItemWithTitle:title action:@selector(choose:) keyEquivalent:@""];
                item.target = target;
                item.tag = at;
            }
            at++;
        }
        (void)[menu popUpMenuPositioningItem:nil atLocation:NSEvent.mouseLocation inView:nil];
        return (int32_t)target.chosen;
    }
}

int32_t bloodnote_mac_accept_drops(uint32_t as_text) {
    @autoreleasepool {
        int32_t ready = ready_on_main();
        if (ready != BN_OK) return ready;
        g_drop_text = as_text != 0;
        int32_t windows = 0;
        for (NSWindow *window in NSApp.windows) {
            // Only windows that `ui` made: not the menu bar item's, not a save panel.
            if (!window.delegate || ![NSStringFromClass([(id)window.delegate class]) isEqualToString:@"UiWinDelegate"]) continue;
            Class cls = [(id)window.delegate class];
            class_addMethod(cls, @selector(draggingEntered:), (IMP)drag_entered, "Q@:@");
            class_addMethod(cls, @selector(draggingExited:), (IMP)drag_exited, "v@:@");
            class_addMethod(cls, @selector(performDragOperation:), (IMP)drag_performed, "B@:@");
            NSMutableArray *types = [@[ NSPasteboardTypeFileURL ] mutableCopy];
            [types addObjectsFromArray:image_type_names()];
            [types addObjectsFromArray:NSFilePromiseReceiver.readableDraggedTypes];
            [window registerForDraggedTypes:types];
            windows++;
        }
        return windows ? BN_OK : BN_ERR_NO_WINDOW;
    }
}

// ---------------------------------------------------------------------------------------------
// Clipboard watching. macOS sends no notice when the clipboard changes; the only way is to look.

static dispatch_source_t g_clip_timer;
static NSPasteboard *g_clip_board;
static NSInteger g_clip_seen;

// The markers of nspasteboard.org, and older ones that password managers and text expanders use.
static BOOL is_secret(NSArray<NSPasteboardType> *types) {
    static NSSet *markers;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        markers = [NSSet setWithArray:@[
            @"org.nspasteboard.ConcealedType", @"org.nspasteboard.TransientType", @"org.nspasteboard.AutoGeneratedType",
            @"com.agilebits.onepassword", @"com.typeit4me.clipping", @"de.petermaurer.TransientPasteboardType",
            @"Pasteboard generator type", @"net.antelle.keeweb",
        ]];
    });
    for (NSPasteboardType type in types) if ([markers containsObject:type]) return YES;
    return NO;
}

static void look_at_clipboard(void) {
    if (g_clip_board.changeCount == g_clip_seen) return;
    g_clip_seen = g_clip_board.changeCount;
    NSArray<NSPasteboardType> *types = g_clip_board.types;
    if (!types.count) return; // cleared, or its owner is still filling it: that is another change
    BnEvent skipped = {.kind = BN_EVENT_CLIP_SKIPPED};
    if (is_secret(types)) { skipped.value = BN_SKIP_SECRET; post(skipped, nil); return; }
    // A copied file also offers its name as text. That isn't text the person copied.
    NSString *text = [types containsObject:NSPasteboardTypeFileURL] ? nil : [g_clip_board stringForType:NSPasteboardTypeString];
    if (g_clip_board.changeCount != g_clip_seen) return; // changed while reading: the next look takes it
    if (!text.length) { skipped.value = BN_SKIP_NOT_TEXT; post(skipped, nil); return; }
    if ([text lengthOfBytesUsingEncoding:NSUTF8StringEncoding] > MAX_CLIP_BYTES) {
        skipped.value = BN_SKIP_TOO_LARGE;
        post(skipped, nil);
        return;
    }
    post((BnEvent){.kind = BN_EVENT_CLIP_TEXT}, text);
}

int32_t bloodnote_mac_watch_clipboard(uint32_t on, const uint8_t *name, size_t len) {
    @autoreleasepool {
        int32_t ready = ready_on_main();
        if (ready != BN_OK) return ready;
        if (g_clip_timer) dispatch_source_cancel(g_clip_timer);
        g_clip_timer = nil;
        g_clip_board = nil;
        if (!on) return BN_OK;
        NSPasteboard *board = pasteboard(name, len);
        if (reading_denied(board)) return BN_ERR_NOT_PERMITTED;
        g_clip_board = board;
        g_clip_seen = board.changeCount; // what was copied before AutoPaste started doesn't count
        g_clip_timer = dispatch_source_create(DISPATCH_SOURCE_TYPE_TIMER, 0, 0, dispatch_get_main_queue());
        dispatch_source_set_timer(g_clip_timer, DISPATCH_TIME_NOW, NSEC_PER_SEC / 5, NSEC_PER_SEC / 20);
        dispatch_source_set_event_handler(g_clip_timer, ^{ @autoreleasepool { look_at_clipboard(); } });
        dispatch_resume(g_clip_timer);
        return BN_OK;
    }
}

int32_t bloodnote_mac_skip_clipboard(void) {
    int32_t ready = ready_on_main();
    if (ready == BN_OK && g_clip_board) g_clip_seen = g_clip_board.changeCount;
    return ready;
}

// ---------------------------------------------------------------------------------------------
// Dock and menu bar

static NSStatusItem *g_status;
static NSMenu *g_menu;
static NSInteger g_policy = -1; // what the app asked for; `ui` sets Regular when it opens the first window

int32_t bloodnote_mac_set_policy(uint32_t in_dock) {
    @autoreleasepool {
        int32_t ready = ready_on_main();
        if (ready != BN_OK) return ready;
        g_policy = in_dock ? NSApplicationActivationPolicyRegular : NSApplicationActivationPolicyAccessory;
        if (NSApp.activationPolicy == g_policy) return BN_OK;
        BOOL active = NSApp.isActive;
        if (![NSApp setActivationPolicy:g_policy]) return BN_ERR_FAILED;
        // Leaving the Dock takes the focus away from the app's own window.
        if (active) dispatch_async(dispatch_get_main_queue(), ^{ [NSApp activateIgnoringOtherApps:YES]; });
        return BN_OK;
    }
}

int32_t bloodnote_mac_menu_clear(void) {
    int32_t ready = ready_on_main();
    if (ready != BN_OK) return ready;
    g_menu = [NSMenu new];
    g_menu.autoenablesItems = NO;
    return BN_OK;
}

// ---------------------------------------------------------------------------------------------
// The object AppKit talks to: clicks, menu choices, URLs, and the light/dark change.

@interface BnBridgeTarget : NSObject
@end
static BnBridgeTarget *g_target;
static int g_was_dark = -1;

static int is_dark_now(void) {
    NSAppearanceName best = [NSApp.effectiveAppearance
        bestMatchFromAppearancesWithNames:@[ NSAppearanceNameAqua, NSAppearanceNameDarkAqua ]];
    return [best isEqualToString:NSAppearanceNameDarkAqua];
}

@implementation BnBridgeTarget
- (void)statusClicked:(id)sender {
    (void)sender;
    NSEvent *e = NSApp.currentEvent;
    BOOL right = e.type == NSEventTypeRightMouseUp || (e.modifierFlags & NSEventModifierFlagControl);
    if (right && g_menu.numberOfItems) {
        // The item owns the menu only while it is open, so that a left click stays a click.
        g_status.menu = g_menu;
        [g_status.button performClick:nil];
        g_status.menu = nil;
    } else {
        post((BnEvent){.kind = BN_EVENT_STATUS_CLICK, .value = right}, nil);
    }
}
- (void)menuChosen:(NSMenuItem *)item {
    post((BnEvent){.kind = BN_EVENT_MENU_ITEM, .id = (uint64_t)item.tag}, nil);
}
- (void)getURL:(NSAppleEventDescriptor *)event reply:(NSAppleEventDescriptor *)reply {
    (void)reply;
    NSString *url = [event paramDescriptorForKeyword:keyDirectObject].stringValue;
    if ([url lengthOfBytesUsingEncoding:NSUTF8StringEncoding] > MAX_URL_BYTES) {
        post((BnEvent){.kind = BN_EVENT_URL, .code = BN_ERR_TOO_LARGE}, nil);
    } else {
        post((BnEvent){.kind = BN_EVENT_URL}, url ?: @"");
    }
}
- (void)willFinishLaunching:(NSNotification *)note {
    (void)note;
    [self listenForURLs];
    if (g_policy >= 0) [NSApp setActivationPolicy:g_policy];
}
- (void)listenForURLs {
    [NSAppleEventManager.sharedAppleEventManager setEventHandler:self
                                                     andSelector:@selector(getURL:reply:)
                                                   forEventClass:kInternetEventClass
                                                      andEventID:kAEGetURL];
}
- (void)observeValueForKeyPath:(NSString *)path ofObject:(id)object change:(NSDictionary *)change context:(void *)context {
    (void)path; (void)object; (void)change; (void)context;
    int dark = is_dark_now();
    if (dark == g_was_dark) return;
    g_was_dark = dark;
    post((BnEvent){.kind = BN_EVENT_APPEARANCE, .value = (uint64_t)dark}, nil);
}
@end

int32_t bloodnote_mac_start(void) {
    @autoreleasepool {
        if (!NSThread.isMainThread) return BN_ERR_WRONG_THREAD;
        if (g_queue) return g_pipe[0];
        if (pipe(g_pipe) != 0) return BN_ERR_FAILED;
        for (int i = 0; i < 2; i++) {
            fcntl(g_pipe[i], F_SETFD, FD_CLOEXEC);
            fcntl(g_pipe[i], F_SETFL, O_NONBLOCK);
        }
        pthread_mutex_lock(&g_lock);
        g_queue = [NSMutableArray array];
        pthread_mutex_unlock(&g_lock);
        [NSApplication sharedApplication];
        g_target = [BnBridgeTarget new];
        g_was_dark = is_dark_now();
        [NSApp addObserver:g_target forKeyPath:@"effectiveAppearance" options:0 context:NULL];
        // Both: at once if the app already runs, and again when launching finishes, before AppKit
        // hands over the URL that started the app.
        [g_target listenForURLs];
        [NSNotificationCenter.defaultCenter addObserver:g_target
                                               selector:@selector(willFinishLaunching:)
                                                   name:NSApplicationWillFinishLaunchingNotification
                                                 object:nil];
        return g_pipe[0];
    }
}

void bloodnote_mac_stop(void) {
    @autoreleasepool {
        if (ready_on_main() != BN_OK) return;
        (void)bloodnote_mac_watch_clipboard(0, NULL, 0);
        (void)bloodnote_mac_status_hide();
        end_preview();
        keep_promise();
        [NSApp removeObserver:g_target forKeyPath:@"effectiveAppearance"];
        [NSNotificationCenter.defaultCenter removeObserver:g_target];
        [NSAppleEventManager.sharedAppleEventManager removeEventHandlerForEventClass:kInternetEventClass andEventID:kAEGetURL];
        g_target = nil;
        g_menu = nil;
        g_policy = -1;
        pthread_mutex_lock(&g_lock);
        g_queue = nil; // a job that ends after this has nobody to tell
        g_text = nil;
        close(g_pipe[0]);
        close(g_pipe[1]);
        g_pipe[0] = g_pipe[1] = -1;
        pthread_mutex_unlock(&g_lock);
    }
}

int32_t bloodnote_mac_is_dark(void) {
    @autoreleasepool {
        int32_t ready = ready_on_main();
        return ready == BN_OK ? is_dark_now() : ready;
    }
}

// flags: 1 greyed out, 2 checked, 4 separator
int32_t bloodnote_mac_menu_add(uint32_t id, const uint8_t *title, size_t title_len, uint32_t flags) {
    @autoreleasepool {
        int32_t ready = ready_on_main();
        if (ready != BN_OK) return ready;
        if (flags & 4u) { [g_menu addItem:NSMenuItem.separatorItem]; return BN_OK; }
        NSString *text = string(title, title_len);
        if (!text.length) return BN_ERR_INVALID;
        NSMenuItem *item = [[NSMenuItem alloc] initWithTitle:text action:@selector(menuChosen:) keyEquivalent:@""];
        item.target = g_target;
        item.tag = id;
        item.enabled = !(flags & 1u);
        item.state = (flags & 2u) ? NSControlStateValueOn : NSControlStateValueOff;
        [g_menu addItem:item];
        return BN_OK;
    }
}

int32_t bloodnote_mac_status_show(const uint8_t *image, size_t image_len, const uint8_t *symbol, size_t symbol_len,
                                  const uint8_t *tip, size_t tip_len) {
    @autoreleasepool {
        int32_t ready = ready_on_main();
        if (ready != BN_OK) return ready;
        NSString *hint = string(tip, tip_len);
        NSImage *icon = nil;
        if (image_len) {
            icon = [[NSImage alloc] initWithData:[NSData dataWithBytes:image length:image_len]];
            if (icon.size.height > 0) icon.size = NSMakeSize(18.0 * icon.size.width / icon.size.height, 18.0);
        } else {
            NSString *name = string(symbol, symbol_len);
            if (name.length) icon = [NSImage imageWithSystemSymbolName:name accessibilityDescription:hint];
        }
        if (!icon) return BN_ERR_BAD_IMAGE;
        icon.template = YES; // black and clear: macOS colours it for a light or dark menu bar
        icon.accessibilityDescription = hint;
        if (!g_status) g_status = [NSStatusBar.systemStatusBar statusItemWithLength:NSSquareStatusItemLength];
        NSStatusBarButton *button = g_status.button;
        if (!button) return BN_ERR_FAILED;
        button.image = icon;
        button.toolTip = hint;
        button.target = g_target;
        button.action = @selector(statusClicked:);
        [button sendActionOn:NSEventMaskLeftMouseUp | NSEventMaskRightMouseUp];
        return BN_OK;
    }
}

int32_t bloodnote_mac_status_hide(void) {
    @autoreleasepool {
        int32_t ready = ready_on_main();
        if (ready == BN_OK && g_status) {
            [NSStatusBar.systemStatusBar removeStatusItem:g_status];
            g_status = nil;
        }
        return ready;
    }
}

int32_t bloodnote_mac_status_frame(double *out, size_t cap) {
    @autoreleasepool {
        int32_t ready = ready_on_main();
        if (ready != BN_OK) return ready;
        NSStatusBarButton *button = g_status.button;
        NSScreen *screen = button.window.screen;
        if (!screen || cap < 8) return BN_ERR_NO_WINDOW; // no item, or macOS found no room for it
        NSRect item = [button.window convertRectToScreen:[button convertRect:button.bounds toView:nil]];
        NSRect space = screen.visibleFrame;
        double all[8] = {item.origin.x, item.origin.y, item.size.width, item.size.height,
                         space.origin.x, space.origin.y, space.size.width, space.size.height};
        memcpy(out, all, sizeof all);
        return BN_OK;
    }
}

// ---------------------------------------------------------------------------------------------
// Export

static void save(uint64_t job, NSString *path, NSData *data) {
    NSError *error = nil;
    if ([data writeToFile:path options:NSDataWritingAtomic error:&error]) done(job, BN_DONE_SAVED, 0, path);
    else failed(job, BN_ERR_FILE, error.localizedDescription);
}

uint64_t bloodnote_mac_write_file(const uint8_t *path, size_t path_len, const uint8_t *bytes, size_t bytes_len) {
    @autoreleasepool {
        uint64_t job = new_job();
        NSString *file = absolute_path(path, path_len);
        NSData *data = [NSData dataWithBytes:bytes length:bytes_len];
        if (!file) failed(job, BN_ERR_INVALID, @"the path must be absolute");
        else in_background(^{ save(job, file, data); });
        return job;
    }
}

static NSAttributedString *styled(NSString *text, CTFontUIFontType kind, CGFloat size, CGFloat after) {
    CTFontRef font = CTFontCreateUIFontForLanguage(kind, size, NULL);
    CGFloat leading = size * 0.3;
    CTParagraphStyleSetting settings[] = {
        {kCTParagraphStyleSpecifierLineSpacingAdjustment, sizeof leading, &leading},
        {kCTParagraphStyleSpecifierParagraphSpacing, sizeof after, &after},
    };
    CTParagraphStyleRef style = CTParagraphStyleCreate(settings, 2);
    NSAttributedString *out = [[NSAttributedString alloc]
        initWithString:text
            attributes:@{(id)kCTFontAttributeName : (__bridge id)font, (id)kCTParagraphStyleAttributeName : (__bridge id)style}];
    CFRelease(style);
    CFRelease(font);
    return out;
}

// A picture in the PDF: Core Text leaves room for it on a line, and it is drawn there afterwards.
@interface BnFigure : NSObject {
@public
    CGImageRef image;
    CGFloat w, h;
}
@end
@implementation BnFigure
- (void)dealloc { CGImageRelease(image); }
@end
static NSMutableArray<BnFigure *> *g_figures;

static CGFloat figure_height(void *of) { return ((__bridge BnFigure *)of)->h; }
static CGFloat figure_depth(void *of) { (void)of; return 0; }
static CGFloat figure_width(void *of) { return ((__bridge BnFigure *)of)->w; }

void bloodnote_mac_pdf_picture(const uint8_t *bytes, size_t len, double wide) {
    @autoreleasepool {
        if (!g_figures) g_figures = [NSMutableArray array];
        BnFigure *f = [BnFigure new];
        CGImageSourceRef source = CGImageSourceCreateWithData((CFDataRef)[NSData dataWithBytes:bytes length:len], NULL);
        f->image = source ? CGImageSourceCreateImageAtIndex(source, 0, NULL) : NULL;
        if (source) CFRelease(source);
        f->w = f->image ? wide : 0;
        f->h = f->image ? wide * CGImageGetHeight(f->image) / CGImageGetWidth(f->image) : 0;
        [g_figures addObject:f];
    }
}

// Gives each U+FFFC of `all` its picture, no larger than the page's `room`.
static void place_figures(NSMutableAttributedString *all, NSArray<BnFigure *> *figures, CGSize room) {
    NSUInteger at = 0;
    for (BnFigure *f in figures) {
        NSRange here = [all.string rangeOfString:@"\uFFFC" options:0 range:NSMakeRange(at, all.length - at)];
        if (here.location == NSNotFound) return;
        at = NSMaxRange(here);
        CGFloat fit = fmin(1, fmin(room.width / fmax(f->w, 1), room.height / fmax(f->h, 1)));
        f->w *= fit;
        f->h *= fit;
        CTRunDelegateCallbacks calls = {.version = kCTRunDelegateCurrentVersion, .getAscent = figure_height, .getDescent = figure_depth, .getWidth = figure_width};
        CTRunDelegateRef delegate = CTRunDelegateCreate(&calls, (__bridge void *)f); // `figures` outlives the drawing
        if (!delegate) continue;
        [all addAttributes:@{(id)kCTRunDelegateAttributeName : (__bridge id)delegate, @"BnFigure" : f} range:here];
        CFRelease(delegate);
    }
}

static void draw_figures(CTFrameRef frame, CGContextRef pdf, CGPoint corner) {
    NSArray *lines = (__bridge NSArray *)CTFrameGetLines(frame);
    CGPoint origins[lines.count ? lines.count : 1];
    CTFrameGetLineOrigins(frame, CFRangeMake(0, 0), origins);
    for (NSUInteger i = 0; i < lines.count; i++) {
        CTLineRef line = (__bridge CTLineRef)lines[i];
        for (id one in (__bridge NSArray *)CTLineGetGlyphRuns(line)) {
            CTRunRef run = (__bridge CTRunRef)one;
            BnFigure *f = ((__bridge NSDictionary *)CTRunGetAttributes(run))[@"BnFigure"];
            if (!f || !f->image) continue;
            CGFloat x = CTLineGetOffsetForStringIndex(line, CTRunGetStringRange(run).location, NULL);
            CGContextDrawImage(pdf, CGRectMake(corner.x + origins[i].x + x, corner.y + origins[i].y, f->w, f->h), f->image);
        }
    }
}

static NSData *pdf(NSString *title, NSString *text, NSArray<BnFigure *> *figures) {
    BOOL letter = [NSLocale.currentLocale.countryCode isEqualToString:@"US"] || [NSLocale.currentLocale.countryCode isEqualToString:@"CA"];
    CGRect page = letter ? CGRectMake(0, 0, 612, 792) : CGRectMake(0, 0, 595, 842);
    NSMutableAttributedString *all = [NSMutableAttributedString new];
    if (title.length) [all appendAttributedString:styled([title stringByAppendingString:@"\n"], kCTFontUIFontEmphasizedSystem, 18, 8)];
    NSMutableAttributedString *body = [styled(text, kCTFontUIFontSystem, 12, 0) mutableCopy];
    CGRect inner = CGRectInset(page, 64, 64);
    // A line's own spacing needs a little of the page too.
    place_figures(body, figures, CGSizeMake(inner.size.width, inner.size.height - 24));
    [all appendAttributedString:body];

    NSMutableData *data = [NSMutableData data];
    CGDataConsumerRef consumer = CGDataConsumerCreateWithCFData((CFMutableDataRef)data);
    NSDictionary *info = @{(id)kCGPDFContextTitle : title, (id)kCGPDFContextCreator : @"Bloodnote"};
    CGContextRef pdf = CGPDFContextCreate(consumer, &page, (CFDictionaryRef)info);
    CTFramesetterRef setter = CTFramesetterCreateWithAttributedString((CFAttributedStringRef)all);
    CGPathRef column = CGPathCreateWithRect(inner, NULL);
    CFIndex at = 0, length = (CFIndex)all.length;
    do {
        CGPDFContextBeginPage(pdf, NULL);
        CTFrameRef frame = CTFramesetterCreateFrame(setter, CFRangeMake(at, 0), column, NULL);
        CTFrameDraw(frame, pdf);
        draw_figures(frame, pdf, inner.origin);
        CFRange drawn = CTFrameGetVisibleStringRange(frame);
        CFRelease(frame);
        CGPDFContextEndPage(pdf);
        at = drawn.length > 0 ? at + drawn.length : length;
    } while (at < length);
    CGPDFContextClose(pdf);
    CFRelease(column);
    CFRelease(setter);
    CGContextRelease(pdf);
    CGDataConsumerRelease(consumer);
    return data;
}

uint64_t bloodnote_mac_write_pdf(const uint8_t *path, size_t path_len, const uint8_t *title, size_t title_len,
                                 const uint8_t *text, size_t text_len) {
    @autoreleasepool {
        uint64_t job = new_job();
        NSString *file = absolute_path(path, path_len), *name = string(title, title_len), *body = string(text, text_len);
        NSArray<BnFigure *> *figures = g_figures;
        g_figures = nil;
        if (!file || !name || !body) failed(job, BN_ERR_INVALID, @"the path must be absolute, and the text without NUL bytes");
        else in_background(^{ save(job, file, pdf(name, body, figures)); });
        return job;
    }
}

// `make new note with properties {name: ..., body: ...}`, as data instead of as a script: the note's
// text is a typed value in the event, so there is nothing it could break out of.
static NSAppleEventDescriptor *notes_request(NSAppleEventDescriptor *target, NSString *title, NSString *html) {
    NSAppleEventDescriptor *event = [NSAppleEventDescriptor appleEventWithEventClass:kAECoreSuite
                                                                             eventID:kAECreateElement
                                                                    targetDescriptor:target
                                                                            returnID:kAutoGenerateReturnID
                                                                       transactionID:kAnyTransactionID];
    NSAppleEventDescriptor *properties = NSAppleEventDescriptor.recordDescriptor;
    if (title.length) [properties setDescriptor:[NSAppleEventDescriptor descriptorWithString:title] forKeyword:'pnam'];
    [properties setDescriptor:[NSAppleEventDescriptor descriptorWithString:html] forKeyword:'body'];
    [event setParamDescriptor:[NSAppleEventDescriptor descriptorWithTypeCode:'note'] forKeyword:keyAEObjectClass];
    [event setParamDescriptor:properties forKeyword:keyAEPropData];
    return event;
}

static NSError *open_app(NSURL *app, BOOL in_front) {
    NSWorkspaceOpenConfiguration *how = NSWorkspaceOpenConfiguration.configuration;
    how.activates = in_front;
    how.addsToRecentItems = NO;
    dispatch_semaphore_t opened = dispatch_semaphore_create(0);
    __block NSError *result = nil;
    [NSWorkspace.sharedWorkspace openApplicationAtURL:app configuration:how completionHandler:^(NSRunningApplication *run, NSError *error) {
        (void)run;
        result = error;
        dispatch_semaphore_signal(opened);
    }];
    dispatch_semaphore_wait(opened, dispatch_time(DISPATCH_TIME_NOW, 30 * (int64_t)NSEC_PER_SEC));
    return result;
}

static int32_t apple_event_code(NSInteger status) {
    return (status == errAEEventNotPermitted || status == errAEEventWouldRequireUserConsent) ? BN_ERR_NOT_PERMITTED : BN_ERR_FAILED;
}

static void send_to_notes(uint64_t job, NSString *title, NSString *html) {
    NSString *const bundle = @"com.apple.Notes";
    NSURL *app = [NSWorkspace.sharedWorkspace URLForApplicationWithBundleIdentifier:bundle];
    if (!app) { failed(job, BN_ERR_NO_APP, @"Apple Notes isn't on this Mac"); return; }
    // An Apple event doesn't start its target.
    NSError *error = [NSRunningApplication runningApplicationsWithBundleIdentifier:bundle].count ? nil : open_app(app, NO);
    if (error) { failed(job, BN_ERR_FAILED, error.localizedDescription); return; }
    NSAppleEventDescriptor *target = [NSAppleEventDescriptor descriptorWithBundleIdentifier:bundle];
    // The first time, this shows macOS's question and waits for the answer.
    OSStatus allowed = AEDeterminePermissionToAutomateTarget(target.aeDesc, kAECoreSuite, kAECreateElement, true);
    if (allowed != noErr) {
        failed(job, apple_event_code(allowed), [NSString stringWithFormat:@"Apple Notes can't be controlled (%d)", (int)allowed]);
        return;
    }
    NSAppleEventDescriptor *reply = [notes_request(target, title, html) sendEventWithOptions:NSAppleEventSendWaitForReply
                                                                                    timeout:60
                                                                                      error:&error];
    if (!reply) { failed(job, apple_event_code(error.code), error.localizedDescription); return; }
    NSAppleEventDescriptor *code = [reply paramDescriptorForKeyword:keyErrorNumber];
    if (code.int32Value != 0) {
        NSString *why = [reply paramDescriptorForKeyword:keyErrorString].stringValue;
        failed(job, apple_event_code(code.int32Value), why ?: [NSString stringWithFormat:@"Apple Notes answered %d", code.int32Value]);
        return;
    }
    done(job, BN_DONE_SENT, 0, nil);
    (void)open_app(app, YES);
}

uint64_t bloodnote_mac_send_to_notes(const uint8_t *title, size_t title_len, const uint8_t *html, size_t html_len,
                                     uint32_t describe_only) {
    @autoreleasepool {
        uint64_t job = new_job();
        NSString *name = string(title, title_len), *body = string(html, html_len);
        if (!name || !body) {
            failed(job, BN_ERR_INVALID, @"the note holds a NUL byte or is over 16 MB");
        } else if (describe_only) {
            NSAppleEventDescriptor *target = [NSAppleEventDescriptor descriptorWithBundleIdentifier:@"com.apple.Notes"];
            done(job, BN_DONE_TEXT, 0, notes_request(target, name, body).description);
        } else {
            in_background(^{ send_to_notes(job, name, body); });
        }
        return job;
    }
}

uint64_t bloodnote_mac_open_url(const uint8_t *text, size_t len) {
    @autoreleasepool {
        uint64_t job = new_job();
        NSString *s = string(text, len);
        // Not URLWithString: alone, which since macOS 14 repairs a bad URL instead of refusing it.
        NSURL *url = s.length ? [NSURL URLWithString:s encodingInvalidCharacters:NO] : nil;
        if (!url.scheme || url.isFileURL) { failed(job, BN_ERR_INVALID, @"not a URL that may be opened"); return job; }
        in_background(^{
            NSWorkspace *workspace = NSWorkspace.sharedWorkspace;
            if (![workspace URLForApplicationToOpenURL:url]) {
                failed(job, BN_ERR_NO_APP, [NSString stringWithFormat:@"no app opens %@: links", url.scheme]);
                return;
            }
            [workspace openURL:url configuration:NSWorkspaceOpenConfiguration.configuration
                completionHandler:^(NSRunningApplication *app, NSError *error) {
                (void)app;
                if (error) failed(job, BN_ERR_FAILED, error.localizedDescription);
                else done(job, BN_DONE_OPENED, 0, nil);
            }];
        });
        return job;
    }
}

// ---------------------------------------------------------------------------------------------
// Open at login

uint64_t bloodnote_mac_login_item(uint32_t change) {
    @autoreleasepool {
        uint64_t job = new_job();
        in_background(^{
            if (!NSBundle.mainBundle.bundleIdentifier) {
                failed(job, BN_ERR_NO_BUNDLE, @"only an app bundle can open at login");
                return;
            }
            SMAppService *item = SMAppService.mainAppService;
            NSError *error = nil;
            BOOL ok = YES;
            if (change == BN_LOGIN_ON && item.status != SMAppServiceStatusEnabled) ok = [item registerAndReturnError:&error];
            BOOL listed = item.status == SMAppServiceStatusEnabled || item.status == SMAppServiceStatusRequiresApproval;
            if (change == BN_LOGIN_OFF && listed) ok = [item unregisterAndReturnError:&error];
            // Turned off in System Settings: registering fails, and the person has to allow it there.
            if (ok || item.status == SMAppServiceStatusRequiresApproval) done(job, BN_DONE_LOGIN, (uint64_t)item.status, nil);
            else failed(job, BN_ERR_FAILED, error.localizedDescription);
        });
        return job;
    }
}
