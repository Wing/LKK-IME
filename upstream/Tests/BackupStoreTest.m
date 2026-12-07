// SPDX-License-Identifier: BSD-3-Clause
#import <Cocoa/Cocoa.h>
#import "../Loaders/OSX-IMK/LKKBackupStore.h"

int main(void) {
    @autoreleasepool {
        NSDate *now=[NSDate dateWithTimeIntervalSince1970:1700000000];
        if(LKKBackupDue(0,nil,now)||!LKKBackupDue(7,nil,now)||LKKBackupDue(7,[now dateByAddingTimeInterval:-6*86400],now)||!LKKBackupDue(7,[now dateByAddingTimeInterval:-7*86400],now))return 1;
        NSDictionary *settings=@{@"Version":@2,@"Settings":@{@"EmojiFavorites":@[@"💜"]},@"Native":@{},@"Brand":@1};
        NSData *phrases=[@"MJSR version 1.0.0\n你好\tㄋㄧˇ,ㄏㄠˇ\n" dataUsingEncoding:NSUTF8StringEncoding];
        NSData *archive=LKKBackupArchiveData(settings,phrases,now);NSDictionary *parsed=LKKBackupParseArchive(archive);
        if(![parsed[@"Settings"] isEqual:settings]||![parsed[@"Phrases"] isEqual:phrases])return 2;
        NSMutableDictionary *bad=[NSMutableDictionary dictionaryWithDictionary:[NSPropertyListSerialization propertyListWithData:archive options:0 format:NULL error:NULL]];bad[@"Phrases"]=[@"MJSR version 1.0.0\n不同" dataUsingEncoding:NSUTF8StringEncoding];
        if(LKKBackupParseArchive([NSPropertyListSerialization dataWithPropertyList:bad format:NSPropertyListBinaryFormat_v1_0 options:0 error:NULL]))return 3;
        if(LKKBackupParseArchive([@"not a plist" dataUsingEncoding:NSUTF8StringEncoding])||LKKBackupArchiveData(settings,[NSData data],now))return 4;
        NSString *temp=LKKBackupPrivateTemp();if(!temp)return 5;
        NSFileManager *fm=[NSFileManager defaultManager];NSString *folder=[temp stringByAppendingPathComponent:@"auto"];
        if(!LKKBackupPrivateDirectory(folder))return 6;
        NSString *manual=[folder stringByAppendingPathComponent:@"manual.lkkbackup"];
        if(!LKKBackupWritePrivate(archive,manual))return 7;
        NSMutableArray *files=[NSMutableArray array];
        for(int i=0;i<5;i++){NSString *path=[folder stringByAppendingPathComponent:[NSString stringWithFormat:@"LKK-Auto-%@.lkkbackup",[[NSUUID UUID] UUIDString]]];if(!LKKBackupWritePrivate(archive,path))return 8;[fm setAttributes:@{NSFileModificationDate:[now dateByAddingTimeInterval:i*100]} ofItemAtPath:path error:NULL];[files addObject:path];}
        NSString *link=[folder stringByAppendingPathComponent:[NSString stringWithFormat:@"LKK-Auto-%@.lkkbackup",[[NSUUID UUID] UUIDString]]];if(![fm createSymbolicLinkAtPath:link withDestinationPath:manual error:NULL])return 9;
        if(LKKBackupPrune(folder,3)!=2||[fm fileExistsAtPath:files[0]]||[fm fileExistsAtPath:files[1]]||![fm fileExistsAtPath:manual]||![fm fileExistsAtPath:link]||![fm fileExistsAtPath:files[4]])return 10;
        NSString *source=[temp stringByAppendingPathComponent:@"source.sqlite"],*copy=[temp stringByAppendingPathComponent:@"snapshot.sqlite"];
        sqlite3 *db=NULL;if(sqlite3_open(source.fileSystemRepresentation,&db)!=SQLITE_OK)return 11;
        if(sqlite3_exec(db,"CREATE TABLE phrases(value TEXT); INSERT INTO phrases VALUES('synthetic');",NULL,NULL,NULL)!=SQLITE_OK)return 12;
        sqlite3_close(db);
        if(!LKKBackupCopySQLite(source,copy)||sqlite3_open_v2(copy.fileSystemRepresentation,&db,SQLITE_OPEN_READONLY,NULL)!=SQLITE_OK)return 13;
        sqlite3_stmt *stmt=NULL;if(sqlite3_prepare_v2(db,"SELECT value FROM phrases",-1,&stmt,NULL)!=SQLITE_OK||sqlite3_step(stmt)!=SQLITE_ROW||strcmp((const char *)sqlite3_column_text(stmt,0),"synthetic")!=0)return 14;
        sqlite3_finalize(stmt);sqlite3_close(db);
        struct stat st;if(lstat(manual.fileSystemRepresentation,&st)!=0||(st.st_mode&0777)!=0600)return 15;
        if(![fm removeItemAtPath:temp error:NULL])return 16;
        puts("PASS: backup archive integrity, schedule, private permissions, SQLite snapshot, automatic-only retention");return 0;
    }
}
