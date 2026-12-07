// SPDX-License-Identifier: BSD-3-Clause
#import "../Loaders/OSX-IMK/LKKLocalTools.h"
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
        puts("PASS: local calculator, unit conversion, currency validation, Unicode, phrase variables and theme contrast");
        return 0;
    }
}
