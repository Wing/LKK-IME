// SPDX-License-Identifier: BSD-3-Clause
#ifndef LKK_UNINSTALL_H
#define LKK_UNINSTALL_H
#import <Cocoa/Cocoa.h>
#import <Carbon/Carbon.h>
#include <sys/stat.h>
#include <errno.h>

// Explicit allowlist. User dictionaries, settings, learning, statistics and
// backups are intentionally never included, even when they live in a LKK path.
static NSArray *LKKUninstallCachePaths(NSString *library) {
    NSMutableArray *paths=[NSMutableArray array];
    NSArray *identifiers=@[@"io.github.wing.inputmethod.LKK",@"io.github.wing.lkkime",@"io.github.wing.lkkime.Preferences",@"io.github.wing.lkkime.PhraseEditor"];
    for(NSString *identifier in identifiers) {
        [paths addObject:[library stringByAppendingPathComponent:[@"Caches" stringByAppendingPathComponent:identifier]]];
        [paths addObject:[library stringByAppendingPathComponent:[@"Saved Application State" stringByAppendingPathComponent:[identifier stringByAppendingString:@".savedState"]]]];
    }
    [paths addObject:[library stringByAppendingPathComponent:@"Preferences/io.github.wing.lkkime.UpdateCheck.plist"]];
    [paths addObject:[library stringByAppendingPathComponent:@"Preferences/io.github.wing.lkkime.BetaUpdateCheck.plist"]];
    return paths;
}

static BOOL LKKUninstallPathHasNoLinks(NSString *path) {
    NSString *part=@"/";
    if(![path hasPrefix:@"/"] || [path isEqual:@"/"])return NO;
    NSArray *components=[path componentsSeparatedByString:@"/"];
    for(NSUInteger i=1;i<components.count;i++) {
        NSString *component=components[i];
        if(!component.length || [component isEqual:@"."] || [component isEqual:@".."])return NO;
        part=[part stringByAppendingPathComponent:component];
        struct stat st;
        if(lstat([part fileSystemRepresentation],&st)==0){if(S_ISLNK(st.st_mode))return NO;}
        else if(errno!=ENOENT)return NO;
    }
    return YES;
}

static NSArray *LKKUninstallCleanCaches(NSString *library) {
    NSFileManager *fm=[NSFileManager defaultManager];
    NSMutableArray *failed=[NSMutableArray array];
    for(NSString *path in LKKUninstallCachePaths(library)) {
        if(!LKKUninstallPathHasNoLinks(path)){[failed addObject:[path lastPathComponent]];continue;}
        if([fm fileExistsAtPath:path] && ![fm removeItemAtPath:path error:NULL])[failed addObject:[path lastPathComponent]];
    }
    return failed;
}

static NSString *const LKKSystemInstall=@"/Library/Input Methods/LKK.app";
static NSString *const LKKInputSourceID=@"io.github.wing.inputmethod.LKK";

static TISInputSourceRef LKKUninstallCopySource(NSString *identifier) {
    CFArrayRef sources=TISCreateInputSourceList((CFDictionaryRef)@{(NSString *)kTISPropertyInputSourceID:identifier},false);
    TISInputSourceRef source=(sources && CFArrayGetCount(sources))?(TISInputSourceRef)CFRetain(CFArrayGetValueAtIndex(sources,0)):NULL;
    if(sources)CFRelease(sources);
    return source;
}

static BOOL LKKUninstallSourceSelected(void) {
    TISInputSourceRef current=TISCopyCurrentKeyboardInputSource();
    CFStringRef value=current?(CFStringRef)TISGetInputSourceProperty(current,kTISPropertyInputSourceID):NULL;
    BOOL selected=value&&CFEqual(value,(CFStringRef)LKKInputSourceID);
    if(current)CFRelease(current);
    return selected;
}

static BOOL LKKUninstallStopInputMethod(void) {
    NSArray *apps=[NSRunningApplication runningApplicationsWithBundleIdentifier:LKKInputSourceID];
    for(NSRunningApplication *app in apps)if(![app.bundleURL.path isEqualToString:LKKSystemInstall])return NO;
    for(NSRunningApplication *app in apps)if(!app.terminated && ![app terminate])return NO;
    NSDate *deadline=[NSDate dateWithTimeIntervalSinceNow:3];
    while([deadline timeIntervalSinceNow]>0) {
        BOOL running=NO;for(NSRunningApplication *app in apps)if(!app.terminated){running=YES;break;}
        if(!running)return YES;
        [[NSRunLoop currentRunLoop] runUntilDate:[NSDate dateWithTimeIntervalSinceNow:.1]];
    }
    return NO;
}

// The elevated operation accepts no file path or user input. Verify the exact
// installed bundle identity and signature, refuse symlinked ancestors, and
// refuse removal while another input-method/phrase-editor process is running.
static NSString *LKKUninstallSystemCommand(void) {
    return [NSString stringWithFormat:@"set -eu; app='/Library/Input Methods/LKK.app'; caller=%d; "
    "test ! -L /Library; test ! -L '/Library/Input Methods'; test ! -L \"$app\"; "
    "test -d \"$app/Contents\"; test ! -L \"$app/Contents\"; test ! -L \"$app/Contents/Info.plist\"; "
    "test \"$(/usr/libexec/PlistBuddy -c 'Print :CFBundleIdentifier' \"$app/Contents/Info.plist\")\" = 'io.github.wing.inputmethod.LKK'; "
    "/usr/bin/codesign --verify --deep --strict \"$app\"; "
    "if /usr/bin/pgrep -f '^/Library/Input Methods/LKK.app/Contents/MacOS/LKK([[:space:]]|$)' >/dev/null || /usr/bin/pgrep -f '^/Library/Input Methods/LKK.app/Contents/SharedSupport/PhraseEditor.app/Contents/MacOS/PhraseEditor([[:space:]]|$)' >/dev/null; then exit 3; fi; "
    "for pid in $(/usr/bin/pgrep -f '^/Library/Input Methods/LKK.app/Contents/SharedSupport/Preferences.app/Contents/MacOS/Preferences([[:space:]]|$)' || true); do test \"$pid\" = \"$caller\" || exit 3; done; "
    "/bin/rm -rf -- \"$app\"; test ! -e \"$app\"; "
    "if /usr/sbin/pkgutil --pkg-info io.github.wing.lkkime.pkg >/dev/null 2>&1; then /usr/sbin/pkgutil --forget io.github.wing.lkkime.pkg; fi", [NSProcessInfo processInfo].processIdentifier];
}

static BOOL LKKUninstallRemoveSystemBundle(void) {
    NSTask *task=[[[NSTask alloc] init] autorelease];
    task.executableURL=[NSURL fileURLWithPath:@"/usr/bin/osascript"];
    task.arguments=@[@"-e",@"on run argv",@"do shell script (item 1 of argv) with administrator privileges",@"end run",LKKUninstallSystemCommand()];
    NSPipe *output=[NSPipe pipe];task.standardOutput=output;task.standardError=output;
    NSError *error=nil;
    if(![task launchAndReturnError:&error])return NO;
    (void)[[output fileHandleForReading] readDataToEndOfFile];
    [task waitUntilExit];
    return task.terminationStatus==0;
}
#endif
