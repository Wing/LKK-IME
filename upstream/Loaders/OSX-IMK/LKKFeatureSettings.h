// SPDX-License-Identifier: BSD-3-Clause
#ifndef LKK_FEATURE_SETTINGS_H
#define LKK_FEATURE_SETTINGS_H
#import <Cocoa/Cocoa.h>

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
