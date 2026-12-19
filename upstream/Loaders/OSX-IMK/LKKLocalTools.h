// SPDX-License-Identifier: BSD-3-Clause
#ifndef LKK_LOCAL_TOOLS_H
#define LKK_LOCAL_TOOLS_H
#import "LKKFeatureSettings.h"
#include <math.h>
#include <stdlib.h>
#include <ctype.h>

typedef struct { const char *p; BOOL valid; NSUInteger depth; } LKKArithmetic;
static double LKKExpression(LKKArithmetic *s);
static void LKKSkipSpace(LKKArithmetic *s) { while (isspace((unsigned char)*s->p)) s->p++; }
static double LKKFactor(LKKArithmetic *s) {
    LKKSkipSpace(s);
    if (++s->depth > 32) { s->valid=NO; return 0; }
    double value=0;
    if (*s->p=='+' || *s->p=='-') { char sign=*s->p++; value=LKKFactor(s); if(sign=='-') value=-value; }
    else if (*s->p=='(') { s->p++; value=LKKExpression(s); LKKSkipSpace(s); if(*s->p==')') s->p++; else s->valid=NO; }
    else { char *end=NULL; if (!isdigit((unsigned char)*s->p) && *s->p!='.') s->valid=NO; else { value=strtod(s->p,&end); if(end==s->p) s->valid=NO; else s->p=end; } }
    s->depth--; return value;
}
static double LKKTerm(LKKArithmetic *s) {
    double value=LKKFactor(s); LKKSkipSpace(s);
    while(s->valid && (*s->p=='*'||*s->p=='/')) { char op=*s->p++; double rhs=LKKFactor(s); if(op=='/'&&rhs==0) s->valid=NO; else value=op=='*'?value*rhs:value/rhs; LKKSkipSpace(s); }
    return value;
}
static double LKKExpression(LKKArithmetic *s) {
    double value=LKKTerm(s); LKKSkipSpace(s);
    while(s->valid && (*s->p=='+'||*s->p=='-')) { char op=*s->p++; double rhs=LKKTerm(s); value=op=='+'?value+rhs:value-rhs; LKKSkipSpace(s); }
    return value;
}
static NSString *LKKCalculate(NSString *input) {
    if (!input.length || input.length>256) return nil;
    NSCharacterSet *invalid=[[NSCharacterSet characterSetWithCharactersInString:@"0123456789.+-*/() \t"] invertedSet];
    if ([input rangeOfCharacterFromSet:invalid].location!=NSNotFound) return nil;
    LKKArithmetic state={[input UTF8String],YES,0}; double result=LKKExpression(&state);
    return state.valid && !*state.p && isfinite(result) ? [NSString stringWithFormat:@"%.12g",result] : nil;
}
static NSArray *LKKConversionParts(NSString *input) {
    if (input.length>128) return nil;
    NSArray *parts=[[input lowercaseString] componentsSeparatedByCharactersInSet:[NSCharacterSet whitespaceCharacterSet]];
    NSMutableArray *p=[NSMutableArray array]; for(NSString *x in parts) if(x.length) [p addObject:x];
    if (p.count==4 && [p[2] isEqual:@"to"]) [p removeObjectAtIndex:2];
    if(p.count!=3) return nil;
    NSScanner *scanner=[NSScanner scannerWithString:p[0]]; double amount=0;
    if(![scanner scanDouble:&amount] || !scanner.isAtEnd || !isfinite(amount)) return nil;
    return @[@(amount),p[1],p[2]];
}
static NSString *LKKConvertUnits(NSString *input) {
    NSArray *p=LKKConversionParts(input); if(!p) return nil;
    NSDictionary *units=@{@"mm":@[@"length",@0.001],@"cm":@[@"length",@0.01],@"m":@[@"length",@1],@"km":@[@"length",@1000],@"in":@[@"length",@0.0254],@"ft":@[@"length",@0.3048],@"yd":@[@"length",@0.9144],@"mi":@[@"length",@1609.344],@"g":@[@"mass",@0.001],@"kg":@[@"mass",@1],@"lb":@[@"mass",@0.45359237],@"oz":@[@"mass",@0.028349523125],@"ml":@[@"volume",@0.001],@"l":@[@"volume",@1],@"gal":@[@"volume",@3.785411784],@"s":@[@"time",@1],@"min":@[@"time",@60],@"h":@[@"time",@3600]};
    NSString *from=p[1], *to=p[2]; double amount=[p[0] doubleValue], result=0;
    NSArray *temperature=@[@"c",@"f",@"k"];
    if([temperature containsObject:from] && [temperature containsObject:to]) {
        double c=[from isEqual:@"f"]?(amount-32)*5/9:[from isEqual:@"k"]?amount-273.15:amount;
        if(c < -273.15) return nil;
        result=[to isEqual:@"f"]?c*9/5+32:[to isEqual:@"k"]?c+273.15:c;
    } else { NSArray *a=units[from],*b=units[to]; if(!a||!b||![a[0] isEqual:b[0]]) return nil; result=amount*[a[1] doubleValue]/[b[1] doubleValue]; }
    return isfinite(result)?[NSString stringWithFormat:@"%.10g %@",result,to]:nil;
}
static NSString *LKKUnicodeCharacter(NSString *input) {
    NSString *s=[[input stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]] uppercaseString];
    if([s hasPrefix:@"U+"]||[s hasPrefix:@"0X"]) s=[s substringFromIndex:2];
    if(!s.length||s.length>6||[s rangeOfCharacterFromSet:[[NSCharacterSet characterSetWithCharactersInString:@"0123456789ABCDEF"] invertedSet]].location!=NSNotFound) return nil;
    unsigned int value=0; if(![[NSScanner scannerWithString:s] scanHexInt:&value]||value<32||value>0x10ffff||(value>=0xd800&&value<=0xdfff)|| (value>=0x7f&&value<=0x9f)) return nil;
    uint32_t cp=CFSwapInt32HostToLittle(value); return [[[NSString alloc] initWithBytes:&cp length:4 encoding:NSUTF32LittleEndianStringEncoding] autorelease];
}
static NSArray *LKKPhraseVariables(void) { return @[@[@"{date}",@"日期",@"yyyy-MM-dd"],@[@"{time}",@"時間",@"HH:mm"],@[@"{datetime}",@"日期與時間",@"yyyy-MM-dd HH:mm"],@[@"{year}",@"年份",@"yyyy"],@[@"{month}",@"月份",@"MM"],@[@"{day}",@"日期數字",@"dd"],@[@"{weekday}",@"星期",@"EEEE"],@[@"{tomorrow}",@"明天",@"yyyy-MM-dd"],@[@"{yesterday}",@"昨天",@"yyyy-MM-dd"],@[@"{date_slash}",@"日期（斜線）",@"yyyy/MM/dd"],@[@"{date_zh}",@"中文日期",@"yyyy年M月d日"]]; }
static NSString *LKKExpandPhrase(NSString *phrase, NSDate *date) {
    if (![phrase containsString:@"{"]) return phrase;
    NSDateFormatter *formatter=[[[NSDateFormatter alloc] init] autorelease];
    formatter.locale=[[[NSLocale alloc] initWithLocaleIdentifier:@"en_US_POSIX"] autorelease];
    formatter.calendar=[[[NSCalendar alloc] initWithCalendarIdentifier:NSCalendarIdentifierGregorian] autorelease];
    for(NSArray *entry in LKKPhraseVariables()) {
        NSString *key=entry[0];
        if (![phrase containsString:key]) continue;
        NSDate *value=date;
        formatter.locale=[[[NSLocale alloc] initWithLocaleIdentifier:[key isEqual:@"{weekday}"]?@"zh_Hant_TW":@"en_US_POSIX"] autorelease];formatter.dateFormat=entry[2];
        if([key isEqual:@"{tomorrow}"]||[key isEqual:@"{yesterday}"])value=[formatter.calendar dateByAddingUnit:NSCalendarUnitDay value:[key isEqual:@"{tomorrow}"]?1:-1 toDate:date options:0];
        phrase=[phrase stringByReplacingOccurrencesOfString:key withString:[formatter stringFromDate:value]];
    }
    return phrase;
}
static BOOL LKKValidPhraseField(id value, NSUInteger limit) {
    return [value isKindOfClass:[NSString class]] && [value length] <= limit
        && [value rangeOfCharacterFromSet:[NSCharacterSet newlineCharacterSet]].location == NSNotFound
        && [value rangeOfString:@"\t"].location == NSNotFound;
}
static BOOL LKKValidQuickPhrase(id entry) {
    if ([entry isKindOfClass:[NSString class]]) return [entry length] <= 512;
    if (![entry isKindOfClass:[NSDictionary class]] || [entry count] != 3) return NO;
    return LKKValidPhraseField(entry[@"Text"], 512) && [entry[@"Text"] length]
        && LKKValidPhraseField(entry[@"Category"], 64) && LKKValidPhraseField(entry[@"Alias"], 64)
        && ([entry[@"Category"] length] || [entry[@"Alias"] length])
        && [entry[@"Category"] rangeOfCharacterFromSet:[NSCharacterSet characterSetWithCharactersInString:@"|]"]].location == NSNotFound
        && [entry[@"Alias"] rangeOfCharacterFromSet:[NSCharacterSet characterSetWithCharactersInString:@"|]"]].location == NSNotFound;
}
static NSString *LKKQuickPhraseText(id entry) {
    return [entry isKindOfClass:[NSDictionary class]] ? entry[@"Text"] : entry;
}
static NSArray *LKKQuickPhrasesFromEditor(NSString *source) {
    NSMutableArray *entries = [NSMutableArray array];
    NSCharacterSet *spaces = [NSCharacterSet whitespaceCharacterSet];
    for (NSString *line in [source componentsSeparatedByCharactersInSet:[NSCharacterSet newlineCharacterSet]]) {
        id entry = [line stringByTrimmingCharactersInSet:spaces];
        if ([entry hasPrefix:@"\\"]) {
            entry = [entry substringFromIndex:1];
        } else if ([entry hasPrefix:@"["]) {
            NSRange end = [entry rangeOfString:@"]"];
            if (end.location != NSNotFound && (NSMaxRange(end) == [entry length] || [entry characterAtIndex:NSMaxRange(end)] == ' ')) {
                NSArray *labels = [[entry substringWithRange:NSMakeRange(1, end.location - 1)] componentsSeparatedByString:@"|"];
                if (labels.count == 2) {
                    NSString *category = [labels[0] stringByTrimmingCharactersInSet:spaces];
                    NSString *alias = [labels[1] stringByTrimmingCharactersInSet:spaces];
                    NSString *body = [[entry substringFromIndex:NSMaxRange(end)] stringByTrimmingCharactersInSet:spaces];
                    entry = @{@"Category":category, @"Alias":alias, @"Text":body};
                }
            }
        }
        if (!LKKValidQuickPhrase(entry)) return nil;
        if ([LKKQuickPhraseText(entry) length] && ![entries containsObject:entry]) [entries addObject:entry];
        if (entries.count > 300) return nil;
    }
    return entries;
}
static NSString *LKKQuickPhrasesForEditor(NSArray *entries) {
    NSMutableArray *lines = [NSMutableArray array];
    for (id entry in entries) {
        if (!LKKValidQuickPhrase(entry)) continue;
        if ([entry isKindOfClass:[NSDictionary class]])
            [lines addObject:[NSString stringWithFormat:@"[%@ | %@] %@", entry[@"Category"], entry[@"Alias"], entry[@"Text"]]];
        else if ([entry hasPrefix:@"["] || [entry hasPrefix:@"\\"])
            [lines addObject:[@"\\" stringByAppendingString:entry]];
        else
            [lines addObject:entry];
    }
    return [lines componentsJoinedByString:@"\n"];
}
static NSArray *LKKSearchQuickPhrases(NSArray *phrases, NSString *query, NSDate *date) {
    query = [query stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]] ?: @"";
    if (query.length > 128) return @[];
    NSMutableOrderedSet *exact = [NSMutableOrderedSet orderedSet];
    NSMutableOrderedSet *matches = [NSMutableOrderedSet orderedSet];
    for (id entry in phrases) {
        if (!LKKValidQuickPhrase(entry)) continue;
        NSString *body = LKKQuickPhraseText(entry);
        if (!body.length) continue;
        NSString *expanded = LKKExpandPhrase(body, date);
        BOOL tagged = [entry isKindOfClass:[NSDictionary class]];
        NSString *alias = tagged ? entry[@"Alias"] : @"";
        NSString *category = tagged ? entry[@"Category"] : @"";
        if (query.length && alias.length && [alias caseInsensitiveCompare:query] == NSOrderedSame) {
            [exact addObject:expanded];
        } else if (!query.length || [body rangeOfString:query options:NSCaseInsensitiveSearch].location != NSNotFound
                   || [expanded rangeOfString:query options:NSCaseInsensitiveSearch].location != NSNotFound
                   || [alias rangeOfString:query options:NSCaseInsensitiveSearch].location != NSNotFound
                   || [category rangeOfString:query options:NSCaseInsensitiveSearch].location != NSNotFound) {
            [matches addObject:expanded];
        }
    }
    [exact unionOrderedSet:matches];
    return [exact.array subarrayWithRange:NSMakeRange(0, MIN(exact.count, 300))];
}
// Only a fixed public rate table is downloaded. Amounts/queries are never transmitted.
static NSDictionary *LKKParseRates(NSData *data) {
    if(!data.length || data.length>1024*1024) return nil;
    id rows=[NSJSONSerialization JSONObjectWithData:data options:0 error:NULL]; if(![rows isKindOfClass:[NSArray class]]) return nil;
    NSMutableDictionary *rates=[NSMutableDictionary dictionary];
    for(id row in rows) {
        if(![row isKindOfClass:[NSDictionary class]]||![row[@"base"] isEqual:@"TWD"]) continue;
        NSString *code=row[@"quote"],*date=row[@"date"]; NSNumber *rate=row[@"rate"];
        if(![code isKindOfClass:[NSString class]]||code.length!=3||[code rangeOfCharacterFromSet:[[NSCharacterSet uppercaseLetterCharacterSet] invertedSet]].location!=NSNotFound||![date isKindOfClass:[NSString class]]||date.length!=10||![rate isKindOfClass:[NSNumber class]]||!isfinite(rate.doubleValue)||rate.doubleValue<=0) continue;
        rates[code]=@{@"rate":rate,@"date":date};
    }
    return rates[@"USD"] && rates[@"JPY"] ? rates : nil;
}
static NSString *LKKCurrencyResult(NSString *input, NSDictionary *rates) {
    NSArray *p=LKKConversionParts(input); if(!p) return nil;
    NSString *src=[p[1] uppercaseString],*dst=[p[2] uppercaseString];
    NSDictionary *a=[src isEqual:@"TWD"]?@{@"rate":@1}:rates[src],*b=[dst isEqual:@"TWD"]?@{@"rate":@1}:rates[dst];
    if(!a||!b) return nil; double ar=[a[@"rate"] doubleValue],br=[b[@"rate"] doubleValue];
    if(ar<=0||br<=0) return nil; double result=[p[0] doubleValue]/ar*br;
    return isfinite(result)?[NSString stringWithFormat:@"%.2f %@",result,dst]:nil;
}
static NSString *LKKCurrencyDate(NSString *input, NSDictionary *rates) {
    NSArray *p=LKKConversionParts(input); if(!p)return nil; NSMutableArray *dates=[NSMutableArray array];
    for(NSUInteger i=1;i<=2;i++){NSString *date=rates[[p[i] uppercaseString]][@"date"]; if(date.length&&![dates containsObject:date])[dates addObject:date];}
    return [dates componentsJoinedByString:@" / "];
}
#endif
