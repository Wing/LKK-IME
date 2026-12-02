// [AUTO_HEADER]

#import <Cocoa/Cocoa.h>
#import "LFUtilities.h"


@interface CVDictionaryController : NSWindowController
{
	IBOutlet id _webview;
	IBOutlet id _loadingProgressIndicator;
	IBOutlet id _changeSizeSegmentedControl;
	BOOL _isVisible;
	
	NSString *_beaconURL;
	NSString *_beaconHTML;	
}
- (void)temporaryHide;
- (void)restoreWindowStatus;
- (BOOL)isVisible;
- (void)refreshContent: (NSString *)html;
- (void)search: (NSString *)keyword;

#pragma mark Internface Builder actions

- (IBAction)hide:(id)sender;
- (IBAction)changeTextSize:(id)sender;
@end
