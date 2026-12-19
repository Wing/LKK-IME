/*
Copyright (c) 2012, Yahoo! Inc.  All rights reserved.
Copyrights licensed under the New BSD License. See the accompanying LICENSE
file for terms.
*/
// [AUTO_HEADER]

#import "TakaoUpdate.h"
#import "TakaoHelper.h"
#import "../../Loaders/OSX-IMK/LKKUpdateManifest.h"
#import <CommonCrypto/CommonDigest.h>

// The certificate owner is not configured until the official app is signed.
// Fail closed for development builds; compare the trusted package signer
// with the TeamIdentifier of the running, signed Preferences helper.
static NSString *LKKToolOutput(NSString *path, NSArray *arguments)
{
    NSTask *task = [[[NSTask alloc] init] autorelease];
    NSPipe *pipe = [NSPipe pipe];
    [task setLaunchPath:path];
    [task setArguments:arguments];
    [task setEnvironment:@{@"PATH": @"/usr/bin:/bin:/usr/sbin:/sbin", @"LC_ALL": @"C"}];
    [task setStandardOutput:pipe];
    [task setStandardError:pipe];
    @try {
        [task launch];
        NSData *data = [[pipe fileHandleForReading] readDataToEndOfFile];
        [task waitUntilExit];
        if ([task terminationStatus] == 0)
            return [[[NSString alloc] initWithData:data encoding:NSUTF8StringEncoding] autorelease];
    } @catch (NSException *exception) {}
    return nil;
}

static BOOL LKKPackageHasSameTeam(NSURL *package)
{
    NSString *identity = LKKToolOutput(@"/usr/bin/codesign", @[@"-dv", @"--verbose=4", [[NSBundle mainBundle] bundlePath]]);
    NSRegularExpression *teamPattern = [NSRegularExpression regularExpressionWithPattern:@"(?m)^TeamIdentifier=([A-Z0-9]{10})$" options:0 error:NULL];
    NSTextCheckingResult *match = identity ? [teamPattern firstMatchInString:identity options:0 range:NSMakeRange(0, [identity length])] : nil;
    if (!match) return NO;
    NSString *team = [identity substringWithRange:[match rangeAtIndex:1]];
    NSString *signature = LKKToolOutput(@"/usr/sbin/pkgutil", @[@"--check-signature", [package path]]);
    if (!signature) return NO;
    NSString *pattern = [NSString stringWithFormat:@"(?m)^\\s*1\\. Developer ID Installer: [^\\r\\n]+ \\(%@\\)\\s*$", team];
    NSRegularExpression *signerPattern = [NSRegularExpression regularExpressionWithPattern:pattern options:0 error:NULL];
    return [signerPattern firstMatchInString:signature options:0 range:NSMakeRange(0, [signature length])] != nil;
}

@implementation TakaoUpdate

- (NSString *)currentVersion
{
    NSString *path = [[[[NSBundle mainBundle] bundlePath] stringByDeletingLastPathComponent] stringByDeletingLastPathComponent];
    path = [path stringByDeletingLastPathComponent];
    return [[NSBundle bundleWithPath:path] objectForInfoDictionaryKey:@"CFBundleShortVersionString"] ?: @"0.1.0";
}

- (void)refreshManifest:(NSDictionary *)manifest
{
    if (_manifest != manifest) {
        [_manifest release];
        _manifest = [manifest retain];
    }
    NSString *latest = [_manifest objectForKey:@"version"];
    NSString *current = [self currentVersion];
    NSString *origin = [[NSBundle mainBundle] objectForInfoDictionaryKey:@"LKKDistribution"];
    NSString *kind = [origin isEqual:@"beta"] ? LFLSTR(@"Beta build") :
        ([origin isEqual:@"stable"] ? LFLSTR(@"Stable build") : LFLSTR(@"Local build"));
    NSString *stable = LKKUseBetaUpdates() ? _manifest[@"stableVersion"] : latest;
    if ([origin isEqual:@"beta"] && [stable isEqual:current]) kind = LFLSTR(@"Promoted to Stable");
    _currentVersionTextField.stringValue = [NSString stringWithFormat:@"%@   ·   %@", current, kind];
    NSString *feed = [_manifest[@"preview"] boolValue] ? LFLSTR(@"Beta") : LFLSTR(@"Stable");
    _latestVersionTextField.stringValue = latest ? [NSString stringWithFormat:@"%@   ·   %@", latest, feed] : @"—";
    if (!_downloading) _downloadStatus.stringValue = LFLSTR(LKKUpdateMessage(current, latest, LKKUseBetaUpdates()));
    NSDate *checked = [_manifest objectForKey:@"checked"];
    NSDateFormatter *formatter = [[[NSDateFormatter alloc] init] autorelease];
    [formatter setDateStyle:NSDateFormatterMediumStyle];
    [formatter setTimeStyle:NSDateFormatterShortStyle];
    [_latestCheckTextField setStringValue:checked ? [formatter stringFromDate:checked] : @"—"];
    BOOL available = LKKValidVersion(latest) && [latest compare:current options:NSNumericSearch] == NSOrderedDescending;
    [_downloadButton setHidden:(!available && !_downloading)];
    [_downloadButton setEnabled:available && !_downloading && !_checking];
}

- (void)refreshCachedManifest:(NSNotification *)notification
{
    if (_checking || _downloading) return;
    BOOL beta = LKKUseBetaUpdates();
    NSDictionary *cached = [NSDictionary dictionaryWithContentsOfFile:LKKUpdateCachePath(beta)];
    if (beta && !cached[@"stableVersion"]) cached = nil;
    if (!LKKValidVersion(cached[@"version"]) || ![cached[@"checked"] isKindOfClass:[NSDate class]]) cached = nil;
    [self refreshManifest:cached];
}

- (void)changeChannel:(NSPopUpButton *)sender
{
    CFStringRef channel = sender.indexOfSelectedItem == 1 ? CFSTR("beta") : CFSTR("stable");
    CFPreferencesSetAppValue(CFSTR("UpdateChannel"), channel, LKKChannelDomain);
    CFPreferencesAppSynchronize(LKKChannelDomain);
    [sender selectItemAtIndex:LKKUseBetaUpdates() ? 1 : 0];
    [_downloadStatus setStringValue:@""];
    [self refreshCachedManifest:nil];
    [self checkUpdateNow:sender];
}

- (void)awakeFromNib
{
    NSView *view = [_checkProgressIndicator superview];
    for (NSView *child in [view subviews]) {
        if ([child isKindOfClass:[NSButton class]] && [(NSButton *)child action] == @selector(checkUpdateNow:)) {
            _checkButton = (NSButton *)child;
            break;
        }
    }
    // Leave a separate footer for progress and multi-line status text.
    view.autoresizesSubviews = NO;
    [view setFrameSize:NSMakeSize(480, 314)];
    for (NSView *child in view.subviews) {
        if ([child isKindOfClass:[NSBox class]]) {
            child.frame = NSMakeRect(20, 99, 440, 105);
        } else if ([child isKindOfClass:[NSTextField class]]) {
            child.hidden = YES;
        } else if ([child isKindOfClass:[NSButton class]] && child != _checkButton) {
            child.frame = NSMakeRect(157, 218, 302, 22);
        }
    }
    NSTextField *label = [NSTextField labelWithString:LFLSTR(@"Update channel")];
    label.frame = NSMakeRect(22, 265, 130, 20);
    [view addSubview:label];
    _channelPicker = [[[NSPopUpButton alloc] initWithFrame:NSMakeRect(154, 260, 308, 28) pullsDown:NO] autorelease];
    [_channelPicker addItemsWithTitles:@[LFLSTR(@"Stable"), LFLSTR(@"Beta")]];
    [_channelPicker selectItemAtIndex:LKKUseBetaUpdates() ? 1 : 0];
    _channelPicker.target = self;
    _channelPicker.action = @selector(changeChannel:);
    [view addSubview:_channelPicker];
    for (NSTextField *field in @[_currentVersionTextField, _latestVersionTextField, _latestCheckTextField]) {
        NSRect frame = field.frame;
        frame.size.width = NSWidth(field.superview.bounds) - NSMinX(frame) - 12;
        field.frame = frame;
    }
    _checkButton.frame = NSMakeRect(340, 20, 124, 32);
    [_checkProgressIndicator setFrameOrigin:NSMakePoint(315, 28)];
    _downloadButton = [[[NSButton alloc] initWithFrame:NSMakeRect(184, 20, 128, 32)] autorelease];
    [_downloadButton setBezelStyle:NSBezelStyleRounded];
    [_downloadButton setTitle:LFLSTR(@"Download Update")];
    [_downloadButton setTarget:self];
    [_downloadButton setAction:@selector(downloadUpdate:)];
    [view addSubview:_downloadButton];
    _downloadStatus = [NSTextField wrappingLabelWithString:@""];
    _downloadStatus.frame = NSMakeRect(24, 53, 432, 36);
    _downloadStatus.font = [NSFont systemFontOfSize:12];
    _downloadStatus.textColor = [NSColor secondaryLabelColor];
    [view addSubview:_downloadStatus];
    [_checkProgressIndicator setHidden:YES];
    [self refreshCachedManifest:nil];
    [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(refreshCachedManifest:) name:NSApplicationDidBecomeActiveNotification object:nil];
}

- (void)dealloc
{
    [[NSNotificationCenter defaultCenter] removeObserver:self];
    [_manifest release];
    [_downloadSession invalidateAndCancel];
    [_downloadSession release];
    [super dealloc];
}

- (IBAction)checkUpdateNow:(id)sender
{
    if (_checking || _downloading) return;
    _checking = YES;
    _downloadStatus.stringValue = LFLSTR(@"Checking for updates…");
    [_channelPicker setEnabled:NO];
    [_checkButton setEnabled:NO];
    [_downloadButton setEnabled:NO];
    [_downloadButton setHidden:YES];
    [_checkProgressIndicator setHidden:NO];
    [_checkProgressIndicator startAnimation:self];
    LKKFetchUpdateManifest(^(NSDictionary *manifest) {
        dispatch_async(dispatch_get_main_queue(), ^{
            _checking = NO;
            [_checkProgressIndicator stopAnimation:self];
            [_checkProgressIndicator setHidden:YES];
            [_channelPicker setEnabled:YES];
            [_checkButton setEnabled:YES];
            if (manifest) {
                [self refreshManifest:manifest];

            } else {
                [self refreshManifest:nil];
                [_downloadStatus setStringValue:LFLSTR(@"Unable to check for update via the Internet.")];
            }
        });
    });
}

- (void)downloadFailed
{
    dispatch_async(dispatch_get_main_queue(), ^{
        if (!_downloading) return;
        _downloading = NO;
        [_channelPicker setEnabled:YES];
        [_checkButton setEnabled:YES];
        [self refreshManifest:_manifest];
        [_downloadStatus setStringValue:LFLSTR(@"Download failed; opening release page.")];
        [[NSWorkspace sharedWorkspace] openURL:LKKReleasePage()];
    });
}

- (IBAction)downloadUpdate:(id)sender
{
    if (_downloading || _checking) return;
    if ([_manifest[@"version"] compare:[self currentVersion] options:NSNumericSearch] != NSOrderedDescending) return;
    if ([_manifest[@"preview"] boolValue] && !LKKUseBetaUpdates()) return;
    NSURL *url = LKKPackageURL([_manifest objectForKey:@"version"]);
    if (!url) return;
    _downloading = YES;
    [_channelPicker setEnabled:NO];
    [_checkButton setEnabled:NO];
    [_downloadButton setEnabled:NO];
    [_downloadStatus setStringValue:LFLSTR(@"Downloading update...")];
    NSURLSessionConfiguration *configuration = [NSURLSessionConfiguration ephemeralSessionConfiguration];
    configuration.timeoutIntervalForResource = 600;
    [_downloadSession release];
    _downloadSession = [[NSURLSession sessionWithConfiguration:configuration delegate:self delegateQueue:nil] retain];
    [[_downloadSession downloadTaskWithURL:url] resume];
}

- (void)URLSession:(NSURLSession *)session downloadTask:(NSURLSessionDownloadTask *)task didWriteData:(int64_t)bytes totalBytesWritten:(int64_t)written totalBytesExpectedToWrite:(int64_t)expected
{
    if (written > 128 * 1024 * 1024) { [task cancel]; return; }
    dispatch_async(dispatch_get_main_queue(), ^{
        if (_downloading && expected > 0)
            [_downloadStatus setStringValue:[NSString stringWithFormat:@"%@ %.0f%%", LFLSTR(@"Downloading update..."), 100.0 * written / expected]];
    });
}

- (void)URLSession:(NSURLSession *)session downloadTask:(NSURLSessionDownloadTask *)task didFinishDownloadingToURL:(NSURL *)location
{
    NSHTTPURLResponse *response = (NSHTTPURLResponse *)[task response];
    NSData *data = [NSData dataWithContentsOfURL:location options:NSDataReadingMappedIfSafe error:NULL];
    if (![response isKindOfClass:[NSHTTPURLResponse class]] || [response statusCode] != 200 || ![[[response URL] scheme] isEqualToString:@"https"] || !data || [data length] > 128 * 1024 * 1024) { [self downloadFailed]; return; }
    unsigned char digest[CC_SHA256_DIGEST_LENGTH];
    CC_SHA256([data bytes], (CC_LONG)[data length], digest);
    NSMutableString *hash = [NSMutableString string];
    for (NSUInteger index = 0; index < CC_SHA256_DIGEST_LENGTH; ++index) [hash appendFormat:@"%02x", digest[index]];
    if (![hash isEqualToString:[_manifest objectForKey:@"sha256"]]) { [self downloadFailed]; return; }
    NSURL *downloads = [[[NSFileManager defaultManager] URLsForDirectory:NSDownloadsDirectory inDomains:NSUserDomainMask] firstObject];
    if (!downloads) { [self downloadFailed]; return; }
    NSString *name = [NSString stringWithFormat:@"LKK-IME-%@-%@.pkg", [_manifest objectForKey:@"version"], [[NSUUID UUID] UUIDString]];
    NSURL *destination = [downloads URLByAppendingPathComponent:name];
    if (![[NSFileManager defaultManager] moveItemAtURL:location toURL:destination error:NULL]) { [self downloadFailed]; return; }
    // Never automatically launch a package that fails the system trust assessment.
    NSTask *assessment = [[[NSTask alloc] init] autorelease];
    [assessment setLaunchPath:@"/usr/sbin/spctl"];
    [assessment setArguments:@[@"--assess", @"--type", @"install", [destination path]]];
    [assessment setStandardOutput:[NSFileHandle fileHandleWithNullDevice]];
    [assessment setStandardError:[NSFileHandle fileHandleWithNullDevice]];
    BOOL trusted = NO;
    @try { [assessment launch]; [assessment waitUntilExit]; trusted = [assessment terminationStatus] == 0 && LKKPackageHasSameTeam(destination); } @catch (NSException *exception) {}
    dispatch_async(dispatch_get_main_queue(), ^{
        _downloading = NO;
        [_channelPicker setEnabled:YES];
        [_checkButton setEnabled:YES];
        [self refreshManifest:_manifest];
        if (trusted) {
            [_downloadStatus setStringValue:LFLSTR(@"Download complete")];
            [[NSWorkspace sharedWorkspace] openURL:destination];
        } else {
            [_downloadStatus setStringValue:LFLSTR(@"Installer is not trusted by macOS; opening release page.")];
            [[NSWorkspace sharedWorkspace] openURL:LKKReleasePage()];
        }
    });
}

- (void)URLSession:(NSURLSession *)session task:(NSURLSessionTask *)task didCompleteWithError:(NSError *)error
{
    if (error) [self downloadFailed];
    [session finishTasksAndInvalidate];
}
@end
