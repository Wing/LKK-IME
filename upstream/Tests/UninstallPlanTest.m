// SPDX-License-Identifier: BSD-3-Clause
#import <Cocoa/Cocoa.h>
#import "../PreferenceApplications/OSX/LKKUninstall.h"

int main(void) {
    @autoreleasepool {
        char path[]="/private/tmp/lkk-uninstall-test.XXXXXX";
        char *root=mkdtemp(path);if(!root)return 1;
        NSString *fixture=[NSString stringWithUTF8String:root];
        NSString *library=[fixture stringByAppendingPathComponent:@"Library"];
        NSFileManager *fm=[NSFileManager defaultManager];
        NSArray *preserved=@[@"Application Support/LKK-IME/SmartMandarinUserData.db",@"Application Support/LKK-IME/Phrase Backups/backup.txt",@"Application Support/LKK/user.sqlite3",@"Preferences/io.github.wing.lkkime.features.plist",@"Preferences/io.github.wing.inputmethod.LKK.plist",@"Preferences/io.github.wing.lkkime.brand.plist",@"Preferences/io.github.wing.lkkime.YKAFWordCount.plist",@"Caches/other-app/data"];
        NSData *sentinel=[@"synthetic" dataUsingEncoding:NSUTF8StringEncoding];
        for(NSString *relative in preserved){NSString *p=[library stringByAppendingPathComponent:relative];if(![fm createDirectoryAtPath:p.stringByDeletingLastPathComponent withIntermediateDirectories:YES attributes:nil error:NULL]||![sentinel writeToFile:p atomically:YES])return 2;}
        NSArray *targets=LKKUninstallCachePaths(library);
        if(targets.count!=10)return 3;
        for(NSString *target in targets){if(![fm createDirectoryAtPath:target.stringByDeletingLastPathComponent withIntermediateDirectories:YES attributes:nil error:NULL]||![sentinel writeToFile:target atomically:YES])return 4;}
        NSString *outside=[fixture stringByAppendingPathComponent:@"unrelated"];
        if(![fm createDirectoryAtPath:outside withIntermediateDirectories:YES attributes:nil error:NULL])return 5;
        NSString *externalFile=[outside stringByAppendingPathComponent:@"keep"];
        if(![sentinel writeToFile:externalFile atomically:YES])return 6;
        NSString *link=targets[0];
        if(![fm removeItemAtPath:link error:NULL]||![fm createSymbolicLinkAtPath:link withDestinationPath:outside error:NULL])return 7;
        NSArray *failed=LKKUninstallCleanCaches(library);
        if(failed.count!=1||![failed[0] isEqual:link.lastPathComponent]||![fm fileExistsAtPath:externalFile])return 8;
        for(NSString *relative in preserved)if(![[NSData dataWithContentsOfFile:[library stringByAppendingPathComponent:relative]] isEqual:sentinel])return 9;
        for(NSString *target in targets)if(![target isEqual:link]&&[fm fileExistsAtPath:target])return 10;
        if(LKKUninstallPathHasNoLinks(link)||LKKUninstallPathHasNoLinks([link stringByAppendingPathComponent:@"keep"])||LKKUninstallPathHasNoLinks(@"relative/path"))return 11;
        if(![LKKUninstallSystemCommand() containsString:@"/Library/Input Methods/LKK.app"]||![LKKUninstallSystemCommand() containsString:@"io.github.wing.inputmethod.LKK"])return 12;
        if(![fm removeItemAtPath:fixture error:NULL])return 13;
        puts("PASS: uninstall cache allowlist, preservation of user data, symlink refusal; no real installation removed");
        return 0;
    }
}
