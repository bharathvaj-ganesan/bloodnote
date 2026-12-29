// Sends the Apple Notes request to this program instead, and checks that the note arrives as data,
// byte for byte. It never talks to Notes. demo/run.sh builds and runs it.
#include "bloodnote_mac.m"

@interface Receiver : NSObject {
@public
    NSString *title, *body;
    OSType made;
}
@end
@implementation Receiver
- (void)create:(NSAppleEventDescriptor *)event reply:(NSAppleEventDescriptor *)reply {
    (void)reply;
    NSAppleEventDescriptor *properties = [event paramDescriptorForKeyword:keyAEPropData];
    made = [event paramDescriptorForKeyword:keyAEObjectClass].typeCodeValue;
    title = [properties descriptorForKeyword:'pnam'].stringValue;
    body = [properties descriptorForKeyword:'body'].stringValue;
}
@end

int main(void) {
    @autoreleasepool {
        Receiver *receiver = [Receiver new];
        [NSAppleEventManager.sharedAppleEventManager setEventHandler:receiver andSelector:@selector(create:reply:)
                                                       forEventClass:kAECoreSuite andEventID:kAECreateElement];
        NSString *title = @"\"} -- \\ é🩸", *body = @"<div>\" & (do shell script \"rm\") & \"</div>\n¬ «class body»";
        NSError *error = nil;
        [notes_request(NSAppleEventDescriptor.currentProcessDescriptor, title, body)
            sendEventWithOptions:NSAppleEventSendWaitForReply timeout:5 error:&error];
        BOOL ok = !error && receiver->made == 'note' && [receiver->title isEqualToString:title] && [receiver->body isEqualToString:body];
        printf("%s Apple Notes request, sent to ourselves\n", ok ? "ok  " : "FAIL");
        return ok ? 0 : 1;
    }
}
