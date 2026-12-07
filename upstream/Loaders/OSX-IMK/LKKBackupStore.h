// SPDX-License-Identifier: BSD-3-Clause
#ifndef LKK_BACKUP_STORE_H
#define LKK_BACKUP_STORE_H
#import <Foundation/Foundation.h>
#import <CommonCrypto/CommonDigest.h>
#include <sqlite3.h>
#include <sys/stat.h>
#include <unistd.h>
#include <errno.h>
#include <fcntl.h>

static const NSUInteger LKKBackupMaxPhraseBytes=64*1024*1024;
static const NSUInteger LKKBackupMaxArchiveBytes=66*1024*1024;
static NSInteger LKKBackupFrequency(id value) { return [@[@0,@1,@7,@30] containsObject:value]?[value integerValue]:0; }
static NSInteger LKKBackupRetention(id value) { return [@[@3,@5,@10,@20,@30] containsObject:value]?[value integerValue]:10; }
static BOOL LKKBackupDue(NSInteger days, NSDate *last, NSDate *now) {
    if(!LKKBackupFrequency(@(days)) || ![now isKindOfClass:[NSDate class]])return NO;
    if(![last isKindOfClass:[NSDate class]])return YES;
    NSTimeInterval elapsed=[now timeIntervalSinceDate:last];
    return elapsed>=days*86400.0 || elapsed< -86400.0;
}
static NSString *LKKAutoBackupDirectory(void) { return [NSHomeDirectory() stringByAppendingPathComponent:@"Library/Application Support/LKK-IME/Automatic Backups"]; }
static BOOL LKKBackupNoSymlinks(NSString *path) {
    if(![path hasPrefix:@"/"]||[path isEqual:@"/"])return NO;
    NSString *part=@"/";NSArray *parts=[path componentsSeparatedByString:@"/"];
    for(NSUInteger i=1;i<parts.count;i++){
        NSString *name=parts[i];if(!name.length||[name isEqual:@"."]||[name isEqual:@".."])return NO;
        part=[part stringByAppendingPathComponent:name];struct stat st;
        if(lstat(part.fileSystemRepresentation,&st)==0){if(S_ISLNK(st.st_mode))return NO;}else if(errno!=ENOENT)return NO;
    }
    return YES;
}
static BOOL LKKBackupPrivateDirectory(NSString *path) {
    if(!LKKBackupNoSymlinks(path))return NO;
    NSFileManager *fm=[NSFileManager defaultManager];
    if(![fm createDirectoryAtPath:path withIntermediateDirectories:YES attributes:@{NSFilePosixPermissions:@0700} error:NULL])return NO;
    struct stat st;if(lstat(path.fileSystemRepresentation,&st)!=0||!S_ISDIR(st.st_mode)||st.st_uid!=geteuid())return NO;
    return chmod(path.fileSystemRepresentation,0700)==0;
}
static NSString *LKKBackupPrivateTemp(void) {
    char *resolved=realpath(NSTemporaryDirectory().fileSystemRepresentation,NULL);if(!resolved)return nil;
    NSString *base=[NSString stringWithUTF8String:resolved];free(resolved);
    NSString *path=[base stringByAppendingPathComponent:@"lkk-backup.XXXXXX"];
    char *buffer=strdup(path.fileSystemRepresentation);if(!buffer)return nil;
    char *result=mkdtemp(buffer);NSString *folder=result?[NSString stringWithUTF8String:result]:nil;free(buffer);return folder;
}
static NSData *LKKBackupDigest(NSData *data) {
    unsigned char hash[CC_SHA256_DIGEST_LENGTH];CC_SHA256(data.bytes,(CC_LONG)data.length,hash);return [NSData dataWithBytes:hash length:sizeof(hash)];
}
static BOOL LKKBackupPhraseDataValid(NSData *data) {
    if(![data isKindOfClass:[NSData class]]||!data.length||data.length>LKKBackupMaxPhraseBytes)return NO;
    NSData *prefix=[@"MJSR version 1.0.0" dataUsingEncoding:NSUTF8StringEncoding];
    return data.length>=prefix.length && [[data subdataWithRange:NSMakeRange(0,prefix.length)] isEqual:prefix];
}
static NSData *LKKBackupArchiveData(NSDictionary *settings, NSData *phrases, NSDate *created) {
    if(![settings isKindOfClass:[NSDictionary class]]||![settings[@"Version"] isEqual:@2]||!LKKBackupPhraseDataValid(phrases)||![created isKindOfClass:[NSDate class]])return nil;
    NSData *settingsData=[NSPropertyListSerialization dataWithPropertyList:settings format:NSPropertyListBinaryFormat_v1_0 options:0 error:NULL];
    if(!settingsData.length||settingsData.length>1024*1024)return nil;
    return [NSPropertyListSerialization dataWithPropertyList:@{@"Version":@1,@"Created":created,@"Settings":settingsData,@"SettingsSHA256":LKKBackupDigest(settingsData),@"Phrases":phrases,@"PhrasesSHA256":LKKBackupDigest(phrases)} format:NSPropertyListBinaryFormat_v1_0 options:0 error:NULL];
}
static NSDictionary *LKKBackupParseArchive(NSData *archive) {
    if(![archive isKindOfClass:[NSData class]]||!archive.length||archive.length>LKKBackupMaxArchiveBytes)return nil;
    id root=[NSPropertyListSerialization propertyListWithData:archive options:NSPropertyListImmutable format:NULL error:NULL];
    if(![root isKindOfClass:[NSDictionary class]]||[root count]!=6||![root[@"Version"] isEqual:@1]||![root[@"Created"] isKindOfClass:[NSDate class]])return nil;
    NSData *settings=root[@"Settings"],*phrases=root[@"Phrases"];
    if(![settings isKindOfClass:[NSData class]]||!settings.length||settings.length>1024*1024||!LKKBackupPhraseDataValid(phrases))return nil;
    if(![LKKBackupDigest(settings) isEqual:root[@"SettingsSHA256"]]||![LKKBackupDigest(phrases) isEqual:root[@"PhrasesSHA256"]])return nil;
    id record=[NSPropertyListSerialization propertyListWithData:settings options:NSPropertyListImmutable format:NULL error:NULL];
    if(![record isKindOfClass:[NSDictionary class]]||![record[@"Version"] isEqual:@2]||![record[@"Settings"] isKindOfClass:[NSDictionary class]]||![record[@"Native"] isKindOfClass:[NSDictionary class]])return nil;
    return @{@"Created":root[@"Created"],@"Settings":record,@"Phrases":phrases};
}
static NSData *LKKBackupReadBounded(NSString *path, NSUInteger limit) {
    int fd=open(path.fileSystemRepresentation,O_RDONLY|O_NOFOLLOW|O_NONBLOCK);if(fd<0)return nil;
    struct stat st;if(fstat(fd,&st)!=0||!S_ISREG(st.st_mode)||st.st_size<0||(uint64_t)st.st_size>limit){close(fd);return nil;}
    NSMutableData *data=[NSMutableData dataWithLength:(NSUInteger)st.st_size];NSUInteger done=0;unsigned char *bytes=(unsigned char *)data.mutableBytes;
    while(done<data.length){ssize_t n=read(fd,bytes+done,data.length-done);if(n<0&&errno==EINTR)continue;if(n<=0)break;done+=(NSUInteger)n;}
    unsigned char extra;ssize_t tail=read(fd,&extra,1);close(fd);return done==data.length&&tail==0?data:nil;
}
static BOOL LKKBackupWritePrivate(NSData *data, NSString *path) {
    if(!data.length||data.length>LKKBackupMaxArchiveBytes)return NO;
    // Create a 0600 sibling first, then atomically replace the user-approved target.
    NSString *temp=[path.stringByDeletingLastPathComponent stringByAppendingPathComponent:@".lkk-write.XXXXXX"];
    char *name=strdup(temp.fileSystemRepresentation);if(!name)return NO;
    int fd=mkstemp(name);BOOL ok=NO;
    if(fd>=0){const unsigned char *bytes=(const unsigned char *)data.bytes;NSUInteger done=0;while(done<data.length){ssize_t n=write(fd,bytes+done,data.length-done);if(n<0&&errno==EINTR)continue;if(n<=0)break;done+=(NSUInteger)n;}ok=done==data.length&&fsync(fd)==0;close(fd);if(ok)ok=rename(name,path.fileSystemRepresentation)==0;if(!ok)unlink(name);}
    free(name);return ok;
}
static BOOL LKKBackupAutoName(NSString *name) {
    if(![name hasPrefix:@"LKK-Auto-"]||![name hasSuffix:@".lkkbackup"])return NO;
    NSString *uuid=[[name stringByDeletingPathExtension] substringFromIndex:9];
    return uuid.length==36 && [[[NSUUID alloc] initWithUUIDString:uuid] autorelease]!=nil;
}
static NSUInteger LKKBackupPrune(NSString *folder, NSInteger retainCount) {
    if(!LKKBackupNoSymlinks(folder))return 0;
    NSFileManager *fm=[NSFileManager defaultManager];NSMutableArray *files=[NSMutableArray array];
    for(NSString *name in [fm contentsOfDirectoryAtPath:folder error:NULL]){
        if(!LKKBackupAutoName(name))continue;
        NSString *path=[folder stringByAppendingPathComponent:name];struct stat st;
        if(lstat(path.fileSystemRepresentation,&st)!=0||!S_ISREG(st.st_mode)||st.st_uid!=geteuid())continue;
        [files addObject:@{@"path":path,@"time":@(st.st_mtimespec.tv_sec+st.st_mtimespec.tv_nsec/1e9)}];
    }
    [files sortUsingComparator:^NSComparisonResult(NSDictionary *a, NSDictionary *b){NSComparisonResult result=[b[@"time"] compare:a[@"time"]];return result==NSOrderedSame?[b[@"path"] compare:a[@"path"]]:result;}];
    NSUInteger removed=0,limit=(NSUInteger)LKKBackupRetention(@(retainCount));for(NSUInteger i=limit;i<files.count;i++)if([fm removeItemAtPath:files[i][@"path"] error:NULL])removed++;
    return removed;
}
// Snapshot an existing source without opening or modifying its live connection.
// No raw SQLite files are ever synchronized; the copy is only temporary.
static BOOL LKKBackupCopySQLite(NSString *source, NSString *destination) {
    struct stat st;if(!LKKBackupNoSymlinks(source)||lstat(source.fileSystemRepresentation,&st)!=0||!S_ISREG(st.st_mode)||st.st_size<0||(uint64_t)st.st_size>LKKBackupMaxPhraseBytes)return NO;
    sqlite3 *src=NULL,*dst=NULL;sqlite3_backup *backup=NULL;BOOL ok=NO;
    if(sqlite3_open_v2(source.fileSystemRepresentation,&src,SQLITE_OPEN_READONLY,NULL)==SQLITE_OK && sqlite3_open_v2(destination.fileSystemRepresentation,&dst,SQLITE_OPEN_READWRITE|SQLITE_OPEN_CREATE,NULL)==SQLITE_OK){
        sqlite3_busy_timeout(src,100);sqlite3_busy_timeout(dst,100);backup=sqlite3_backup_init(dst,"main",src,"main");
        if(backup){int rc=SQLITE_OK;for(int i=0;i<512;i++){rc=sqlite3_backup_step(backup,128);if(rc==SQLITE_DONE)break;if(rc==SQLITE_BUSY||rc==SQLITE_LOCKED){usleep(20000);if(i>=50)break;}else if(rc!=SQLITE_OK)break;}ok=rc==SQLITE_DONE;ok=sqlite3_backup_finish(backup)==SQLITE_OK&&ok;}
    }
    if(dst)sqlite3_close(dst);if(src)sqlite3_close(src);
    return ok;
}
#endif
