#import <Foundation/Foundation.h>
#import "../Loaders/OSX-IMK/LKKUpdateManifest.h"

int main(void)
{
    @autoreleasepool {
        NSString *hash = [@"a" stringByPaddingToLength:64 withString:@"a" startingAtIndex:0];
        NSData *valid = [NSJSONSerialization dataWithJSONObject:@{ @"version": @"0.1.2", @"sha256": hash } options:0 error:NULL];
        NSDictionary *manifest = LKKParseUpdateManifest(valid);
        if (![[manifest objectForKey:@"version"] isEqual:@"0.1.2"] || ![[manifest objectForKey:@"sha256"] isEqual:hash]) return 1;
        if (![[LKKPackageURL(@"0.1.2") absoluteString] isEqual:@"https://github.com/Wing/LKK-IME/releases/download/v0.1.2/LKK-IME-arm64.pkg"]) return 2;
        if (LKKPackageURL(@"../0.1.2") || LKKValidVersion(@"0.1.2\nmalformed") || LKKValidVersion(@"0.1.2\n")) return 3;
        if (LKKParseUpdateManifest([@"[]" dataUsingEncoding:NSUTF8StringEncoding])) return 4;
        if (LKKParseUpdateManifest([@"{\"version\":\"0.1.2\",\"sha256\":\"bad\"}" dataUsingEncoding:NSUTF8StringEncoding])) return 5;
        NSDictionary *newer = @{@"version":@"0.5.10"};
        NSDictionary *older = @{@"version":@"0.5.9"};
        if (LKKPreferredManifest(older, newer) != newer || LKKPreferredManifest(newer, older) != newer) return 6;
        NSDictionary *candidate = @{@"version":@"0.5.10", @"sha256":hash};
        if (LKKPreferredManifest(newer, nil) != newer || LKKPreferredManifest(candidate, candidate) != candidate) return 7;
        if (LKKPreferredManifest(candidate, @{@"version":@"0.5.10", @"sha256":@"different"})) return 10;
        if (![LKKUpdateMessage(@"0.5.10", @"0.5.9", NO) hasPrefix:@"Ahead of Stable"]) return 11;
        if (![LKKUpdateMessage(@"0.5.9", @"0.5.10", YES) isEqual:@"New version available"]) return 12;
        if (![LKKUpdateMessage(@"0.5.10", @"0.5.10", YES) hasPrefix:@"Already"]) return 13;
        if ([LKKUpdateCachePath(YES) isEqual:LKKUpdateCachePath(NO)]) return 8;
        if (![LKKManifestURL(YES).lastPathComponent isEqual:@"version-beta.json"] ||
            ![LKKManifestURL(NO).lastPathComponent isEqual:@"version.json"]) return 9;
        puts("PASS: Stable/Beta numeric ordering, stable tie and fallback, separate caches and endpoints");
        puts("PASS: update manifest validation and fixed release URL");
    }
    return 0;
}
