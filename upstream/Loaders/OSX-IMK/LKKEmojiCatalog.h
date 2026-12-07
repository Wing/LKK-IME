// SPDX-License-Identifier: BSD-3-Clause
// Local catalog and usage counts. Never record search text or composed input.
#ifndef LKK_EMOJI_CATALOG_H
#define LKK_EMOJI_CATALOG_H
#import <Cocoa/Cocoa.h>
#import <CoreText/CoreText.h>
#import "LKKFeatureSettings.h"

static NSString *const LKKEmojiHistoryKey = @"LKKEmojiHistory";

static NSArray *LKKEmojiCatalog(void) {
    static NSArray *rows = nil;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        NSString *path = [[NSBundle mainBundle] pathForResource:@"EmojiCatalog" ofType:@"json"];
        NSData *data = path ? [NSData dataWithContentsOfFile:path] : nil;
        id value = data ? [NSJSONSerialization JSONObjectWithData:data options:0 error:NULL] : nil;
        rows = [([value isKindOfClass:[NSArray class]] ? value : @[]) retain];
    });
    return rows;
}

// A fully qualified sequence must shape to one real Apple Color Emoji glyph.
// This excludes unsupported sequences that would render as separate characters.
static BOOL LKKEmojiRenderable(NSString *emoji) {
    static NSMutableDictionary *cache;
    if (!cache) cache = [NSMutableDictionary new];
    NSNumber *cached = [cache objectForKey:emoji];
    if (cached) return [cached boolValue];
    CTFontRef font = CTFontCreateWithName(CFSTR("Apple Color Emoji"), 16.0, NULL);
    NSAttributedString *string = [[[NSAttributedString alloc] initWithString:emoji attributes:@{(NSString *)kCTFontAttributeName:(id)font}] autorelease];
    CTLineRef line = CTLineCreateWithAttributedString((CFAttributedStringRef)string);
    CFArrayRef runs = CTLineGetGlyphRuns(line);
    BOOL supported = CTLineGetGlyphCount(line) == 1 && CFArrayGetCount(runs) == 1;
    if (supported) {
        CTRunRef run = (CTRunRef)CFArrayGetValueAtIndex(runs, 0);
        CGGlyph glyph = 0;
        CTRunGetGlyphs(run, CFRangeMake(0,1), &glyph);
        CTFontRef runFont = (CTFontRef)CFDictionaryGetValue(CTRunGetAttributes(run), kCTFontAttributeName);
        CFStringRef family = runFont ? CTFontCopyFamilyName(runFont) : NULL;
        supported = glyph != 0 && family && CFStringCompare(family, CFSTR("Apple Color Emoji"), 0) == kCFCompareEqualTo;
        if (family) CFRelease(family);
    }
    CFRelease(line);
    CFRelease(font);
    [cache setObject:@(supported) forKey:emoji];
    return supported;
}

static NSArray *LKKEmojiGroups(void) {
    return @[@"Smileys & Emotion", @"People & Body", @"Animals & Nature",
             @"Food & Drink", @"Travel & Places", @"Activities", @"Objects",
             @"Symbols", @"Flags"];
}

static NSArray *LKKEmojiFavorites(void) {
    return LKKFeatureList(@"EmojiFavorites");
}

static NSArray *LKKEmojiUpdatedFavorites(NSArray *favorites, NSString *emoji) {
    NSMutableArray *result=[NSMutableArray array];
    for(id item in favorites) if([item isKindOfClass:[NSString class]] && [item length] && ![result containsObject:item] && result.count<200) [result addObject:item];
    if([result containsObject:emoji]) [result removeObject:emoji];
    else if(emoji.length && LKKEmojiRenderable(emoji) && result.count<200) [result insertObject:emoji atIndex:0];
    return result;
}

static BOOL LKKToggleEmojiFavorite(NSString *emoji) {
    NSArray *next=LKKEmojiUpdatedFavorites(LKKEmojiFavorites(),emoji);
    LKKSetFeatureValue(@"EmojiFavorites",next);
    return [next containsObject:emoji];
}

static NSDictionary *LKKEmojiHistory(void) {
    id value = [[NSUserDefaults standardUserDefaults] objectForKey:LKKEmojiHistoryKey];
    return [value isKindOfClass:[NSDictionary class]] ? value : @{};
}

static void LKKRememberEmoji(NSString *emoji) {
    if (LKKPrivacyMode() || !emoji.length || !LKKEmojiRenderable(emoji)) return;
    NSMutableDictionary *history = [NSMutableDictionary dictionaryWithDictionary:LKKEmojiHistory()];
    NSDictionary *old = [history objectForKey:emoji];
    [history setObject:@{@"count":@(MIN(9999, [[old objectForKey:@"count"] integerValue]+1)),
                         @"last":@([[NSDate date] timeIntervalSince1970])} forKey:emoji];
    if ([history count] > 500) {
        NSArray *ordered = [[history allKeys] sortedArrayUsingComparator:^NSComparisonResult(id a, id b) {
            return [[[history objectForKey:a] objectForKey:@"last"] compare:[[history objectForKey:b] objectForKey:@"last"]];
        }];
        [history removeObjectForKey:[ordered firstObject]];
    }
    [[NSUserDefaults standardUserDefaults] setObject:history forKey:LKKEmojiHistoryKey];
}

static NSArray *LKKEmojiSearchRowsWithFavorites(NSArray *catalog, NSString *query, BOOL exact, NSString *group, NSDictionary *history, NSInteger tone, NSArray *favorites) {
    if (!query) query = @"";
    query = [query stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
    if ([query length] > 128) return @[];
    NSMutableArray *matches = [NSMutableArray array];
    NSString *preferred = tone >= 1 && tone <= 5 ? [NSString stringWithFormat:@"%C%C",(unichar)0xD83C,(unichar)(0xDFFA+tone)] : nil;
    BOOL recent = [group isEqualToString:@"Recent"];
    BOOL frequent = [group isEqualToString:@"Frequent"], favorite=[group isEqualToString:@"Favorites"];
    for (NSDictionary *row in catalog) {
        NSString *emoji = [row objectForKey:@"emoji"];
        NSDictionary *usage = [history objectForKey:emoji];
        if ((recent || frequent) && !usage) continue;
        if (favorite && ![favorites containsObject:emoji]) continue;
        if (group && !recent && !frequent && !favorite && ![[row objectForKey:@"group"] isEqualToString:group]) continue;
        NSInteger match = query.length ? 0 : 1;
        if (query.length) {
            for (NSString *keyword in [row objectForKey:@"keywords"]) {
                if ([keyword caseInsensitiveCompare:query] == NSOrderedSame) {
                    match = MAX(match, [[row objectForKey:@"name"] isEqualToString:keyword] ? 3 : 2);
                } else if (!exact && [keyword rangeOfString:query options:NSCaseInsensitiveSearch].location != NSNotFound) {
                    match = MAX(match,1);
                }
            }
        }
        if (!match || !LKKEmojiRenderable(emoji)) continue;
        BOOL preferredTone = preferred && [emoji containsString:preferred];
        [matches addObject:@{@"row":row, @"match":@(match), @"tone":@(preferredTone),
                             @"count":[usage objectForKey:@"count"] ?: @0,
                             @"last":[usage objectForKey:@"last"] ?: @0}];
    }
    [matches sortUsingComparator:^NSComparisonResult(NSDictionary *a, NSDictionary *b) {
        if (favorite) return [@([favorites indexOfObject:a[@"row"][@"emoji"]]) compare:@([favorites indexOfObject:b[@"row"][@"emoji"]])];
        if (frequent) {
            NSComparisonResult order = [b[@"count"] compare:a[@"count"]];
            if(order != NSOrderedSame) return order;
        }
        if (recent || frequent) {
            NSComparisonResult order = [[b objectForKey:@"last"] compare:[a objectForKey:@"last"]];
            if (order != NSOrderedSame) return order;
        }
        NSInteger arank = [[a objectForKey:@"match"] integerValue]*5 + MIN(50,[[a objectForKey:@"count"] integerValue]) + ([[a objectForKey:@"tone"] boolValue] ? 60 : 0);
        NSInteger brank = [[b objectForKey:@"match"] integerValue]*5 + MIN(50,[[b objectForKey:@"count"] integerValue]) + ([[b objectForKey:@"tone"] boolValue] ? 60 : 0);
        NSComparisonResult order = [@(brank) compare:@(arank)];
        if (order == NSOrderedSame) order = [[b objectForKey:@"last"] compare:[a objectForKey:@"last"]];
        // Sort is stable across equal scores using Unicode text as a final key.
        if (order == NSOrderedSame) order = [[[a objectForKey:@"row"] objectForKey:@"emoji"] compare:[[b objectForKey:@"row"] objectForKey:@"emoji"]];
        return order;
    }];
    NSMutableArray *result = [NSMutableArray array];
    NSUInteger limit = exact ? 8 : ((recent || frequent) ? 50 : 4500);
    for (NSDictionary *match in matches) {
        if (result.count >= limit) break;
        [result addObject:[match objectForKey:@"row"]];
    }
    return result;
}
static NSArray *LKKEmojiSearchRowsWithTone(NSArray *catalog, NSString *query, BOOL exact, NSString *group, NSDictionary *history, NSInteger tone) {
    return LKKEmojiSearchRowsWithFavorites(catalog,query,exact,group,history,tone,@[]);
}
static NSArray *LKKEmojiSearchRows(NSArray *catalog, NSString *query, BOOL exact, NSString *group, NSDictionary *history) {
    return LKKEmojiSearchRowsWithTone(catalog,query,exact,group,history,0);
}
static NSArray *LKKEmojiSearch(NSString *query, BOOL exact, NSString *group) {
    NSArray *favorites=[group isEqualToString:@"Favorites"]?LKKEmojiFavorites():@[];
    return LKKEmojiSearchRowsWithFavorites(LKKEmojiCatalog(),query,exact,group,LKKEmojiHistory(),[LKKFeatureValue(@"EmojiSkinTone",@0) integerValue],favorites);
}
#endif
