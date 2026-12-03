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
        printf("PASS: Emoji catalog, supported-sequence shaping, Chinese aliases, categories, and local ranking\n");
        return 0;
    }
}
