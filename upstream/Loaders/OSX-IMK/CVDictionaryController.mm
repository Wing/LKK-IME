// [AUTO_HEADER]
#import "CVDictionaryController.h"

// Compatibility shell for the retired service. No window, WebView, network,
// or script bridge is created, and no submitted text is retained.
@implementation CVDictionaryController
- (void)temporaryHide {}
- (void)restoreWindowStatus {}
- (BOOL)isVisible { return NO; }
- (void)refreshContent:(NSString *)html {}
- (void)search:(NSString *)keyword {}
- (IBAction)hide:(id)sender {}
- (IBAction)changeTextSize:(id)sender {}
@end
