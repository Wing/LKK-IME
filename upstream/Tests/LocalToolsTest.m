// SPDX-License-Identifier: BSD-3-Clause
#import "../Loaders/OSX-IMK/LKKLocalTools.h"
#import "../Loaders/OSX-IMK/LKKPairedText.h"

static BOOL testPairedSegments(void) {
    for (NSString *pair in @[@"（）", @"［］", @"｛｝", @"「」"]) {
        NSString *left = [pair substringToIndex:1];
        NSString *right = [pair substringFromIndex:1];
        NSString *open = [left retain];
        NSMutableString *output = [NSMutableString string];
        for (int i = 0; i < 16; ++i) {
            [output appendString:LKKPairedSegment(&open, right, @"你好", YES)];
            if (!open || open.length || [output containsString:right]) return NO;
        }
        [output appendString:LKKPairedSegment(&open, right, @"世界", NO)];
        [open release];
        NSString *body = [@"" stringByPaddingToLength:32 withString:@"你好" startingAtIndex:0];
        if (![output isEqual:[NSString stringWithFormat:@"%@%@世界%@", left, body, right]]) return NO;
    }
    return YES;
}

int main(void) {
    @autoreleasepool {
        if(![LKKCalculate(@"128*1.05") isEqual:@"134.4"]||![LKKCalculate(@"-(2+3)*4") isEqual:@"-20"]||LKKCalculate(@"1/0")||LKKCalculate(@"1+abc")||LKKCalculate(@"1+")) return 1;
        if(![LKKConvertUnits(@"32 f c") isEqual:@"0 c"]||![LKKConvertUnits(@"1 km m") isEqual:@"1000 m"]||LKKConvertUnits(@"1 kg km")) return 2;
        if(![LKKUnicodeCharacter(@"U+1F49C") isEqual:@"💜"]||LKKUnicodeCharacter(@"D800")||LKKUnicodeCharacter(@"110000")) return 3;
        NSDictionary *rates=LKKParseRates([@"[{\"base\":\"TWD\",\"quote\":\"USD\",\"date\":\"2026-12-03\",\"rate\":0.03125},{\"base\":\"TWD\",\"quote\":\"JPY\",\"date\":\"2026-12-02\",\"rate\":5}]" dataUsingEncoding:NSUTF8StringEncoding]);
        if(![LKKCurrencyResult(@"100 USD TWD",rates) isEqual:@"3200.00 TWD"]||![LKKCurrencyResult(@"100 USD JPY",rates) isEqual:@"16000.00 JPY"]||LKKCurrencyResult(@"100 INVALID USD",rates)||![LKKCurrencyDate(@"100 USD JPY",rates) isEqual:@"2026-12-03 / 2026-12-02"]) return 4;
        if(!LKKValidatedTheme(@{@"Background":@"20162D",@"Foreground":@"FFFFFF",@"Accent":@"603A91"})||LKKValidatedTheme(@{@"Background":@"FFFFFF",@"Foreground":@"FFFFFF",@"Accent":@"FFFFFF"}))return 5;
        if(![LKKExpandPhrase(@"{date}",[NSDate date]) length]||[[LKKExpandPhrase(@"{date}",[NSDate date]) description] containsString:@"{"])return 6;
        if(LKKPhraseVariables().count!=11)return 7;
        for(NSArray *variable in LKKPhraseVariables())if([LKKExpandPhrase(variable[0],[NSDate date]) isEqual:variable[0]])return 8;
        if(LKKSearchQuickPhrases(@[@"會議日期：{tomorrow}",@"hello",@"其他"],@"HELLO",[NSDate date]).count!=1||LKKSearchQuickPhrases(@[@"會議日期：{tomorrow}"],@"會議",[NSDate date]).count!=1)return 9;
        for(NSDictionary *preset in LKKThemePresets())if(!LKKValidatedTheme(preset))return 10;
        NSDate *date = [NSDate dateWithTimeIntervalSince1970:1720000000];
        NSString *source = @"CLI 工具\n[開發 | cli] 命令列介面 CLI\n[開發 | pr] 送出 pull request {date}\n\\[普通 | 文字] 保留\n\\\\path";
        NSArray *entries = LKKQuickPhrasesFromEditor(source);
        if (entries.count != 5 || ![LKKQuickPhrasesForEditor(entries) isEqual:source]) return 11;
        if (![LKKSearchQuickPhrases(entries, @"CLI", date) isEqual:@[@"命令列介面 CLI", @"CLI 工具"]]) return 12;
        if (![LKKSearchQuickPhrases(entries, @"開發", date) isEqual:@[@"命令列介面 CLI", LKKExpandPhrase(@"送出 pull request {date}", date)]]) return 13;
        if (![LKKSearchQuickPhrases(entries, @"", date)[3] isEqual:@"[普通 | 文字] 保留"]) return 14;
        if (LKKQuickPhrasesFromEditor(@"[開發 | cli] ") || LKKValidQuickPhrase(@{@"Category":@"工作",@"Alias":@7,@"Text":@"測試"})) return 15;
        NSArray *legacy = @[@"一般文字", @"[開發 | cli] 字面文字", @"\\path"];
        if (![LKKQuickPhrasesFromEditor(LKKQuickPhrasesForEditor(legacy)) isEqual:legacy]) return 16;
        NSData *encoded = [NSPropertyListSerialization dataWithPropertyList:entries format:NSPropertyListBinaryFormat_v1_0 options:0 error:NULL];
        if (!encoded || ![[NSPropertyListSerialization propertyListWithData:encoded options:0 format:NULL error:NULL] isEqual:entries]) return 17;
        if (!testPairedSegments()) return 18;
        puts("PASS: four paired delimiters across repeated partial commits");
        puts("PASS: local calculator, unit conversion, currency validation, Unicode, phrase variables and theme contrast");
        return 0;
    }
}
