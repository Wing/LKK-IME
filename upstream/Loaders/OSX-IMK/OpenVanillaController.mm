// [AUTO_HEADER]

#import "OpenVanillaController.h"
#import "CVApplicationController.h"
#import "CVNotifyController.h"
#import <AudioToolbox/AudioToolbox.h>
#import "NSStringExtension.h"


#if (MAC_OS_X_VERSION_MAX_ALLOWED >= MAC_OS_X_VERSION_10_5)
	#import "CVKeyboardHelper.h"
#endif

#import "LFUtilities.h"
#import "LKKFeatureSettings.h"
#import "LKKPairedText.h"
#import "LKKBrandAppearance.h"
#import "LKKModeIcon.h"
#import "LKKEmojiCatalog.h"
#import <Carbon/Carbon.h>

static NSUInteger LKKCharacterKind(unichar c) {
    if ((c>=0x3400&&c<=0x9fff)||(c>=0xf900&&c<=0xfaff)) return 1;
    if ((c>='a'&&c<='z')||(c>='A'&&c<='Z')) return 2;
    return 0;
}

static OpenVanillaController* OVCActiveContext = nil;
static id OVCActiveContextSender = nil;
static NSStatusItem *LKKModeIndicator = nil;
static BOOL LKKPersistentEnglish = NO;
static OpenVanillaController *LKKToolOwner = nil;
static BOOL LKKDisplayedEnglish = NO;

static BOOL LKKIsSelectedInputSource(void) {
    TISInputSourceRef source=TISCopyCurrentKeyboardInputSource();
    if(!source)return NO;
    CFStringRef identifier=(CFStringRef)TISGetInputSourceProperty(source,kTISPropertyInputSourceID);
    BOOL selected=identifier && CFEqual(identifier,CFSTR("io.github.wing.inputmethod.LKK"));
    CFRelease(source);return selected;
}

@interface OpenVanillaController (LKKFocusedTool)
- (void)lkkToolPanelEvent:(NSEvent *)event;
- (void)lkkToolPanelResigned;
- (void)lkkToolPanelChoose:(NSString *)key;
- (void)lkkCloseToolPanel:(BOOL)cancel;
- (BOOL)lkkToolOriginValid;
@end

// This panel receives only its own window events. No event tap, global
// monitor, synthesized host key, or keyboard-monitoring permission is used.
@interface LKKFocusedPanel : NSPanel <NSWindowDelegate> {
    OpenVanillaController *_toolOwner;
    NSMutableArray *_keys;
    NSArray *_emojiRows;
}
- (void)setToolOwner:(OpenVanillaController *)owner;
- (void)renderTitle:(NSString *)title detail:(NSString *)detail input:(NSString *)input rows:(NSArray *)rows keys:(NSArray *)keys highlighted:(NSInteger)highlighted page:(NSString *)page emojiGrid:(BOOL)emojiGrid;
@end
@implementation LKKFocusedPanel
- (BOOL)canBecomeKeyWindow { return YES; }
- (BOOL)canBecomeMainWindow { return NO; }
- (void)setToolOwner:(OpenVanillaController *)owner { if(_toolOwner!=owner){[_toolOwner release];_toolOwner=[owner retain];} }
- (void)dealloc { [_toolOwner release];[_keys release];[_emojiRows release]; [super dealloc]; }
- (void)sendEvent:(NSEvent *)event {
    if(event.type==NSKeyDown||event.type==NSKeyUp||event.type==NSFlagsChanged){[_toolOwner lkkToolPanelEvent:event];return;}
    [super sendEvent:event];
}
- (void)windowDidResignKey:(NSNotification *)notification { [_toolOwner lkkToolPanelResigned]; }
- (void)choose:(NSButton *)button { if(button.tag>=0&&(NSUInteger)button.tag<_keys.count)[_toolOwner lkkToolPanelChoose:_keys[button.tag]]; }
- (void)favoriteEmoji:(NSButton *)button {
    if(![_toolOwner lkkToolOriginValid] || button.tag<0 || (NSUInteger)button.tag>=_emojiRows.count)return;
    NSString *emoji=_emojiRows[button.tag];
    if(!emoji.length)return;
    BOOL favorite=LKKToggleEmojiFavorite(emoji);button.title=favorite?@"★":@"☆";
    button.toolTip=favorite?@"移除收藏":@"加入收藏";
    [button setAccessibilityLabel:button.toolTip];
}
- (void)renderTitle:(NSString *)title detail:(NSString *)detail input:(NSString *)input rows:(NSArray *)rows keys:(NSArray *)keys highlighted:(NSInteger)highlighted page:(NSString *)page emojiGrid:(BOOL)emojiGrid {
    [_keys release];_keys=[keys mutableCopy];
    [_emojiRows release];_emojiRows=nil;
    CGFloat width=emojiGrid?420:460, inputHeight=input?55:0, detailHeight=detail.length?36:0, height=(emojiGrid?74:80)+inputHeight+detailHeight+(emojiGrid?((rows.count+4)/5)*65:rows.count*32);
    NSView *view=[[[NSView alloc] initWithFrame:NSMakeRect(0,0,width,height)] autorelease];
    [self setContentSize:NSMakeSize(width,height)];
    NSTextField *heading=[NSTextField labelWithString:emojiGrid?@"Emoji 選擇器":(title.length?title:@"一點通")];heading.font=[NSFont systemFontOfSize:19 weight:NSFontWeightSemibold];heading.frame=NSMakeRect(16,height-36,width-32,26);[view addSubview:heading];
    CGFloat y=height-42;
    if(input){y-=inputHeight;NSTextField *field=[NSTextField labelWithString:input.length?input:@"請輸入內容…"];field.font=[NSFont systemFontOfSize:20 weight:NSFontWeightMedium];field.textColor=input.length?[NSColor labelColor]:[NSColor secondaryLabelColor];field.drawsBackground=YES;field.backgroundColor=[NSColor controlBackgroundColor];field.frame=NSMakeRect(16,y+10,width-32,40);[view addSubview:field];}
    if(detail.length){y-=detailHeight;NSTextField *hint=[NSTextField wrappingLabelWithString:detail];hint.font=[NSFont systemFontOfSize:13];hint.textColor=[NSColor secondaryLabelColor];hint.frame=NSMakeRect(16,y,width-32,detailHeight);[view addSubview:hint];}
    if(emojiGrid){
        NSMutableArray *emojis=[NSMutableArray array];NSArray *favorites=LKKEmojiFavorites();
        for(NSUInteger i=0;i<rows.count;i++){
            NSString *row=rows[i];NSRange separator=[row rangeOfString:@"  "];
            NSString *emoji=separator.location==NSNotFound?row:[row substringToIndex:separator.location];
            NSString *name=separator.location==NSNotFound?row:[row substringFromIndex:NSMaxRange(separator)];[emojis addObject:emoji];
            CGFloat x=16+(i%5)*78, top=y-(i/5)*65;
            NSButton *tile=[NSButton buttonWithTitle:emoji target:self action:@selector(choose:)];tile.tag=i;tile.bezelStyle=NSBezelStyleRounded;tile.font=[NSFont fontWithName:@"Apple Color Emoji" size:25]?:[NSFont systemFontOfSize:25];tile.frame=NSMakeRect(x,top-42,75,42);tile.toolTip=name;[tile setAccessibilityLabel:name];if((NSInteger)i==highlighted)tile.bezelColor=[NSColor controlAccentColor];[view addSubview:tile];
            NSTextField *caption=[NSTextField labelWithString:[NSString stringWithFormat:@"%@ · %@",keys[i],name]];caption.font=[NSFont systemFontOfSize:10.5];caption.textColor=[NSColor secondaryLabelColor];caption.alignment=NSTextAlignmentCenter;caption.lineBreakMode=NSLineBreakByTruncatingTail;caption.frame=NSMakeRect(x,top-59,75,16);caption.toolTip=name;[view addSubview:caption];
            BOOL favorite=[favorites containsObject:emoji];NSButton *star=[NSButton buttonWithTitle:favorite?@"★":@"☆" target:self action:@selector(favoriteEmoji:)];star.tag=i;star.bordered=NO;star.font=[NSFont systemFontOfSize:13 weight:NSFontWeightSemibold];star.contentTintColor=[NSColor systemOrangeColor];star.frame=NSMakeRect(x+53,top-20,20,20);star.toolTip=favorite?@"移除收藏":@"加入收藏";[star setAccessibilityLabel:star.toolTip];[view addSubview:star];
        }
        _emojiRows=[emojis copy];
    }else for(NSUInteger i=0;i<rows.count;i++){y-=32;NSButton *button=[NSButton buttonWithTitle:[NSString stringWithFormat:@"%@  %@",keys[i],rows[i]] target:self action:@selector(choose:)];button.tag=i;button.alignment=NSTextAlignmentLeft;button.bezelStyle=NSBezelStyleRounded;button.font=[NSFont systemFontOfSize:16];button.frame=NSMakeRect(16,y,width-32,29);if((NSInteger)i==highlighted)button.bezelColor=[NSColor controlAccentColor];[view addSubview:button];}
    NSString *hint=emojiGrid?@"↑ ↓ ← → · PgUp/PgDn · Enter 選取 · ☆ 收藏":@"↑ ↓ 翻選 · Enter 確認 · Esc 取消";
    NSTextField *footer=[NSTextField labelWithString:page.length?[NSString stringWithFormat:@"%@ · %@",page,hint]:hint];footer.textColor=[NSColor secondaryLabelColor];footer.font=[NSFont systemFontOfSize:12];footer.frame=NSMakeRect(16,10,width-32,24);[view addSubview:footer];
    self.contentView=view;
}
@end

static void LKKShowModeIndicator(BOOL visible, BOOL english) {
    if(visible)LKKDisplayedEnglish=english;
    if(!visible){if(LKKModeIndicator){[[NSStatusBar systemStatusBar] removeStatusItem:LKKModeIndicator];[LKKModeIndicator release];LKKModeIndicator=nil;}return;}
    if(!LKKModeIndicator)LKKModeIndicator=[[[NSStatusBar systemStatusBar] statusItemWithLength:NSVariableStatusItemLength] retain];
    // Keep the native input-source item intact. Integrated style is opt-in
    // for users who have moved that system item to the menu-bar hidden area.
    BOOL integrated=[LKKFeatureValue(@"MenuIconStyle",@"companion") isEqual:@"integrated"];
    NSImage *badge=LKKModeIcon(LKKBrandIsDevil(),english,integrated);
    LKKModeIndicator.button.image=badge;
    LKKModeIndicator.button.imagePosition=NSImageOnly;
    LKKModeIndicator.button.title=@"";
    LKKModeIndicator.visible=YES;
    LKKModeIndicator.button.toolTip=english?@"LKK · 英文模式":@"LKK · 中文模式";
    NSMenu *menu=[[[NSMenu alloc] initWithTitle:@"LKK"] autorelease];
    for(NSArray *row in @[@[english?@"切換至中文":@"切換至英文",@"statusToggle:"],@[@"隱私模式",@"statusPrivacy:"],@[@"偏好設定…",@"statusPreferences:"]]){
        NSMenuItem *item=[[[NSMenuItem alloc] initWithTitle:row[0] action:NSSelectorFromString(row[1]) keyEquivalent:@""] autorelease];item.target=[OpenVanillaController class];if([row[1] isEqual:@"statusPrivacy:"])item.state=LKKPrivacyMode()?NSControlStateValueOn:NSControlStateValueOff;[menu addItem:item];
    }
    LKKModeIndicator.menu=menu;
    [menu addItem:[NSMenuItem separatorItem]];
    NSMenuItem *style=[[[NSMenuItem alloc] initWithTitle:integrated?@"使用同色狀態徽章（A）":@"使用一體羽翼圖示（B）…" action:@selector(statusIconStyle:) keyEquivalent:@""] autorelease];style.target=[OpenVanillaController class];[menu addItem:style];
}

@implementation OpenVanillaController
+ (void)refreshModeIndicator { LKKShowModeIndicator(LKKIsSelectedInputSource(),OVCActiveContext?OVCActiveContext->_lkkEnglish:LKKDisplayedEnglish); }
+ (BOOL)hasFocusedTool { PVLoaderService *service=[OpenVanillaLoader sharedLoaderService];return LKKToolOwner != nil || (service && service->ownsOneKeyEvents()); }
+ (void)statusToggle:(id)sender { if(OVCActiveContext) [OVCActiveContext toggleEnglishAction:sender]; }
+ (void)statusPrivacy:(id)sender { LKKSetFeatureValue(@"PrivacyMode",@(!LKKPrivacyMode()));[self refreshModeIndicator]; }
+ (void)statusIconStyle:(id)sender {
    BOOL integrated=[LKKFeatureValue(@"MenuIconStyle",@"companion") isEqual:@"integrated"];
    if(!integrated){NSAlert *alert=[[[NSAlert alloc] init] autorelease];alert.messageText=@"使用一體羽翼圖示";alert.informativeText=@"macOS 原生輸入法圖示由系統管理。若已將該圖示移至選單列隱藏區，可使用一體圖示以避免重複。LKK 不會更改系統選單列設定。";[alert addButtonWithTitle:@"使用一體圖示"];[alert addButtonWithTitle:@"取消"];if([alert runModal]!=NSAlertFirstButtonReturn)return;}
    LKKSetFeatureValue(@"MenuIconStyle",integrated?@"companion":@"integrated");[self refreshModeIndicator];
}
+ (void)statusPreferences:(id)sender { [[NSWorkspace sharedWorkspace] openFile:[[[NSBundle mainBundle] sharedSupportPath] stringByAppendingPathComponent:@"Preferences.app"]]; }
- (void)togglePrivacyAction:(id)sender { LKKSetFeatureValue(@"PrivacyMode",@(!LKKPrivacyMode())); [CVNotifyController notify:LKKPrivacyMode()?@"隱私模式：開啟":@"隱私模式：關閉"]; }
- (void)toggleEnglishAction:(id)sender { if(OVCActiveContextSender){LKKSetFeatureValue(@"ShiftToggle",@YES);[self lkkToggleEnglish:NO sender:OVCActiveContextSender];} }
- (void)dealloc
{
    if(_lkkFocusPanel){[(LKKFocusedPanel*)_lkkFocusPanel setToolOwner:nil];[_lkkFocusPanel orderOut:nil];[_lkkFocusPanel release];}
    [_lkkFocusClient release];
    if (OVCActiveContext == self)
        [OpenVanillaController setActiveContext:nil sender:nil];
    // delete C++ objects here
    delete _context;
    [_composingBuffer release];
    [_lkkPairOpen release]; [_lkkPairClose release];
    [_lkkOwnedKeyDowns release];
    [super dealloc];
}

- (id)initWithServer:(IMKServer*)server delegate:(id)delegate client:(id)inputClient
{
	if (self = [super initWithServer:server delegate:delegate client:inputClient]) {
        // NSLog(@"New controller (delegate %08x, client %08x)", delegate, inputClient);        
		
        _doNotClearContextStateEvenWithForcedCommit = NO;
        _updateCommitStringBeforeCommit = NO;
        _commitFromOurselves = NO;
        _composingBuffer = [NSMutableString new];
        _lkkOwnedKeyDowns = [NSMutableIndexSet new];
		
		[[OpenVanillaLoader sharedLock] lock];
		_context = [OpenVanillaLoader sharedLoader]->createContext();
		[[OpenVanillaLoader sharedLock] unlock];
	}
	
	return self;
}


+ (void)setActiveContext:(OpenVanillaController*)context sender:(id)sender
{
    OVCActiveContext = context;	
    if(!context)[self refreshModeIndicator];
	
	id tmp = OVCActiveContextSender;	
    OVCActiveContextSender = [sender retain];
	[tmp release];
}

#pragma mark Send string to client

+ (void)sendComposedStringToCurrentlyActiveContext:(NSString *)text
{
    if (OVCActiveContext && OVCActiveContextSender) {
		//NSLog(@"sending direct text: %@", text);
        [OVCActiveContext sendComposedStringToClient:text sender:OVCActiveContextSender];
    }
    else {
        // NSLog(@"send text: no active context found");
    }
}

// Dispatch a user-selected candidate/menu key only to the active IMK context.
// Do not post synthetic keyboard events to other applications.
+ (void)handleLocalKeyString:(NSString *)key
{
    if(LKKToolOwner){[LKKToolOwner lkkToolPanelChoose:key];return;}
    if (!OVCActiveContext || !OVCActiveContextSender || [key length] != 1) return;
    unichar c = [key characterAtIndex:0];
    if (c < 32 || c > 126) return;
    BOOL shifted = ((c >= 'A' && c <= 'Z') || strchr("~!@#$%^&*()_+{}|:\"<>?", (char)c));
    NSEvent *event = [NSEvent keyEventWithType:NSKeyDown location:NSZeroPoint
        modifierFlags:shifted ? NSShiftKeyMask : 0 timestamp:0 windowNumber:0 context:nil
        characters:key charactersIgnoringModifiers:[key lowercaseString] isARepeat:NO keyCode:0];
    [OVCActiveContext handleEvent:event client:OVCActiveContextSender];
}
- (void)sendComposedStringToClient:(NSString *)text sender:(id)sender
{
    [_composingBuffer setString:text];

	// same as deactivate, but we can't hide the dictionary panel
	// (because this is exactly called by dictionary itself)
	
    // force commit
    _commitFromOurselves = YES;
    [self commitComposition:sender];

    _context->clear();
    _context->deactivate();
    [[[NSApp delegate] verticalCandidateController] updateContent:_context->candidateService()->accessVerticalCandidatePanel() atPoint:NSMakePoint(0., 0.)];
    [[[NSApp delegate] horizontalCandidateController] updateContent:_context->candidateService()->accessHorizontalCandidatePanel() atPoint:NSMakePoint(0., 0.)];

    _context->candidateService()->accessVerticalCandidatePanel()->finishUpdate();
    _context->candidateService()->accessHorizontalCandidatePanel()->finishUpdate();

	[[[NSApp delegate] tooltipController] hide];
	[[[NSApp delegate] searchController] hide];
	
	PVLoaderService* loaderService = [OpenVanillaLoader sharedLoaderService];
	loaderService->setPrompt("");
	loaderService->setPromptDescription("");
	loaderService->setLog("");
    _context->activate();	
}

#pragma mark Fix cursor position

// To fix the curson position in some applications such as WOW
- (BOOL)_fixCursorPosition:(NSPoint)cursorPosition
{
	NSRect frame = [[NSScreen mainScreen] frame];
	BOOL hasFocus = NO;

	NSArray *screens = [NSScreen screens];
	NSEnumerator *enumerator = [screens objectEnumerator];
	NSScreen *screen;
	while (screen = [enumerator nextObject]) {
		NSRect screenFrame = [screen frame];
	 
		if (!hasFocus && 
			 cursorPosition.x >= NSMinX(screenFrame) &&
			 cursorPosition.x <= NSMaxX(screenFrame) &&
			 cursorPosition.y >= NSMinY(screenFrame) &&
			 cursorPosition.y <= NSMaxY(screenFrame)     
			 ) {
			 frame = screenFrame;
			 hasFocus = YES;
			 break;
		 }
	}
 
	if (hasFocus) {     
		return YES;
	}

	return NO;
}

#pragma mark -
#pragma mark Input Method Kit methods

- (void)_updateClient:(id)client cursorPosition:(int)position segmentPairs:(const PVCombinedUTF16TextBuffer::SegmentPairVector&)pairs
{
	NSMutableAttributedString *attrString = [[[NSMutableAttributedString alloc] initWithString:_composingBuffer attributes:[NSDictionary dictionary]] autorelease];
    
    // selectionRange means "cursor position"
	NSRange selectionRange = NSMakeRange(position, 0);
	
    // NSLog(@"marker");
    for (PVCombinedUTF16TextBuffer::SegmentPairVector::const_iterator iter = pairs.begin() ; iter != pairs.end() ; ++iter) {
        OVTextBuffer::RangePair range = (*iter).first;
        PVCombinedUTF16TextBuffer::SegmentType type = (*iter).second;
        
        NSRange markerRange = NSMakeRange(range.first, range.second);
        int markerStyle;
        
        switch(type) {
			case PVCombinedUTF16TextBuffer::Highlight:
				markerStyle = NSUnderlineStyleThick;
				break;
			default:
				markerStyle = NSUnderlineStyleSingle;
				break;
        }
		
        int sectionNumber = (int)(iter - pairs.begin());
		
        // NSLog(@"segment %d (%d, %d), type %d", sectionNumber, range.first, range.second,  type);
		
#if (MAC_OS_X_VERSION_MAX_ALLOWED >= MAC_OS_X_VERSION_10_5)
        NSDictionary *attrDict = [NSDictionary dictionaryWithObjectsAndKeys:
								  [NSNumber numberWithInt:markerStyle], NSUnderlineStyleAttributeName,
								  [NSNumber numberWithInt:sectionNumber], NSMarkedClauseSegmentAttributeName, nil];
#else
        NSDictionary *attrDict = [NSDictionary dictionaryWithObjectsAndKeys:
								  [NSNumber numberWithInt:markerStyle], @"UnderlineStyleAttribute",
								  [NSNumber numberWithInt:sectionNumber], @"MarkedClauseSegmentAttribute", nil];
#endif
		
		
        [attrString setAttributes:attrDict range:markerRange];        
    }
	
    // Keep the paired punctuation inside this IMK marked-text transaction.
    // The caret is an offset in the marked text, never a synthetic navigation event.
    if (_lkkPairOpen) {
        [attrString insertAttributedString:[[[NSAttributedString alloc] initWithString:_lkkPairOpen] autorelease] atIndex:0];
        [attrString appendAttributedString:[[[NSAttributedString alloc] initWithString:_lkkPairClose] autorelease]];
        selectionRange.location += _lkkPairOpen.length;
    }
    [client setMarkedText:attrString selectionRange:selectionRange replacementRange:NSMakeRange(NSNotFound, NSNotFound)];
    // NSLog(@"updating string: %@", attrString);
}


- (NSUInteger)recognizedEvents:(id)sender
{
//	NSLog(@"recognizedEvents (client %08x)", sender);
    return NSEventMaskKeyDown | NSEventMaskKeyUp | NSEventMaskFlagsChanged | NSEventMaskMouseEntered | NSEventMaskLeftMouseDown | NSEventMaskLeftMouseDragged;
}
#if (MAC_OS_X_VERSION_MAX_ALLOWED >= MAC_OS_X_VERSION_10_5)
- (NSString *)currentKeyboardLayout
{
	PVPlistValue* dict = [OpenVanillaLoader sharedLoader]->configRootDictionary();
	if (dict) {
		PVPlistValue* layoutValue = dict->valueForKey("KeyboardLayout");
		if (layoutValue) {
			string layoutString = layoutValue->stringValue();
			NSString *layout = [NSString stringWithUTF8String:layoutString.c_str()];
			if ([[CVKeyboardHelper sharedSendKey] validateKeyboardLayout:layout]) {
				return layout;
			}
		}
	}
	return @"com.apple.keylayout.US";
}
#endif

- (void)activateServer:(id)sender
{
    // IMK may activate a second proxy/controller while our nonactivating
    // panel owns keyboard focus. Do not let it reset the shared engine.
    if(LKKToolOwner && LKKToolOwner!=self){
        if([LKKToolOwner->_lkkFocusPanel isKeyWindow] && [[[NSWorkspace sharedWorkspace] frontmostApplication] processIdentifier]==LKKToolOwner->_lkkFocusPID)return;
        [LKKToolOwner lkkCloseToolPanel:YES];
    }
    if(_lkkFocusPanel && _lkkFocusClient==sender && !_lkkFocusClosing) { _lkkFocusDeactivated=NO; return; }
    if(_lkkFocusPanel && !_lkkFocusClosing)[self lkkCloseToolPanel:YES];

	#if (MAC_OS_X_VERSION_MAX_ALLOWED >= MAC_OS_X_VERSION_10_5)
    if ([[sender bundleIdentifier] isEqualToString:@"com.apple.Terminal"]) {
        // NSLog(@"applying app-specific fix for Terminal.app");
        _doNotClearContextStateEvenWithForcedCommit = YES;
	}
	#endif

    if ([[sender bundleIdentifier] isEqualToString:@"com.microsoft.Powerpoint"]) {
        // NSLog(@"applying app-specific fix for PowerPoint (2008)");
        _updateCommitStringBeforeCommit = YES;
    }
    
	[[OpenVanillaLoader sharedInstance] syncUserCannedMessages];
	[[OpenVanillaLoader sharedInstance] syncUserOneKeyData];
	
    [OpenVanillaLoader sharedLoader]->syncLoaderConfig();
	OVKeyValueMap kvm = [OpenVanillaLoader sharedLoader]->configKeyValueMap();
	string style = kvm.stringValueForKey("OneDimensionalCandidatePanelStyle");
    NSDictionary *profile = LKKAppProfile([sender bundleIdentifier]);
    NSString *styleOverride = [profile objectForKey:@"Style"];
    if ([styleOverride isEqualToString:@"horizontal"] || [styleOverride isEqualToString:@"vertical"])
        style = [styleOverride UTF8String];
	if (OVWildcard::Match(style, "horizontal")) {
        _context->candidateService()->setOneDimensionalPanelVertical(false);
	}
	else {
        _context->candidateService()->setOneDimensionalPanelVertical(true);
	}
    
	if (kvm.hasKey("CandidateTextFontHeight") || [profile objectForKey:@"FontSize"] || LKKFeatureValue(@"CandidateFontSize",nil)) {
        NSNumber *fontOverride = [profile objectForKey:@"FontSize"];
        if (![fontOverride isKindOfClass:[NSNumber class]] || [fontOverride integerValue] <= 0) fontOverride = LKKFeatureValue(@"CandidateFontSize",nil);
		float fontHeight = fontOverride ? [fontOverride floatValue] : atof(kvm.stringValueForKey("CandidateTextFontHeight").c_str());
		if (fontHeight < 16.0 || fontHeight > 96.0) {
			fontHeight = 18.0;
		}
		
		[[[NSApp delegate] verticalCandidateController] setCandidateTextHeight:fontHeight];
		[[[NSApp delegate] horizontalCandidateController] setCandidateTextHeight:fontHeight];			
	}
	
	
    // NSLog(@"activateServer (client %08x)", sender);
#if (MAC_OS_X_VERSION_MAX_ALLOWED >= MAC_OS_X_VERSION_10_5)
	// NSLog(@"current keyboard: %@", [self currentKeyboardLayout]);
	[sender overrideKeyboardWithKeyboardNamed:[self currentKeyboardLayout]];	
#else
	[sender overrideKeyboardWithKeyboardNamed:@"com.apple.keylayout.US"];
#endif
    [_composingBuffer setString:@""];
    
    _context->activate();
    [_lkkOwnedKeyDowns removeAllIndexes];
	_lkkLastKind=0; _lkkLastEnd=NSNotFound; _lkkShiftAlone=NO; _lkkShiftHeld=NO; _lkkSpacingBypass=NO;
    _lkkEnglish=LKKPersistentEnglish && LKKOption(@"ShiftToggle");
    _lkkTemporaryEnglish=NO;
	
	[[[NSApp delegate] dictionaryController] restoreWindowStatus];
	[[[NSApp delegate] symbolController] restoreWindowStatus];	
    [OpenVanillaController setActiveContext:self sender:sender];
    LKKShowModeIndicator(YES,_lkkEnglish);
}
- (void)deactivateServer:(id)sender
{
    if(LKKToolOwner && LKKToolOwner!=self)return;
    // The nonactivating panel can become key without changing the originating
    // frontmost application. Preserve the engine only for this focus transfer.
    if(_lkkFocusPanel && !_lkkFocusClosing && [[[NSWorkspace sharedWorkspace] frontmostApplication] processIdentifier]==_lkkFocusPID){_lkkFocusDeactivated=YES;return;}
    if(_lkkFocusPanel && !_lkkFocusClosing)[self lkkCloseToolPanel:YES];
	// NSLog(@"deactivateServer (client %08x), identifier: %@", sender, [sender bundleIdentifier]);
	
    if(OVCActiveContext==self)[OpenVanillaController setActiveContext:nil sender:nil];

    // force commit
    _commitFromOurselves = YES;
    [self commitComposition:sender];

    _context->clear();
    _context->deactivate();

    [[[NSApp delegate] verticalCandidateController] updateContent:_context->candidateService()->accessVerticalCandidatePanel() atPoint:NSMakePoint(0., 0.)];
    [[[NSApp delegate] horizontalCandidateController] updateContent:_context->candidateService()->accessHorizontalCandidatePanel() atPoint:NSMakePoint(0., 0.)];

    _context->candidateService()->accessVerticalCandidatePanel()->finishUpdate();
    _context->candidateService()->accessHorizontalCandidatePanel()->finishUpdate();

	// NSLog(@"deactivateServer (client %08x)", sender);
	
	[[[NSApp delegate] dictionaryController] temporaryHide];
	[[[NSApp delegate] symbolController] temporaryHide];
	[[[NSApp delegate] tooltipController] hide];
	[[[NSApp delegate] searchController] hide];
	PVLoaderService* loaderService = [OpenVanillaLoader sharedLoaderService];
	loaderService->setPrompt("");
	loaderService->setPromptDescription("");
	loaderService->setLog("");
}
- (void)lkkInsert:(NSString *)text sender:(id)sender
{
    if (!text.length) return;
    if (!LKKOption(@"SmartSpacing") || LKKPrivacyMode()) { _lkkLastKind=0; _lkkLastEnd=NSNotFound; [sender insertText:text replacementRange:NSMakeRange(NSNotFound,NSNotFound)]; return; }
    NSRange selection=NSMakeRange(NSNotFound,0);
    if ([sender respondsToSelector:@selector(selectedRange)]) selection=[sender selectedRange];
    if ([sender respondsToSelector:@selector(markedRange)]) { NSRange marked=[sender markedRange]; if(marked.location!=NSNotFound&&marked.length)selection=NSMakeRange(marked.location,0); }
    NSUInteger first=LKKCharacterKind([text characterAtIndex:0]), last=LKKCharacterKind([text characterAtIndex:text.length-1]);
    // Keep the Latin boundary across trailing digits in terms such as UTF8.
    if (text.length == 1 && _lkkLastKind == 2 && _lkkLastEnd != NSNotFound &&
        selection.location == _lkkLastEnd && !selection.length &&
        [text characterAtIndex:0] >= '0' && [text characterAtIndex:0] <= '9') {
        last = 2;
    }
    NSString *bundle=[sender bundleIdentifier];
    BOOL code=[bundle hasPrefix:@"com.apple.dt."] || [bundle hasPrefix:@"com.microsoft.VSCode"] || [bundle containsString:@"Terminal"] || [bundle.lowercaseString containsString:@"iterm"];
    NSString *profile=[LKKAppProfile(bundle) objectForKey:@"Spacing"];
    BOOL spacing=LKKOption(@"SmartSpacing") && !_lkkSpacingBypass && !LKKPrivacyMode() && !code && ![profile isEqual:@"off"];
    if (spacing && selection.location!=NSNotFound && selection.location==_lkkLastEnd && selection.length==0 && first && _lkkLastKind && first!=_lkkLastKind) text=[@" " stringByAppendingString:text];
    [sender insertText:text replacementRange:NSMakeRange(NSNotFound,NSNotFound)];
    _lkkLastKind=last;
    if ([sender respondsToSelector:@selector(selectedRange)]) { NSRange after=[sender selectedRange]; _lkkLastEnd=after.length==0?after.location:NSNotFound; }
    else _lkkLastEnd=NSNotFound;
}
- (BOOL)lkkToggleEnglish:(BOOL)temporary sender:(id)sender
{
    if ([OpenVanillaLoader sharedLoaderService]->ownsOneKeyEvents()) return NO;
    if (_lkkPairOpen || !_context->readingText()->isEmpty() || !_context->composingText()->isEmpty() || _context->candidateService()->accessVerticalCandidatePanel()->isVisible() || _context->candidateService()->accessHorizontalCandidatePanel()->isVisible()) { [self commitComposition:sender]; [self _resetUI]; }
    _lkkEnglish=temporary?YES:!_lkkEnglish; _lkkTemporaryEnglish=temporary;
    if(!temporary)LKKPersistentEnglish=_lkkEnglish;
    [CVNotifyController notify:_lkkEnglish?@"LKK · A":@"LKK · 中"];
    LKKShowModeIndicator(YES,_lkkEnglish);
    return YES;
}
- (void)lkkClearPair
{
    [_lkkPairOpen release]; [_lkkPairClose release]; _lkkPairOpen=nil; _lkkPairClose=nil;
}
- (void)commitComposition:(id)sender 
{    
    if ([OpenVanillaLoader sharedLoaderService]->ownsOneKeyEvents() && !_commitFromOurselves) return;
    // NSLog(@"commitComposition (client %08x), identifier: %@", sender, [sender bundleIdentifier]);

	bool readingBufferEmpty = _context->readingText()->isEmpty();
	
	if (!_commitFromOurselves) {
		if (_doNotClearContextStateEvenWithForcedCommit) {
//			[_composingBuffer setString:@""];
		}
		else {
			string residue = _context->residueComposingTextBeforeDeactivation();		
			[_composingBuffer setString:[NSString stringWithUTF8String:residue.c_str()]];
			// NSLog(@"residue: %@", [NSString stringWithUTF8String:residue.c_str()]);		
		}
	}
	
    if ([_composingBuffer length] || _lkkPairOpen) {
        
        BOOL continues = _lkkPairOpen && _commitFromOurselves && !_context->composingText()->isEmpty();
        if (_updateCommitStringBeforeCommit && !continues) {
            PVCombinedUTF16TextBuffer::SegmentPairVector emptyPairs;
            [self _updateClient:sender cursorPosition:[_composingBuffer length] segmentPairs:emptyPairs];
        }
        NSString *committed = LKKPairedSegment(&_lkkPairOpen, _lkkPairClose, _composingBuffer, continues);
        if (!continues) [self lkkClearPair];
        [self lkkInsert:committed sender:sender];
        [_composingBuffer setString:@""];
    }
    else {
		if (!readingBufferEmpty && !_commitFromOurselves) {
			PVCombinedUTF16TextBuffer::SegmentPairVector emptySegs;
			[self _updateClient:sender cursorPosition:0 segmentPairs:emptySegs];
		}
		
        // NSLog(@"buffer is empty");
    }
    
    if (!_commitFromOurselves) {
        // NSLog(@"not commit from ourselves, clear context state");
        
        if (!_doNotClearContextStateEvenWithForcedCommit)
            _context->clear();        
    }
    else {
        // NSLog(@"commit from ourselves");
        _commitFromOurselves = NO;
    }
    // NSLog(@"commitComposition end");
}
- (void)lkkCloseToolPanel:(BOOL)cancel {
    if(!_lkkFocusPanel)return;
    [[self retain] autorelease];
    LKKFocusedPanel *panel=(LKKFocusedPanel*)[_lkkFocusPanel retain];
    _lkkFocusClosing=YES;[panel setToolOwner:nil];[panel setDelegate:nil];
    if(cancel){_context->clear();[OpenVanillaLoader sharedLoaderService]->setOneKeyEventOwnership(false);[_composingBuffer setString:@""];[self _resetUI];}
    if(_lkkFocusDeactivated){_context->deactivate();_lkkFocusDeactivated=NO;[OpenVanillaController setActiveContext:nil sender:nil];}
    [_lkkFocusPanel release];_lkkFocusPanel=nil;[_lkkFocusClient release];_lkkFocusClient=nil;[panel orderOut:nil];
    if(LKKToolOwner==self)LKKToolOwner=nil;
    _lkkToolShiftHeld=NO;_lkkToolShiftAlone=NO;_lkkShiftHeld=NO;_lkkShiftAlone=NO;
    [_lkkOwnedKeyDowns removeAllIndexes];
    _lkkFocusClosing=NO;[panel autorelease];
}
- (void)lkkFinishToolClose:(NSPanel *)panel {
    if(_lkkFocusPanel==panel && _lkkFocusClosing)[self lkkCloseToolPanel:NO];
}
- (BOOL)lkkToolOriginValid {
    return LKKToolOwner==self && _lkkFocusPanel && _lkkFocusClient && [[[NSWorkspace sharedWorkspace] frontmostApplication] processIdentifier]==_lkkFocusPID && [_lkkFocusPanel isKeyWindow];
}
- (void)lkkToolPanelResigned { if(_lkkFocusPanel)[self lkkCloseToolPanel:[OpenVanillaLoader sharedLoaderService]->ownsOneKeyEvents()]; }
- (void)lkkToolPanelEvent:(NSEvent *)event {
    if(!_lkkFocusPanel)return;
    if(_lkkFocusClosing){if(event.type==NSKeyUp && ![OpenVanillaLoader sharedLoaderService]->ownsOneKeyEvents())[self lkkCloseToolPanel:NO];return;}
    if(![self lkkToolOriginValid]){[self lkkCloseToolPanel:YES];return;}
    PVLoaderService *service=[OpenVanillaLoader sharedLoaderService];
    if(service->oneKeyEmojiGrid() && event.keyCode>=123 && event.keyCode<=126 && (event.type==NSKeyDown||event.type==NSKeyUp)){
        if(event.type==NSKeyDown){
            PVVerticalCandidatePanel *candidate=_context->candidateService()->accessVerticalCandidatePanel();
            NSInteger delta=event.keyCode==123?-1:event.keyCode==124?1:event.keyCode==125?5:-5;
            NSInteger index=(NSInteger)candidate->currentHightlightIndex()+delta;
            NSInteger count=(NSInteger)candidate->currentPageCandidateCount();
            if(index<0 && candidate->currentPage()>0){candidate->goToPreviousPage();index=(NSInteger)candidate->currentPageCandidateCount()+index;}
            else if(index>=count && candidate->currentPage()+1<candidate->pageCount()){index-=count;candidate->goToNextPage();}
            if(candidate->currentPageCandidateCount()){index=MAX(0,MIN(index,(NSInteger)candidate->currentPageCandidateCount()-1));candidate->setHighlightIndex((size_t)index);candidate->updateDisplay();[self lkkRenderToolPanel:_lkkFocusClient point:NSZeroPoint combined:@""];}
        }
        return;
    }
    // Esc cancels the entire utility, even while an IME reading/composition
    // is pending. Do not let the ordinary composition engine reinterpret it.
    // Retain focus through the matching release (with a bounded fallback).
    if(event.type==NSKeyDown && event.keyCode==53){
        _context->clear();[OpenVanillaLoader sharedLoaderService]->setOneKeyEventOwnership(false);
        [_composingBuffer setString:@""];[self _resetUI];
        _lkkFocusClosing=YES;[self performSelector:@selector(lkkFinishToolClose:) withObject:_lkkFocusPanel afterDelay:0.18];return;
    }
    [self handleEvent:event client:_lkkFocusClient];
    if(_lkkFocusPanel && ![OpenVanillaLoader sharedLoaderService]->ownsOneKeyEvents()){
        if(event.type==NSKeyUp)[self lkkCloseToolPanel:NO];
        else {_lkkFocusClosing=YES;[self performSelector:@selector(lkkFinishToolClose:) withObject:_lkkFocusPanel afterDelay:0.18];}
    }
}
- (void)lkkToolPanelChoose:(NSString *)key {
    if(![self lkkToolOriginValid]||key.length!=1)return;
    NSEvent *event=[NSEvent keyEventWithType:NSKeyDown location:NSZeroPoint modifierFlags:0 timestamp:0 windowNumber:0 context:nil characters:key charactersIgnoringModifiers:key isARepeat:NO keyCode:0];[self handleEvent:event client:_lkkFocusClient];
    if(![OpenVanillaLoader sharedLoaderService]->ownsOneKeyEvents())[self lkkCloseToolPanel:NO];
}
- (void)lkkRenderToolPanel:(id)sender point:(NSPoint)point combined:(NSString *)combined {
    PVLoaderService *service=[OpenVanillaLoader sharedLoaderService];if(!service->ownsOneKeyEvents())return;
    PVVerticalCandidatePanel *candidate=_context->candidateService()->accessVerticalCandidatePanel();
    NSMutableArray *rows=[NSMutableArray array],*keys=[NSMutableArray array];NSInteger highlighted=-1;NSString *page=@"";
    if(candidate->isVisible()){size_t start=candidate->currentPage()*candidate->candidatesPerPage();for(size_t i=0;i<candidate->currentPageCandidateCount();i++){[rows addObject:[NSString stringWithUTF8String:candidate->candidateList()->candidateAtIndex(start+i).c_str()]?:@""];[keys addObject:[NSString stringWithUTF8String:candidate->candidateKeyAtIndex(i).receivedString().c_str()]?:@""];}highlighted=candidate->currentHightlightIndex();page=[NSString stringWithFormat:@"%zu / %zu",candidate->currentPage()+1,candidate->pageCount()];}
    BOOL creating=!_lkkFocusPanel;
    if(creating){NSRunningApplication *origin=[[NSWorkspace sharedWorkspace] frontmostApplication];_lkkFocusPID=origin.processIdentifier;if(_lkkFocusPID<=0||OVCActiveContext!=self){_context->clear();service->setOneKeyEventOwnership(false);[self _resetUI];return;}_lkkFocusClient=[sender retain];_lkkFocusSelection=NSMakeRange(NSNotFound,0);@try{if([sender respondsToSelector:@selector(selectedRange)])_lkkFocusSelection=[sender selectedRange];}@catch(NSException *exception){}
        LKKFocusedPanel *panel=[[LKKFocusedPanel alloc] initWithContentRect:NSMakeRect(0,0,460,180) styleMask:NSWindowStyleMaskTitled|NSWindowStyleMaskNonactivatingPanel backing:NSBackingStoreBuffered defer:NO];_lkkFocusPanel=panel;[panel setToolOwner:self];panel.delegate=panel;panel.title=@"LKK · 一點通";panel.floatingPanel=YES;panel.becomesKeyOnlyIfNeeded=NO;panel.hidesOnDeactivate=NO;
        LKKToolOwner=self;
    }
    NSString *title=[NSString stringWithUTF8String:service->prompt().c_str()];NSString *detail=[NSString stringWithUTF8String:service->promptDescription().c_str()];
    if(service->oneKeyTextQuery())title=[title stringByAppendingString:service->oneKeyLatin()?@"  ·  A":@"  ·  中"];
    [(LKKFocusedPanel*)_lkkFocusPanel renderTitle:title detail:detail input:title.length?combined:nil rows:rows keys:keys highlighted:highlighted page:page emojiGrid:service->oneKeyEmojiGrid()];
    [[[NSApp delegate] verticalCandidateController] hide];[[[NSApp delegate] horizontalCandidateController] hide];[[[NSApp delegate] searchController] hide];
    if(creating){NSScreen *screen=[NSScreen mainScreen];for(NSScreen *s in [NSScreen screens])if(NSPointInRect(point,s.frame)){screen=s;break;}NSRect visible=screen.visibleFrame,frame=_lkkFocusPanel.frame;point.x=MAX(NSMinX(visible),MIN(point.x,NSMaxX(visible)-frame.size.width));point.y=MAX(NSMinY(visible),MIN(point.y-frame.size.height,NSMaxY(visible)-frame.size.height));[_lkkFocusPanel setFrameOrigin:point];[_lkkFocusPanel makeKeyAndOrderFront:nil];if(![_lkkFocusPanel isKeyWindow])[self lkkCloseToolPanel:YES];}
}
- (BOOL)handleEvent:(NSEvent*)event client:(id)sender
{
    // A stale session must never swallow ordinary typing after focus returns.
    if(LKKToolOwner && [LKKToolOwner->_lkkFocusPanel isVisible] && ![LKKToolOwner->_lkkFocusPanel isKeyWindow])
        [LKKToolOwner lkkCloseToolPanel:[OpenVanillaLoader sharedLoaderService]->ownsOneKeyEvents()];
    if(LKKToolOwner && LKKToolOwner!=self)return NO;
    if(LKKToolOwner==self && sender!=_lkkFocusClient)return YES;
	// update loader service
	PVLoaderService* loaderService = [OpenVanillaLoader sharedLoaderService];
    BOOL oneKeyOwned=loaderService->ownsOneKeyEvents();
    BOOL keyboardEvent=[event type]==NSKeyDown || [event type]==NSKeyUp || [event type]==NSFlagsChanged;
    BOOL physicalShift=keyboardEvent && ([event keyCode]==56 || [event keyCode]==60);
    if(oneKeyOwned && loaderService->oneKeyTextQuery() && physicalShift){
        if(event.type==NSFlagsChanged || event.type==NSKeyDown || event.type==NSKeyUp){
            BOOL pressed=event.type==NSKeyDown || (event.type==NSFlagsChanged && (event.modifierFlags&NSEventModifierFlagShift));
            if(pressed && !_lkkToolShiftHeld){_lkkToolShiftHeld=YES;_lkkToolShiftAlone=YES;}
            else if(!pressed && _lkkToolShiftHeld){
                BOOL toggle=_lkkToolShiftAlone;_lkkToolShiftHeld=NO;_lkkToolShiftAlone=NO;
                if(toggle && _context->readingText()->isEmpty() && _context->composingText()->isEmpty()){
                    loaderService->setOneKeyLatin(!loaderService->oneKeyLatin());
                    [self lkkRenderToolPanel:sender point:NSZeroPoint combined:[NSString stringWithUTF8String:loaderService->log().c_str()]];
                }
            }
            return YES;
        }
    }
    if(oneKeyOwned && event.type==NSKeyDown)_lkkToolShiftAlone=NO;
    if([event type]==NSKeyUp){
        BOOL wasOwned=[_lkkOwnedKeyDowns containsIndex:[event keyCode]];
        [_lkkOwnedKeyDowns removeIndex:[event keyCode]];
        if(wasOwned || oneKeyOwned)return YES;
        if(physicalShift && _lkkShiftHeld && _lkkShiftAlone && LKKOption(@"ShiftToggle")) { _lkkShiftHeld=NO;_lkkShiftAlone=NO;return [self lkkToggleEnglish:NO sender:sender]; }
        if(physicalShift){_lkkShiftHeld=NO;_lkkShiftAlone=NO;}
        return NO;
    }

    // NSLog(@"handleEvent (client %08x), type = %08x, modifier = %08x, event: %@", sender, [event type], [event modifierFlags], event);
	
    if ([event type] == NSFlagsChanged) {
        if(oneKeyOwned){_lkkShiftHeld=NO;_lkkShiftAlone=NO;return YES;}
        if (LKKOption(@"ShiftToggle")) {
            NSUInteger flags=[event modifierFlags]&NSEventModifierFlagDeviceIndependentFlagsMask;
            BOOL shift=(flags&NSEventModifierFlagShift)!=0;
            if (shift && !_lkkShiftHeld && !(flags&(NSEventModifierFlagControl|NSEventModifierFlagOption|NSEventModifierFlagCommand)) && (physicalShift || [event keyCode]==0)) { _lkkShiftAlone=YES; _lkkShiftKeyCode=[event keyCode]; }
            else if(shift && _lkkShiftHeld && !(flags&(NSEventModifierFlagControl|NSEventModifierFlagOption|NSEventModifierFlagCommand)) && (physicalShift || [event keyCode]==0)) { if(physicalShift && _lkkShiftKeyCode && _lkkShiftKeyCode!=[event keyCode])_lkkShiftAlone=NO; }
            else if (!shift && _lkkShiftHeld && _lkkShiftAlone && !(flags&(NSEventModifierFlagControl|NSEventModifierFlagOption|NSEventModifierFlagCommand))) { _lkkShiftAlone=NO; _lkkShiftHeld=NO; return [self lkkToggleEnglish:NO sender:sender]; }
            else _lkkShiftAlone=NO;
            _lkkShiftHeld=shift;
        }
        // handles caps lock and shift here
#if (MAC_OS_X_VERSION_MAX_ALLOWED >= MAC_OS_X_VERSION_10_5)
		if (!([event modifierFlags] & NSControlKeyMask)) {
			id appDelegate = [NSApp delegate];
			NSWindow *window = [[appDelegate inputMethodToggleWindowController] window];
			if ([window isVisible]) {
				[window orderOut:self];
			}
		}
#endif
    }
    else if ([event type] == NSLeftMouseDown && _lkkPairOpen) {
        [self commitComposition:sender]; [self _resetUI]; return NO;
    }
    else if ([event type] == NSKeyDown) {
        if(oneKeyOwned)[_lkkOwnedKeyDowns addIndex:[event keyCode]];
        if(oneKeyOwned&&physicalShift)return YES;
        if(physicalShift && !oneKeyOwned && LKKOption(@"ShiftToggle")){ if(!_lkkShiftHeld){_lkkShiftHeld=YES;_lkkShiftKeyCode=[event keyCode];_lkkShiftAlone=([event modifierFlags]&(NSEventModifierFlagControl|NSEventModifierFlagOption|NSEventModifierFlagCommand))==0;}else if(_lkkShiftKeyCode && _lkkShiftKeyCode!=[event keyCode])_lkkShiftAlone=NO;return YES; }
        _lkkShiftAlone=NO;
        NSUInteger modifiers=[event modifierFlags];
        NSString *typed=[event characters];
        BOOL command=(modifiers&(NSEventModifierFlagCommand|NSEventModifierFlagControl|NSEventModifierFlagOption))!=0;
        if(oneKeyOwned&&command)return YES;
        if (!oneKeyOwned && LKKOption(@"TemporaryEnglish") && (modifiers&NSEventModifierFlagControl) && (modifiers&NSEventModifierFlagCommand) && !(modifiers&(NSEventModifierFlagShift|NSEventModifierFlagOption)) && [[[event charactersIgnoringModifiers] lowercaseString] isEqual:LKKShortcut(@"TemporaryEnglish",@"/")]) return [self lkkToggleEnglish:YES sender:sender];
        if (!oneKeyOwned && LKKOption(@"SmartSpacing") && (modifiers&NSEventModifierFlagControl) && (modifiers&NSEventModifierFlagCommand) && !(modifiers&(NSEventModifierFlagShift|NSEventModifierFlagOption)) && [[[event charactersIgnoringModifiers] lowercaseString] isEqual:LKKShortcut(@"SpacingBypass",@";")]) { _lkkSpacingBypass=!_lkkSpacingBypass; _lkkLastKind=0; [CVNotifyController notify:_lkkSpacingBypass?@"智慧空格：暫停":@"智慧空格：啟用"]; return YES; }
        if (!oneKeyOwned && _lkkEnglish && (LKKOption(@"ShiftToggle") || LKKOption(@"TemporaryEnglish"))) {
            if (!command && typed.length==1 && [typed characterAtIndex:0]>=32 && [typed characterAtIndex:0]<=126) {
                [self lkkInsert:typed sender:sender];
                if (_lkkTemporaryEnglish && [typed isEqual:@" "]) { _lkkEnglish=NO; _lkkTemporaryEnglish=NO; [CVNotifyController notify:@"LKK · 中"]; LKKShowModeIndicator(YES,NO); }
                return YES;
            }
            _lkkLastKind=0; _lkkLastEnd=NSNotFound;
            if (_lkkTemporaryEnglish && ([event keyCode]==36 || [event keyCode]==53)) { _lkkEnglish=NO; _lkkTemporaryEnglish=NO; LKKShowModeIndicator(YES,NO); }
            return NO;
        }
        if (command || [event keyCode]==51 || [event keyCode]==117 || ([event keyCode]>=123 && _context->composingText()->isEmpty()) || ([event keyCode]==36 && _context->composingText()->isEmpty()) || [event keyCode]==53) { _lkkLastKind=0; _lkkLastEnd=NSNotFound; }
        BOOL emptyComposition=_context->readingText()->isEmpty() && _context->composingText()->isEmpty() && !loaderService->prompt().size();
        BOOL panelActive=_context->candidateService()->accessVerticalCandidatePanel()->isVisible() || _context->candidateService()->accessHorizontalCandidatePanel()->isVisible();
        if (_lkkPairOpen && emptyComposition && !panelActive) {
            if ([event keyCode]==51 || [event keyCode]==53) {
                if (!_lkkPairOpen.length) {
                    [self commitComposition:sender];
                    [self _resetUI];
                    return YES;
                }
                [self lkkClearPair]; [_composingBuffer setString:@""]; [sender setMarkedText:@"" selectionRange:NSMakeRange(0,0) replacementRange:NSMakeRange(NSNotFound,NSNotFound)]; [self _resetUI]; return YES;
            }
            if ([event keyCode]==36 || [event keyCode]==124) { [self commitComposition:sender]; [self _resetUI]; return YES; }
        }
        if (_lkkPairOpen && !panelActive && _context->readingText()->isEmpty() && !command) {
            NSDictionary *closers=@{@"）":@")",@"］":@"]",@"｝":@"}",@"」":@"\""};
            if ([typed isEqual:closers[_lkkPairClose]]) { [self commitComposition:sender]; [self _resetUI]; return YES; }
        }
        if (!oneKeyOwned && LKKOption(@"SmartPunctuation") && !_lkkPairOpen && !command && emptyComposition && !panelActive && [sender respondsToSelector:@selector(setMarkedText:selectionRange:replacementRange:)] && [sender respondsToSelector:@selector(selectedRange)]) {
            NSDictionary *pairs=@{@"(":@"（）",@"[":@"［］",@"{":@"｛｝",@"\"":@"「」"};
            NSString *pair=pairs[typed];
            NSRange selected=[sender selectedRange];
            if (pair && selected.location!=NSNotFound && selected.length==0) {
                _lkkPairOpen=[[pair substringToIndex:1] retain]; _lkkPairClose=[[pair substringFromIndex:1] retain];
                PVCombinedUTF16TextBuffer::SegmentPairVector emptyPairs;
                [_composingBuffer setString:@""]; [self _updateClient:sender cursorPosition:0 segmentPairs:emptyPairs]; return YES;
            }
        }
        bool isHandled = false;
    
		NSString *chars = [event characters];
		unsigned int cocoaModifiers = [event modifierFlags];
		unsigned short virtualKeyCode = [event keyCode];		
        unsigned int vanillaModifiers = 0;
		
		if (cocoaModifiers & NSAlphaShiftKeyMask) vanillaModifiers |= OVKeyMask::CapsLock;
        // if (cocoaModifiers & NSNumericPadKeyMask) vanillaModifiers |= OVKeyMask::NumLock;
		if (cocoaModifiers & NSShiftKeyMask) vanillaModifiers |= OVKeyMask::Shift;
		if (cocoaModifiers & NSControlKeyMask) vanillaModifiers |= OVKeyMask::Ctrl;
		if (cocoaModifiers & NSAlternateKeyMask) vanillaModifiers |= OVKeyMask::Opt;
		if (cocoaModifiers & NSCommandKeyMask) vanillaModifiers |= OVKeyMask::Command;

		UInt32 numKeys[16] = {    
			// 0,1,2,3,4,5
			// 6,7,8,9,.,+,-,*,/,=
			0x52, 0x53, 0x54, 0x55, 0x56, 0x57,
			0x58, 0x59, 0x5b, 0x5c, 0x41, 0x45, 0x4e, 0x43, 0x4b, 0x51
		};
		
		for (size_t i = 0; i < 16; i++) {
			if (virtualKeyCode == numKeys[i]) {
                vanillaModifiers |= OVKeyMask::NumLock; // only if it's numpad key we put mask back
				break;
			}
		}
		
        PVKeyImpl* keyImpl;
		
        bool isPrintable = false;        
		UniChar unicharCode = 0;
		if ([chars length] > 0) {
			unicharCode = [chars characterAtIndex:0];
            
            // translates CTRL-[A-Z] to the correct PVKeyImpl
			if (cocoaModifiers & NSControlKeyMask) {
				if (unicharCode < 27) {
					unicharCode += ('a' - 1);
				}
				else {
					switch (unicharCode) {
						case 27:
							unicharCode = (cocoaModifiers & NSShiftKeyMask) ? '{' : '[';
							break;
						case 28:
							unicharCode = (cocoaModifiers & NSShiftKeyMask) ? '|' : '\\';
							break;
						case 29:
							unicharCode = (cocoaModifiers & NSShiftKeyMask) ? '}': ']';
							break;
						case 31:
							unicharCode = (cocoaModifiers & NSShiftKeyMask) ? '_' : '-';
							break;							
					}
				}
			}
			
            UniChar remappedNSEventCode = virtualKeyCode==51 ? (UniChar)OVKeyCode::Backspace : unicharCode;
            
            // remap; fix 10.6 "bug"
            switch(unicharCode) {
                case NSUpArrowFunctionKey:      remappedNSEventCode = (UniChar)OVKeyCode::Up; break;
                case NSDownArrowFunctionKey:    remappedNSEventCode = (UniChar)OVKeyCode::Down; break;
                case NSLeftArrowFunctionKey:    remappedNSEventCode = (UniChar)OVKeyCode::Left; break;
                case NSRightArrowFunctionKey:   remappedNSEventCode = (UniChar)OVKeyCode::Right; break;
                case NSDeleteFunctionKey:       remappedNSEventCode = (UniChar)OVKeyCode::Delete; break;
                case NSHomeFunctionKey:         remappedNSEventCode = (UniChar)OVKeyCode::Home; break;
                case NSEndFunctionKey:          remappedNSEventCode = (UniChar)OVKeyCode::End; break;
                case NSPageUpFunctionKey:       remappedNSEventCode = (UniChar)OVKeyCode::PageUp; break;
                case NSPageDownFunctionKey:     remappedNSEventCode = (UniChar)OVKeyCode::PageDown; break;           
                case NSF1FunctionKey:           remappedNSEventCode = (UniChar)OVKeyCode::F1; break;
                case NSF2FunctionKey:           remappedNSEventCode = (UniChar)OVKeyCode::F2; break;
                case NSF3FunctionKey:           remappedNSEventCode = (UniChar)OVKeyCode::F3; break;
                case NSF4FunctionKey:           remappedNSEventCode = (UniChar)OVKeyCode::F4; break;
                case NSF5FunctionKey:           remappedNSEventCode = (UniChar)OVKeyCode::F5; break;
                case NSF6FunctionKey:           remappedNSEventCode = (UniChar)OVKeyCode::F6; break;
                case NSF7FunctionKey:           remappedNSEventCode = (UniChar)OVKeyCode::F7; break;
                case NSF8FunctionKey:           remappedNSEventCode = (UniChar)OVKeyCode::F8; break;
                case NSF9FunctionKey:           remappedNSEventCode = (UniChar)OVKeyCode::F9; break;
                case NSF10FunctionKey:          remappedNSEventCode = (UniChar)OVKeyCode::F10; break;
                
            }
            
            unicharCode = remappedNSEventCode;
            
            
			
			
            if (unicharCode < 128) {
//                if (!isprint((char)unicharCode) && (cocoaModifiers & NSShiftKeyMask)) vanillaModifiers |= OVKeyMask::Shift;
                keyImpl = new PVKeyImpl(unicharCode, vanillaModifiers);
            }
            else {
                keyImpl = new PVKeyImpl(string([chars UTF8String]), vanillaModifiers);
                isPrintable = true;
            }
        }
        else {
//		    if (cocoaModifiers & NSShiftKeyMask) vanillaModifiers |= OVKeyMask::Shift;
            keyImpl = new PVKeyImpl(0, vanillaModifiers);
        }
        

        OVKey key(keyImpl);
		
		id appDelegate = [NSApp delegate];	
		
		// Backslash + Ctrl
#if (MAC_OS_X_VERSION_MAX_ALLOWED >= MAC_OS_X_VERSION_10_5)
		if (!oneKeyOwned && key.isCtrlPressed() && key.keyCode() == '\\') {
			OVKeyValueMap kvm = [OpenVanillaLoader sharedLoader]->configKeyValueMap();
			string shouldUseControlBackslahs = kvm.stringValueForKey("ToggleInputMethodWithControlBackslash");
			if (shouldUseControlBackslahs == "true") {
				[_composingBuffer setString:[NSString string]];
				[self commitComposition:sender];
				[self _resetUI];
				
				NSRect lineHeightRect;
				NSDictionary *attribute = [sender attributesForCharacterIndex:0 lineHeightRectangle:&lineHeightRect];
				NSPoint cursorPosition = lineHeightRect.origin;
				
				[[appDelegate inputMethodToggleWindowController] useScreenOfPoint:cursorPosition];
				[[appDelegate inputMethodToggleWindowController] moveToNextInputMethod];
				return YES;
			}
		}
#endif

        // NSLog(@"hanlding event, code = %d (%d or %x), modifiers = %x, vkeycode = %x", unicharCode, (char)unicharCode, (char)unicharCode, vanillaModifiers, virtualKeyCode);
        
        isHandled = _context->handleKeyEvent(&key);
        
        if (_context->composingText()->isCommitted()) {
            // Verify a known original range at insertion, not while navigating:
            // some web editors temporarily report a different range on focus transfer.
            if(LKKToolOwner==self && _lkkFocusSelection.location!=NSNotFound){
                BOOL valid=YES;@try{NSRange now=[sender selectedRange];valid=now.location==NSNotFound||NSEqualRanges(now,_lkkFocusSelection);}@catch(NSException *exception){valid=NO;}
                if(!valid){_context->composingText()->finishCommit();[self lkkCloseToolPanel:YES];return YES;}
            }
            [_composingBuffer setString:[NSString stringWithUTF8String:_context->composingText()->composedCommittedText().c_str()]];
            _commitFromOurselves = YES;
            [self commitComposition:sender];
            _context->composingText()->finishCommit();
        }

        PVCombinedUTF16TextBuffer combinedBuffer(*(_context->composingText()), *(_context->readingText()) /* , true, true */);
        string promptText = loaderService->prompt();
		PVTextBuffer promptBuffer;
        
		if (promptText.size()) {
			string logText = loaderService->log();
            promptBuffer.setText(logText);
            promptBuffer.setCursorPosition(OVUTF8Helper::SplitStringByCodePoint(logText).size());
            promptBuffer.updateDisplay();
            
            PVTextBuffer newBuffer;
            newBuffer.setText(combinedBuffer.composedText());
            newBuffer.setCursorPosition(combinedBuffer.cursorPosition());
            newBuffer.updateDisplay();            
            combinedBuffer = PVCombinedUTF16TextBuffer(promptBuffer, newBuffer);
			[_composingBuffer setString:@""]; // Tool text belongs only to its own window.
        }
        else {
			[_composingBuffer setString:[NSString stringWithUTF8String:combinedBuffer.composedText().c_str()]];
		}
		
        size_t cursorIndex = 0;		
		cursorIndex = combinedBuffer.wideCursorPosition();

        // obtain the cursor position; note the cursor index can't be composing buffer's length
        // this part needs to be very careful, outbound index causes crash		

        NSRect lineHeightRect=NSZeroRect;
		NSPoint cursorPosition=NSZeroPoint;
		float fontHeight=16;
        BOOL focusedTool=oneKeyOwned || loaderService->ownsOneKeyEvents();

        if(focusedTool){
            // Never update the host marked-text selection or display the legacy
            // search/candidate windows during a focused tool session. Either
            // can cause the host to reclaim keyboard focus on result display.
            if(!_lkkFocusPanel && loaderService->ownsOneKeyEvents()){
                [sender attributesForCharacterIndex:0 lineHeightRectangle:&lineHeightRect];
                cursorPosition=lineHeightRect.origin;
            }
            _context->composingText()->finishUpdate();
            _context->readingText()->finishUpdate();
        }
        else if (promptText.size()) {
			NSDictionary *attribute = [sender attributesForCharacterIndex:0 lineHeightRectangle:&lineHeightRect];
			cursorPosition = lineHeightRect.origin;
//			cursorPosition = [self _fixCursorPosition:cursorPosition];			
			float bufferHeight = 0;
			NSFont *currentFont = [attribute objectForKey:NSFontAttributeName];
			if (currentFont != nil) {
				bufferHeight = [currentFont pointSize];
			}
			else {
				bufferHeight = lineHeightRect.size.height;
			}
			[[appDelegate searchController] setBufferHeight:bufferHeight];
			string promptDescription = loaderService->promptDescription();
			string buffer = combinedBuffer.composedText();
			cursorIndex = combinedBuffer.wideCursorPosition();	
			if ([self _fixCursorPosition:cursorPosition]) 
				[[appDelegate searchController] showWithPrompt:[NSString stringWithUTF8String:promptText.c_str()] promptDescription:[NSString stringWithUTF8String:promptDescription.c_str()] buffer:[NSString stringWithUTF8String:buffer.c_str()] point:cursorPosition readingFrom:(int)promptBuffer.cursorPosition() readingLength:(int)_context->composingText()->codePointCount() cursorIndex:cursorIndex];
			else
				[[appDelegate searchController] showWithPrompt:[NSString stringWithUTF8String:promptText.c_str()] promptDescription:[NSString stringWithUTF8String:promptDescription.c_str()] buffer:[NSString stringWithUTF8String:buffer.c_str()] readingFrom:(int)promptBuffer.cursorPosition() readingLength:(int)_context->composingText()->codePointCount() cursorIndex:cursorIndex];
				
			cursorPosition = [[appDelegate searchController] cursorPosition];
			fontHeight = [[appDelegate searchController] bufferHeight];
		}
		else {
            [[appDelegate searchController] hide];
			if (_context->composingText()->shouldUpdate() || _context->readingText()->shouldUpdate()) { 
				if (cursorIndex && cursorIndex >= [_composingBuffer length]) 
					cursorIndex =  [_composingBuffer length];				
				[self _updateClient:sender cursorPosition:cursorIndex segmentPairs:combinedBuffer.wideSegmentPairs()];
				_context->composingText()->finishUpdate();
				_context->readingText()->finishUpdate();	
			}
			cursorIndex = combinedBuffer.wideCursorPosition();			
			if (cursorIndex && cursorIndex >= [_composingBuffer length]) {
				if ([_composingBuffer length])
					cursorIndex = [_composingBuffer length] - 1;
				else
					cursorIndex = 0;
			}
			[sender attributesForCharacterIndex:cursorIndex lineHeightRectangle:&lineHeightRect];
			cursorPosition = lineHeightRect.origin;	
			fontHeight = lineHeightRect.size.height;
		}
		
		// NSLog(@"cursorPosition: %f, %f", cursorPosition.x, cursorPosition.y);
		
        // update candiates            
        PVHorizontalCandidatePanel* horizontalPanel = _context->candidateService()->accessHorizontalCandidatePanel();		
        PVVerticalCandidatePanel* verticalPanel = _context->candidateService()->accessVerticalCandidatePanel();		
        PVOneDimensionalCandidatePanel* oneDimensionalPanel = verticalPanel;
        OVCandidatePanel* lastUsedPanel = _context->candidateService()->lastUsedPanel();

        if (!focusedTool && (lastUsedPanel == horizontalPanel || lastUsedPanel == verticalPanel)) {
            if (lastUsedPanel == verticalPanel) {
                oneDimensionalPanel = verticalPanel;
        		[[appDelegate verticalCandidateController] setFontHeight:fontHeight];
                [[appDelegate verticalCandidateController] updateContent:verticalPanel atPoint:cursorPosition];            
                oneDimensionalPanel->finishUpdate();
            }
            else {
                oneDimensionalPanel = horizontalPanel;
                [[appDelegate horizontalCandidateController] setFontHeight:fontHeight];
                [[appDelegate horizontalCandidateController] updateContent:horizontalPanel atPoint:cursorPosition];            
                oneDimensionalPanel->finishUpdate();                
            }
        }

        PVPlainTextCandidatePanel* plainTextPanel = _context->candidateService()->accessPlainTextCandidatePanel();        
        if (!focusedTool && lastUsedPanel == plainTextPanel) {
            [[appDelegate plainTextCandidateController] updateContent:plainTextPanel atPoint:cursorPosition];
            plainTextPanel->finishUpdate();
        }
		
		if(!focusedTool && (!oneDimensionalPanel->isVisible() && !plainTextPanel->isVisible()) && _context->composingText()->toolTipText().size()) {
			[[appDelegate tooltipController] showToolTip:[NSString stringWithUTF8String:_context->composingText()->toolTipText().c_str()] atPoint: cursorPosition ];
			_context->composingText()->clearToolTip();
		}
		else {
			[[appDelegate tooltipController] hide];
		}
				
        if (loaderService->shouldBeep()) {
			OVKeyValueMap kvm = [OpenVanillaLoader sharedLoader]->configKeyValueMap();
			string shouldPlaySound = kvm.stringValueForKey("ShouldPlaySoundOnTypingError");
			string soundFilename = kvm.stringValueForKey("SoundFilename");
			if (shouldPlaySound == "true") {
				if (!soundFilename.size() || soundFilename == "Default") {
				#if (MAC_OS_X_VERSION_MAX_ALLOWED >= MAC_OS_X_VERSION_10_5)
					AudioServicesPlayAlertSound(kUserPreferredAlert);
				#else				
					NSBeep();
				#endif		
				}
				else {
					NSSound *userSound = [[[NSSound alloc] initWithContentsOfFile:[NSString stringWithUTF8String:soundFilename.c_str()] byReference:YES] autorelease];
					if (userSound)
						[userSound play];
				}
			}
        }
		
		if (loaderService->notifyMessage().size()){
			vector<string> messages = loaderService->notifyMessage();
			for (vector<string>::iterator iter = messages.begin() ; iter != messages.end() ; ++iter) {
				string notifymessage = *iter;
				NSString *messgae = [NSString stringWithUTF8String:notifymessage.c_str()];
				[CVNotifyController notify:messgae];
			}
		}
        // Legacy dictionary requests are intentionally ignored.

		if (loaderService->loaderFeatureKey().length()) {
			string key = loaderService->loaderFeatureKey();
			string value = loaderService->loaderFeatureValue();
			
            if (key == "LKKEditQuickPhrases") {
                // Open only our own installed Preferences app with a fixed,
                // content-free route. No user snippet or input goes into it.
                NSURL *application=[NSURL fileURLWithPath:[[[NSBundle mainBundle] sharedSupportPath] stringByAppendingPathComponent:@"Preferences.app"]];
                NSURL *route=[NSURL URLWithString:@"lkk-preferences://quick-phrases"];
                [[NSWorkspace sharedWorkspace] openURLs:@[route] withApplicationAtURL:application configuration:[NSWorkspaceOpenConfiguration configuration] completionHandler:nil];
            }
		}
		
		// Legacy network-backed services must not transmit composed text.
		
		string savedPrompt = loaderService->prompt();
		string savedPromptDescription = loaderService->promptDescription();
		string savedLog = loaderService->log();
		loaderService->resetState();
		loaderService->setPrompt(savedPrompt);
		loaderService->setPromptDescription(savedPromptDescription);
		loaderService->setLog(savedLog);

        if (!isHandled) { if(_lkkPairOpen){[self commitComposition:sender];[self _resetUI];} _lkkLastKind=0; _lkkLastEnd=NSNotFound; }
        if(oneKeyOwned || loaderService->ownsOneKeyEvents()){[_lkkOwnedKeyDowns addIndex:[event keyCode]];if(loaderService->ownsOneKeyEvents())[self lkkRenderToolPanel:sender point:cursorPosition combined:[NSString stringWithUTF8String:combinedBuffer.composedText().c_str()]];return YES;}
        return isHandled;    
    }    
    
    return NO;
}

#pragma mark -
#pragma mark Input Menu actions

- (void)_resetUI
{
	PVLoaderService* loaderService = [OpenVanillaLoader sharedLoaderService];
	loaderService->resetState();
	[[[NSApp delegate] verticalCandidateController] hide];
	[[[NSApp delegate] horizontalCandidateController] hide];
//	[[[NSApp delegate] plainTextCandidateController] hideTextWindow];	
	[[[NSApp delegate] tooltipController] hide];
	[[[NSApp delegate] searchController] hide];	
}
- (void)switchInputMethodAction:(id)sender
{
    NSMenuItem *menuItem = [sender objectForKey:@"IMKCommandMenuItem"];
    [OpenVanillaLoader sharedLoader]->setPrimaryInputMethod([[menuItem representedObject] UTF8String]);
    [OpenVanillaLoader sharedLoader]->syncSandwichConfig();

	[self _resetUI];
	NSString *msg = [NSString stringWithFormat:@"%@%@", LFLSTR(@"Current Input Method:"), [menuItem title]];
	[CVNotifyController notify:msg];
}
- (void)toggleOutputFilterAction:(id)sender
{
    NSMenuItem *menuItem = [sender objectForKey:@"IMKCommandMenuItem"];
	string identifier = [[menuItem representedObject] UTF8String];
    [OpenVanillaLoader sharedLoader]->toggleOutputFilter(identifier);   
	[self _resetUI];

	NSString *msg;
	if ([OpenVanillaLoader sharedLoader]->isOutputFilterActivated(identifier))	{
		msg = [NSString stringWithFormat:@"%@%@", LFLSTR(@"Enable "),  [menuItem title]];
	}
	else {
		msg = [NSString stringWithFormat:@"%@%@", LFLSTR(@"Disable "),  [menuItem title]];	
	}
	[CVNotifyController notify:msg];
}
- (void)toggleAroundFilterAction:(id)sender
{
    NSMenuItem *menuItem = [sender objectForKey:@"IMKCommandMenuItem"];
	string identifier = [[menuItem representedObject] UTF8String];	
    [OpenVanillaLoader sharedLoader]->toggleAroundFilter(identifier);	
	[self _resetUI];

	NSString *msg;
	if ([OpenVanillaLoader sharedLoader]->isAroundFilterActivated(identifier))	{
		msg = [NSString stringWithFormat:@"%@%@", LFLSTR(@"Enable "),  [menuItem title]];
	}
	else {
		msg = [NSString stringWithFormat:@"%@%@", LFLSTR(@"Disable "),  [menuItem title]];	
	}
	[CVNotifyController notify:msg];	
}
- (void)onekeyAction:(id)sender
{
	PVPlistValue* dict = [OpenVanillaLoader sharedLoader]->configDictionaryForModule("OneKey");
	if (dict) {	
		PVPlistValue* shortcut = dict->valueForKey("ShortcutKey");
		if (shortcut) {
			string sv = shortcut->stringValue();
			
			if (sv.size()) {
				[OpenVanillaController handleLocalKeyString:[NSString stringWithUTF8String:string(1, sv[0]).c_str()]];
			}
		}
	}
	else {
		// if the config doesn't exist, we send the default
		[OpenVanillaController handleLocalKeyString:@"`"];
	}
}
- (void)emojiMenuAction:(NSMenuItem *)sender
{
    if (!OVCActiveContext || !OVCActiveContextSender) return;
    [self onekeyAction:sender];
    PVCandidateService *service = OVCActiveContext->_context->candidateService();
    PVVerticalCandidatePanel *panel = service->accessVerticalCandidatePanel();
    NSUInteger index = [[sender representedObject] unsignedIntegerValue];
    NSString *expected = index == 1 ? LFLSTR(@"Emoji search") : LFLSTR(@"Emoji categories");
    if (panel->isInControl() && panel->candidateList()->size() > index &&
        panel->candidateList()->candidateAtIndex(index) == [expected UTF8String])
        [OpenVanillaController handleLocalKeyString:index == 1 ? @"2" : @"3"];
}
- (void)symbolAction:(id)sender
{
    if(!OVCActiveContext || !OVCActiveContextSender)return;
    if(LKKToolOwner){[LKKToolOwner lkkCloseToolPanel:YES];return;}
    OpenVanillaController *active=[[OVCActiveContext retain] autorelease];
    BOOL english=active->_lkkEnglish;
    active->_lkkEnglish=NO;
    [self onekeyAction:sender];
    active->_lkkEnglish=english;
    if(LKKToolOwner)[OpenVanillaController handleLocalKeyString:@"1"];
}
- (void)helpAction:(id)sender
{
	NSString *urlString = @"https://github.com/Wing/LKK-IME";
	NSURL *url = [NSURL URLWithString:urlString];
	[[NSWorkspace sharedWorkspace] openURL:url];
	[self _resetUI];	
}

- (void)preferenceAction:(id)sender
{
	NSString *sharedSupprtPath = [[NSBundle mainBundle] sharedSupportPath];

#if (MAC_OS_X_VERSION_MAX_ALLOWED >= MAC_OS_X_VERSION_10_5)
	NSString *preferencePath = [sharedSupprtPath stringByAppendingPathComponent:@"Preferences.app"];
#else
	NSString *preferencePath = [sharedSupprtPath stringByAppendingPathComponent:@"PreferencesTiger.app"];
#endif


	if (![[NSWorkspace sharedWorkspace] openFile:preferencePath]) {
		[[NSWorkspace sharedWorkspace] launchAppWithBundleIdentifier:@"io.github.wing.lkkime.Preferences" options:NSWorkspaceLaunchDefault additionalEventParamDescriptor:nil launchIdentifier:nil];
	}
	[self _resetUI];	
}

- (void)aboutAction:(id)sender
{
	[[NSApp delegate] showAboutWindow:sender];
	[self _resetUI];	
}

#pragma mark The Input Menu

- (NSMenuItem *)_createMenuItemWithIndentifer: (string)identifier localizedName:(NSString *)localizedName keyEquivalent:(NSString *)key
{
	NSMenuItem *menuItem = [[[NSMenuItem alloc] init] autorelease];
	if ([OpenVanillaLoader sharedLoader]->isFailedModule(identifier)) {
		[menuItem setEnabled:NO];
	}
	else {        
		if ([OpenVanillaLoader sharedLoader]->primaryInputMethod() == identifier)
			[menuItem setState:NSOnState];
		
		[menuItem setTarget:self];
		[menuItem setAction:@selector(switchInputMethodAction:)];
		[menuItem setRepresentedObject:[NSString stringWithUTF8String:identifier.c_str()]];
	}
	[menuItem setTitle:localizedName];
	if (key && [key length] > 0 ) {
		[menuItem setKeyEquivalent:key];
		[menuItem setKeyEquivalentModifierMask: NSCommandKeyMask | NSControlKeyMask];		
	}
	return menuItem;
}

- (NSMenu *)menu
{
	NSMenu *menu = [[[NSMenu alloc] init] autorelease];
    NSMenuItem *mode=[[[NSMenuItem alloc] initWithTitle:_lkkEnglish?@"切換至中文":@"切換至英文" action:@selector(toggleEnglishAction:) keyEquivalent:@""] autorelease];mode.target=self;[menu addItem:mode];
    NSMenuItem *privacy=[[[NSMenuItem alloc] initWithTitle:@"隱私模式" action:@selector(togglePrivacyAction:) keyEquivalent:@""] autorelease];privacy.target=self;privacy.state=LKKPrivacyMode()?NSControlStateValueOn:NSControlStateValueOff;[menu addItem:privacy];
	NSArray *a = [[NSApp delegate] inputMethodsArray];
	NSEnumerator *e = [a objectEnumerator];
	NSDictionary *d = nil;
	while (d = [e nextObject]) {
		NSString *identifier = [d valueForKey:@"identifier"];
		NSString *localizedName = [d valueForKey:@"localizedName"];
		[menu addItem:[self _createMenuItemWithIndentifer:string([identifier UTF8String]) localizedName:localizedName keyEquivalent:nil]];
	}
	
	vector<pair<string, string> >::iterator iter; 
	vector<pair<string, string> > idNamePairs ;
	NSMenu *filters=[[[NSMenu alloc] initWithTitle:@"進階輸入功能"] autorelease];
	NSMenuItem *filterGroup=[[[NSMenuItem alloc] initWithTitle:@"進階輸入功能" action:nil keyEquivalent:@""] autorelease]; [filterGroup setSubmenu:filters]; [menu addItem:filterGroup];

    [menu addItem:[NSMenuItem separatorItem]];
    
    idNamePairs = [OpenVanillaLoader sharedLoader]->allAroundFilterIdentifiersAndNames();
    for (iter = idNamePairs.begin(); iter != idNamePairs.end(); ++iter) {
        pair<string, string> idNamePair = *iter;        
        string identifier = idNamePair.first;
        string localizedName = idNamePair.second;
		
		if (OVWildcard::Match(identifier, "ReverseLookup-*")) {
			continue;
		}
		
		if (identifier == "OneKey" || identifier == "Evaluator") {
			if (![OpenVanillaLoader sharedLoader]->isAroundFilterActivated(identifier)) {
				[OpenVanillaLoader sharedLoader]->toggleAroundFilter(identifier);
			}
			continue;
		}
		NSMenuItem *menuItem = [[[NSMenuItem alloc] init] autorelease];
		
		if ([OpenVanillaLoader sharedLoader]->isFailedModule(identifier)) {
			[menuItem setEnabled:NO];
		}
		else {
    		if ([OpenVanillaLoader sharedLoader]->isAroundFilterActivated(identifier))
    			[menuItem setState:NSOnState];
		
    		[menuItem setTarget:self];
    		[menuItem setAction:@selector(toggleAroundFilterAction:)];
    		[menuItem setRepresentedObject:[NSString stringWithUTF8String:identifier.c_str()]];
		}
		[menuItem setTitle:LFLSTR([NSString stringWithUTF8String:localizedName.c_str()])];
		[filters addItem:menuItem];
    }
    
    [menu addItem:[NSMenuItem separatorItem]];
    
    idNamePairs = [OpenVanillaLoader sharedLoader]->allOutputFilterIdentifiersAndNames();
    for (iter = idNamePairs.begin(); iter != idNamePairs.end(); ++iter) {
        pair<string, string> idNamePair = *iter;        
        string identifier = idNamePair.first;
        string localizedName = idNamePair.second; 
		
		if (identifier == "OVOFHanConvert-SC2TC")
			continue;
		
        NSMenuItem *menuItem = [[[NSMenuItem alloc] init] autorelease];
        
        if ([OpenVanillaLoader sharedLoader]->isFailedModule(identifier))
            [menuItem setEnabled:NO];
        
        if ([OpenVanillaLoader sharedLoader]->isOutputFilterActivated(identifier))
            [menuItem setState:NSOnState];

		if (identifier == "OVOFFullWidthCharacter") {
			[menuItem setKeyEquivalent:LKKShortcut(@"FullWidth",@" ")];
			[menuItem setKeyEquivalentModifierMask: NSCommandKeyMask | NSShiftKeyMask];
		}
		
		if (identifier == "OVOFHanConvert-TC2SC") {
			[menuItem setKeyEquivalent:LKKShortcut(@"Conversion",@"g")];
			[menuItem setKeyEquivalentModifierMask: NSCommandKeyMask | NSControlKeyMask];
		}
		        
        [menuItem setTarget:self];
        [menuItem setAction:@selector(toggleOutputFilterAction:)];
        [menuItem setRepresentedObject:[NSString stringWithUTF8String:identifier.c_str()]];
        [menuItem setTitle:LFLSTR([NSString stringWithUTF8String:localizedName.c_str()])];
		[filters addItem:menuItem];
    }

    [menu addItem:[NSMenuItem separatorItem]];
	
	NSMenuItem *onekeyMenuItem = [[[NSMenuItem alloc] init] autorelease];
	[onekeyMenuItem setTarget:self];
	[onekeyMenuItem setAction:@selector(onekeyAction:)];
	[onekeyMenuItem setTitle:LFLSTR(@"One-Key")];
	[menu addItem:onekeyMenuItem];

	NSMenuItem *symbolMenuItem = [[[NSMenuItem alloc] init] autorelease];
	[symbolMenuItem setTarget:self];
	[symbolMenuItem setAction:@selector(symbolAction:)];
	[symbolMenuItem setTitle:LFLSTR(@"Symbols")];
	[symbolMenuItem setKeyEquivalent:LKKShortcut(@"Symbols",@".")];
	[symbolMenuItem setKeyEquivalentModifierMask: NSCommandKeyMask | NSControlKeyMask];	
	[menu addItem:symbolMenuItem];
    for (NSArray *option in @[@[@"Emoji search",@"EmojiSearch",@"e",@1],@[@"Emoji categories",@"EmojiBrowse",@"b",@2]]) {
        NSMenuItem *item = [[[NSMenuItem alloc] initWithTitle:LFLSTR([option objectAtIndex:0]) action:@selector(emojiMenuAction:) keyEquivalent:LKKShortcut([option objectAtIndex:1],[option objectAtIndex:2])] autorelease];
        [item setKeyEquivalentModifierMask:NSCommandKeyMask|NSControlKeyMask];
        [item setRepresentedObject:[option objectAtIndex:3]];
        [item setTarget:self];
        [menu addItem:item];
    }
	
	NSMenuItem *helpMenuItem = [[[NSMenuItem alloc] init] autorelease];
	[helpMenuItem setTarget:self];
	[helpMenuItem setAction:@selector(helpAction:)];
	[helpMenuItem setTitle:LFLSTR(@"Help")];
	[menu addItem:helpMenuItem];
    
	NSMenuItem *prefMenuItem = [[[NSMenuItem alloc] init] autorelease];
	[prefMenuItem setTarget:self];
	[prefMenuItem setAction:@selector(preferenceAction:)];
	[prefMenuItem setTitle:LFLSTR(@"Preferences...")];
	[menu addItem:prefMenuItem];

	NSMenuItem *aboutMenuItem = [[[NSMenuItem alloc] init] autorelease];
	[aboutMenuItem setTarget:self];
	[aboutMenuItem setAction:@selector(aboutAction:)];
	[aboutMenuItem setTitle:LFLSTR(@"About LKK")];
	[menu addItem:aboutMenuItem];
    
    return menu;
}
@end
