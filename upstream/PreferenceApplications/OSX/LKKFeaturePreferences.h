// SPDX-License-Identifier: BSD-3-Clause
// Native settings dialogs; included by TakaoPreference.m only.
#import "../../Loaders/OSX-IMK/LKKFeatureSettings.h"
#import "../../Loaders/OSX-IMK/LKKLocalTools.h"
#import "LKKUninstall.h"
#import "../../Loaders/OSX-IMK/LKKPortableSettings.h"
#import "../../Loaders/OSX-IMK/LKKBackupStore.h"

static NSTextField *LKKLabel(NSString *title, NSRect frame, NSView *view) {
    NSTextField *label = [NSTextField labelWithString:NSLocalizedString(title,nil)];
    [label setFrame:frame];
    [view addSubview:label];
    return label;
}
static NSPopUpButton *LKKPopup(NSArray *labels, NSArray *values, id value, NSRect frame, NSView *view) {
    NSPopUpButton *popup = [[[NSPopUpButton alloc] initWithFrame:frame pullsDown:NO] autorelease];
    for (NSString *label in labels) [popup addItemWithTitle:NSLocalizedString(label,nil)];
    NSUInteger selected = [values indexOfObject:value ?: @""];
    [popup selectItemAtIndex:selected == NSNotFound ? 0 : selected];
    [view addSubview:popup];
    return popup;
}
static NSAlert *LKKDialog(NSString *title, NSView *view, BOOL allowRemove) {
    NSAlert *alert = [[[NSAlert alloc] init] autorelease];
    [alert setIcon:LKKBrandImage()];
    [alert setMessageText:NSLocalizedString(title,nil)];
    [alert setAccessoryView:view];
    [alert addButtonWithTitle:NSLocalizedString(@"Save",nil)];
    if (allowRemove) [alert addButtonWithTitle:NSLocalizedString(@"Remove profile",nil)];
    [alert addButtonWithTitle:NSLocalizedString(@"Cancel",nil)];
    return alert;
}
static void LKKMessage(NSString *title, NSString *detail) {
    NSAlert *alert = [[[NSAlert alloc] init] autorelease];
    [alert setIcon:LKKBrandImage()];
    [alert setMessageText:NSLocalizedString(title,nil)];
    if (detail) [alert setInformativeText:NSLocalizedString(detail,nil)];
    [alert addButtonWithTitle:NSLocalizedString(@"OK",nil)];
    [alert runModal];
}

@interface LKKThemePreview : NSObject
@property(assign) NSColorWell *background;
@property(assign) NSColorWell *foreground;
@property(assign) NSColorWell *accent;
@property(assign) NSTextField *sample;
@property(assign) NSTextField *selected;
@property(assign) NSPopUpButton *fontPicker;
- (void)refresh:(id)sender;
- (void)selectPreset:(NSPopUpButton *)sender;
@end
@implementation LKKThemePreview
- (void)refresh:(id)sender { self.sample.backgroundColor=self.background.color; self.sample.textColor=self.foreground.color; self.selected.backgroundColor=self.accent.color; self.selected.textColor=[NSColor whiteColor];CGFloat size=self.fontPicker?self.fontPicker.titleOfSelectedItem.doubleValue:22;self.sample.font=[NSFont systemFontOfSize:size];self.selected.font=self.sample.font; }
- (void)selectPreset:(NSPopUpButton *)sender { NSInteger index=sender.indexOfSelectedItem-1;if(index<0||(NSUInteger)index>=LKKThemePresets().count)return;NSDictionary *theme=LKKThemePresets()[index];self.background.color=LKKColorFromHex(theme[@"Background"]);self.foreground.color=LKKColorFromHex(theme[@"Foreground"]);self.accent.color=LKKColorFromHex(theme[@"Accent"]);[self refresh:nil]; }
@end

@interface LKKSettingsNavigator : NSObject
@property(assign) NSInteger selected;
- (void)choose:(NSButton *)sender;
@end
@implementation LKKSettingsNavigator
- (void)choose:(NSButton *)sender { self.selected=sender.tag; [NSApp stopModalWithCode:NSModalResponseStop]; }
@end

@interface LKKPhraseVariableEditor : NSObject <NSTextViewDelegate>
@property(assign) NSTextView *editor;
@property(assign) NSTextField *preview;
@property(assign) NSPopUpButton *variables;
- (void)insertVariable:(id)sender;
- (void)refreshPreview;
@end
@implementation LKKPhraseVariableEditor
- (void)refreshPreview {
    NSString *text=self.editor.string ?: @""; NSRange selected=self.editor.selectedRange;
    NSString *line=@""; if(text.length){NSUInteger index=MIN(selected.location,text.length-1);line=[text substringWithRange:[text lineRangeForRange:NSMakeRange(index,0)]];}
    if(!line.length)line=@"今天 {date}，現在 {time}";
    id entry = LKKQuickPhrasesFromEditor(line).firstObject;
    NSString *expanded = entry ? LKKExpandPhrase(LKKQuickPhraseText(entry), [NSDate date]) : @"";
    self.preview.stringValue=[@"預覽：" stringByAppendingString:expanded];
}
- (void)textDidChange:(NSNotification *)notification { [self refreshPreview]; }
- (void)textViewDidChangeSelection:(NSNotification *)notification { [self refreshPreview]; }
- (void)insertVariable:(id)sender {
    NSInteger index=self.variables.indexOfSelectedItem;NSArray *catalog=LKKPhraseVariables();if(index<0||(NSUInteger)index>=catalog.count)return;
    [self.editor insertText:catalog[index][0] replacementRange:self.editor.selectedRange];
    [[self.editor window] makeFirstResponder:self.editor]; [self refreshPreview];
}
@end

@implementation TakaoPreference (LKKFeatures)
- (void)showAdvancedFeatures:(NSButton *)sender
{
    NSArray *groups = @[
        @[@"輸入與快捷鍵",@[
        @[@"Emoji and shortcuts",@"editEmojiAndShortcuts:",@""],
        @[@"智慧輸入",@"editSmartInput:",@""],
        @[@"Emoji 膚色偏好",@"editSkinTone:",@""],
        @[@"App profiles",@"editAppProfile:",@""]]],
        @[@"外觀",@[
        @[@"主題編輯與預覽",@"editTheme:",@""],
        @[@"匯出主題",@"exportTheme:",@""],
        @[@"匯入主題",@"importTheme:",@""],
        @[@"Candidate appearance",@"editCandidateAppearance:",@""]]],
        @[@"一點通與工具",@[
        @[@"更新匯率資料",@"refreshRates:",@""],
        @[@"Quick phrases",@"editLocalList:",@"QuickPhrases"],
        @[@"Custom symbols",@"editLocalList:",@"CustomSymbols"],
        @[@"Favorite symbols",@"editLocalList:",@"FavoriteSymbols"],
        @[@"工具使用說明",@"showToolHelp:",@""]]],
        @[@"資料與隱私",@[
        @[@"隱私模式",@"editPrivacy:",@""],
        @[@"匯出完整設定",@"exportSettings:",@""],
        @[@"匯入完整設定",@"importSettings:",@""],
        @[@"輸入年度回顧",@"annualReview:",@""],
        @[@"Back up phrases now",@"backupLocalPhrases:",@""],
        @[@"Restore phrase backup",@"restoreLocalPhrases:",@""],
        @[@"Open backup folder",@"openBackupFolder:",@""],
        @[@"備份與跨 Mac 遷移…",@"showBackupCenter:",@""],
        @[@"Input statistics",@"showInputStatistics:",@""],
        @[@"解除安裝 LKK…",@"uninstallLKK:",@""]]]
    ];
    NSView *view=[[[NSView alloc] initWithFrame:NSMakeRect(0,0,600,513)] autorelease];
    LKKSettingsNavigator *navigator=[[[LKKSettingsNavigator alloc] init] autorelease]; navigator.selected=-1;
    NSMutableArray *actions=[NSMutableArray array];
    for(NSUInteger i=0;i<groups.count;i++){
        NSArray *group=groups[i]; CGFloat x=(i%2)*300, top=i<2?513:358;
        // The upper categories have four settings each; the lower ones get more room.
        if(i>=2)top=358;
        NSTextField *heading=LKKLabel(group[0],NSMakeRect(x+8,top-26,280,24),view);heading.font=[NSFont systemFontOfSize:15 weight:NSFontWeightSemibold];
        NSUInteger j=0;
        for(NSArray *row in group[1]){NSButton *button=[NSButton buttonWithTitle:NSLocalizedString(row[0],nil) target:navigator action:@selector(choose:)];button.frame=NSMakeRect(x+8,top-58-j*29,278,27);button.alignment=NSTextAlignmentLeft;button.bezelStyle=NSBezelStyleRounded;button.tag=actions.count;[actions addObject:row];[view addSubview:button];j++;}
    }
    NSAlert *alert=[[[NSAlert alloc] init] autorelease];alert.icon=LKKBrandImage();alert.messageText=@"設定中心";alert.informativeText=@"依使用情境選擇要管理的功能。所有個人輸入資料均保存在本機。";alert.accessoryView=view;[alert addButtonWithTitle:@"關閉"];[alert runModal];
    if(navigator.selected>=0 && (NSUInteger)navigator.selected<actions.count){NSArray *row=actions[navigator.selected];NSMenuItem *item=[[[NSMenuItem alloc] initWithTitle:NSLocalizedString(row[0],nil) action:NSSelectorFromString(row[1]) keyEquivalent:@""] autorelease];item.representedObject=row[2];[self performSelector:NSSelectorFromString(row[1]) withObject:item];}
}
- (void)showBackupCenter:(id)sender {
    NSAlert *alert=[[[NSAlert alloc] init] autorelease];alert.icon=LKKBrandImage();alert.messageText=@"備份與跨 Mac 遷移";
    NSInteger days=LKKBackupFrequency(LKKFeatureValue(@"AutoBackupDays",@0));
    NSDate *last=LKKFeatureValue(@"LastAutomaticBackup",nil);
    NSString *lastText=[last isKindOfClass:[NSDate class]]?[NSDateFormatter localizedStringFromDate:last dateStyle:NSDateFormatterMediumStyle timeStyle:NSDateFormatterShortStyle]:@"尚無";
    alert.informativeText=[NSString stringWithFormat:@"自動備份：%@　上次成功：%@\n完整備份包含個人詞庫、學習資料、設定及收藏。預設只存本機；你也可手動將備份檔搬到另一部 Mac 或自行選擇 iCloud Drive。",days?[NSString stringWithFormat:@"每 %ld 天",(long)days]:@"關閉",lastText];
    [alert addButtonWithTitle:@"自動備份設定"];
    [alert addButtonWithTitle:@"匯出完整備份"];
    [alert addButtonWithTitle:@"匯入完整備份"];
    [alert addButtonWithTitle:@"開啟自動備份資料夾"];
    [alert addButtonWithTitle:@"關閉"];
    NSModalResponse response=[alert runModal];
    if(response==NSAlertFirstButtonReturn)[self editAutoBackup:nil];
    else if(response==NSAlertSecondButtonReturn)[self exportMigrationArchive:nil];
    else if(response==NSAlertThirdButtonReturn)[self importMigrationArchive:nil];
    else if(response==NSAlertThirdButtonReturn+1){NSString *folder=LKKAutoBackupDirectory();if(LKKBackupPrivateDirectory(folder))[[NSWorkspace sharedWorkspace] openURL:[NSURL fileURLWithPath:folder isDirectory:YES]];else LKKMessage(@"無法開啟備份資料夾",nil);}
}
- (void)editAutoBackup:(id)sender {
    NSView *view=[[[NSView alloc] initWithFrame:NSMakeRect(0,0,420,94)] autorelease];
    NSArray *days=@[@0,@1,@7,@30],*retains=@[@3,@5,@10,@20,@30];
    LKKLabel(@"自動備份頻率",NSMakeRect(0,55,160,25),view);LKKLabel(@"保留最近份數",NSMakeRect(0,12,160,25),view);
    NSPopUpButton *frequency=LKKPopup(@[@"關閉",@"每天",@"每週",@"每 30 天"],days,@(LKKBackupFrequency(LKKFeatureValue(@"AutoBackupDays",@0))),NSMakeRect(170,53,240,28),view);
    NSPopUpButton *retention=LKKPopup(@[@"3 份",@"5 份",@"10 份",@"20 份",@"30 份"],retains,@(LKKBackupRetention(LKKFeatureValue(@"AutoBackupRetain",@10))),NSMakeRect(170,10,240,28),view);
    NSAlert *alert=LKKDialog(@"自動備份設定",view,NO);alert.informativeText=@"LKK 執行期間會定期檢查，到期時在背景建立本機完整備份。成功後只保留選定份數的自動備份；手動備份及匯入前復原備份不會被刪除。隱私模式暫停自動備份。";
    if([alert runModal]!=NSAlertFirstButtonReturn)return;
    LKKSetFeatureValue(@"AutoBackupDays",days[frequency.indexOfSelectedItem]);LKKSetFeatureValue(@"AutoBackupRetain",retains[retention.indexOfSelectedItem]);
    [[NSDistributedNotificationCenter defaultCenter] postNotificationName:@"io.github.wing.lkkime.BackupScheduleChanged" object:nil userInfo:nil deliverImmediately:YES];
}
- (void)exportMigrationArchive:(id)sender {
    id service=[self lkkPhraseService];if(!service){LKKMessage(@"備份失敗",@"請先啟用 LKK 輸入法，再試一次。");return;}
    NSAlert *consent=[[[NSAlert alloc] init] autorelease];consent.messageText=@"匯出完整個人備份";consent.informativeText=@"此檔包含詞庫、學習資料、設定和收藏，請妥善保管。若選擇 iCloud Drive 等同步資料夾，系統可能將檔案上傳至該服務；LKK 不會自行連線上傳。";[consent addButtonWithTitle:@"選擇儲存位置"];[consent addButtonWithTitle:@"取消"];if([consent runModal]!=NSAlertFirstButtonReturn)return;
    NSSavePanel *panel=[NSSavePanel savePanel];panel.nameFieldStringValue=@"LKK-Personal.lkkbackup";panel.allowedFileTypes=@[@"lkkbackup"];if([panel runModal]!=NSModalResponseOK)return;
    NSString *temp=LKKBackupPrivateTemp();BOOL ok=NO;
    if(temp){NSString *path=[temp stringByAppendingPathComponent:@"phrases.txt"];BOOL exported=NO;@try{exported=[service exportUserPhraseDBToFile:path];}@catch(NSException *exception){}
        if(exported){NSData *archive=LKKBackupArchiveData(LKKPortableSettingsRecord(),LKKBackupReadBounded(path,LKKBackupMaxPhraseBytes),[NSDate date]);ok=LKKBackupWritePrivate(archive,panel.URL.path);}
        [[NSFileManager defaultManager] removeItemAtPath:temp error:NULL];
    }
    LKKMessage(ok?@"完整備份已匯出":@"備份失敗",ok?@"請妥善保管，另一部 Mac 可在 LKK 的備份與跨 Mac 遷移中匯入。":nil);
}
- (void)importMigrationArchive:(id)sender {
    NSOpenPanel *panel=[NSOpenPanel openPanel];panel.allowedFileTypes=@[@"lkkbackup"];panel.allowsMultipleSelection=NO;if([panel runModal]!=NSModalResponseOK)return;
    NSDictionary *archive=LKKBackupParseArchive(LKKBackupReadBounded(panel.URL.path,LKKBackupMaxArchiveBytes));if(!archive){LKKMessage(@"備份檔無效",@"檔案格式、大小或校驗不符，未變更任何本機資料。");return;}
    while(YES){NSAlert *alert=[[[NSAlert alloc] init] autorelease];alert.messageText=@"還原個人備份";alert.informativeText=[NSString stringWithFormat:@"備份日期：%@\n可分別匯入設定及合併詞庫。匯入設定會覆蓋同名項目；合併詞庫保留既有詞彙並先建立復原備份。每項操作均需確認。",[NSDateFormatter localizedStringFromDate:archive[@"Created"] dateStyle:NSDateFormatterMediumStyle timeStyle:NSDateFormatterShortStyle]];[alert addButtonWithTitle:@"匯入設定"];[alert addButtonWithTitle:@"合併詞庫"];[alert addButtonWithTitle:@"完成／取消"];
        NSModalResponse response=[alert runModal];if(response==NSAlertFirstButtonReturn){[self importSettingsRecord:archive[@"Settings"]];continue;}if(response!=NSAlertSecondButtonReturn)return;
        NSAlert *confirm=[[[NSAlert alloc] init] autorelease];confirm.messageText=@"合併備份詞庫？";confirm.informativeText=@"LKK 將保留既有詞彙，匯入前建立本機復原備份。";[confirm addButtonWithTitle:@"合併"];[confirm addButtonWithTitle:@"取消"];if([confirm runModal]!=NSAlertFirstButtonReturn)continue;
        id service=[self lkkPhraseService];NSString *temp=service?LKKBackupPrivateTemp():nil;BOOL ok=NO;if(temp){NSString *path=[temp stringByAppendingPathComponent:@"phrases.txt"];if(LKKBackupWritePrivate(archive[@"Phrases"],path)){@try{ok=[service importUserPhraseDBFromFile:path];}@catch(NSException *exception){}}[[NSFileManager defaultManager] removeItemAtPath:temp error:NULL];}LKKMessage(ok?@"詞庫已合併":@"詞庫合併失敗",nil);
    }
}
- (void)uninstallLKK:(id)sender {
    // This action only supports the system-wide installer layout; no arbitrary
    // path entered by a user can be forwarded to the privileged operation.
    NSString *bundle=[[[[[NSBundle mainBundle] bundlePath] stringByDeletingLastPathComponent] stringByDeletingLastPathComponent] stringByDeletingLastPathComponent];
    if(![bundle isEqualToString:LKKSystemInstall] || !LKKUninstallPathHasNoLinks(bundle)){
        LKKMessage(@"無法自動解除安裝",@"此版本不在標準系統安裝位置。請參閱使用說明中的手動移除方式。");return;
    }
    if([[NSFileManager defaultManager] fileExistsAtPath:[NSHomeDirectory() stringByAppendingPathComponent:@"Library/Input Methods/LKK.app"]]){
        LKKMessage(@"偵測到其他 LKK 安裝",@"請先確認要保留的版本，再按照使用說明手動移除，避免停用另一個 LKK 輸入來源。");return;
    }
    while(YES){
        NSAlert *alert=[[[NSAlert alloc] init] autorelease];alert.icon=LKKBrandImage();alert.messageText=@"解除安裝 LKK 輸入法";
        alert.informativeText=@"建議先匯出個人設定及備份詞庫。移除只會刪除系統安裝的 LKK 程式、目前帳號的專屬快取與安裝紀錄。個人詞庫、學習資料、收藏、統計、設定與既有備份會保留，其他輸入法及其他帳號的資料不會被刪除。";
        [alert addButtonWithTitle:@"匯出設定"];
        [alert addButtonWithTitle:@"備份詞庫"];
        [alert addButtonWithTitle:@"繼續解除安裝…"];
        [alert addButtonWithTitle:@"取消"];
        NSModalResponse response=[alert runModal];
        if(response==NSAlertFirstButtonReturn){[self exportSettings:nil];continue;}
        if(response==NSAlertSecondButtonReturn){[self backupLocalPhrases:nil];continue;}
        if(response!=NSAlertThirdButtonReturn)return;
        break;
    }
    if([NSRunningApplication runningApplicationsWithBundleIdentifier:@"io.github.wing.lkkime.PhraseEditor"].count){LKKMessage(@"請先關閉詞彙編輯器",@"請保存正在編輯的詞彙後再試一次。");return;}
    NSAlert *confirm=[[[NSAlert alloc] init] autorelease];confirm.alertStyle=NSAlertStyleWarning;confirm.messageText=@"確定移除 LKK？";confirm.informativeText=@"LKK 將從目前帳號的輸入來源停用，並移除系統安裝的程式（所有帳號）。個人資料將保留。接著會要求 macOS 管理員授權。";
    [confirm addButtonWithTitle:@"取消"];[confirm addButtonWithTitle:@"解除安裝"];if([confirm runModal]!=NSAlertSecondButtonReturn)return;
    TISInputSourceRef source=LKKUninstallCopySource(LKKInputSourceID);
    BOOL selected=LKKUninstallSourceSelected(),disabled=NO;
    if(selected){TISInputSourceRef abc=LKKUninstallCopySource(@"com.apple.keylayout.ABC");OSStatus status=abc?TISSelectInputSource(abc):paramErr;if(abc)CFRelease(abc);if(status!=noErr){if(source)CFRelease(source);LKKMessage(@"無法切換輸入來源",@"請先切換至其他輸入法，再解除安裝。");return;}}
    if(source){disabled=TISDisableInputSource(source)==noErr;if(!disabled){if(selected)TISSelectInputSource(source);CFRelease(source);LKKMessage(@"無法停用 LKK",@"請先在系統設定移除 LKK 輸入來源後重試。");return;}}
    BOOL removed=LKKUninstallStopInputMethod() && LKKUninstallRemoveSystemBundle();
    BOOL exists=[[NSFileManager defaultManager] fileExistsAtPath:LKKSystemInstall];
    if(exists){if(disabled)TISEnableInputSource(source);if(selected&&source)TISSelectInputSource(source);if(source)CFRelease(source);LKKMessage(@"尚未解除安裝",@"可能是已取消授權，或其他帳號仍在使用 LKK。已嘗試恢復原本輸入來源。個人資料未變更。");return;}
    if(source)CFRelease(source);
    NSArray *failed=LKKUninstallCleanCaches([NSHomeDirectory() stringByAppendingPathComponent:@"Library"]);
    LKKMessage(removed&&failed.count==0?@"LKK 已解除安裝":@"LKK 程式已移除，部分清理未完成",@"個人詞庫、學習資料、收藏、設定及備份均保留。若系統清單尚有 LKK，登出後重新登入即可刷新。重新安裝時可繼續使用原有資料。");
    [NSApp terminate:nil];
}
- (void)editPrivacy:(id)sender {
    NSView *view=[[[NSView alloc] initWithFrame:NSMakeRect(0,0,390,45)] autorelease];
    NSButton *toggle=[NSButton checkboxWithTitle:@"暫停新的學習、Emoji 紀錄與字數統計" target:nil action:nil]; toggle.frame=NSMakeRect(0,8,390,28); toggle.state=LKKPrivacyMode()?NSControlStateValueOn:NSControlStateValueOff;[view addSubview:toggle];
    NSAlert *alert=LKKDialog(@"隱私模式",view,NO);alert.informativeText=@"既有詞庫與學習資料保留；輸入內容始終在本機處理。";if([alert runModal]==NSAlertFirstButtonReturn)LKKSetFeatureValue(@"PrivacyMode",@(toggle.state==NSControlStateValueOn));
}
- (void)showToolHelp:(id)sender {LKKMessage(@"一點通 · 使用方式",@"按反引號 ` 開啟一點通，選擇工具。輸入範例：\n計算 128*1.05\n長度 10 km mi；溫度 32 f c\nUnicode U+1F49C\n匯率 100 USD TWD\n按 Enter 計算，再按 1 或 Enter 提交。Esc 取消。\n快速短語：在短語設定寫入「今天 {date}，現在 {time}」，從一點通選取時自動展開。");}

- (void)editSmartInput:(id)sender
{
    NSArray *keys=@[@"ShiftToggle",@"TemporaryEnglish",@"SmartSpacing",@"SmartPunctuation",@"PhoneticTolerance",@"PrivacyMode",@"Animations"];
    NSArray *titles=@[@"單按 Shift 並放開：切換中英",@"Control + Command + / 暫時英文",@"智慧間距：你好 macOS",@"智慧標點：輸入（後自動配對）",@"注音無精確解時容錯",@"隱私模式：暫停學習和使用統計",@"Logo 動畫與里程碑彩蛋"];
    NSView *view=[[[NSView alloc] initWithFrame:NSMakeRect(0,0,380,235)] autorelease]; NSMutableArray *buttons=[NSMutableArray array];
    for(NSUInteger i=0;i<keys.count;i++){NSButton *b=[NSButton checkboxWithTitle:titles[i] target:nil action:nil]; b.frame=NSMakeRect(0,203-i*32,380,28); b.state=[LKKFeatureValue(keys[i],i==6?@YES:@NO) boolValue]?NSControlStateValueOn:NSControlStateValueOff; [view addSubview:b]; [buttons addObject:b];}
    NSAlert *alert=LKKDialog(@"智慧輸入",view,NO);alert.informativeText=@"單按 Shift 無須長按；中／英鍵仍可使用 macOS 原生切換。智慧間距可用 Ctrl+Cmd+; 暫停；成對標點在中文模式按 Shift+9 試用。";
    if([alert runModal]==NSAlertFirstButtonReturn) for(NSUInteger i=0;i<keys.count;i++) LKKSetFeatureValue(keys[i],@([(NSButton*)buttons[i] state]==NSControlStateValueOn));
}
- (void)editSkinTone:(id)sender
{
    NSView *view=[[[NSView alloc] initWithFrame:NSMakeRect(0,0,320,40)] autorelease];
    NSArray *values=@[@0,@1,@2,@3,@4,@5];
    NSPopUpButton *popup=LKKPopup(@[@"✋ 預設",@"✋🏻 淺膚色",@"✋🏼 中淺膚色",@"✋🏽 中等膚色",@"✋🏾 中深膚色",@"✋🏿 深膚色"],values,LKKFeatureValue(@"EmojiSkinTone",@0),NSMakeRect(0,4,310,30),view);
    if([LKKDialog(@"Emoji 膚色偏好",view,NO) runModal]==NSAlertFirstButtonReturn) LKKSetFeatureValue(@"EmojiSkinTone",values[popup.indexOfSelectedItem]);
}
- (void)editTheme:(id)sender
{
    NSDictionary *theme=LKKValidatedTheme(LKKFeatureValue(@"Theme",@{})) ?: @{@"Background":@"20162D",@"Foreground":@"FFFFFF",@"Accent":@"603A91"};
    NSView *view=[[[NSView alloc] initWithFrame:NSMakeRect(0,0,380,300)] autorelease];
    LKKThemePreview *preview=[[[LKKThemePreview alloc] init] autorelease]; NSMutableArray *wells=[NSMutableArray array];
    NSArray *keys=@[@"Background",@"Foreground",@"Accent"],*labels=@[@"背景",@"文字",@"選取色"];
    LKKLabel(@"預設主題",NSMakeRect(0,270,140,26),view);NSPopUpButton *preset=[[[NSPopUpButton alloc] initWithFrame:NSMakeRect(155,267,205,28) pullsDown:NO] autorelease];[preset addItemWithTitle:@"自訂"];for(NSDictionary *entry in LKKThemePresets())[preset addItemWithTitle:entry[@"Name"]];preset.target=preview;preset.action=@selector(selectPreset:);[view addSubview:preset];
    for(NSUInteger i=0;i<3;i++){LKKLabel(labels[i],NSMakeRect(0,229-i*36,140,26),view); NSColorWell *well=[[[NSColorWell alloc] initWithFrame:NSMakeRect(155,229-i*36,205,28)] autorelease]; well.color=LKKColorFromHex(theme[keys[i]]); well.target=preview; well.action=@selector(refresh:); [view addSubview:well]; [wells addObject:well];}
    preview.background=wells[0]; preview.foreground=wells[1]; preview.accent=wells[2];
    LKKLabel(@"候選字體大小",NSMakeRect(0,119,140,24),view);NSArray *sizes=@[@18,@22,@26,@30,@36];NSPopUpButton *font=LKKPopup(@[@"18",@"22",@"26",@"30",@"36"],sizes,LKKFeatureValue(@"CandidateFontSize",@18),NSMakeRect(155,115,205,28),view);preview.fontPicker=font;font.target=preview;font.action=@selector(refresh:);
    preview.sample=LKKLabel(@"  1  傳奇    2  輸入法",NSMakeRect(0,60,380,46),view); preview.sample.drawsBackground=YES;
    preview.selected=LKKLabel(@"  3  你好    💜",NSMakeRect(0,10,380,46),view); preview.selected.drawsBackground=YES;[preview refresh:nil];
    NSAlert *alert=LKKDialog(@"主題編輯與預覽",view,YES); [[alert.buttons objectAtIndex:1] setTitle:@"恢復經典"];
    NSModalResponse response=[alert runModal]; if(response==NSAlertSecondButtonReturn){LKKSetFeatureValue(@"Theme",nil);return;} if(response!=NSAlertFirstButtonReturn)return;
    NSMutableDictionary *colors=[NSMutableDictionary dictionary]; for(NSUInteger i=0;i<keys.count;i++){NSString *hex=LKKHexColor([(NSColorWell*)wells[i] color]); if(hex)colors[keys[i]]=hex;}
    NSDictionary *validated=LKKValidatedTheme(colors); if(validated){LKKSetFeatureValue(@"Theme",validated);LKKSetFeatureValue(@"CandidateFontSize",sizes[font.indexOfSelectedItem]);} else LKKMessage(@"色彩對比不足",@"請提高文字與背景、白色文字與選取色的對比。");
}
- (void)exportTheme:(id)sender
{
    NSDictionary *theme=LKKValidatedTheme(LKKFeatureValue(@"Theme",@{})); if(!theme){LKKMessage(@"尚未設定自訂主題",nil);return;}
    NSSavePanel *panel=[NSSavePanel savePanel]; panel.nameFieldStringValue=@"LKK-Theme.plist"; if([panel runModal]==NSModalResponseOK && ![theme writeToURL:panel.URL error:NULL])LKKMessage(@"匯出失敗",nil);
}
- (void)importTheme:(id)sender
{
    NSOpenPanel *panel=[NSOpenPanel openPanel]; panel.allowedFileTypes=@[@"plist"]; if([panel runModal]!=NSModalResponseOK)return;
    NSNumber *size=nil; [panel.URL getResourceValue:&size forKey:NSURLFileSizeKey error:NULL]; NSDictionary *theme=size.unsignedLongLongValue<=4096?LKKValidatedTheme([NSDictionary dictionaryWithContentsOfURL:panel.URL]):nil;
    if(theme)LKKSetFeatureValue(@"Theme",theme);else LKKMessage(@"主題格式無效或色彩對比不足",nil);
}
- (void)refreshRates:(id)sender
{
    NSAlert *alert=[[[NSAlert alloc] init] autorelease]; alert.icon=LKKBrandImage(); alert.messageText=@"更新匯率資料"; alert.informativeText=@"向 Frankfurter 下載固定 TWD 公開參考匯率表，不傳送輸入內容或金額。開啟匯率工具時每兩小時自動檢查；非即時交易牌價。"; [alert addButtonWithTitle:@"更新"]; [alert addButtonWithTitle:@"取消"]; if([alert runModal]!=NSAlertFirstButtonReturn)return;
    NSURLSessionConfiguration *configuration=[NSURLSessionConfiguration ephemeralSessionConfiguration]; configuration.timeoutIntervalForRequest=15; configuration.HTTPCookieStorage=nil; configuration.URLCache=nil;
    NSURLSession *session=[NSURLSession sessionWithConfiguration:configuration];
    [[session dataTaskWithURL:[NSURL URLWithString:@"https://api.frankfurter.dev/v2/rates?base=TWD"] completionHandler:^(NSData *data,NSURLResponse *response,NSError *error){
        NSDictionary *rates=!error && [(NSHTTPURLResponse*)response statusCode]==200?LKKParseRates(data):nil;
        dispatch_async(dispatch_get_main_queue(),^{if(rates){LKKSetFeatureValue(@"CurrencyRates",rates); LKKSetFeatureValue(@"CurrencyFetched",[NSDate date]); LKKMessage(@"匯率資料已更新",@"一點通 → 匯率換算，例如 100 USD TWD。參考匯率，不是臺銀實際買賣價。");}else LKKMessage(@"更新失敗",@"保留既有離線匯率資料。請稍後重試。");});
        [session finishTasksAndInvalidate];
    }] resume];
}
- (void)exportSettings:(id)sender
{
    NSSavePanel *panel=[NSSavePanel savePanel]; panel.nameFieldStringValue=@"LKK-Settings.plist";
    if([panel runModal]==NSModalResponseOK){NSDictionary *record=LKKPortableSettingsRecord(); NSData *data=[NSPropertyListSerialization dataWithPropertyList:record format:NSPropertyListBinaryFormat_v1_0 options:0 error:NULL]; if([data writeToURL:panel.URL options:NSDataWritingAtomic error:NULL])[[NSFileManager defaultManager] setAttributes:@{NSFilePosixPermissions:@0600} ofItemAtPath:panel.URL.path error:NULL];else LKKMessage(@"匯出失敗",nil);}
}
- (void)importSettings:(id)sender
{
    NSOpenPanel *panel=[NSOpenPanel openPanel]; panel.allowedFileTypes=@[@"plist"]; if([panel runModal]!=NSModalResponseOK)return;
    NSNumber *size=nil; [panel.URL getResourceValue:&size forKey:NSURLFileSizeKey error:NULL]; NSDictionary *record=size.unsignedLongLongValue<=1024*1024?[NSDictionary dictionaryWithContentsOfURL:panel.URL]:nil;
    [self importSettingsRecord:record];
}
- (void)importSettingsRecord:(NSDictionary *)record
{
    if(![record isKindOfClass:[NSDictionary class]]||![record[@"Version"] isEqual:@2]||![record[@"Settings"] isKindOfClass:[NSDictionary class]]||![record[@"Native"] isKindOfClass:[NSDictionary class]]){LKKMessage(@"設定檔格式無效",nil);return;}
    NSDictionary *settings=record[@"Settings"]; NSMutableDictionary *validated=[NSMutableDictionary dictionary];
    NSArray *bools=@[@"EmojiSuggestions",@"PrivacyMode",@"ShiftToggle",@"TemporaryEnglish",@"SmartSpacing",@"SmartPunctuation",@"PhoneticTolerance",@"Animations"];
    for(NSString *key in LKKPortableKeys()){id value=settings[key]; if(!value)continue; BOOL ok=NO;
        if([bools containsObject:key])ok=[value isKindOfClass:[NSNumber class]];
        else if([key isEqual:@"EmojiSkinTone"])ok=[value isKindOfClass:[NSNumber class]]&&[value integerValue]>=0&&[value integerValue]<=5;
        else if([key isEqual:@"CandidateFontSize"])ok=[@[@18,@22,@26,@30,@36] containsObject:value];
        else if([key isEqual:@"CandidateAppearance"])ok=[@[@"classic",@"system",@"light",@"dark"] containsObject:value];
        else if([key isEqual:@"Theme"]){value=LKKValidatedTheme(value);ok=value!=nil;}
        else if ([key isEqual:@"QuickPhrases"]) {
            ok = [value isKindOfClass:[NSArray class]] && [value count] <= 300;
            if (ok) for (id item in value) if (!LKKValidQuickPhrase(item)) { ok = NO; break; }
        }
        else if([@[@"CustomSymbols",@"FavoriteSymbols",@"EmojiFavorites"] containsObject:key]){BOOL emoji=[key isEqual:@"EmojiFavorites"];ok=[value isKindOfClass:[NSArray class]]&&[value count]<=(emoji?200:300); if(ok)for(id item in value)if(![item isKindOfClass:[NSString class]]||[item length]>(emoji?64:512)){ok=NO;break;}}
        else if([key isEqual:@"Shortcuts"]){ok=[value isKindOfClass:[NSDictionary class]]; if(ok)for(id k in value)if(![@[@"EmojiSearch",@"EmojiBrowse",@"Symbols",@"Conversion",@"FullWidth",@"TemporaryEnglish",@"SpacingBypass"] containsObject:k]||![value[k] isKindOfClass:[NSString class]]||[value[k] length]!=1||[value[k] characterAtIndex:0]<32||[value[k] characterAtIndex:0]>126){ok=NO;break;}}
        else if([key isEqual:@"AppProfiles"]){ok=[value isKindOfClass:[NSDictionary class]]&&[value count]<=200; NSDictionary *allowed=@{@"Style":@[@"follow",@"vertical",@"horizontal"],@"Emoji":@[@"follow",@"on",@"off"],@"Appearance":@[@"follow",@"classic",@"system",@"light",@"dark"],@"FontSize":@[@0,@18,@22,@26,@30,@36],@"Spacing":@[@"follow",@"off"]}; if(ok)for(id k in value){id profile=value[k];if(![k isKindOfClass:[NSString class]]||![profile isKindOfClass:[NSDictionary class]]||[k length]>255){ok=NO;break;} for(id field in profile){if(![allowed[field] containsObject:profile[field]]){ok=NO;break;}}if(!ok)break;}}
        if(!ok){LKKMessage(@"設定檔包含無效資料",nil);return;} validated[key]=value;
    }
    NSDictionary *native=record[@"Native"]; NSMutableDictionary *files=[NSMutableDictionary dictionary];
    for(NSString *name in LKKNativeSettingFiles()) { id value=native[name]; if(!value)continue; if(![value isKindOfClass:[NSDictionary class]]){LKKMessage(@"原始設定格式無效",nil);return;} NSDictionary *safe=LKKNativeSettings(value); if(safe.count!=[value count]){LKKMessage(@"原始設定格式無效",nil);return;} files[name]=safe; }
    NSAlert *alert=LKKDialog(@"匯入完整設定",nil,NO); alert.informativeText=@"將以選取檔案的原始與擴充設定覆蓋本機同名項目。詞庫請另使用詞庫備份。"; if([alert runModal]!=NSAlertFirstButtonReturn)return;
    // Keep existing unrelated keys. Prepare all originals before changing any file.
    NSMutableDictionary *originals=[NSMutableDictionary dictionary],*changes=[NSMutableDictionary dictionary];
    for(NSString *name in files){NSString *path=LKKNativeSettingPath(name); NSDictionary *old=[NSDictionary dictionaryWithContentsOfFile:path] ?: @{}; originals[name]=old; NSMutableDictionary *merged=[NSMutableDictionary dictionaryWithDictionary:old];[merged addEntriesFromDictionary:files[name]];changes[name]=merged;}
    NSMutableArray *written=[NSMutableArray array]; for(NSString *name in changes){if(![changes[name] writeToFile:LKKNativeSettingPath(name) atomically:YES]){for(NSString *previous in written)[originals[previous] writeToFile:LKKNativeSettingPath(previous) atomically:YES];LKKMessage(@"原始設定匯入失敗",name);return;}[written addObject:name];}
    for(NSString *key in validated)LKKSetFeatureValue(key,validated[key]); if([record[@"Brand"] isKindOfClass:[NSNumber class]])LKKSetBrandMode([record[@"Brand"] integerValue]);
    LKKMessage(@"設定已匯入",@"請重新開啟偏好設定及切換輸入法，使所有原始設定重新載入。");
}
- (void)annualReview:(id)sender
{
    NSDictionary *stats=[NSDictionary dictionaryWithContentsOfFile:[[NSHomeDirectory() stringByAppendingPathComponent:@"Library/Preferences"] stringByAppendingPathComponent:@"io.github.wing.lkkime.YKAFWordCount.plist"]] ?: @{};
    NSArray *parts=[stats[@"MonthlyRecord"] componentsSeparatedByString:@","] ?: @[]; NSMutableDictionary *months=[NSMutableDictionary dictionary]; for(NSUInteger i=0;i+1<parts.count;i+=2)months[parts[i]]=parts[i+1];
    NSInteger year=[[NSCalendar currentCalendar] component:NSCalendarUnitYear fromDate:[NSDate date]];
    NSMutableString *report=[NSMutableString string]; long long total=0; for(NSInteger m=1;m<=12;m++){NSString *key=[NSString stringWithFormat:@"%ld-%02ld",(long)year,(long)m]; long long count=[months[key] longLongValue]; total+=count; [report appendFormat:@"%@  %@\n",key,months[key] ?: @"—"];}
    [report appendFormat:@"\n本年度已記錄：%lld 字元\n僅統計安裝新版後且啟用字數統計的期間。",total]; LKKMessage(@"輸入年度回顧",report);
}

- (void)editLocalList:(NSMenuItem *)sender
{
    NSString *key = [sender representedObject];
    if (![@[@"QuickPhrases",@"CustomSymbols",@"FavoriteSymbols"] containsObject:key]) return;
    BOOL phrases=[key isEqualToString:@"QuickPhrases"]; CGFloat width=phrases?500:385, bottom=phrases?166:0;
    NSView *view = [[[NSView alloc] initWithFrame:NSMakeRect(0,0,width,245+bottom)] autorelease];
    LKKLabel(@"One item per line; stored on this Mac",NSMakeRect(0,219+bottom,width,22),view);
    NSScrollView *scroll = [[[NSScrollView alloc] initWithFrame:NSMakeRect(0,bottom,width,212)] autorelease];
    [scroll setHasVerticalScroller:YES];
    [scroll setBorderType:NSBezelBorder];
    NSTextView *editor = [[[NSTextView alloc] initWithFrame:[[scroll contentView] bounds]] autorelease];
    [editor setRichText:NO];
    [editor setFont:[NSFont systemFontOfSize:14]];
    [editor setString:phrases ? LKKQuickPhrasesForEditor(LKKFeatureList(key)) : [LKKFeatureList(key) componentsJoinedByString:@"\n"]];
    [scroll setDocumentView:editor];
    [view addSubview:scroll];
    LKKPhraseVariableEditor *controller=nil;
    if(phrases){controller=[[[LKKPhraseVariableEditor alloc] init] autorelease];controller.editor=editor;
        LKKLabel(@"可用變數（選擇後插入游標位置）",NSMakeRect(0,139,width,22),view);
        NSPopUpButton *picker=[[[NSPopUpButton alloc] initWithFrame:NSMakeRect(0,106,360,30) pullsDown:NO] autorelease];
        for(NSArray *entry in LKKPhraseVariables())[picker addItemWithTitle:[NSString stringWithFormat:@"%@ · %@ · %@",entry[0],entry[1],LKKExpandPhrase(entry[0],[NSDate date])]];
        [view addSubview:picker];controller.variables=picker;
        NSButton *insert=[NSButton buttonWithTitle:@"插入變數" target:controller action:@selector(insertVariable:)];insert.frame=NSMakeRect(365,106,135,30);[view addSubview:insert];
        NSTextField *preview=[NSTextField wrappingLabelWithString:@""];preview.frame=NSMakeRect(0,5,width,91);preview.font=[NSFont systemFontOfSize:15];[view addSubview:preview];controller.preview=preview;editor.delegate=controller;[controller refreshPreview];
    }
    NSAlert *alert = LKKDialog([sender title],view,NO);
    if (phrases)
        alert.informativeText = @"每行可直接輸入短語，或加上分類與縮寫，例如 [開發 | cli] 命令列介面 CLI。儲存後，從一點通的「搜尋快速短語」輸入開發或 cli 即可找到。日期變數會在使用時展開。";
    while ([alert runModal] == NSAlertFirstButtonReturn) {
        NSArray *entries = phrases ? LKKQuickPhrasesFromEditor(editor.string) : LKKNormalizeLines(editor.string, 300, 64);
        if (entries) {
            LKKSetFeatureValue(key, entries);
            break;
        }
        LKKMessage(@"快速短語格式無效", @"最多 300 條。短語最多 512 字元，分類與縮寫各最多 64 字元，請確認標記及短語內容。");
    }
    editor.delegate=nil;
}

- (void)editEmojiAndShortcuts:(id)sender
{
    NSView *view = [[[NSView alloc] initWithFrame:NSMakeRect(0,0,385,305)] autorelease];
    NSButton *enabled = [NSButton checkboxWithTitle:NSLocalizedString(@"Suggest Emoji in word candidates",nil) target:nil action:nil];
    [enabled setFrame:NSMakeRect(4,270,375,26)];
    [enabled setState:[LKKFeatureValue(@"EmojiSuggestions",@YES) boolValue] ? NSControlStateValueOn : NSControlStateValueOff];
    [view addSubview:enabled];
    LKKLabel(@"Control + Command shortcuts; one ASCII key",NSMakeRect(4,242,375,22),view);
    NSArray *keys = @[@"EmojiSearch",@"EmojiBrowse",@"Symbols",@"Conversion",@"TemporaryEnglish",@"SpacingBypass",@"FullWidth"];
    NSArray *defaults = @[@"e",@"b",@".",@"g",@"/",@";",@" "];
    NSArray *labels = @[@"Emoji search",@"Emoji categories",@"Symbols",@"Traditional to simplified",@"暫時英文",@"暫停／恢復智慧空格",@"Full-width (Shift + Command)"];
    NSMutableArray *fields = [NSMutableArray array];
    for (NSUInteger i=0;i<keys.count;i++) {
        CGFloat y = 208 - i*30;
        LKKLabel([labels objectAtIndex:i],NSMakeRect(4,y,280,22),view);
        NSTextField *field = [[[NSTextField alloc] initWithFrame:NSMakeRect(284,y,90,25)] autorelease];
        NSString *value = LKKShortcut([keys objectAtIndex:i],[defaults objectAtIndex:i]);
        [field setStringValue:[value isEqualToString:@" "] ? @"Space" : value];
        [view addSubview:field];
        [fields addObject:field];
    }
    if ([LKKDialog(@"Emoji and shortcuts",view,NO) runModal] != NSAlertFirstButtonReturn) return;
    NSMutableDictionary *shortcuts = [NSMutableDictionary dictionary];
    NSMutableSet *used = [NSMutableSet set];
    for (NSUInteger i=0;i<keys.count;i++) {
        NSString *value = [[(NSTextField *)[fields objectAtIndex:i] stringValue] lowercaseString];
        if ([value isEqualToString:@"space"]) value = @" ";
        if (value.length != 1 || [value characterAtIndex:0] < 32 || [value characterAtIndex:0] > 126 ||
            (i<6 && [used containsObject:value])) {
            LKKMessage(@"Invalid or duplicate shortcut",@"Choose distinct printable ASCII keys.");
            return;
        }
        if (i<6) [used addObject:value];
        [shortcuts setObject:value forKey:[keys objectAtIndex:i]];
    }
    LKKSetFeatureValue(@"Shortcuts",shortcuts);
    LKKSetFeatureValue(@"EmojiSuggestions",@([enabled state] == NSControlStateValueOn));
}

- (void)editCandidateAppearance:(id)sender
{
    NSView *view = [[[NSView alloc] initWithFrame:NSMakeRect(0,0,330,85)] autorelease];
    NSArray *values = @[@"classic",@"system",@"light",@"dark"];
    LKKLabel(@"Candidate background",NSMakeRect(0,50,150,24),view);
    NSPopUpButton *appearance = LKKPopup(@[@"Classic",@"Follow System",@"Light",@"Dark"],values,LKKFeatureValue(@"CandidateAppearance",@"classic"),NSMakeRect(158,48,170,28),view);
    NSArray *sizes = @[@18,@22,@26,@30,@36];
    LKKLabel(@"Candidate font size",NSMakeRect(0,10,150,24),view);
    NSPopUpButton *font = LKKPopup(@[@"18",@"22",@"26",@"30",@"36"],sizes,LKKFeatureValue(@"CandidateFontSize",@18),NSMakeRect(158,8,170,28),view);
    if ([LKKDialog(@"Candidate appearance",view,NO) runModal] == NSAlertFirstButtonReturn) {
        LKKSetFeatureValue(@"CandidateAppearance",[values objectAtIndex:[appearance indexOfSelectedItem]]);
        LKKSetFeatureValue(@"CandidateFontSize",[sizes objectAtIndex:[font indexOfSelectedItem]]);
    }
}

- (void)editAppProfile:(id)sender
{
    NSOpenPanel *panel = [NSOpenPanel openPanel];
    [panel setTitle:NSLocalizedString(@"Choose an application",nil)];
    [panel setDirectoryURL:[NSURL fileURLWithPath:@"/Applications" isDirectory:YES]];
    [panel setAllowedFileTypes:@[@"app"]];
    [panel setCanChooseDirectories:NO];
    [panel setAllowsMultipleSelection:NO];
    if ([panel runModal] != NSModalResponseOK) return;
    NSString *bundle = [[NSBundle bundleWithURL:[panel URL]] bundleIdentifier];
    if (!bundle.length) { LKKMessage(@"Invalid application",nil); return; }
    NSDictionary *old = LKKAppProfile(bundle);
    NSView *view = [[[NSView alloc] initWithFrame:NSMakeRect(0,0,360,214)] autorelease];
    LKKLabel(@"Candidate layout",NSMakeRect(0,175,170,24),view);
    NSArray *styles = @[@"follow",@"vertical",@"horizontal"];
    NSPopUpButton *style = LKKPopup(@[@"Follow global settings",@"Vertical",@"Horizontal"],styles,[old objectForKey:@"Style"],NSMakeRect(176,175,182,28),view);
    LKKLabel(@"Emoji suggestions",NSMakeRect(0,135,170,24),view);
    NSArray *modes = @[@"follow",@"on",@"off"];
    NSPopUpButton *emoji = LKKPopup(@[@"Follow global settings",@"Enabled",@"Disabled"],modes,[old objectForKey:@"Emoji"],NSMakeRect(176,135,182,28),view);
    LKKLabel(@"Candidate background",NSMakeRect(0,95,170,24),view);
    NSArray *appearances = @[@"follow",@"classic",@"system",@"light",@"dark"];
    NSPopUpButton *appearance = LKKPopup(@[@"Follow global settings",@"Classic",@"Follow System",@"Light",@"Dark"],appearances,[old objectForKey:@"Appearance"],NSMakeRect(176,95,182,28),view);
    LKKLabel(@"Candidate font size",NSMakeRect(0,55,170,24),view);
    NSArray *sizes = @[@0,@18,@22,@26,@30,@36];
    NSPopUpButton *font = LKKPopup(@[@"Follow global settings",@"18",@"22",@"26",@"30",@"36"],sizes,[old objectForKey:@"FontSize"],NSMakeRect(176,55,182,28),view);
    LKKLabel(@"智慧中英間距",NSMakeRect(0,15,170,24),view);
    NSArray *spacingModes=@[@"follow",@"off"];
    NSPopUpButton *spacing=LKKPopup(@[@"Follow global settings",@"Disabled"],spacingModes,[old objectForKey:@"Spacing"],NSMakeRect(176,15,182,28),view);
    NSAlert *alert = LKKDialog(@"App profiles",view,YES);
    [alert setInformativeText:bundle];
    NSModalResponse response = [alert runModal];
    if (response != NSAlertFirstButtonReturn && response != NSAlertSecondButtonReturn) return;
    id saved = LKKFeatureValue(@"AppProfiles",@{});
    NSMutableDictionary *profiles = [saved isKindOfClass:[NSDictionary class]] ? [NSMutableDictionary dictionaryWithDictionary:saved] : [NSMutableDictionary dictionary];
    if (response == NSAlertSecondButtonReturn) [profiles removeObjectForKey:bundle];
    else [profiles setObject:@{@"Style":[styles objectAtIndex:[style indexOfSelectedItem]],@"Emoji":[modes objectAtIndex:[emoji indexOfSelectedItem]],@"Appearance":[appearances objectAtIndex:[appearance indexOfSelectedItem]],@"FontSize":[sizes objectAtIndex:[font indexOfSelectedItem]],@"Spacing":spacingModes[spacing.indexOfSelectedItem]} forKey:bundle];
    LKKSetFeatureValue(@"AppProfiles",profiles);
}

- (id)lkkPhraseService
{
    @try {
        id service = [NSConnection rootProxyForConnectionWithRegisteredName:OPENVANILLA_DO_CONNECTION_NAME host:nil];
        [service setProtocolForProxy:@protocol(OpenVanillaService)];
        return service;
    } @catch (NSException *exception) { return nil; }
}
- (BOOL)ensureLKKBackupFolder
{
    NSString *folder = LKKBackupDirectory();
    NSFileManager *fm = [NSFileManager defaultManager];
    return [fm createDirectoryAtPath:folder withIntermediateDirectories:YES attributes:@{NSFilePosixPermissions:@0700} error:NULL] &&
           [fm setAttributes:@{NSFilePosixPermissions:@0700} ofItemAtPath:folder error:NULL];
}
- (void)backupLocalPhrases:(id)sender
{
    id service = [self lkkPhraseService];
    if (!service || ![self ensureLKKBackupFolder]) { LKKMessage(@"Backup failed",nil); return; }
    NSDateFormatter *formatter = [[[NSDateFormatter alloc] init] autorelease];
    [formatter setDateFormat:@"yyyy-MM-dd-HHmmss"];
    NSString *file = [LKKBackupDirectory() stringByAppendingPathComponent:[NSString stringWithFormat:@"%@-%@.txt",[formatter stringFromDate:[NSDate date]],[[NSUUID UUID] UUIDString]]];
    BOOL ok = NO;
    @try { ok = [service exportUserPhraseDBToFile:file]; } @catch (NSException *exception) {}
    if (ok) ok = [[NSFileManager defaultManager] setAttributes:@{NSFilePosixPermissions:@0600} ofItemAtPath:file error:NULL];
    LKKMessage(ok ? @"Backup saved" : @"Backup failed",ok ? @"Backup contains personal data; keep it private." : nil);
}
- (void)openBackupFolder:(id)sender
{
    if ([self ensureLKKBackupFolder])
        [[NSWorkspace sharedWorkspace] openURL:[NSURL fileURLWithPath:LKKBackupDirectory() isDirectory:YES]];
}
- (void)restoreLocalPhrases:(id)sender
{
    id service = [self lkkPhraseService];
    if (!service) { LKKMessage(@"Restore failed",nil); return; }
    NSOpenPanel *panel = [NSOpenPanel openPanel];
    [panel setDirectoryURL:[NSURL fileURLWithPath:LKKBackupDirectory() isDirectory:YES]];
    [panel setAllowedFileTypes:@[@"txt"]];
    [panel setAllowsMultipleSelection:NO];
    if ([panel runModal] != NSModalResponseOK) return;
    NSAlert *confirm = [[[NSAlert alloc] init] autorelease];
    confirm.icon=LKKBrandImage();
    [confirm setMessageText:NSLocalizedString(@"Restore phrase backup",nil)];
    [confirm setInformativeText:NSLocalizedString(@"Existing phrases are preserved; a recovery backup is made first.",nil)];
    [confirm addButtonWithTitle:NSLocalizedString(@"Restore",nil)];
    [confirm addButtonWithTitle:NSLocalizedString(@"Cancel",nil)];
    if ([confirm runModal] != NSAlertFirstButtonReturn) return;
    BOOL ok = NO;
    @try { ok = [service importUserPhraseDBFromFile:[[panel URL] path]]; } @catch (NSException *exception) {}
    LKKMessage(ok ? @"Restore complete" : @"Restore failed",nil);
}
- (void)showInputStatistics:(id)sender
{
    NSString *path = [[NSHomeDirectory() stringByAppendingPathComponent:@"Library/Preferences"] stringByAppendingPathComponent:@"io.github.wing.lkkime.YKAFWordCount.plist"];
    NSDictionary *stats = [NSDictionary dictionaryWithContentsOfFile:path] ?: @{};
    NSArray *pairs = [[stats objectForKey:@"WeeklyRecord"] componentsSeparatedByString:@","] ?: @[];
    NSMutableDictionary *counts = [NSMutableDictionary dictionary];
    NSInteger maximum = 1;
    for (NSUInteger i=0;i+1<pairs.count;i+=2) {
        NSInteger count = [[pairs objectAtIndex:i] integerValue];
        NSString *stamp = [pairs objectAtIndex:i+1];
        if (count>=0 && stamp.length) [counts setObject:@(count) forKey:stamp];
        maximum = MAX(maximum,count);
    }
    NSView *view = [[[NSView alloc] initWithFrame:NSMakeRect(0,0,360,268)] autorelease];
    NSTextField *total = [NSTextField labelWithString:[NSString stringWithFormat:@"%@: %@",NSLocalizedString(@"Total characters",nil),[stats objectForKey:@"TotalCount"] ?: @"0"]];
    [total setFrame:NSMakeRect(0,240,350,24)]; [view addSubview:total];
    NSCalendar *calendar = [NSCalendar currentCalendar];
    NSDate *today = [calendar startOfDayForDate:[NSDate date]];
    NSDateFormatter *formatter = [[[NSDateFormatter alloc] init] autorelease];
    [formatter setDateStyle:NSDateFormatterShortStyle];
    for (NSInteger i=6;i>=0;i--) {
        NSDate *date = [calendar dateByAddingUnit:NSCalendarUnitDay value:-i toDate:today options:0];
        NSString *stamp = [NSString stringWithFormat:@"%.0f",[date timeIntervalSince1970]];
        NSInteger count = [[counts objectForKey:stamp] integerValue];
        CGFloat y=18+i*30;
        NSTextField *label=[NSTextField labelWithString:[formatter stringFromDate:date]];
        [label setFrame:NSMakeRect(0,y,100,21)]; [view addSubview:label];
        NSLevelIndicator *bar=[[[NSLevelIndicator alloc] initWithFrame:NSMakeRect(104,y+5,180,12)] autorelease];
        [bar setLevelIndicatorStyle:NSLevelIndicatorStyleContinuousCapacity];
        [bar setMinValue:0]; [bar setMaxValue:maximum]; [bar setDoubleValue:count]; [view addSubview:bar];
        NSTextField *number=[NSTextField labelWithString:[NSString stringWithFormat:@"%ld",(long)count]];
        [number setAlignment:NSTextAlignmentRight]; [number setFrame:NSMakeRect(286,y,70,21)]; [view addSubview:number];
    }
    NSAlert *alert = [[[NSAlert alloc] init] autorelease];
    alert.icon=LKKBrandImage();
    [alert setMessageText:NSLocalizedString(@"Input statistics",nil)];
    [alert setInformativeText:NSLocalizedString(@"Local aggregate counts; enable Word Count from the input menu.",nil)];
    [alert setAccessoryView:view];
    [alert addButtonWithTitle:NSLocalizedString(@"OK",nil)];
    [alert runModal];
}
@end
