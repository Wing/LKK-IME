//  OpenVanillaController.h

#import <Cocoa/Cocoa.h>
#if (MAC_OS_X_VERSION_MAX_ALLOWED >= MAC_OS_X_VERSION_10_5)
    #import <InputMethodKit/InputMethodKit.h>
#else
    #import "InputMethodKitTiger.h"
#endif

#import "OpenVanillaConfig.h"
#import "OpenVanillaLoader.h"

using namespace OpenVanilla;

@interface OpenVanillaController : IMKInputController {
    PVLoaderContext* _context;
    NSMutableString *_composingBuffer;
    BOOL _commitFromOurselves;
    BOOL _lkkEnglish, _lkkShiftAlone, _lkkShiftHeld, _lkkTemporaryEnglish, _lkkSpacingBypass;
    NSUInteger _lkkLastKind, _lkkLastEnd;
    unsigned short _lkkShiftKeyCode;
    NSString *_lkkPairOpen, *_lkkPairClose;
    NSMutableIndexSet *_lkkOwnedKeyDowns;
    NSPanel *_lkkFocusPanel;
    id _lkkFocusClient;
    pid_t _lkkFocusPID;
    BOOL _lkkFocusClosing, _lkkFocusDeactivated;
    BOOL _lkkToolShiftHeld, _lkkToolShiftAlone;
    NSRange _lkkFocusSelection;
	
    // application-specific fixes
    BOOL _doNotClearContextStateEvenWithForcedCommit;
    BOOL _updateCommitStringBeforeCommit;
}
+ (void)setActiveContext:(OpenVanillaController*)context sender:(id)sender;
#pragma mark Send string to client.
+ (void)sendComposedStringToCurrentlyActiveContext:(NSString*)text;
+ (void)handleLocalKeyString:(NSString*)key;
+ (void)refreshModeIndicator;
+ (BOOL)hasFocusedTool;
- (void)sendComposedStringToClient:(NSString*)text sender:(id)sender;

- (void)_resetUI;

@end
