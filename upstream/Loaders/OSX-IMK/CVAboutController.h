// [AUTO_HEADER]

#import <Cocoa/Cocoa.h>
#import "TakaoWordCount.h"
@class WKWebView;

@interface CVAboutController : NSWindowController
{
	IBOutlet id _aboutTextField;
	BOOL init;
	TakaoWordCount *_wordCountController;
	NSSize defaultWindowSize;
    WKWebView *_brandView;
    NSTimer *_countTimer;
}

- (void)refreshBrandAppearance;

#pragma mark Interface Builder actions

- (IBAction)showWindow:(id)sender;
- (IBAction)launchCustomerCare:(id)sender;

@end
