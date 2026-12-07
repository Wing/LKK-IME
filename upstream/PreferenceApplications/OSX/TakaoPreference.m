/*
Copyright (c) 2012, Yahoo! Inc.  All rights reserved.
Copyrights licensed under the New BSD License. See the accompanying LICENSE
file for terms.
*/
// [AUTO_HEADER]

#import "TakaoPreference.h"
#import "TakaoWindow.h"
#import "TakaoGeneric.h"
#import "TakaoGlobal.h"
#import "../../Loaders/OSX-IMK/LKKBrandAppearance.h"
#import "LKKFeaturePreferences.h"
#import <Carbon/Carbon.h>

@implementation TakaoPreference

- (void)refreshBrandAppearance:(NSNotification *)notification
{
    CFPreferencesAppSynchronize((CFStringRef)LKKBrandDomain);
    NSImage *image = LKKBrandImage();
    if (image) {
        [NSApp setApplicationIconImage:image];
        [_defaultApplicationImage release];
        _defaultApplicationImage = [image copy];
        [_brandPreview setImage:image];
        [window setMiniwindowImage:image];
    }
    [_brandModePicker selectItemAtIndex:LKKBrandMode()];
}

- (void)observeValueForKeyPath:(NSString *)keyPath ofObject:(id)object change:(NSDictionary *)change context:(void *)context
{
    if (object == NSApp && [keyPath isEqualToString:@"effectiveAppearance"]) [self refreshBrandAppearance:nil];
    else [super observeValueForKeyPath:keyPath ofObject:object change:change context:context];
}

- (void)changeBrandMode:(NSPopUpButton *)sender
{
    LKKSetBrandMode([sender indexOfSelectedItem]);
    [self refreshBrandAppearance:nil];
    if (![[NSWorkspace sharedWorkspace] accessibilityDisplayShouldReduceMotion]) {
        [_brandPreview setAlphaValue:0.35];
        [NSAnimationContext runAnimationGroup:^(NSAnimationContext *context) {
            [context setDuration:0.4];
            [[_brandPreview animator] setAlphaValue:1.0];
        } completionHandler:nil];
        // A brief gold glint at the hidden heart position, only on an
        // explicit appearance change, never while the user is typing.
        NSRect tile = [_brandPreview frame];
        BOOL devil = LKKBrandIsDevil();
        const NSInteger glintTag = 7401;
        [[_generalView viewWithTag:glintTag] removeFromSuperview];
        NSImageView *glint = [[[NSImageView alloc] initWithFrame:NSMakeRect(
            NSMinX(tile) + (devil ? 26 : 32), NSMinY(tile) + (devil ? 25 : 10), 7, 7)] autorelease];
        [glint setTag:glintTag];
        [glint setImage:[NSImage imageWithSystemSymbolName:@"heart.fill" accessibilityDescription:nil]];
        [glint setContentTintColor:[NSColor colorWithCalibratedRed:0.98 green:0.83 blue:0.48 alpha:1.0]];
        [glint setAlphaValue:0.0];
        [_generalView addSubview:glint];
        [NSAnimationContext runAnimationGroup:^(NSAnimationContext *context) {
            [context setDuration:0.3];
            [[glint animator] setAlphaValue:1.0];
        } completionHandler:^{
            [NSAnimationContext runAnimationGroup:^(NSAnimationContext *context) {
                [context setDuration:0.6];
                [[glint animator] setAlphaValue:0.0];
            } completionHandler:^{ [glint removeFromSuperview]; }];
        }];
    }
}

- (void)addBrandAppearanceControls
{
    NSRect frame = [_generalView frame];
    BOOL flipped = [_generalView isFlipped];
    BOOL autoresize = [_generalView autoresizesSubviews];
    [_generalView setAutoresizesSubviews:NO];
    NSArray *children = [[_generalView subviews] copy];
    if (!flipped) for (NSView *child in children) {
        NSRect childFrame = [child frame];
        childFrame.origin.y += 102;
        [child setFrame:childFrame];
    }
    [children release];
    [_generalView setFrameSize:NSMakeSize(frame.size.width, frame.size.height + 102)];
    CGFloat y = flipped ? frame.size.height : 0;
    NSBox *separator = [[[NSBox alloc] initWithFrame:NSMakeRect(20, y + (flipped ? 0 : 101), frame.size.width - 40, 1)] autorelease];
    [separator setBoxType:NSBoxSeparator];
    [_generalView addSubview:separator];
    NSTextField *label = [NSTextField labelWithString:LFLSTR(@"Logo Appearance")];
    [label setFrame:NSMakeRect(20, y+62, 125, 21)];
    [_generalView addSubview:label];
    _brandModePicker = [[[NSPopUpButton alloc] initWithFrame:NSMakeRect(148, y+58, 220, 29) pullsDown:NO] autorelease];
    [_brandModePicker addItemsWithTitles:@[LFLSTR(@"Follow System"), LFLSTR(@"Always Angel"), LFLSTR(@"Always Devil")]];
    [_brandModePicker setTarget:self];
    [_brandModePicker setAction:@selector(changeBrandMode:)];
    [_generalView addSubview:_brandModePicker];
    _brandPreview = [[[NSImageView alloc] initWithFrame:NSMakeRect(frame.size.width - 65, y+50, 44, 44)] autorelease];
    [_brandPreview setImageScaling:NSImageScaleProportionallyUpOrDown];
    [_generalView addSubview:_brandPreview];
    NSButton *advanced = [NSButton buttonWithTitle:@"更多設定…" target:self action:@selector(showAdvancedFeatures:)];
    [advanced setFrame:NSMakeRect(20,y+12,135,30)];
    [_generalView addSubview:advanced];
    NSButton *typing=[NSButton buttonWithTitle:@"智慧輸入…" target:self action:@selector(editSmartInput:)];typing.frame=NSMakeRect(160,y+12,135,30);[_generalView addSubview:typing];
    NSButton *privacy=[NSButton buttonWithTitle:@"隱私模式…" target:self action:@selector(editPrivacy:)];privacy.frame=NSMakeRect(300,y+12,135,30);[_generalView addSubview:privacy];
    [_generalView setAutoresizesSubviews:autoresize];
    [self refreshBrandAppearance:nil];
}

- (void)dealloc
{
    [[NSAppleEventManager sharedAppleEventManager] removeEventHandlerForEventClass:kInternetEventClass andEventID:kAEGetURL];
    if (_brandObserving) LKKStopObservingBrand(self);
    [_defaultApplicationImage release];
    [super dealloc];
}

- (void)awakeFromNib
{
	[NSApp setDelegate:self];
    [[NSAppleEventManager sharedAppleEventManager] setEventHandler:self andSelector:@selector(openLKKPreferenceURL:reply:) forEventClass:kInternetEventClass andEventID:kAEGetURL];
	
	_defaultApplicationImage = [[NSApp applicationIconImage] copy];

	NSArray *fetchedModules = nil;
	NSMutableArray *genericModules = [NSMutableArray array];
	NSArray *loadedModules = nil;
	
	id ovService;
	@try {
		ovService = [NSConnection rootProxyForConnectionWithRegisteredName:OPENVANILLA_DO_CONNECTION_NAME host:nil];	
		if (ovService) {
			[ovService setProtocolForProxy:@protocol(OpenVanillaService)];
			fetchedModules = [ovService identifiersAndLocalizedNamesWithPattern:@"Generic-*"];

			NSEnumerator *moduleEnumerator = [fetchedModules objectEnumerator];
			NSArray *itemArray = nil;
			while (itemArray = [moduleEnumerator nextObject]) {
				NSString *name = [itemArray objectAtIndex:0];
				if (![name isEqualToString:@"Generic-cj-cin"] && ![name isEqualToString:@"Generic-simplex-cin"])
					[genericModules addObject:itemArray];
			}
			
			NSArray *info = [ovService dynamicallyLoadedModulePackageInfo];
			loadedModules = [NSArray arrayWithArray:info];
		}
		
		if ([genericModules count]) {
			_hasGenericInputMethods = YES;
			[_takaoGenericController setModules:genericModules];
			[_takaoGlobalController setInputMethods:genericModules];
		}	
		else {
			[_takaoGlobalController setInputMethods:nil];
		}
		
		if ([loadedModules count]) {
			_hasLoadedModules = YES;
			[_takaoLoadedModuleController setModules:loadedModules];
		}
	}
	@catch(NSException *e) {
		// NSLog(@"Exceptions raise on retreiving version info");
		// return;
	}
	
	id toolbar = [[[NSToolbar alloc] initWithIdentifier:@"preferences toolbar"] autorelease];
    [toolbar setAllowsUserCustomization:NO];
    [toolbar setAutosavesConfiguration:NO];
	[toolbar setSizeMode:NSToolbarSizeModeDefault];
	[toolbar setDisplayMode:NSToolbarDisplayModeIconAndLabel];
	[toolbar setDelegate:self];
	[toolbar setSelectedItemIdentifier:GeneralToolbarItemIdentifier];
#if (MAC_OS_X_VERSION_MAX_ALLOWED < MAC_OS_X_VERSION_10_5)
    // cancel unified look and feel?
	int newHeight = [_generalView frame].size.height - [_keyboardLayoutContentView frame].size.height + 10;
	[_generalView setFrame:NSMakeRect(0, 0, 480, newHeight)];
	[_keyboardLayoutContentView removeFromSuperview];
#else
	[_keyboardLayoutContentView addSubview:_keyboardLayoutView];	
#endif
	
	[window setLevel:NSFloatingWindowLevel];
	[window setToolbar:toolbar];
	[window center];
	[window setDelegate:self];
	[self addBrandAppearanceControls];
    LKKObserveBrand(self, @selector(refreshBrandAppearance:));
    _brandObserving = YES;
		
	[self setActiveView:_generalView animate:NO];
	[self setAppIcon:[NSImage imageNamed:@"general"]];	
	
	[window setTitle:@"LKK 輸入法"];
    [window setSubtitle:[NSString stringWithFormat:@"版本 %@",[[NSBundle mainBundle] objectForInfoDictionaryKey:@"CFBundleShortVersionString"]]];
}

- (void)openLKKPreferenceURL:(NSAppleEventDescriptor *)event reply:(NSAppleEventDescriptor *)reply
{
    NSString *route=[[event paramDescriptorForKeyword:keyDirectObject] stringValue];
    if(![route isEqualToString:@"lkk-preferences://quick-phrases"])return;
    if([NSApp modalWindow])return;
    [NSApp activateIgnoringOtherApps:YES];[window makeKeyAndOrderFront:nil];
    NSMenuItem *item=[[[NSMenuItem alloc] initWithTitle:LFLSTR(@"Quick phrases") action:@selector(editLocalList:) keyEquivalent:@""] autorelease];
    item.representedObject=@"QuickPhrases";
    [self editLocalList:item];
}

- (void)setActiveView:(NSView *)view animate:(BOOL)flag
{
    LKKAdaptControls(view);
	NSEvent *e = [NSApp currentEvent];
	if ([e modifierFlags] & NSShiftKeyMask) {
		[window useSlowMotion];
	} else {
		[window stopSlowMotion];
	}
	
	NSRect windowFrame = [window frame];
	windowFrame.size.height = [view frame].size.height + WINDOW_TITLE_HEIGHT;
	windowFrame.size.width = [view frame].size.width;
	windowFrame.origin.y = NSMaxY([window frame]) - ([view frame].size.height + WINDOW_TITLE_HEIGHT);

	if ([[[window contentView] subviews] count] != 0) {
		NSView *currentView = [[[window contentView] subviews] objectAtIndex:0];
		if (currentView != view) {
			[currentView removeFromSuperview];
		}			  
	}
	[window setFrame:windowFrame display:YES animate:flag];	
	NSRect viewFrame = [view frame];
	[[window contentView] setFrame:NSMakeRect(0, 0, viewFrame.size.width, viewFrame.size.height)];
	[view setFrame:NSMakeRect(0, 0, viewFrame.size.width, viewFrame.size.height)];
	[[window contentView] addSubview:view];	
}

- (void)setAppIcon:(NSImage *)image
{
    [window setMiniwindowImage:LKKBrandImage()];
}

- (void)toggleActivePreferenceView:(id)sender
{
	NSView *view = nil;
	
	if ([[sender itemIdentifier] isEqualToString:GeneralToolbarItemIdentifier])
		view = _generalView;
	else if ([[sender itemIdentifier] isEqualToString:PhoneticToolbarItemIdentifier])
		view = _phoneticView;
	else if ([[sender itemIdentifier] isEqualToString:CangjieToolbarItemIdentifier])
		view = _cangjieView;
	else if ([[sender itemIdentifier] isEqualToString:SimplexToolbarItemIdentifier])
		view = _simpexView;
	else if ([[sender itemIdentifier] isEqualToString:PhraseToolbarItemIdentifier])
		view = _phraseView;
	else if ([[sender itemIdentifier] isEqualToString:UpdateToolbarItemIdentifier])
		view = _updateView;
	else if ([[sender itemIdentifier] isEqualToString:GenericToolbarItemIdentifier])
		view = _genericSettingView;	
	else if ([[sender itemIdentifier] isEqualToString:PluginToolbarItemIdentifier])
		view = _pluginView;	
	
	if (view != _generalView) {
		[[NSColorPanel sharedColorPanel] orderOut:self];
	}
	
	[self setActiveView:view animate:YES];
	[self setAppIcon:[sender image]];	
	[window setTitle:[NSString stringWithFormat:@"LKK · %@",LFLSTR([sender itemIdentifier])]];
}

#pragma mark NSWindow delegate methods

- (BOOL)windowShouldClose:(NSWindow *)sender
{
    // Keep an in-flight update download alive when the window is closed.
    [sender orderOut:self];
    return NO;
}

- (BOOL)applicationShouldHandleReopen:(NSApplication *)application hasVisibleWindows:(BOOL)visible
{
    [window makeKeyAndOrderFront:self];
    return YES;
}

@end
