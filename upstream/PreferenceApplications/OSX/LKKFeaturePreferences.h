// SPDX-License-Identifier: BSD-3-Clause
// Native settings dialogs; included by TakaoPreference.m only.
#import "../../Loaders/OSX-IMK/LKKFeatureSettings.h"

static NSTextField *LKKLabel(NSString *title, NSRect frame, NSView *view) {
    NSTextField *label = [NSTextField labelWithString:NSLocalizedString(title,nil)];
    [label setFrame:frame];
    [view addSubview:label];
    return label;
}
static NSPopUpButton *LKKPopup(NSArray *labels, NSArray *values, id value, NSRect frame, NSView *view) {
    NSPopUpButton *popup = [[[NSPopUpButton alloc] initWithFrame:frame pullsDown:NO] autorelease];
    for (NSString *label in labels) [popup addItemWithTitle:NSLocalizedString(label,nil)];
    NSUInteger selected = [values indexOfObject:value ?: @""];
    [popup selectItemAtIndex:selected == NSNotFound ? 0 : selected];
    [view addSubview:popup];
    return popup;
}
static NSAlert *LKKDialog(NSString *title, NSView *view, BOOL allowRemove) {
    NSAlert *alert = [[[NSAlert alloc] init] autorelease];
    [alert setMessageText:NSLocalizedString(title,nil)];
    [alert setAccessoryView:view];
    [alert addButtonWithTitle:NSLocalizedString(@"Save",nil)];
    if (allowRemove) [alert addButtonWithTitle:NSLocalizedString(@"Remove profile",nil)];
    [alert addButtonWithTitle:NSLocalizedString(@"Cancel",nil)];
    return alert;
}
static void LKKMessage(NSString *title, NSString *detail) {
    NSAlert *alert = [[[NSAlert alloc] init] autorelease];
    [alert setMessageText:NSLocalizedString(title,nil)];
    if (detail) [alert setInformativeText:NSLocalizedString(detail,nil)];
    [alert addButtonWithTitle:NSLocalizedString(@"OK",nil)];
    [alert runModal];
}

@implementation TakaoPreference (LKKFeatures)
- (void)showAdvancedFeatures:(NSButton *)sender
{
    NSMenu *menu = [[[NSMenu alloc] initWithTitle:@""] autorelease];
    NSArray *items = @[
        @[@"Emoji and shortcuts",@"editEmojiAndShortcuts:",@""],
        @[@"Candidate appearance",@"editCandidateAppearance:",@""],
        @[@"Quick phrases",@"editLocalList:",@"QuickPhrases"],
        @[@"Custom symbols",@"editLocalList:",@"CustomSymbols"],
        @[@"Favorite symbols",@"editLocalList:",@"FavoriteSymbols"],
        @[@"App profiles",@"editAppProfile:",@""],
        @[@"Back up phrases now",@"backupLocalPhrases:",@""],
        @[@"Restore phrase backup",@"restoreLocalPhrases:",@""],
        @[@"Open backup folder",@"openBackupFolder:",@""],
        @[@"Input statistics",@"showInputStatistics:",@""]
    ];
    for (NSArray *row in items) {
        NSMenuItem *item = [[[NSMenuItem alloc] initWithTitle:NSLocalizedString([row objectAtIndex:0],nil)
            action:NSSelectorFromString([row objectAtIndex:1]) keyEquivalent:@""] autorelease];
        [item setTarget:self];
        [item setRepresentedObject:[row objectAtIndex:2]];
        [menu addItem:item];
    }
    [menu popUpMenuPositioningItem:nil atLocation:NSMakePoint(0,NSHeight([sender bounds])) inView:sender];
}

- (void)editLocalList:(NSMenuItem *)sender
{
    NSString *key = [sender representedObject];
    if (![@[@"QuickPhrases",@"CustomSymbols",@"FavoriteSymbols"] containsObject:key]) return;
    NSView *view = [[[NSView alloc] initWithFrame:NSMakeRect(0,0,385,245)] autorelease];
    LKKLabel(@"One item per line; stored on this Mac",NSMakeRect(0,219,385,22),view);
    NSScrollView *scroll = [[[NSScrollView alloc] initWithFrame:NSMakeRect(0,0,385,212)] autorelease];
    [scroll setHasVerticalScroller:YES];
    [scroll setBorderType:NSBezelBorder];
    NSTextView *editor = [[[NSTextView alloc] initWithFrame:[[scroll contentView] bounds]] autorelease];
    [editor setRichText:NO];
    [editor setFont:[NSFont systemFontOfSize:14]];
    [editor setString:[LKKFeatureList(key) componentsJoinedByString:@"\n"]];
    [scroll setDocumentView:editor];
    [view addSubview:scroll];
    NSAlert *alert = LKKDialog([sender title],view,NO);
    if ([alert runModal] == NSAlertFirstButtonReturn)
        LKKSetFeatureValue(key,LKKNormalizeLines([editor string],300,[key isEqualToString:@"QuickPhrases"] ? 512 : 64));
}

- (void)editEmojiAndShortcuts:(id)sender
{
    NSView *view = [[[NSView alloc] initWithFrame:NSMakeRect(0,0,385,245)] autorelease];
    NSButton *enabled = [NSButton checkboxWithTitle:NSLocalizedString(@"Suggest Emoji in word candidates",nil) target:nil action:nil];
    [enabled setFrame:NSMakeRect(4,210,375,26)];
    [enabled setState:[LKKFeatureValue(@"EmojiSuggestions",@YES) boolValue] ? NSControlStateValueOn : NSControlStateValueOff];
    [view addSubview:enabled];
    LKKLabel(@"Control + Command shortcuts; one ASCII key",NSMakeRect(4,182,375,22),view);
    NSArray *keys = @[@"EmojiSearch",@"EmojiBrowse",@"Symbols",@"Conversion",@"FullWidth"];
    NSArray *defaults = @[@"e",@"b",@".",@"g",@" "];
    NSArray *labels = @[@"Emoji search",@"Emoji categories",@"Symbols",@"Traditional to simplified",@"Full-width (Shift + Command)"];
    NSMutableArray *fields = [NSMutableArray array];
    for (NSUInteger i=0;i<keys.count;i++) {
        CGFloat y = 148 - i*30;
        LKKLabel([labels objectAtIndex:i],NSMakeRect(4,y,280,22),view);
        NSTextField *field = [[[NSTextField alloc] initWithFrame:NSMakeRect(284,y,90,25)] autorelease];
        NSString *value = LKKShortcut([keys objectAtIndex:i],[defaults objectAtIndex:i]);
        [field setStringValue:[value isEqualToString:@" "] ? @"Space" : value];
        [view addSubview:field];
        [fields addObject:field];
    }
    if ([LKKDialog(@"Emoji and shortcuts",view,NO) runModal] != NSAlertFirstButtonReturn) return;
    NSMutableDictionary *shortcuts = [NSMutableDictionary dictionary];
    NSMutableSet *used = [NSMutableSet set];
    for (NSUInteger i=0;i<keys.count;i++) {
        NSString *value = [[(NSTextField *)[fields objectAtIndex:i] stringValue] lowercaseString];
        if ([value isEqualToString:@"space"]) value = @" ";
        if (value.length != 1 || [value characterAtIndex:0] < 32 || [value characterAtIndex:0] > 126 ||
            (i<4 && [used containsObject:value])) {
            LKKMessage(@"Invalid or duplicate shortcut",@"Choose distinct printable ASCII keys.");
            return;
        }
        if (i<4) [used addObject:value];
        [shortcuts setObject:value forKey:[keys objectAtIndex:i]];
    }
    LKKSetFeatureValue(@"Shortcuts",shortcuts);
    LKKSetFeatureValue(@"EmojiSuggestions",@([enabled state] == NSControlStateValueOn));
}

- (void)editCandidateAppearance:(id)sender
{
    NSView *view = [[[NSView alloc] initWithFrame:NSMakeRect(0,0,330,85)] autorelease];
    NSArray *values = @[@"classic",@"system",@"light",@"dark"];
    LKKLabel(@"Candidate background",NSMakeRect(0,50,150,24),view);
    NSPopUpButton *appearance = LKKPopup(@[@"Classic",@"Follow System",@"Light",@"Dark"],values,LKKFeatureValue(@"CandidateAppearance",@"classic"),NSMakeRect(158,48,170,28),view);
    NSArray *sizes = @[@18,@22,@26,@30,@36];
    LKKLabel(@"Candidate font size",NSMakeRect(0,10,150,24),view);
    NSPopUpButton *font = LKKPopup(@[@"18",@"22",@"26",@"30",@"36"],sizes,LKKFeatureValue(@"CandidateFontSize",@18),NSMakeRect(158,8,170,28),view);
    if ([LKKDialog(@"Candidate appearance",view,NO) runModal] == NSAlertFirstButtonReturn) {
        LKKSetFeatureValue(@"CandidateAppearance",[values objectAtIndex:[appearance indexOfSelectedItem]]);
        LKKSetFeatureValue(@"CandidateFontSize",[sizes objectAtIndex:[font indexOfSelectedItem]]);
    }
}

- (void)editAppProfile:(id)sender
{
    NSOpenPanel *panel = [NSOpenPanel openPanel];
    [panel setTitle:NSLocalizedString(@"Choose an application",nil)];
    [panel setDirectoryURL:[NSURL fileURLWithPath:@"/Applications" isDirectory:YES]];
    [panel setAllowedFileTypes:@[@"app"]];
    [panel setCanChooseDirectories:NO];
    [panel setAllowsMultipleSelection:NO];
    if ([panel runModal] != NSModalResponseOK) return;
    NSString *bundle = [[NSBundle bundleWithURL:[panel URL]] bundleIdentifier];
    if (!bundle.length) { LKKMessage(@"Invalid application",nil); return; }
    NSDictionary *old = LKKAppProfile(bundle);
    NSView *view = [[[NSView alloc] initWithFrame:NSMakeRect(0,0,360,174)] autorelease];
    LKKLabel(@"Candidate layout",NSMakeRect(0,135,170,24),view);
    NSArray *styles = @[@"follow",@"vertical",@"horizontal"];
    NSPopUpButton *style = LKKPopup(@[@"Follow global settings",@"Vertical",@"Horizontal"],styles,[old objectForKey:@"Style"],NSMakeRect(176,135,182,28),view);
    LKKLabel(@"Emoji suggestions",NSMakeRect(0,95,170,24),view);
    NSArray *modes = @[@"follow",@"on",@"off"];
    NSPopUpButton *emoji = LKKPopup(@[@"Follow global settings",@"Enabled",@"Disabled"],modes,[old objectForKey:@"Emoji"],NSMakeRect(176,95,182,28),view);
    LKKLabel(@"Candidate background",NSMakeRect(0,55,170,24),view);
    NSArray *appearances = @[@"follow",@"classic",@"system",@"light",@"dark"];
    NSPopUpButton *appearance = LKKPopup(@[@"Follow global settings",@"Classic",@"Follow System",@"Light",@"Dark"],appearances,[old objectForKey:@"Appearance"],NSMakeRect(176,55,182,28),view);
    LKKLabel(@"Candidate font size",NSMakeRect(0,15,170,24),view);
    NSArray *sizes = @[@0,@18,@22,@26,@30,@36];
    NSPopUpButton *font = LKKPopup(@[@"Follow global settings",@"18",@"22",@"26",@"30",@"36"],sizes,[old objectForKey:@"FontSize"],NSMakeRect(176,15,182,28),view);
    NSAlert *alert = LKKDialog(@"App profiles",view,YES);
    [alert setInformativeText:bundle];
    NSModalResponse response = [alert runModal];
    if (response != NSAlertFirstButtonReturn && response != NSAlertSecondButtonReturn) return;
    id saved = LKKFeatureValue(@"AppProfiles",@{});
    NSMutableDictionary *profiles = [saved isKindOfClass:[NSDictionary class]] ? [NSMutableDictionary dictionaryWithDictionary:saved] : [NSMutableDictionary dictionary];
    if (response == NSAlertSecondButtonReturn) [profiles removeObjectForKey:bundle];
    else [profiles setObject:@{@"Style":[styles objectAtIndex:[style indexOfSelectedItem]],@"Emoji":[modes objectAtIndex:[emoji indexOfSelectedItem]],@"Appearance":[appearances objectAtIndex:[appearance indexOfSelectedItem]],@"FontSize":[sizes objectAtIndex:[font indexOfSelectedItem]]} forKey:bundle];
    LKKSetFeatureValue(@"AppProfiles",profiles);
}

- (id)lkkPhraseService
{
    @try {
        id service = [NSConnection rootProxyForConnectionWithRegisteredName:OPENVANILLA_DO_CONNECTION_NAME host:nil];
        [service setProtocolForProxy:@protocol(OpenVanillaService)];
        return service;
    } @catch (NSException *exception) { return nil; }
}
- (BOOL)ensureLKKBackupFolder
{
    NSString *folder = LKKBackupDirectory();
    NSFileManager *fm = [NSFileManager defaultManager];
    return [fm createDirectoryAtPath:folder withIntermediateDirectories:YES attributes:@{NSFilePosixPermissions:@0700} error:NULL] &&
           [fm setAttributes:@{NSFilePosixPermissions:@0700} ofItemAtPath:folder error:NULL];
}
- (void)backupLocalPhrases:(id)sender
{
    id service = [self lkkPhraseService];
    if (!service || ![self ensureLKKBackupFolder]) { LKKMessage(@"Backup failed",nil); return; }
    NSDateFormatter *formatter = [[[NSDateFormatter alloc] init] autorelease];
    [formatter setDateFormat:@"yyyy-MM-dd-HHmmss"];
    NSString *file = [LKKBackupDirectory() stringByAppendingPathComponent:[NSString stringWithFormat:@"%@-%@.txt",[formatter stringFromDate:[NSDate date]],[[NSUUID UUID] UUIDString]]];
    BOOL ok = NO;
    @try { ok = [service exportUserPhraseDBToFile:file]; } @catch (NSException *exception) {}
    if (ok) ok = [[NSFileManager defaultManager] setAttributes:@{NSFilePosixPermissions:@0600} ofItemAtPath:file error:NULL];
    LKKMessage(ok ? @"Backup saved" : @"Backup failed",ok ? @"Backup contains personal data; keep it private." : nil);
}
- (void)openBackupFolder:(id)sender
{
    if ([self ensureLKKBackupFolder])
        [[NSWorkspace sharedWorkspace] openURL:[NSURL fileURLWithPath:LKKBackupDirectory() isDirectory:YES]];
}
- (void)restoreLocalPhrases:(id)sender
{
    id service = [self lkkPhraseService];
    if (!service) { LKKMessage(@"Restore failed",nil); return; }
    NSOpenPanel *panel = [NSOpenPanel openPanel];
    [panel setDirectoryURL:[NSURL fileURLWithPath:LKKBackupDirectory() isDirectory:YES]];
    [panel setAllowedFileTypes:@[@"txt"]];
    [panel setAllowsMultipleSelection:NO];
    if ([panel runModal] != NSModalResponseOK) return;
    NSAlert *confirm = [[[NSAlert alloc] init] autorelease];
    [confirm setMessageText:NSLocalizedString(@"Restore phrase backup",nil)];
    [confirm setInformativeText:NSLocalizedString(@"Existing phrases are preserved; a recovery backup is made first.",nil)];
    [confirm addButtonWithTitle:NSLocalizedString(@"Restore",nil)];
    [confirm addButtonWithTitle:NSLocalizedString(@"Cancel",nil)];
    if ([confirm runModal] != NSAlertFirstButtonReturn) return;
    BOOL ok = NO;
    @try { ok = [service importUserPhraseDBFromFile:[[panel URL] path]]; } @catch (NSException *exception) {}
    LKKMessage(ok ? @"Restore complete" : @"Restore failed",nil);
}
- (void)showInputStatistics:(id)sender
{
    NSString *path = [[NSHomeDirectory() stringByAppendingPathComponent:@"Library/Preferences"] stringByAppendingPathComponent:@"io.github.wing.lkkime.YKAFWordCount.plist"];
    NSDictionary *stats = [NSDictionary dictionaryWithContentsOfFile:path] ?: @{};
    NSArray *pairs = [[stats objectForKey:@"WeeklyRecord"] componentsSeparatedByString:@","] ?: @[];
    NSMutableDictionary *counts = [NSMutableDictionary dictionary];
    NSInteger maximum = 1;
    for (NSUInteger i=0;i+1<pairs.count;i+=2) {
        NSInteger count = [[pairs objectAtIndex:i] integerValue];
        NSString *stamp = [pairs objectAtIndex:i+1];
        if (count>=0 && stamp.length) [counts setObject:@(count) forKey:stamp];
        maximum = MAX(maximum,count);
    }
    NSView *view = [[[NSView alloc] initWithFrame:NSMakeRect(0,0,360,268)] autorelease];
    NSTextField *total = [NSTextField labelWithString:[NSString stringWithFormat:@"%@: %@",NSLocalizedString(@"Total characters",nil),[stats objectForKey:@"TotalCount"] ?: @"0"]];
    [total setFrame:NSMakeRect(0,240,350,24)]; [view addSubview:total];
    NSCalendar *calendar = [NSCalendar currentCalendar];
    NSDate *today = [calendar startOfDayForDate:[NSDate date]];
    NSDateFormatter *formatter = [[[NSDateFormatter alloc] init] autorelease];
    [formatter setDateStyle:NSDateFormatterShortStyle];
    for (NSInteger i=6;i>=0;i--) {
        NSDate *date = [calendar dateByAddingUnit:NSCalendarUnitDay value:-i toDate:today options:0];
        NSString *stamp = [NSString stringWithFormat:@"%.0f",[date timeIntervalSince1970]];
        NSInteger count = [[counts objectForKey:stamp] integerValue];
        CGFloat y=18+i*30;
        NSTextField *label=[NSTextField labelWithString:[formatter stringFromDate:date]];
        [label setFrame:NSMakeRect(0,y,100,21)]; [view addSubview:label];
        NSLevelIndicator *bar=[[[NSLevelIndicator alloc] initWithFrame:NSMakeRect(104,y+5,180,12)] autorelease];
        [bar setLevelIndicatorStyle:NSLevelIndicatorStyleContinuousCapacity];
        [bar setMinValue:0]; [bar setMaxValue:maximum]; [bar setDoubleValue:count]; [view addSubview:bar];
        NSTextField *number=[NSTextField labelWithString:[NSString stringWithFormat:@"%ld",(long)count]];
        [number setAlignment:NSTextAlignmentRight]; [number setFrame:NSMakeRect(286,y,70,21)]; [view addSubview:number];
    }
    NSAlert *alert = [[[NSAlert alloc] init] autorelease];
    [alert setMessageText:NSLocalizedString(@"Input statistics",nil)];
    [alert setInformativeText:NSLocalizedString(@"Local aggregate counts; enable Word Count from the input menu.",nil)];
    [alert setAccessoryView:view];
    [alert addButtonWithTitle:NSLocalizedString(@"OK",nil)];
    [alert runModal];
}
@end
