// SPDX-License-Identifier: BSD-3-Clause
#ifndef LKK_FEATURE_SETTINGS_H
#define LKK_FEATURE_SETTINGS_H
#import <Cocoa/Cocoa.h>
#include <math.h>

static CFStringRef const LKKFeatureDomain = CFSTR("io.github.wing.lkkime.features");
static id LKKFeatureValue(NSString *key, id fallback) {
    CFPreferencesAppSynchronize(LKKFeatureDomain);
    CFPropertyListRef value = CFPreferencesCopyAppValue((CFStringRef)key,LKKFeatureDomain);
    return value ? [(id)value autorelease] : fallback;
}
static void LKKSetFeatureValue(NSString *key, id value) {
    CFPreferencesSetAppValue((CFStringRef)key,(CFPropertyListRef)value,LKKFeatureDomain);
    CFPreferencesAppSynchronize(LKKFeatureDomain);
}
static NSDictionary *LKKAppProfile(NSString *bundleID) {
    id profiles = LKKFeatureValue(@"AppProfiles",@{});
    if (![profiles isKindOfClass:[NSDictionary class]] || !bundleID.length) return @{};
    id profile = [profiles objectForKey:bundleID];
    return [profile isKindOfClass:[NSDictionary class]] ? profile : @{};
}
static NSDictionary *LKKFrontAppProfile(void) {
    return LKKAppProfile([[[NSWorkspace sharedWorkspace] frontmostApplication] bundleIdentifier]);
}
static BOOL LKKPrivacyMode(void) { return [LKKFeatureValue(@"PrivacyMode",@NO) boolValue]; }
static BOOL LKKOption(NSString *key) { return [LKKFeatureValue(key,@NO) boolValue]; }
static NSColor *LKKColorFromHex(NSString *hex) {
    if (![hex isKindOfClass:[NSString class]] || hex.length!=6 || [hex rangeOfCharacterFromSet:[[NSCharacterSet characterSetWithCharactersInString:@"0123456789abcdefABCDEF"] invertedSet]].location!=NSNotFound) return nil;
    unsigned int n=0; if(![[NSScanner scannerWithString:hex] scanHexInt:&n]) return nil;
    return [NSColor colorWithSRGBRed:((n>>16)&255)/255.0 green:((n>>8)&255)/255.0 blue:(n&255)/255.0 alpha:1];
}
static NSString *LKKHexColor(NSColor *color) {
    color=[color colorUsingColorSpace:[NSColorSpace sRGBColorSpace]]; if(!color) return nil;
    return [NSString stringWithFormat:@"%02X%02X%02X",(int)round(color.redComponent*255),(int)round(color.greenComponent*255),(int)round(color.blueComponent*255)];
}
static NSDictionary *LKKValidatedTheme(id theme) {
    if(![theme isKindOfClass:[NSDictionary class]]) return nil;
    NSColor *bg=LKKColorFromHex(theme[@"Background"]),*fg=LKKColorFromHex(theme[@"Foreground"]),*accent=LKKColorFromHex(theme[@"Accent"]);
    if(!bg||!fg||!accent) return nil;
    CGFloat (^lum)(NSColor*)=^CGFloat(NSColor *c){CGFloat v[]={c.redComponent,c.greenComponent,c.blueComponent}; for(int i=0;i<3;i++)v[i]=v[i]<=0.04045?v[i]/12.92:pow((v[i]+0.055)/1.055,2.4); return 0.2126*v[0]+0.7152*v[1]+0.0722*v[2];};
    CGFloat a=lum(bg),b=lum(fg),h=lum(accent);
    if((MAX(a,b)+0.05)/(MIN(a,b)+0.05)<4.5 || 1.05/(h+0.05)<4.5) return nil;
    return @{@"Background":LKKHexColor(bg),@"Foreground":LKKHexColor(fg),@"Accent":LKKHexColor(accent)};
}
static NSArray *LKKThemePresets(void) {
    return @[@{@"Name":@"經典紫",@"Background":@"20162D",@"Foreground":@"FFFFFF",@"Accent":@"603A91"},
             @{@"Name":@"天使淺紫",@"Background":@"F6F0FF",@"Foreground":@"30214F",@"Accent":@"5B3B92"},
             @{@"Name":@"惡魔深紫",@"Background":@"1B1525",@"Foreground":@"F5EEFF",@"Accent":@"452B72"},
             @{@"Name":@"深海藍",@"Background":@"0C2030",@"Foreground":@"EAF5FF",@"Accent":@"235E83"},
             @{@"Name":@"墨黑",@"Background":@"151515",@"Foreground":@"FFFFFF",@"Accent":@"474747"}];
}
static NSColor *LKKThemeColor(NSString *key,NSColor *fallback) {
    id theme=LKKFeatureValue(@"Theme",@{}); return LKKColorFromHex([theme isKindOfClass:[NSDictionary class]]?theme[key]:nil) ?: fallback;
}
static NSArray *LKKPortableKeys(void) {
    return @[@"EmojiSuggestions",@"EmojiSkinTone",@"EmojiFavorites",@"Shortcuts",@"CandidateAppearance",@"CandidateFontSize",@"QuickPhrases",@"CustomSymbols",@"FavoriteSymbols",@"AppProfiles",@"PrivacyMode",@"ShiftToggle",@"TemporaryEnglish",@"SmartSpacing",@"SmartPunctuation",@"PhoneticTolerance",@"Theme",@"Animations"];
}
static BOOL LKKEmojiSuggestionsEnabled(void) {
    NSString *override = [LKKFrontAppProfile() objectForKey:@"Emoji"];
    if ([override isEqualToString:@"on"]) return YES;
    if ([override isEqualToString:@"off"]) return NO;
    return [LKKFeatureValue(@"EmojiSuggestions", @YES) boolValue];
}
static BOOL LKKCandidateLight(void) {
    NSString *appearance = [LKKFrontAppProfile() objectForKey:@"Appearance"];
    if (!appearance.length || [appearance isEqualToString:@"follow"])
        appearance = LKKFeatureValue(@"CandidateAppearance",@"classic");
    if ([appearance isEqualToString:@"light"]) return YES;
    if ([appearance isEqualToString:@"system"])
        return [[[NSApp effectiveAppearance] bestMatchFromAppearancesWithNames:@[NSAppearanceNameAqua,NSAppearanceNameDarkAqua]] isEqualToString:NSAppearanceNameAqua];
    return NO;
}
static NSArray *LKKFeatureList(NSString *key) {
    id list = LKKFeatureValue(key,@[]);
    return [list isKindOfClass:[NSArray class]] ? list : @[];
}
static NSArray *LKKNormalizeLines(NSString *string, NSUInteger limit, NSUInteger maxLength) {
    NSMutableArray *result = [NSMutableArray array];
    for (NSString *line in [string componentsSeparatedByCharactersInSet:[NSCharacterSet newlineCharacterSet]]) {
        NSString *value = [line stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceCharacterSet]];
        if (value.length && value.length <= maxLength && ![result containsObject:value])
            [result addObject:value];
        if (result.count >= limit) break;
    }
    return result;
}
static NSString *LKKShortcut(NSString *name, NSString *fallback) {
    id shortcuts = LKKFeatureValue(@"Shortcuts",@{});
    id value = [shortcuts isKindOfClass:[NSDictionary class]] ? [shortcuts objectForKey:name] : nil;
    if (![value isKindOfClass:[NSString class]] || [value length] != 1) return fallback;
    unichar c = [value characterAtIndex:0];
    return c >= 32 && c <= 126 ? [value lowercaseString] : fallback;
}
static NSString *LKKBackupDirectory(void) {
    return [[NSHomeDirectory() stringByAppendingPathComponent:@"Library/Application Support/LKK-IME"] stringByAppendingPathComponent:@"Phrase Backups"];
}
#endif
