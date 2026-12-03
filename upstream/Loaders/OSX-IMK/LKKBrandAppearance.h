#ifndef LKK_BRAND_APPEARANCE_H
#define LKK_BRAND_APPEARANCE_H

#import <Cocoa/Cocoa.h>

// A shared, per-user preference for the main app and its auxiliary apps.
static NSString *const LKKBrandDomain = @"io.github.wing.lkkime.brand";
static NSString *const LKKBrandChanged = @"io.github.wing.lkkime.BrandAppearanceChanged";

static NSInteger LKKBrandMode(void) {
    CFPreferencesAppSynchronize((CFStringRef)LKKBrandDomain);
    CFPropertyListRef value = CFPreferencesCopyAppValue(CFSTR("Appearance"), (CFStringRef)LKKBrandDomain);
    NSInteger mode = 0;
    if (value && CFGetTypeID(value) == CFNumberGetTypeID()) {
        int number = 0;
        CFNumberGetValue((CFNumberRef)value, kCFNumberIntType, &number);
        if (number >= 0 && number <= 2) mode = number;
    }
    if (value) CFRelease(value);
    return mode;
}

static BOOL LKKBrandIsDevilForMode(NSInteger mode, NSAppearance *appearance) {
    if (mode == 1) return NO;
    if (mode == 2) return YES;
    return [[appearance bestMatchFromAppearancesWithNames:@[NSAppearanceNameAqua, NSAppearanceNameDarkAqua]] isEqualToString:NSAppearanceNameDarkAqua];
}

static BOOL LKKBrandIsDevil(void) {
    return LKKBrandIsDevilForMode(LKKBrandMode(), [NSApp effectiveAppearance]);
}

static void LKKSetBrandMode(NSInteger mode) {
    if (mode < 0 || mode > 2) return;
    CFPreferencesSetAppValue(CFSTR("Appearance"), (CFPropertyListRef)@(mode), (CFStringRef)LKKBrandDomain);
    CFPreferencesAppSynchronize((CFStringRef)LKKBrandDomain);
    [[NSDistributedNotificationCenter defaultCenter] postNotificationName:LKKBrandChanged object:nil userInfo:nil deliverImmediately:YES];
}

static NSImage *LKKBrandImage(void) {
    NSString *name = LKKBrandIsDevil() ? @"LKKBrandDevil" : @"LKKBrandAngel";
    NSString *path = [[NSBundle mainBundle] pathForResource:name ofType:@"png"];
    return path ? [[[NSImage alloc] initWithContentsOfFile:path] autorelease] : nil;
}

static void LKKApplyApplicationBrand(void) {
    NSImage *image = LKKBrandImage();
    if (image) [NSApp setApplicationIconImage:image];
}

static void LKKObserveBrand(id observer, SEL selector) {
    [[NSDistributedNotificationCenter defaultCenter] addObserver:observer selector:selector name:LKKBrandChanged object:nil];
    [NSApp addObserver:observer forKeyPath:@"effectiveAppearance" options:0 context:NULL];
}

static void LKKStopObservingBrand(id observer) {
    [[NSDistributedNotificationCenter defaultCenter] removeObserver:observer name:LKKBrandChanged object:nil];
    [NSApp removeObserver:observer forKeyPath:@"effectiveAppearance"];
}

// Adapt legacy cell-based NIB controls to dynamic system colors.
static void LKKAdaptControls(NSView *view) {
    if ([view isKindOfClass:[NSTableView class]]) {
        NSTableView *table = (NSTableView *)view;
        [table setBackgroundColor:[NSColor controlBackgroundColor]];
        [table setGridColor:[NSColor separatorColor]];
        if ([table numberOfSelectedColumns] > 0) [table deselectAll:nil];
        [table setAllowsColumnSelection:NO];
        for (NSTableColumn *column in [table tableColumns]) {
            id cell = [column dataCell];
            if ([cell isKindOfClass:[NSTextFieldCell class]]) {
                [cell setTextColor:[NSColor controlTextColor]];
                [cell setDrawsBackground:NO];
            }
        }
    } else if ([view isKindOfClass:[NSButton class]]) {
        NSButton *button = (NSButton *)view;
        NSString *action = NSStringFromSelector([button action]);
        NSString *symbol = [action isEqualToString:@"testSound:"] ? @"play.fill" : ([action isEqualToString:@"stopSound:"] ? @"pause.fill" : nil);
        if (symbol) {
            NSImage *image = [NSImage imageWithSystemSymbolName:symbol accessibilityDescription:nil];
            [image setTemplate:YES];
            [button setImage:image];
            [button setBezelStyle:NSBezelStyleRounded];
        }
    } else if ([view isKindOfClass:[NSScrollView class]]) {
        [(NSScrollView *)view setBackgroundColor:[NSColor controlBackgroundColor]];
    } else if ([view isKindOfClass:[NSTextField class]]) {
        NSTextField *field = (NSTextField *)view;
        [field setTextColor:[field isEditable] ? [NSColor textColor] : [NSColor labelColor]];
        if ([field drawsBackground]) [field setBackgroundColor:[NSColor textBackgroundColor]];
    } else if ([view isKindOfClass:[NSTextView class]]) {
        [(NSTextView *)view setTextColor:[NSColor textColor]];
        [(NSTextView *)view setBackgroundColor:[NSColor textBackgroundColor]];
    }
    for (NSView *child in [view subviews]) LKKAdaptControls(child);
}

static NSImage *LKKToolbarSymbol(NSString *symbol, NSString *label) {
    NSImage *image = [NSImage imageWithSystemSymbolName:symbol accessibilityDescription:label];
    [image setTemplate:YES];
    return image;
}

#endif
