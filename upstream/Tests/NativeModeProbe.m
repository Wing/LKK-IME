// SPDX-License-Identifier: BSD-3-Clause
// Isolated, non-shipping InputMethodKit mode metadata probe. No input is
// captured, recorded, or converted. Registration is a separate manual test.
#import <Cocoa/Cocoa.h>
#import <InputMethodKit/InputMethodKit.h>

@interface LKKNativeModeProbeController : IMKInputController
@end
@implementation LKKNativeModeProbeController
- (NSDictionary *)modes:(id)sender { return [[NSBundle mainBundle] objectForInfoDictionaryKey:@"ComponentInputModeDict"]; }
- (BOOL)handleEvent:(NSEvent *)event client:(id)sender { return NO; }
@end

int main(void) {
    @autoreleasepool {
        NSApplication *app=[NSApplication sharedApplication];
        IMKServer *server=[[IMKServer alloc] initWithName:@"LKK_NativeModeProbe_Connection" bundleIdentifier:@"io.github.wing.lkkime.NativeModeProbe"];
        if(!server)return 1;
        [app run];[server release];
    }
    return 0;
}
