// [AUTO_HEADER]

#import "CVAboutController.h"
#import "CVApplicationController.h"
#import "OpenVanillaLoader.h"
#import "Version.h"
#import "LKKBrandAppearance.h"
#import "LKKFeatureSettings.h"
#import <WebKit/WebKit.h>

@implementation CVAboutController

- (void)dealloc
{
    [[NSNotificationCenter defaultCenter] removeObserver:self];
    [_countTimer invalidate];
    [_countTimer release];
	[_brandView release];
	[_wordCountController release];
	[super dealloc];
}

- (void)displayBrand:(BOOL)animated
{
    BOOL devil = LKKBrandIsDevil();
    BOOL motion = animated && [LKKFeatureValue(@"Animations",@YES) boolValue] && ![[NSWorkspace sharedWorkspace] accessibilityDisplayShouldReduceMotion];
    NSString *name = motion ? (devil ? @"motion-devil" : @"motion-angel") : (devil ? @"app-devil" : @"app-angel");
    NSString *path = [[NSBundle mainBundle] pathForResource:name ofType:@"svg" inDirectory:@"Brand"];
    NSString *svg = path ? [NSString stringWithContentsOfFile:path encoding:NSUTF8StringEncoding error:NULL] : nil;
    if (!svg) return;
    if (!_brandView) {
        NSView *content = [[self window] contentView];
        NSImageView *original = nil;
        for (NSView *view in [content subviews]) if ([view isKindOfClass:[NSImageView class]]) { original = (NSImageView *)view; break; }
        if (!original) return;
        WKWebViewConfiguration *config = [[[WKWebViewConfiguration alloc] init] autorelease];
        [[config defaultWebpagePreferences] setAllowsContentJavaScript:NO];
        _brandView = [[WKWebView alloc] initWithFrame:[original frame] configuration:config];
        [_brandView setAutoresizingMask:[original autoresizingMask]];
        [original setHidden:YES];
        [content addSubview:_brandView];
        NSButton *replay = [[[NSButton alloc] initWithFrame:[original frame]] autorelease];
        [replay setAutoresizingMask:[original autoresizingMask]];
        [replay setTransparent:YES];
        [replay setTitle:NSLocalizedString(@"Replay logo animation", nil)];
        [replay setTarget:self];
        [replay setAction:@selector(replayBrand:)];
        [content addSubview:replay];
    }
    BOOL dark = [[[[self window] effectiveAppearance] bestMatchFromAppearancesWithNames:@[NSAppearanceNameAqua, NSAppearanceNameDarkAqua]] isEqualToString:NSAppearanceNameDarkAqua];
    NSString *html = [NSString stringWithFormat:@"<!doctype html><meta charset='utf-8'><meta http-equiv='Content-Security-Policy' content=\"default-src 'none'; style-src 'unsafe-inline'\"><style>html,body{margin:0;background:%@;height:100%%}body{display:flex;align-items:center;justify-content:center;gap:12px;font:700 27px -apple-system;color:%@;overflow:hidden}svg{width:82px;height:82px;flex:none}</style>%@<span>LKK</span>", dark ? @"#242424" : @"#ECECEC", dark ? @"#E6D8FF" : @"#39236F", svg];
    [_brandView loadHTMLString:html baseURL:nil];
}

- (void)replayBrand:(id)sender
{
    [self displayBrand:YES];
}

- (void)tickWordCount:(NSTimer *)timer
{
    if (![[self window] isVisible]) {
        [_countTimer invalidate];
        [_countTimer release];
        _countTimer = nil;
        return;
    }
    PVLoader *loader = [OpenVanillaLoader sharedLoader];
    if (loader && loader->isAroundFilterActivated("YKAFWordCount") && _wordCountController) {
        loader->forceWriteModuleConfig("YKAFWordCount");
        [_wordCountController update];
    }
}

- (void)clearWordCount:(NSNotification *)notification
{
    PVLoader *loader = [OpenVanillaLoader sharedLoader];
    if (!loader || !loader->isAroundFilterActivated("YKAFWordCount")) return;
    loader->forceWriteModuleConfig("YKAFWordCount");
    PVPlistValue *config = loader->configDictionaryForModule("YKAFWordCount");
    if (!config) return;
    for (const char *key : {"TotalCount", "TodayCount", "WeeklyCount", "WeeklyRecord", "TodayTimestamp", "MonthlyRecord"})
        config->setKeyValue(key, "0");
    loader->forceWriteModuleConfig("YKAFWordCount");
    [_wordCountController update];
}

- (void)refreshBrandAppearance
{
    if ([[self window] isVisible]) [self displayBrand:NO];
}

- (id)init
{
	self = [super init];
	if (self != nil) {
		BOOL loaded = [NSBundle loadNibNamed:@"AboutWindow" owner:self];
		NSAssert((loaded == YES), @"NIB did not load");	
		_wordCountController = nil;
	}
	return self;
}

- (void)awakeFromNib
{
	[[self window] setTitle:NSLocalizedString(@"About LKK", nil)];
	[[self window] setLevel:NSFloatingWindowLevel];	
	[[self window] setBackgroundColor:[NSColor windowBackgroundColor]];
    for (NSView *view in [[[self window] contentView] subviews]) {
        if ([view isKindOfClass:[NSTextField class]]) {
            NSTextField *field = (NSTextField *)view;
            [field setTextColor:[NSColor labelColor]];
            [field setDrawsBackground:NO];
        }
    }
    [_aboutTextField setFont:[NSFont systemFontOfSize:12]];
    [_aboutTextField setAlignment:NSTextAlignmentCenter];
    [_aboutTextField setSelectable:YES];
	defaultWindowSize = [[self window] frame].size;
    [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(clearWordCount:) name:@"LKKClearWordCount" object:nil];
}

- (void)_updateContent
{	
    PVLoader *loader = [OpenVanillaLoader sharedLoader];
    BOOL useWordCount = loader && loader->isAroundFilterActivated("YKAFWordCount");
	if (useWordCount) {
        // Persist the current session before reading the local counters.
        loader->forceWriteModuleConfig("YKAFWordCount");
		NSRect frame = [[self window] frame];
		frame.size = defaultWindowSize;
		frame.size.height += 60;
		if (!_wordCountController) {
			_wordCountController = [[TakaoWordCount alloc] init];
		}
		[_wordCountController update];
		[[self window] setFrame:frame display:NO];
		NSView *view = [_wordCountController view];
		[view setFrame:NSMakeRect(20, 50, defaultWindowSize.width - 40, 100)];
		[[[self window] contentView] addSubview:view];		
	}
	else {
		if (_wordCountController && [[_wordCountController view] superview]) {
			[[_wordCountController view] removeFromSuperview];
			NSRect frame = [[self window] frame];
			frame.size = defaultWindowSize;
			[[self window] setFrame:frame display:YES];
		}
	}
	
	
	
	NSString *version = [[NSBundle mainBundle] objectForInfoDictionaryKey:@"CFBundleShortVersionString"];
	if (!version) version = [[NSBundle mainBundle] objectForInfoDictionaryKey:@"CFBundleVersion"];
	[_aboutTextField setStringValue:[NSString stringWithFormat:@"%@ %@\n%@\nCopyright © 2026 LKK contributors\nCopyright © 2012 Yahoo! Inc.\nBSD-3-Clause", NSLocalizedString(@"Version", nil), version ?: @"", NSLocalizedString(useWordCount ? @"Local vocabulary model" : @"Word count is disabled", nil)]];
	init = YES;
}


#pragma mark Interface Builder actions

- (IBAction)showWindow:(id)sender
{
    [self _updateContent];
	if (![[self window] isVisible]) {
		[self displayBrand:YES];
		[[self window] center];
	}
	[[self window] orderFront:self];
    if (!_countTimer)
        _countTimer = [[NSTimer scheduledTimerWithTimeInterval:3 target:self selector:@selector(tickWordCount:) userInfo:nil repeats:YES] retain];
}
- (IBAction)launchCustomerCare: (id)sender
{
	[[NSWorkspace sharedWorkspace] openURL:[NSURL URLWithString:@"https://github.com/Wing/LKK-IME/issues"]];
	[[self window] orderOut:self];
}

@end
