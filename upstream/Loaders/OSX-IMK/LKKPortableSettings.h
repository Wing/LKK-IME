// SPDX-License-Identifier: BSD-3-Clause
#ifndef LKK_PORTABLE_SETTINGS_H
#define LKK_PORTABLE_SETTINGS_H
#import "LKKFeatureSettings.h"
#import "LKKBrandAppearance.h"

static NSArray *LKKNativeSettingFiles(void) {
    return @[@"io.github.wing.lkkime.plist",@"io.github.wing.lkkime.TraditionalMandarin.plist",@"io.github.wing.lkkime.SmartMandarin.plist",@"io.github.wing.lkkime.Generic-cj-cin.plist",@"io.github.wing.lkkime.Generic-simplex-cin.plist",@"io.github.wing.lkkime.OneKey.plist"];
}
static NSString *LKKNativeSettingPath(NSString *name) { return [[NSHomeDirectory() stringByAppendingPathComponent:@"Library/Preferences"] stringByAppendingPathComponent:name]; }
static NSDictionary *LKKNativeSettings(id original) {
    if(![original isKindOfClass:[NSDictionary class]]) return @{};
    NSArray *keys=@[@"ActivatedAroundFilters",@"ActivatedOutputFilters",@"CandidateCursorAtEndOfTargetBlock",@"CandidateSelectionKeys",@"ClearComposingTextWithEsc",@"ClearReadingBufferAtCompositionError",@"ComposeWhileTyping",@"ComposingTextBufferSize",@"HighlightColor",@"KeyboardLayout",@"ModulesSuppressedFromUI",@"OneDimensionalCandidatePanelStyle",@"PrimaryInputMethod",@"ShouldCheckUpdateOnLaunch",@"ShouldCommitAtMaximumRadicalLength",@"ShouldPlaySoundOnTypingError",@"ShouldUseAllUnicodePlanes",@"ShowCandidateListWithSpace",@"ToggleInputMethodWithControlBackslash",@"UseCharactersSupportedByEncoding",@"UseDynamicFrequency",@"UseOverrideTable",@"ShortcutKey",@"CandidateTextFontHeight"];
    NSMutableDictionary *result=[NSMutableDictionary dictionary];
    for(NSString *key in keys){id v=original[key]; if(!v)continue;
        if([@[@"ActivatedAroundFilters",@"ActivatedOutputFilters",@"ModulesSuppressedFromUI"] containsObject:key]){if(![v isKindOfClass:[NSArray class]]||[v count]>32)continue; BOOL okay=YES; for(id item in v)if(![item isKindOfClass:[NSString class]]||[item length]>100){okay=NO;break;} if(okay)result[key]=v;}
        else if(([v isKindOfClass:[NSString class]]&&[v length]<=128)||[v isKindOfClass:[NSNumber class]])result[key]=v;
    }
    return result;
}
static NSDictionary *LKKPortableSettingsRecord(void) {
    NSMutableDictionary *settings=[NSMutableDictionary dictionary];for(NSString *key in LKKPortableKeys()){id value=LKKFeatureValue(key,nil);if(value)settings[key]=value;}
    NSMutableDictionary *native=[NSMutableDictionary dictionary];for(NSString *name in LKKNativeSettingFiles())native[name]=LKKNativeSettings([NSDictionary dictionaryWithContentsOfFile:LKKNativeSettingPath(name)]);
    return @{@"Version":@2,@"Settings":settings,@"Native":native,@"Brand":@(LKKBrandMode())};
}
#endif
