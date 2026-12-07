// SPDX-License-Identifier: BSD-3-Clause
#import <Cocoa/Cocoa.h>
#import "../Loaders/OSX-IMK/LKKEmojiCatalog.h"
int main(int argc, const char *argv[]) {
    @autoreleasepool {
        if (argc != 2) return 1;
        NSData *data = [NSData dataWithContentsOfFile:[NSString stringWithUTF8String:argv[1]]];
        NSArray *catalog = [NSJSONSerialization JSONObjectWithData:data options:0 error:NULL];
        if (catalog.count < 3000 || !LKKEmojiRenderable(@"❤️") || !LKKEmojiRenderable(@"💜")) return 2;
        NSArray *hearts = LKKEmojiSearchRows(catalog,@"愛心",YES,nil,@{});
        if (hearts.count == 0) return 3;
        NSArray *learned = LKKEmojiSearchRows(catalog,@"愛心",YES,nil,@{@"💜":@{@"count":@20,@"last":@10}});
        if (![[[learned firstObject] objectForKey:@"emoji"] isEqualToString:@"💜"]) return 4;
        NSArray *birthday = LKKEmojiSearchRows(catalog,@"生日",NO,nil,@{});
        if (!birthday.count) return 5;
        NSArray *recent = LKKEmojiSearchRows(catalog,@"",NO,@"Recent",@{@"💜":@{@"count":@1,@"last":@1}});
        if (recent.count != 1 || ![[[recent firstObject] objectForKey:@"emoji"] isEqualToString:@"💜"]) return 6;
        NSArray *animals = LKKEmojiSearchRows(catalog,@"",NO,@"Animals & Nature",@{});
        if (animals.count < 20) return 7;
        // Plain characters and unsupported scalars must not be emitted as Emoji.
        unichar invalid = 0xffff;
        if (LKKEmojiRenderable(@"abcdef") || LKKEmojiRenderable([NSString stringWithCharacters:&invalid length:1])) return 8;
        NSArray *tone = LKKEmojiSearchRowsWithTone(catalog,@"讚",YES,nil,@{},1);
        if (tone.count == 0 || ![[[tone firstObject] objectForKey:@"emoji"] containsString:@"🏻"]) return 9;
        NSDictionary *history=@{@"💜":@{@"count":@20,@"last":@1},@"❤️":@{@"count":@1,@"last":@10}};
        NSArray *frequent=LKKEmojiSearchRows(catalog,@"",NO,@"Frequent",history);
        if(frequent.count!=2 || ![frequent[0][@"emoji"] isEqual:@"💜"])return 10;
        recent=LKKEmojiSearchRows(catalog,@"",NO,@"Recent",history);
        if(![recent[0][@"emoji"] isEqual:@"❤️"])return 11;
        NSArray *favorites=LKKEmojiUpdatedFavorites(@[],@"💜");
        favorites=LKKEmojiUpdatedFavorites(favorites,@"❤️");
        NSArray *favoritesRows=LKKEmojiSearchRowsWithFavorites(catalog,@"",NO,@"Favorites",@{},0,favorites);
        if(favoritesRows.count!=2 || ![favoritesRows[0][@"emoji"] isEqual:@"❤️"])return 12;
        if([LKKEmojiUpdatedFavorites(favorites,@"💜") containsObject:@"💜"] || [LKKEmojiUpdatedFavorites(@[],@"text") count])return 13;
        if(LKKEmojiSearchRowsWithFavorites(catalog,@"",NO,@"Favorites",@{},0,@[]).count)return 14;
        CFAbsoluteTime start=CFAbsoluteTimeGetCurrent();
        NSArray *rendered=LKKEmojiSearchRows(catalog,@"",NO,nil,@{});
        NSUInteger newCount=0, newRenderable=0;
        for(NSDictionary *row in catalog)if([row[@"version"] isEqualToString:@"18.0"]){newCount++;if(LKKEmojiRenderable(row[@"emoji"]))newRenderable++;}
        printf("METRIC: system-renderable %lu/%lu; Emoji 18.0 additions renderable %lu/%lu; full scan %.2f ms\n",(unsigned long)rendered.count,(unsigned long)catalog.count,(unsigned long)newRenderable,(unsigned long)newCount,(CFAbsoluteTimeGetCurrent()-start)*1000);
        NSMutableArray *timings=[NSMutableArray array];
        for(int i=0;i<50;i++){@autoreleasepool{start=CFAbsoluteTimeGetCurrent();if(!LKKEmojiSearchRows(catalog,@"愛心",YES,nil,@{}).count)return 15;[timings addObject:@((CFAbsoluteTimeGetCurrent()-start)*1000)];}}
        [timings sortUsingSelector:@selector(compare:)];
        printf("METRIC: warm exact Emoji lookup p50 %.2f ms, p95 %.2f ms (50 synthetic runs)\n",[timings[24] doubleValue],[timings[47] doubleValue]);
        printf("PASS: Emoji catalog, supported-sequence shaping, Chinese aliases, categories, and local ranking\n");
        return 0;
    }
}
