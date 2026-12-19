#ifndef LKK_UPDATE_MANIFEST_H
#define LKK_UPDATE_MANIFEST_H

#import <Foundation/Foundation.h>

static NSString *LKKUpdateSettingsPath(NSString *name)
{
    return [[NSHomeDirectory() stringByAppendingPathComponent:@"Library/Preferences"] stringByAppendingPathComponent:name];
}

static CFStringRef const LKKChannelDomain = CFSTR("io.github.wing.lkkime.features");

static BOOL LKKUseBetaUpdates(void)
{
    CFPreferencesAppSynchronize(LKKChannelDomain);
    id value = [(id)CFPreferencesCopyAppValue(CFSTR("UpdateChannel"), LKKChannelDomain) autorelease];
    return [value isEqual:@"beta"];
}

static NSURL *LKKManifestURL(BOOL beta)
{
    NSString *base = @"https://raw.githubusercontent.com/Wing/LKK-IME/main/";
    return [NSURL URLWithString:[base stringByAppendingString:beta ? @"version-beta.json" : @"version.json"]];
}

static NSString *LKKUpdateCachePath(BOOL beta)
{
    return LKKUpdateSettingsPath(beta ? @"io.github.wing.lkkime.BetaUpdateCheck.plist" : @"io.github.wing.lkkime.UpdateCheck.plist");
}

static BOOL LKKValidVersion(NSString *version)
{
    if (![version isKindOfClass:[NSString class]]) return NO;
    NSRange match = [version rangeOfString:@"^[0-9]{1,6}\\.[0-9]{1,6}\\.[0-9]{1,6}$" options:NSRegularExpressionSearch];
    return match.location == 0 && match.length == [version length];
}

static NSDictionary *LKKParseUpdateManifest(NSData *data)
{
    if (!data || [data length] > 16384) return nil;
    id json = [NSJSONSerialization JSONObjectWithData:data options:0 error:NULL];
    if (![json isKindOfClass:[NSDictionary class]]) return nil;
    NSString *version = [json objectForKey:@"version"];
    NSString *sha = [json objectForKey:@"sha256"];
    if (!LKKValidVersion(version) || ![sha isKindOfClass:[NSString class]] || [sha length] != 64 || [sha rangeOfString:@"^[a-fA-F0-9]{64}$" options:NSRegularExpressionSearch].location == NSNotFound) return nil;
    return @{ @"version": version, @"sha256": [sha lowercaseString], @"checked": [NSDate date] };
}

static NSURL *LKKReleasePage(void)
{
    return [NSURL URLWithString:@"https://github.com/Wing/LKK-IME/releases"];
}

static NSURL *LKKPackageURL(NSString *version)
{
    if (!LKKValidVersion(version)) return nil;
    return [NSURL URLWithString:[NSString stringWithFormat:@"https://github.com/Wing/LKK-IME/releases/download/v%@/LKK-IME-arm64.pkg", version]];
}

static BOOL LKKCheckOnLaunchEnabled(void)
{
    NSDictionary *settings = [NSDictionary dictionaryWithContentsOfFile:LKKUpdateSettingsPath(@"io.github.wing.lkkime.plist")];
    return [[settings objectForKey:@"ShouldCheckUpdateOnLaunch"] isEqual:@"true"];
}

static NSDictionary *LKKPreferredManifest(NSDictionary *stable, NSDictionary *preview)
{
    if (!stable) return preview;
    if (!preview) return stable;
    if ([preview[@"version"] isEqual:stable[@"version"]] &&
        ![preview[@"sha256"] isEqual:stable[@"sha256"]]) return nil;
    return [preview[@"version"] compare:stable[@"version"] options:NSNumericSearch] == NSOrderedDescending ? preview : stable;
}

static NSString *LKKUpdateMessage(NSString *current, NSString *latest, BOOL beta)
{
    if (!LKKValidVersion(latest)) return @"Check for updates to refresh this channel.";
    switch ([latest compare:current options:NSNumericSearch]) {
        case NSOrderedDescending: return @"New version available";
        case NSOrderedAscending: return beta ? @"Ahead of both channels. No downgrade." : @"Ahead of Stable. Waiting for a newer release.";
        default: return @"Already on this version.";
    }
}

static void LKKReadManifest(BOOL beta, void (^completion)(NSDictionary *, BOOL))
{
    NSURLSessionConfiguration *configuration = [NSURLSessionConfiguration ephemeralSessionConfiguration];
    configuration.timeoutIntervalForRequest = 20;
    configuration.timeoutIntervalForResource = 30;
    NSURLSession *session = [NSURLSession sessionWithConfiguration:configuration];
    NSURL *url = LKKManifestURL(beta);
    [[session dataTaskWithURL:url completionHandler:^(NSData *data, NSURLResponse *response, NSError *error) {
        NSDictionary *manifest = nil;
        if (!error && [response isKindOfClass:[NSHTTPURLResponse class]] && [(NSHTTPURLResponse *)response statusCode] == 200 && [[[response URL] scheme] isEqualToString:@"https"]) {
            manifest = LKKParseUpdateManifest(data);

        }
        BOOL missing = !error && [response isKindOfClass:[NSHTTPURLResponse class]]
            && [(NSHTTPURLResponse *)response statusCode] == 404;
        completion(manifest, missing);
        [session finishTasksAndInvalidate];
    }] resume];
}

static void LKKFetchUpdateManifest(void (^completion)(NSDictionary *))
{
    BOOL beta = LKKUseBetaUpdates();
    void (^finish)(NSDictionary *) = ^(NSDictionary *result) {
        if (result) [result writeToFile:LKKUpdateCachePath(beta) atomically:YES];
        if (completion) completion(result);
    };
    LKKReadManifest(NO, ^(NSDictionary *stable, BOOL missing) {
        if (!beta || !stable) {
            finish(stable);
            return;
        }
        LKKReadManifest(YES, ^(NSDictionary *preview, BOOL unpublished) {
            NSDictionary *chosen = LKKPreferredManifest(stable, preview);
            if (!chosen || (!preview && !unpublished)) {
                finish(nil);
                return;
            }
            NSMutableDictionary *result = [NSMutableDictionary dictionaryWithDictionary:chosen];
            result[@"preview"] = @(chosen == preview);
            result[@"stableVersion"] = stable[@"version"];
            finish(result);
        });
    });
}
#endif
