// [AUTO_HEADER]

#import "OpenVanillaConfig.h"
#import "OpenVanillaLoader.h"
#import "OVIMGenericPackage.h"
#import "OVIMMandarinPackage.h"
#import "OVOFFullWidthCharacterPackage.h"
#import "OVOFHanConvertPackage.h"
#import "OVAFBopomofoCorrectionPackage.h"
#import "OVAFEvalPackage.h"
#import "CVApplicationController.h"
#import "CVNotifyController.h"

#import "YKAFOneKeyPackage.h"

#import "BPMFUserPhraseHelper.h"
#import "LFHTTPRequest.h"
#import "LFCrossDevelopmentTools.h"


#import <zlib.h>

#include <sstream>
#include <set>

#import "LFUtilities.h"
#import "LKKEmojiCatalog.h"
#import "LKKFeatureSettings.h"
#import "LKKLocalTools.h"
#import "LKKPortableSettings.h"
#import "LKKBackupStore.h"

NSString *CVLoaderUpdateCannedMessagesNotification = @"CVLoaderUpdateCannedMessagesNotification";

string FetchDatabaseVersionInfo(OVSQLiteConnection *connection, const string& dbAndTableName)
{
    string result;
    OVSQLiteStatement *statement = connection->prepare("SELECT value FROM %s WHERE KEY = %Q", dbAndTableName.c_str(), "version");
    
    if (statement) {
        if (statement->step() == SQLITE_ROW) {
            result = statement->textOfColumn(0);
            while (statement->step() == SQLITE_ROW) ;
        }
        
        delete statement;
    }
    
    return result;
}


class CVLoaderHookedServiceDelegate : public PVLoaderHookedServiceDelegate {
public:
	virtual void* loaderSpecificDataObjectForName(const string& name)
	{
        if (name == "LKKPrivacyMode") return LKKPrivacyMode() ? this : nullptr;
        if (name == "LKKCurrencyRefresh") {
            // Only an explicit opening of Currency Conversion triggers a fixed public table request.
            // No amount, currency selection, composing text or identifiers are transmitted.
            static BOOL refreshing=NO; static NSDate *lastAttempt=nil;
            NSDate *fetched=LKKFeatureValue(@"CurrencyFetched",nil);
            if(refreshing || ([fetched isKindOfClass:[NSDate class]]&&-[fetched timeIntervalSinceNow]<7200) || (lastAttempt&&-[lastAttempt timeIntervalSinceNow]<60)) return nullptr;
            refreshing=YES; [lastAttempt release];lastAttempt=[[NSDate date] retain];
            NSURLSessionConfiguration *config=[NSURLSessionConfiguration ephemeralSessionConfiguration];config.timeoutIntervalForRequest=15;config.HTTPCookieStorage=nil;config.URLCache=nil;
            NSURLSession *session=[NSURLSession sessionWithConfiguration:config];
            [[session dataTaskWithURL:[NSURL URLWithString:@"https://api.frankfurter.dev/v2/rates?base=TWD"] completionHandler:^(NSData *data,NSURLResponse *response,NSError *error){
                NSDictionary *rates=!error&&[(NSHTTPURLResponse*)response statusCode]==200?LKKParseRates(data):nil;
                dispatch_async(dispatch_get_main_queue(),^{if(rates){LKKSetFeatureValue(@"CurrencyRates",rates);LKKSetFeatureValue(@"CurrencyFetched",[NSDate date]);} refreshing=NO;});[session finishTasksAndInvalidate];
            }] resume]; return nullptr;
        }
        if (name.compare(0,22,"LKKWordCountMilestone:")==0) {
            if (!LKKPrivacyMode() && [LKKFeatureValue(@"Animations",@YES) boolValue] && ![[NSWorkspace sharedWorkspace] accessibilityDisplayShouldReduceMotion]) {
                NSString *count=[NSString stringWithUTF8String:name.substr(22).c_str()];
                [CVNotifyController notify:[NSString stringWithFormat:@"💛  LKK · %@ 字元",count]];
            }
            return nullptr;
        }
        if (name == "LKKPhoneticTolerance") return LKKOption(@"PhoneticTolerance") ? this : nullptr;
        if (name.compare(0,13,"LKKLocalTool:")==0) {
            vector<string> *result = new vector<string>;
            NSString *request=[NSString stringWithUTF8String:name.substr(13).c_str()];
            NSRange split=[request rangeOfString:@":"];
            if(split.location==NSNotFound) return result;
            NSString *action=[request substringToIndex:split.location],*query=[request substringFromIndex:split.location+1],*value=nil;
            if([action isEqual:@"Calculator"]) value=LKKCalculate(query);
            else if([action isEqual:@"Units"]) value=LKKConvertUnits(query);
            else if([action isEqual:@"Unicode"]) value=LKKUnicodeCharacter(query);
            else if([action isEqual:@"Currency"]) {
                NSDictionary *rates=LKKFeatureValue(@"CurrencyRates",@{}); value=LKKCurrencyResult(query,rates);
                if(value.length) value=[NSString stringWithFormat:@"%@\t%@ · Frankfurter",value,LKKCurrencyDate(query,rates) ?: @""];
                else [CVNotifyController notify:@"匯率未取得或格式不符。請在進階功能更新匯率資料。"];
            }
            if(value.length) result->push_back([value UTF8String]);
            return result;
        }
        if (name.compare(0, 17, "LKKEmojiSelected:") == 0) {
            NSString *emoji = [NSString stringWithUTF8String:name.substr(17).c_str()];
            if (emoji) LKKRememberEmoji(emoji);
            return nullptr;
        }
        if (name == "LKKEmojiGroups") {
            vector<string> *result = new vector<string>;
            for (NSString *group in [@[@"Recent",@"Frequent",@"Favorites"] arrayByAddingObjectsFromArray:LKKEmojiGroups()]) {
                NSString *label = [NSString stringWithFormat:@"%@\t%@",group,LFLSTR(group)];
                result->push_back([label UTF8String]);
            }
            return result;
        }
        BOOL exact = name.compare(0, 19, "LKKEmojiCandidates:") == 0;
        BOOL search = name.compare(0, 15, "LKKEmojiSearch:") == 0;
        BOOL browse = name.compare(0, 14, "LKKEmojiGroup:") == 0;
        if (exact || search || browse) {
            NSString *argument = [NSString stringWithUTF8String:name.substr(exact ? 19 : (search ? 15 : 14)).c_str()];
            vector<string> *result = new vector<string>;
            if (!argument) return result;
            if (exact && !LKKEmojiSuggestionsEnabled()) return result;
            if (exact && !argument.length) return result;
            for (NSDictionary *row in LKKEmojiSearch(browse ? @"" : argument, exact, browse ? argument : nil)) {
                NSString *emoji = [row objectForKey:@"emoji"];
                if (exact) result->push_back([emoji UTF8String]);
                else {
                    NSString *label = [NSString stringWithFormat:@"%@\t%@",emoji,[row objectForKey:@"name"]];
                    result->push_back([label UTF8String]);
                }
            }
            if(browse && result->empty() && [@[@"Recent",@"Frequent",@"Favorites"] containsObject:argument])
                [CVNotifyController notify:@"尚無 Emoji 紀錄或收藏。請先選擇 Emoji 或點選星號加入收藏。"];
            return result;
        }
        if (name == "LKKQuickPhrases" || name.compare(0,sizeof("LKKQuickPhrasesSearch:")-1,"LKKQuickPhrasesSearch:")==0) {
            vector<string> *result = new vector<string>;
            BOOL search=name!="LKKQuickPhrases";NSString *query=search?[NSString stringWithUTF8String:name.substr(sizeof("LKKQuickPhrasesSearch:")-1).c_str()]:@"";
            if(query)for(NSString *phrase in LKKSearchQuickPhrases(LKKFeatureList(@"QuickPhrases"),query,[NSDate date]))result->push_back([phrase UTF8String]);
            if(search && result->empty())[CVNotifyController notify:@"找不到符合的快速短語。"];
            return result;
        }
        if (name == "LKKSymbolGroups" || name.compare(0,15,"LKKSymbolGroup:")==0) {
            vector<string> *result=new vector<string>;
            NSArray *categories=[[OpenVanillaLoader sharedInstance] mergedCannedMessagesArray];
            BOOL groups=name=="LKKSymbolGroups";
            NSUInteger selected=NSNotFound;
            if(!groups){NSString *index=[NSString stringWithUTF8String:name.substr(15).c_str()];NSScanner *scanner=[NSScanner scannerWithString:index?:@""];NSInteger number=-1;if([scanner scanInteger:&number]&&scanner.isAtEnd&&number>=0)selected=(NSUInteger)number;}
            for(NSUInteger i=0;i<categories.count;i++){
                NSDictionary *entry=categories[i];if(![entry isKindOfClass:[NSDictionary class]])continue;
                NSArray *items=entry[@"Buttons"]?:entry[@"Messages"];NSString *title=entry[@"Name"];
                if(![items isKindOfClass:[NSArray class]]||!items.count||![title isKindOfClass:[NSString class]])continue;
                if(groups){result->push_back([[NSString stringWithFormat:@"%lu\t%@",(unsigned long)i,title] UTF8String]);continue;}
                if(i==selected){for(id item in items)if([item isKindOfClass:[NSString class]]&&[item length]&&[item length]<=512)result->push_back([item UTF8String]);break;}
            }
            return result;
        }
		if (name == "OneKeyDataCopy") {
			void *copy = 0;
			
			@synchronized([OpenVanillaLoader sharedInstance]) {
				copy = [[OpenVanillaLoader sharedInstance] mergedOneKeyData]->copy();
			}
			
			return copy;
		}
		
		return 0;
	}
};


@interface NSData (LFHTTPFormExtensions)
+ (id)dataAsWWWURLEncodedFormFromDictionary:(NSDictionary *)formDictionary;
@end

@implementation NSData (LFHTTPFormExtensions)
+ (id)dataAsWWWURLEncodedFormFromDictionary:(NSDictionary *)formDictionary
{
    NSMutableString *combinedDataString = [NSMutableString string];
    NSEnumerator *enumerator = [formDictionary keyEnumerator];
    id key;
    id value;
	
    if (key = [enumerator nextObject]) {
        value = [formDictionary objectForKey:key];
        [combinedDataString appendString:[NSString stringWithFormat:@"%@=%@", [(NSString*)key stringByAddingPercentEscapesUsingEncoding:NSUTF8StringEncoding], [value stringByAddingPercentEscapesUsingEncoding:NSUTF8StringEncoding]]];
		
		while ((key = [enumerator nextObject])) {
			value = [formDictionary objectForKey:key];        
			[combinedDataString appendString:[NSString stringWithFormat:@"&%@=%@", [(NSString*)key stringByAddingPercentEscapesUsingEncoding:NSUTF8StringEncoding], [value stringByAddingPercentEscapesUsingEncoding:NSUTF8StringEncoding]]];
		}    		
	}
	
	
    return [combinedDataString dataUsingEncoding:NSUTF8StringEncoding allowLossyConversion:NO];    
}
@end


#define OVLOADER_HTTP_FIRST_FETCH_DELAY			(5.0)			
#define OVLOADER_HTTP_FAIL_RETRY_TIMEINTERVAL	(5.0 * 60.0)  /* 5 min */
#define OVLOADER_HTTP_NEXT_FETCH_TIMEINTERVAL	(30.0 * 60.0)   /* 30 min */
#define OVLOADER_HTTP_CHECK_UPDATE_TIMEINTERVAL	(86400.0)   /* 86400.0 */

#ifdef OVLOADER_USE_SQLITE_CRYPTO
void InitSQLiteCrypto(sqlite3* db);
string FetchSQLiteCERODKey(const string& filename);
#endif

OpenVanillaLoader *OVLSharedInstance = nil;
NSLock *OVLSharedLock = nil;

using namespace OpenVanilla;

@implementation OpenVanillaLoader

#pragma mark Class methods

+ (OpenVanillaLoader*)sharedInstance
{
    if (!OVLSharedInstance) {
        OVLSharedInstance = [[OpenVanillaLoader alloc] init];
    }
    
    return OVLSharedInstance;
}
+ (PVLoader*)sharedLoader
{
    return [[OpenVanillaLoader sharedInstance] loader];
}
+ (PVLoaderService*)sharedLoaderService
{
    return [[OpenVanillaLoader sharedInstance] loaderService];
}
+ (VersionChecker*)sharedVersionChecker
{
    return [[OpenVanillaLoader sharedInstance] versionChecker];
}
+ (NSLock *)sharedLock
{
    if (!OVLSharedLock) {
        OVLSharedLock = [[NSLock alloc] init];
    }

    return OVLSharedLock;
}
+ (void)releaseSharedObjects
{
    [OVLSharedInstance release];
    [OVLSharedLock release];
}
+ (NSString*)locale
{
	// See here http://developer.apple.com/qa/qa2006/qa1391.html
    // We'll return canonical locale names, so zh-Hant and zh-Hans instead of zh_TW and zh_CN
    
    NSArray *languages = [[NSUserDefaults standardUserDefaults] objectForKey:@"AppleLanguages"];
    if ([languages count])
        return [languages objectAtIndex:0];
    
    return @"en";
}

#pragma mark Instance methods

- (id)init
{
	if (self = [super init]) {
		_loaderPolicy = 0;
		_encodingService = 0;
		_loaderService = 0;
		_bundleLoadingSystem = 0;
		_staticModuleLoadingSystem = 0;
		_loader = 0;
		_CINDatabaseService = 0;
		_SQLiteDatabaseService = 0;
		_versionChecker = 0;
		
		_mergedCannedMessagesArray = [NSMutableArray new];
		_mergedOneKeyData = new PVPlistValue(PVPlistValue::Dictionary);
				
		_loaderServiceDelegate = new CVLoaderHookedServiceDelegate;
			
		_userOneKeyPlist = 0;
		_userCannedMessagePlist = 0;
		_userFreeCannedMessageFileTimestamp = new OVFileTimestamp;

		return self;
		
	}
	
	return self;
}
- (void)dealloc
{
    if ([_downloadTask isRunning]) {
        [_downloadTask terminate];        
    }
    
    [_downloadTask release];
    
    [self shutDown];
	
	[_autoUpdateHTTPRequest release];
	[_autoUpdateSignatureHTTPRequest release];
	[_oneKeyDataHTTPRequest release];
	[_cannedMessagesDataHTTPRequest release];
	
	[_mergedCannedMessagesArray release];
	delete _mergedOneKeyData;
	
	if (_userOneKeyPlist) {
		delete _userOneKeyPlist;
	}
	
	if (_userCannedMessagePlist) {
		delete _userCannedMessagePlist;
	}
	
    [super dealloc];
}
- (void)createDatabaseServices
{
	_userPersistence->setDefaultDatabaseConnection(0, "");
	
    if (_CINDatabaseService) {
        delete _CINDatabaseService;
        _CINDatabaseService = 0;
    }
        
    if (_SQLiteDatabaseService) {
        delete _SQLiteDatabaseService;
        _SQLiteDatabaseService = 0;
    }
        
    string resourcePath = [[[NSBundle mainBundle] resourcePath] UTF8String];
    string cinPath = OVPathHelper::PathCat(resourcePath, "DataTables");
    string dbPath = OVPathHelper::PathCat(resourcePath, "Databases");
    string userDataPath = OVDirectoryHelper::UserApplicationSupportDataDirectory(_loaderPolicy->loaderName());
    string userTablePath = OVPathHelper::PathCat(userDataPath, "DataTables");
	
	NSString *libAppSupportPath = [NSSearchPathForDirectoriesInDomains(NSApplicationSupportDirectory, NSLocalDomainMask, YES) objectAtIndex:0];
	
	string libAppSupportLoaderPath = OVPathHelper::PathCat([libAppSupportPath UTF8String], _loaderPolicy->loaderName());
	string libAppSupportDBPath = OVPathHelper::PathCat(libAppSupportLoaderPath, "Databases");
	string supplementDBFile = OVPathHelper::PathCat(libAppSupportDBPath, "Supplement.db");
	
	cerr << supplementDBFile << endl;
	
	string supplementDBVersion;
    string mainDBVersion;

	#ifdef OPENVANILLA_CEROD_DATABASE_FILE
	string dbFile = OVPathHelper::PathCat(dbPath, [OPENVANILLA_CEROD_DATABASE_FILE UTF8String]);
	#else
    string dbFile = OVPathHelper::PathCat(dbPath, _loaderPolicy->defaultDatabaseFileName());
	#endif
    
    // NSLog(@"cin path = %s", cinPath.c_str());
    _CINDatabaseService = new OVCINDatabaseService(cinPath, "*.cin", "", 0);
    if (_CINDatabaseService) {
        if (OVDirectoryHelper::CheckDirectory(userTablePath)) {
            // NSLog(@"user cin path = %s", userTablePath.c_str());
            _CINDatabaseService->addDirectory(userTablePath, "*.cin", "", 0);
        }
        
        // NSLog(@"tables available = %d", _CINDatabaseService->tables().size());
    }
	
    // NSLog(@"db file = %s", dbFile.c_str());
    
    #ifndef OVLOADER_USE_SQLITE_CRYPTO
        _SQLiteDatabaseService = OVSQLiteDatabaseService::Create(dbFile);
        OVSQLiteConnection* dbc = _SQLiteDatabaseService ? _SQLiteDatabaseService->connection() : nullptr;
        if (dbc)
            mainDBVersion = FetchDatabaseVersionInfo(dbc, "cooked_information");
    #else
		#ifdef OPENVANILLA_CEROD_DATABASE_FILE
			dbFile = FetchSQLiteCERODKey(dbFile);
			OVSQLiteConnection* dbc = OVSQLiteConnection::Open(dbFile);
	
			if (OVPathHelper::PathExists(supplementDBFile)) {
				NSLog(@"supplement database file = %s, exists: %d", supplementDBFile.c_str(), OVPathHelper::PathExists(supplementDBFile));

				supplementDBFile = FetchSQLiteCERODKey(supplementDBFile);				
				int attachResult = dbc->execute("ATTACH %Q AS supplement", supplementDBFile.c_str());
                // NSLog(@"attach result: %d", attachResult);

				if (attachResult == SQLITE_OK) {
					NSLog(@"fetching attached db version info");
					supplementDBVersion = FetchDatabaseVersionInfo(dbc, "supplement.cooked_information");                    
				}				
			}
		#else
			OVSQLiteConnection* dbc = OVSQLiteConnection::Open(dbFile);
			InitSQLiteCrypto(dbc->connection());
		#endif
	
        _SQLiteDatabaseService = OVSQLiteDatabaseService::ServiceWithExistingConnection(dbc, true);
        
        if (dbc->execute("PRAGMA synchronous = OFF") == SQLITE_OK) {
            // NSLog(@"pragma executed");
        }
        else {
            // NSLog(@"pragma execution failed");
        }

		mainDBVersion = FetchDatabaseVersionInfo(_SQLiteDatabaseService->connection(), "cooked_information");
	#endif
	
	if (supplementDBVersion.size()) {
		_versionChecker->registerComponentVersion(OPENVANILLA_DATABASE_COMPONENT_NAME, supplementDBVersion, true);            
		NSLog(@"Registered supplement DB '%s' version '%s'", OPENVANILLA_DATABASE_COMPONENT_NAME, supplementDBVersion.c_str());
		
		[_databaseVersion autorelease];
		_databaseVersion = [[NSString alloc] initWithUTF8String:supplementDBVersion.c_str()];
		
		// see if main DB's version is newer!
		if (mainDBVersion.size()) {
			if (VersionNumber(mainDBVersion) >= VersionNumber(supplementDBVersion)) {
				NSLog(@"Detaching supplement DB because it's older");
				dbc->execute("DETACH supplement");
				_versionChecker->registerComponentVersion(OPENVANILLA_DATABASE_COMPONENT_NAME, mainDBVersion, true);                                
				[_databaseVersion autorelease];
				_databaseVersion = [[NSString alloc] initWithUTF8String:mainDBVersion.c_str()];
			}
		}            
	}
	else if (mainDBVersion.size()) {
		_versionChecker->registerComponentVersion(OPENVANILLA_DATABASE_COMPONENT_NAME, mainDBVersion, true);            
		NSLog(@"Registered main DB '%s' version '%s'", OPENVANILLA_DATABASE_COMPONENT_NAME, mainDBVersion.c_str());            

		[_databaseVersion autorelease];
		_databaseVersion = [[NSString alloc] initWithUTF8String:mainDBVersion.c_str()];
	}            	
    
    if (!_SQLiteDatabaseService) {
        NSLog(@"Cannot open database file %s, use in-memory SQLite database instead", dbFile.c_str());
        _SQLiteDatabaseService = OVSQLiteDatabaseService::Create();
    }
	_userPersistence->setDefaultDatabaseConnection(_SQLiteDatabaseService->connection(), "prepopulated_service_data");



	if (!_userCannedMessagePlist) {		
		_userCannedMessagePlist = new PVPropertyList(OVPathHelper::PathCat(userDataPath, "UserCannedMessages.plist"));    
	}
	
	if (!_userOneKeyPlist) {
		_userOneKeyPlist = new PVPropertyList(OVPathHelper::PathCat(userDataPath, "UserOneKey.plist"));
	}
	
}

- (void)_firstTimeUpdateUserData
{
	[self mergeOneKeyData];
	[self mergeCannedMessagesData];
	[[NSNotificationCenter defaultCenter] postNotificationName:CVLoaderUpdateCannedMessagesNotification object:self];	
}

- (void)_addInitializedStaticMoudlePackages
{
    OVModulePackage* pkg;
    OVPathInfo pathInfo = _loaderPolicy->modulePackagePathInfoFromPath("");
    
    pkg = new OVIMMandarinPackage;
    pkg->initialize(&pathInfo, _loaderService);
    _staticModuleLoadingSystem->addInitializedPackage("OVIMMandarinPackage", pkg);
    
    pkg = new OVIMGenericPackage;
    pkg->initialize(&pathInfo, _loaderService);
    _staticModuleLoadingSystem->addInitializedPackage("OVIMGenericPackage", pkg);    
    
    pkg = new OVOFFullWidthCharacterPackage;
    pkg->initialize(&pathInfo, _loaderService);
    _staticModuleLoadingSystem->addInitializedPackage("OVOFFullWidthCharacterPackage", pkg);
    
    pkg = new OVOFHanConvertPackage;    
    pkg->initialize(&pathInfo, _loaderService);
    _staticModuleLoadingSystem->addInitializedPackage("OVOFHanConvertPackage", pkg);
    
    pkg = new OVAFBopomofoCorrectionPackage;    
    pkg->initialize(&pathInfo, _loaderService);
    _staticModuleLoadingSystem->addInitializedPackage("OVAFBopomofoCorrectionPackage", pkg);
	
    pkg = new YKAFOneKeyPackage;
    pkg->initialize(&pathInfo, _loaderService);
    _staticModuleLoadingSystem->addInitializedPackage("YKAFOneKeyPackage", pkg);	
    
    pkg = new OVAFEvalPackage;    
    pkg->initialize(&pathInfo, _loaderService);
    _staticModuleLoadingSystem->addInitializedPackage("OVAFEvalPackage", pkg);	    
}

- (void)reload
{
    [[OpenVanillaLoader sharedLock] lock];

    // finalize loader's inner workings
    _loaderService->logger("OpenVanilla") << "Preparing to reload OpenVanilla" << endl;
    _loader->prepareReload();
    
    // now loader's module package manager is dead, we now refresh the bundle loading system
    _staticModuleLoadingSystem->flushModules();
    _bundleLoadingSystem->unloadAllUnloadables();
	_bundleLoadingSystem->reset();
    _bundleLoadingSystem->rescan(_loaderPolicy);

	
    // reload the databases
    [self createDatabaseServices];
    _loaderService->setCINDatabaseService(_CINDatabaseService);
    _loaderService->setSQLiteDatabaseService(_SQLiteDatabaseService);

    [self _addInitializedStaticMoudlePackages];
    
    _loader->reload();

	// NSLog(@"loaded: %@", [self dynamicallyLoadedModulePackageInfo]);

    [[OpenVanillaLoader sharedLock] unlock];
}
- (bool)start:(NSArray*)loadPaths
{
    NSAutoreleasePool *pool = [NSAutoreleasePool new];
    [[OpenVanillaLoader sharedLock] lock];

    if (_loader)
        return true;
        
    vector<string> cppLoadPaths;

	#ifndef OVLOADER_SUPPRESS_LOADPATHS
	NSEnumerator *loadPathsEnumerator = [loadPaths objectEnumerator];
	NSString *path;
	while (path = [loadPathsEnumerator nextObject]) {
//    for (NSString* path in loadPaths) {
        cppLoadPaths.push_back([path UTF8String]);
	}
	#endif

	NSBundle *bundle = [NSBundle mainBundle];
    NSDictionary *infoDictionary = [bundle infoDictionary];
    NSString *bundleVersion = [infoDictionary objectForKey:@"CFBundleVersion"];
	
    _versionChecker = new VersionChecker;    
    if (bundleVersion) {
        // NSLog(@"%s version %@", OPENVANILLA_LOADER_COMPONENT_NAME, bundleVersion);
        _versionChecker->registerComponentVersion(OPENVANILLA_LOADER_COMPONENT_NAME, [bundleVersion UTF8String]);
    }
	
    _loaderPolicy = new PVLoaderPolicy(cppLoadPaths);
	string loaderUserDataPath = OVDirectoryHelper::UserApplicationSupportDataDirectory(_loaderPolicy->loaderName());

	
	// create user persistence
	string userPersistenceDBPath = OVPathHelper::PathCat(loaderUserDataPath, "UserData.db");
    _userPersistence = new OVLoaderUserPersistence(userPersistenceDBPath);    
    [self createDatabaseServices];

	
	// allows user modules...    
	string userModulePath = OVPathHelper::PathCat(loaderUserDataPath, "Modules");
    // Only bundled modules are loaded by this distribution.
    
    _encodingService = new CVEncodingService;
    
    // since we don't know when Tiger has changed the locale tags, and it's a disaster...
    string naturalLocale = [[OpenVanillaLoader locale] UTF8String];
    
    if (OVWildcard::Match(naturalLocale, "zh_Hant*") || OVWildcard::Match(naturalLocale, "zh-Hant*") || OVWildcard::Match(naturalLocale, "zh-TW*") || OVWildcard::Match(naturalLocale, "zh-HK*") || OVWildcard::Match(naturalLocale, "zh-MO*"))
        naturalLocale = "zh_TW";
        
    if (OVWildcard::Match(naturalLocale, "zh_Hans*") || OVWildcard::Match(naturalLocale, "zh-Hans*") || OVWildcard::Match(naturalLocale, "zh-CN*") || OVWildcard::Match(naturalLocale, "zh-SG*"))
        naturalLocale = "zh_CN";    
    
    _loaderService = new PVLoaderService(naturalLocale, _CINDatabaseService, _SQLiteDatabaseService, 0 /* uses default log emitter */, _encodingService);
	_loaderService->setHookedServiceDelegate(_loaderServiceDelegate);
    _bundleLoadingSystem = new PVBundleLoadingSystem(_loaderPolicy);

    OVPathInfo pathInfo = _loaderPolicy->modulePackagePathInfoFromPath("");
    
    // and we want _staticModuleLoadingSystem to own the packages we created, so that we don't have to worry about them
    _staticModuleLoadingSystem = new PVStaticModulePackageLoadingSystem(pathInfo, true);    
    [self _addInitializedStaticMoudlePackages];
    
    
    vector<PVModulePackageLoadingSystem*> loadingSystems;
    loadingSystems.push_back(_staticModuleLoadingSystem);
    loadingSystems.push_back(_bundleLoadingSystem);

    _loader = new PVLoader(_loaderPolicy, _loaderService, loadingSystems);
    

    OVKeyValueMap kvm = _loader->configKeyValueMap();    
    bool writeConfig = false;

    string platformSummary = SystemInfo::PlatformSummary();
    string loaderVersion;
    loaderVersion = [bundleVersion UTF8String];
    
    if (kvm.stringValueForKey("PlatformSummary") != platformSummary) {
        kvm.setKeyStringValue("PlatformSummary", platformSummary);
        writeConfig = true;        
    }
    
    if (kvm.stringValueForKey("LoaderVersion") != loaderVersion) {
        kvm.setKeyStringValue("LoaderVersion", loaderVersion);
        writeConfig = true;                
    }
    
    if (!kvm.hasKey("UUID")) {
        kvm.setKeyStringValue("UUID", UUIDHelper::CreateUUID());
        writeConfig = true;
    }    
        
    if (writeConfig)
        _loader->syncLoaderConfig(true);
	
	if (!_loader->primaryInputMethod().size()) {
		_loader->setPrimaryInputMethod("SmartMandarin");
        _loader->syncSandwichConfig();
	}

	// NSLog(@"unlocking");
    [[OpenVanillaLoader sharedLock] unlock];
	
	// NSLog(@"scheduling");
	[self performSelectorOnMainThread:@selector(_firstTimeUpdateUserData) withObject:nil waitUntilDone:NO];	
	[self performSelectorOnMainThread:@selector(scheduleDataProvisionServices) withObject:nil waitUntilDone:NO];
	
	sleep(1);

	// NSLog(@"loaded: %@", [self dynamicallyLoadedModulePackageInfo]);
	
    [pool drain];
    return true;
}
- (void)shutDown
{
    [_automaticBackupTimer invalidate];[_automaticBackupTimer release];_automaticBackupTimer=nil;
    [[NSDistributedNotificationCenter defaultCenter] removeObserver:self name:@"io.github.wing.lkkime.BackupScheduleChanged" object:nil];
    [[OpenVanillaLoader sharedLock] lock];

    if (_loader) {
        delete _loader;
        _loader = 0;
    }
        
    if (_staticModuleLoadingSystem) {
        delete _staticModuleLoadingSystem;
        _staticModuleLoadingSystem = 0;
    }
    
    if (_bundleLoadingSystem) {
        delete _bundleLoadingSystem;
        _bundleLoadingSystem = 0;
    }
	
	
    if (_loaderService) {
        delete _loaderService;
        _loaderService = 0;
    }
    
    if (_CINDatabaseService) {
        delete _CINDatabaseService;
        _CINDatabaseService = 0;
    }
    
    if (_SQLiteDatabaseService) {
        delete _SQLiteDatabaseService;
        _SQLiteDatabaseService = 0;
    }
    
    if (_encodingService) {
        delete _encodingService;
        _encodingService = 0;
    }

	
    if (_loaderPolicy) {
        delete _loaderPolicy;
        _loaderPolicy = 0;
    }

    if (_versionChecker) {
        delete _versionChecker;
        _versionChecker = 0;
    }
    
    [[OpenVanillaLoader sharedLock] unlock];
}
- (PVLoader*)loader
{
    return _loader;
}
- (PVLoaderService*)loaderService
{
    return _loaderService;
}
- (NSArray*)identifiersAndLocalizedNamesWithPattern:(NSString*)pattern
{
    NSMutableArray *result = [NSMutableArray array];
    vector<pair<string, string> > rsp = _loader->allModuleIdentifiersAndNames();
    OVWildcard exp{string([pattern UTF8String])};
    
    for (vector<pair<string, string> >::iterator ri = rsp.begin() ; ri != rsp.end() ; ++ri) {
        if (exp.match((*ri).first))
            [result addObject:[NSArray arrayWithObjects:[NSString stringWithUTF8String:(*ri).first.c_str()], [NSString stringWithUTF8String:(*ri).second.c_str()], nil]];
    }
    return result;
}
- (bool)exportUserPhraseDBToFile:(NSString*)path
{
    string ufn = [path UTF8String];
    OVPathInfo pathInfo = _loaderPolicy->modulePackagePathInfoFromPath("");
    OVSQLiteConnection* db = BPMFUserPhraseHelper::OpenUserPhraseDB(&pathInfo, _loaderService);
    if (!db)
        return false;

    bool result = BPMFUserPhraseHelper::Export(db, ufn);
    delete db;
    return result;    
}
- (bool)importUserPhraseDBFromFile:(NSString*)path
{
    string ufn = [path UTF8String];
    OVPathInfo pathInfo = _loaderPolicy->modulePackagePathInfoFromPath("");
    OVSQLiteConnection* db = BPMFUserPhraseHelper::OpenUserPhraseDB(&pathInfo, _loaderService);
    if (!db)
        return false;

    // Make a private, local recovery export before explicit migration/import.
    NSString *folder = [[NSHomeDirectory() stringByAppendingPathComponent:@"Library/Application Support/LKK-IME"] stringByAppendingPathComponent:@"Phrase Backups"];
    NSError *backupError = nil;
    if (![[NSFileManager defaultManager] createDirectoryAtPath:folder withIntermediateDirectories:YES attributes:@{NSFilePosixPermissions:@0700} error:&backupError] ||
        ![[NSFileManager defaultManager] setAttributes:@{NSFilePosixPermissions:@0700} ofItemAtPath:folder error:&backupError]) {
        delete db;
        return false;
    }
    NSString *backup = [folder stringByAppendingPathComponent:[NSString stringWithFormat:@"%@.txt", [[NSUUID UUID] UUIDString]]];
    if (!BPMFUserPhraseHelper::Export(db, [backup fileSystemRepresentation])) {
        delete db;
        return false;
    }
    if (![[NSFileManager defaultManager] setAttributes:@{NSFilePosixPermissions:@0600} ofItemAtPath:backup error:&backupError]) {
        delete db;
        return false;
    }
    bool result = BPMFUserPhraseHelper::Import(db, ufn);
    delete db;

    // flush the config, thus flush its LM cache
    _loader->forceSyncModuleConfigForNextRound("SmartMandarin");
    return result;
}

- (VersionChecker*)versionChecker
{
    return _versionChecker;
}

- (NSString *)databaseVersion
{
	return _databaseVersion;
}

- (OVSQLiteConnection *)_userPhraseDBConnection
{
    if (!_userPhraseDB) {
        OVPathInfo pathInfo = _loaderPolicy->modulePackagePathInfoFromPath("");
        _userPhraseDB = BPMFUserPhraseHelper::OpenUserPhraseDB(&pathInfo, _loaderService);
    }
    
    if (_userPhraseDB) {
    }
    else {
        NSLog(@"Cannot open user phrase DB");
    }
    
    return _userPhraseDB;
}
- (BOOL)userPhraseDBCanProvideService
{
    return !![self _userPhraseDBConnection];
}
- (int)userPhraseDBNumberOfRow
{
	int count = 0;
	
    if (![self _userPhraseDBConnection]) {
        return count;
    }
    
    OVSQLiteStatement *st = _userPhraseDB->prepare("SELECT count(*) FROM user_unigrams");
    if (st) {
        while (st->step() == SQLITE_ROW) {
            count = st->intOfColumn(0);
        }
        delete st;
    }
    
    return count;
}
- (NSDictionary *)userPhraseDBDictionaryAtRow:(int)row
{
    NSMutableDictionary *result = [NSMutableDictionary dictionary];
    if (![self _userPhraseDBConnection]) {
        return result;
    }
        
    OVSQLiteStatement* select = _userPhraseDB->prepare("SELECT * FROM user_unigrams WHERE rowid = %d", row + 1);
    while (select->step() == SQLITE_ROW) {
        // string qstring = select->textOfColumn(0);
        // string current = select->textOfColumn(1);
        // string probability = select->textOfColumn(2);
        // string backoff = select->textOfColumn(3);
        
        [result setObject:[NSString stringWithUTF8String:select->textOfColumn(1)] forKey:@"Text"];
        [result setObject:[NSString stringWithUTF8String:BPMFUserPhraseHelper::BPMFString(string(select->textOfColumn(0))).c_str()] forKey:@"BPMF"];        
    }
        
    return result;
}
- (NSArray *)userPhraseDBReadingsForPhrase:(NSString *)phrase
{
    NSMutableArray *results = [NSMutableArray array];    
    vector<string> codepoints = OVUTF8Helper::SplitStringByCodePoint([phrase UTF8String]);    

    OVSQLiteStatement* select = dynamic_cast<OVSQLiteDatabaseService*>(_loaderService->SQLiteDatabaseService())->connection()->prepare("SELECT qstring FROM unigrams WHERE current = ? ORDER BY probability DESC");
    
    OVKeyValueDataTableInterface* tbl = _loaderService->SQLiteDatabaseService()->createKeyValueDataTableInterface("Mandarin-bpmf-cin");

    vector<vector<string> > phraseBPMFs;
    phraseBPMFs.push_back(vector<string>());
    
	OVWildcard exp("*#");
    for (vector<string>::const_iterator cpi = codepoints.begin() ; cpi != codepoints.end() ; ++cpi) {
        vector<string> bpmfs;
        set<string> dedup;
        
        if (select) {
            select->bindTextToColumn(*cpi, 1);
            while (select->step() == SQLITE_ROW) {
                string b = select->textOfColumn(0);
				
				if (exp.match(b))
					continue;
				
                dedup.insert(b);
                bpmfs.push_back(b);
            }
            select->reset();
        }
        
        
        vector<string> extBpmfs = tbl->keysForValue(*cpi);
        for (vector<string>::iterator ebi = extBpmfs.begin() ; ebi != extBpmfs.end() ; ++ebi) {
            if (dedup.find(*ebi) == dedup.end()) {
                dedup.insert(*ebi);
                bpmfs.push_back(*ebi);
            }
        }
        
        
        if (!bpmfs.size()) {
            bpmfs = tbl->keysForValue("ㄅ");            
        }

        vector<vector<string> > npb;
        for (vector<vector<string> >::const_iterator pbi = phraseBPMFs.begin() ; pbi != phraseBPMFs.end() ; ++pbi) {
            for (vector<string>::const_iterator bi = bpmfs.begin() ; bi != bpmfs.end() ; ++bi) {
                vector<string> newEntry = *pbi;
                newEntry.push_back(BPMF::FromAbsoluteOrderString(*bi).composedString());
                npb.push_back(newEntry);
            }
        }
        phraseBPMFs = npb;
    }    
    
    for (vector<vector<string> >::const_iterator pbi = phraseBPMFs.begin() ; pbi != phraseBPMFs.end() ; ++pbi) {
        [results addObject:[NSString stringWithUTF8String:OVStringHelper::Join(*pbi, ",").c_str()]];
    }
    
	
	if (select) {
		delete select;
	}
	
    return results;
}
- (void)userPhraseDBSave
{
    if ([self _userPhraseDBConnection]) {
		_userPhraseDB->execute("VACUUM");		
        delete _userPhraseDB;
        _userPhraseDB = 0;
    }
    _loader->forceSyncModuleConfigForNextRound("SmartMandarin");    
}
- (string)_qstringFromReading:(NSString *)reading
{
    vector<string> readings = OVStringHelper::Split([reading UTF8String], ',');
    string newReading;
    
    for (vector<string>::const_iterator ri = readings.begin() ; ri != readings.end() ; ++ri) {
        BPMF b = BPMF::FromComposedString(*ri);
        if (b.isEmpty())
            continue;
            
        newReading += b.absoluteOrderString();        
    }
    return newReading;
}
- (void)userPhraseDBSetNewReading:(NSString *)reading forPhraseAtRow:(int)row
{
    if (![self _userPhraseDBConnection]) {
        return;
    }

    _userPhraseDB->execute("UPDATE user_unigrams SET qstring = %Q WHERE rowid = %d", [self _qstringFromReading:reading].c_str(), row + 1);
    _loader->forceSyncModuleConfigForNextRound("SmartMandarin");
}

- (void)userPhraseDBDeleteRow:(int)row
{
    if (![self _userPhraseDBConnection]) {
        return;
    }

	_userPhraseDB->execute("BEGIN");
	_userPhraseDB->execute("CREATE TEMP TABLE uu_temp(a, b, c, d)");
	_userPhraseDB->execute("INSERT INTO uu_temp SELECT * from user_unigrams");
	_userPhraseDB->execute("DELETE FROM uu_temp WHERE rowid = %d", row + 1);
    _userPhraseDB->execute("DELETE FROM user_unigrams");
    _userPhraseDB->execute("INSERT INTO user_unigrams SELECT * from uu_temp");
    _userPhraseDB->execute("DROP TABLE uu_temp");    
	_userPhraseDB->execute("END");
    _loader->forceSyncModuleConfigForNextRound("SmartMandarin");
}
- (void)userPhraseDBAddNewRow:(NSString *)phrase
{
    if (![self _userPhraseDBConnection]) {
        return;
    }
    
    NSString *reading = [[self userPhraseDBReadingsForPhrase:phrase] objectAtIndex:0];
    _userPhraseDB->execute("INSERT INTO user_unigrams (qstring, current, probability, backoff) VALUES (%Q, %Q, %f, %f)", [self _qstringFromReading:reading].c_str(), [phrase UTF8String], -1.0, 0.0);
    
    _loader->forceSyncModuleConfigForNextRound("SmartMandarin");    
}
- (void)userPhraseDBAddNewRows:(NSArray *)array
{
	if (![self _userPhraseDBConnection]) {
        return;
    }
	
	// in theory we need to lock the loader (stop user action) otherwise Manjusri would not be able to write in the cache, but let's not do that for now
	
	_userPhraseDB->execute("BEGIN");
	
	NSString *phrase;
	NSEnumerator *enumerator = [array objectEnumerator];
	while (phrase = [enumerator nextObject]) {
		// NSLog(@"before looking for reading");
		NSString *reading = [[self userPhraseDBReadingsForPhrase:phrase] objectAtIndex:0];
		// NSLog(@"before insert");
		_userPhraseDB->execute("INSERT INTO user_unigrams (qstring, current, probability, backoff) VALUES (%Q, %Q, %f, %f)", [self _qstringFromReading:reading].c_str(), [phrase UTF8String], -1.0, 0.0); 
		
	}
	
	_userPhraseDB->execute("COMMIT");
	
    _loader->forceSyncModuleConfigForNextRound("SmartMandarin");    
}

- (void)userPhraseDBSetPhrase:(NSString *)phrase atRow:(int)row
{
    if (![self _userPhraseDBConnection]) {
        return;
    }
    
    NSString *reading = [[self userPhraseDBReadingsForPhrase:phrase] objectAtIndex:0];
    _userPhraseDB->execute("UPDATE user_unigrams SET qstring = %Q, current = %Q WHERE rowid = %d", [self _qstringFromReading:reading].c_str(), [phrase UTF8String], row + 1);
    _loader->forceSyncModuleConfigForNextRound("SmartMandarin");    
}

- (NSURL *)serverEndpointWithDefaultURLString:(NSString *)str overrideConfigKey:(NSString *)overrideKey
{
    OVKeyValueMap kvm = _loader->configKeyValueMap();
	NSString *urlStr = str;
	
    if (kvm.hasKey([overrideKey UTF8String])) {
		urlStr = [NSString stringWithUTF8String:kvm.stringValueForKey([overrideKey UTF8String]).c_str()];
	}

	return [NSURL URLWithString:urlStr];
}

- (BOOL)_tellIfLastCheckTimeElapsedAndUpdateWithKeyName:(NSString *)key
{
	// NSLog(@"_tellIfLastCheckTimeElapsedAndUpdateWithKeyName:%@", key);
	
    OVKeyValueMap kvm = _loader->configKeyValueMap();

	NSTimeInterval now = [[NSDate date] timeIntervalSince1970];
	NSString *timeStr = [NSString stringWithFormat:@"%f", now];	
    if (!kvm.hasKey([key UTF8String])) {
		kvm.setKeyStringValue([key UTF8String], [timeStr UTF8String]);
		_loader->syncLoaderConfig(true);
		return YES;
	}
	
	NSString *lastChecked = [NSString stringWithUTF8String:kvm.stringValueForKey([key UTF8String]).c_str()];
	
	// NSLog(@"last checked: %@, now: %@, diff: %f", lastChecked, timeStr, now - [lastChecked doubleValue]);
	
	if (now - [lastChecked doubleValue] >= OVLOADER_HTTP_CHECK_UPDATE_TIMEINTERVAL) {
		kvm.setKeyStringValue([key UTF8String], [timeStr UTF8String]);
		_loader->syncLoaderConfig(true);
		return YES;
	}
		
	return NO;
}

- (void)_handleAutoUpdateTimer:(NSTimer *)timer { }

- (void)_handleOneKeyTimer:(NSTimer *)timer { }

- (void)_handleCannedMessagesTimer:(NSTimer *)timer { }

- (void)_launchDownload: (NSString *)actionURL signatureURL: (NSString *)signatureURL changeLogURL:(NSString *)changeLogURL { }

- (BOOL)_validateServerData:(NSData *)data
{
	id plist = [NSPropertyListSerialization propertyListFromData:data mutabilityOption:NSPropertyListImmutable format:NULL errorDescription:NULL];
	
	return [plist isKindOfClass:[NSDictionary class]];
}
- (void)httpRequestDidComplete:(LFHTTPRequest *)request { }
- (void)httpRequest:(LFHTTPRequest *)request didFailWithError:(NSString *)error { }

- (void)scheduleDataProvisionServices
{
    // Local-only backups. No network, daemon or login item is introduced.
    [[NSDistributedNotificationCenter defaultCenter] removeObserver:self name:@"io.github.wing.lkkime.BackupScheduleChanged" object:nil];
    [[NSDistributedNotificationCenter defaultCenter] addObserver:self selector:@selector(lkkBackupScheduleChanged:) name:@"io.github.wing.lkkime.BackupScheduleChanged" object:nil];
    [self lkkBackupScheduleChanged:nil];
}

- (void)lkkBackupScheduleChanged:(NSNotification *)notification {
    [_automaticBackupTimer invalidate];[_automaticBackupTimer release];_automaticBackupTimer=nil;
    if(!LKKBackupFrequency(LKKFeatureValue(@"AutoBackupDays",@0)))return;
    _automaticBackupTimer=[[NSTimer scheduledTimerWithTimeInterval:1800 target:self selector:@selector(lkkAutomaticBackup:) userInfo:nil repeats:YES] retain];
    _automaticBackupTimer.tolerance=300;
    [self lkkAutomaticBackup:nil];
}
- (void)lkkAutomaticBackup:(NSTimer *)timer {
    NSInteger days=LKKBackupFrequency(LKKFeatureValue(@"AutoBackupDays",@0));
    if(_automaticBackupInProgress||!_loaderPolicy||LKKPrivacyMode()||!LKKBackupDue(days,LKKFeatureValue(@"LastAutomaticBackup",nil),[NSDate date]))return;
    OVPathInfo pathInfo=_loaderPolicy->modulePackagePathInfoFromPath("");
    NSString *source=[NSString stringWithUTF8String:OVPathHelper::PathCat(pathInfo.writablePath,"SmartMandarinUserData.db").c_str()];
    if(!source.length||![[NSFileManager defaultManager] fileExistsAtPath:source])return;
    NSDictionary *settings=LKKPortableSettingsRecord();_automaticBackupInProgress=YES;
    dispatch_async(dispatch_get_global_queue(QOS_CLASS_UTILITY,0),^{@autoreleasepool{
        NSString *temp=LKKBackupPrivateTemp();BOOL written=NO;
        if(temp){
            NSString *snapshot=[temp stringByAppendingPathComponent:@"snapshot.sqlite"],*phrases=[temp stringByAppendingPathComponent:@"phrases.txt"];
            if(LKKBackupCopySQLite(source,snapshot)){
                OVSQLiteConnection *db=OVSQLiteConnection::Open(snapshot.fileSystemRepresentation);
                BOOL exported=db&&BPMFUserPhraseHelper::Export(db,phrases.fileSystemRepresentation);delete db;
                if(exported){NSData *data=LKKBackupArchiveData(settings,LKKBackupReadBounded(phrases,LKKBackupMaxPhraseBytes),[NSDate date]);
                    NSString *folder=LKKAutoBackupDirectory();
                    if(data && !LKKPrivacyMode() && LKKBackupFrequency(LKKFeatureValue(@"AutoBackupDays",@0)) && LKKBackupPrivateDirectory(folder)){
                        NSString *filename=[NSString stringWithFormat:@"LKK-Auto-%@.lkkbackup",[[NSUUID UUID] UUIDString]];
                        written=LKKBackupWritePrivate(data,[folder stringByAppendingPathComponent:filename]);
                        if(written)LKKBackupPrune(folder,LKKBackupRetention(LKKFeatureValue(@"AutoBackupRetain",@10)));
                    }
                }
            }
            [[NSFileManager defaultManager] removeItemAtPath:temp error:NULL];
        }
        dispatch_async(dispatch_get_main_queue(),^{_automaticBackupInProgress=NO;if(written)LKKSetFeatureValue(@"LastAutomaticBackup",[NSDate date]);});
    }});
}

- (void)mergeCannedMessagesData
{
	@synchronized(self) {	
		[_mergedCannedMessagesArray removeAllObjects];

        // Replace retired vendor-provided lists with small, independently
        // curated Unicode symbol grids. These are entirely local.
        NSArray *categories = @[
            @[LFLSTR(@"Punctuation"), @[@"，",@"。",@"、",@"；",@"：",@"？",@"！",@"「",@"」",@"『",@"』",@"（",@"）",@"《",@"》",@"〈",@"〉",@"【",@"】",@"〔",@"〕",@"…",@"—",@"～",@"．",@"·"]],
            @[LFLSTR(@"Math symbols"), @[@"＋",@"－",@"×",@"÷",@"＝",@"≠",@"≈",@"≤",@"≥",@"±",@"∞",@"√",@"∑",@"∏",@"∫",@"∂",@"∇",@"∈",@"∉",@"⊂",@"⊃",@"∪",@"∩",@"π",@"°",@"‰"]],
            @[LFLSTR(@"Arrows"), @[@"←",@"→",@"↑",@"↓",@"↔",@"↕",@"↖",@"↗",@"↘",@"↙",@"⇐",@"⇒",@"⇑",@"⇓",@"⇔",@"↩",@"↪",@"➔",@"➜",@"➝"]],
            @[LFLSTR(@"Currency and units"), @[@"＄",@"¢",@"£",@"€",@"¥",@"₩",@"₽",@"₹",@"₿",@"％",@"℃",@"℉",@"㎏",@"㎝",@"㎞",@"㎡",@"㎥",@"㏄",@"㍑"]],
            @[LFLSTR(@"Shapes and marks"), @[@"○",@"●",@"◎",@"◇",@"◆",@"□",@"■",@"△",@"▲",@"▽",@"▼",@"☆",@"★",@"※",@"✓",@"✗",@"§",@"¶",@"©",@"®",@"™"]]
        ];
        for (NSArray *category in categories)
            [_mergedCannedMessagesArray addObject:@{@"Name":[category objectAtIndex:0], @"IsSymbolButtonList":@"true", @"Buttons":[category objectAtIndex:1]}];
        for (NSArray *entry in @[@[@"Favorite symbols",@"FavoriteSymbols"],@[@"Custom symbols",@"CustomSymbols"]]) {
            NSArray *items = LKKFeatureList([entry objectAtIndex:1]);
            if (items.count) [_mergedCannedMessagesArray addObject:@{@"Name":LFLSTR([entry objectAtIndex:0]),@"Messages":items}];
        }
        NSMutableArray *quickPhrases = [NSMutableArray array];
        for (id entry in LKKFeatureList(@"QuickPhrases"))
            if (LKKValidQuickPhrase(entry)) [quickPhrases addObject:LKKQuickPhraseText(entry)];
        if (quickPhrases.count)
            [_mergedCannedMessagesArray addObject:@{@"Name":LFLSTR(@"Quick phrases"),@"Messages":quickPhrases}];
	
	
		string localDT = OVDateTimeHelper::LocalDateTimeString();
		
		PVPlistValue msgArray(PVPlistValue::Array);    
		PVPlistValue* pvs[2];
		pvs[0] = nullptr;
		pvs[1] = _userCannedMessagePlist->rootDictionary();
		
		for (size_t pi = 0 ; pi < 2 ; pi++) {
			if (!pvs[pi] || pvs[pi]->type() != PVPlistValue::Dictionary)
				continue;
			PVPlistValue* msgs = pvs[pi]->valueForKey("CannedMessages");    
			if (msgs) {    
				for (size_t i = 0 ; i < msgs->arraySize() ; i++) {
					PVPlistValue* category = msgs->arrayElementAtIndex(i);
					
					string notBefore = category->stringValueForKey("NotBefore");
					if (notBefore.length() && localDT < notBefore) {
						continue;
					}
					
					string notAfter = category->stringValueForKey("NotAfter");
					if (notAfter.length() && localDT > notAfter) {
						continue;
					}
					
					msgArray.addArrayElement(category);
				}
			}
		}
		
		vector<string> userMessages;
		ifstream ifs;
		ifs.open([self userFreeCannedMessagePath].c_str(), ifstream::in);
		
		if (ifs.good()) {
			// ignore the first line
			string emptyLine;
			getline(ifs, emptyLine);
		}
		
		while (ifs.good()) {
			string line;
			getline(ifs, line);
			if (line.length()) {
				userMessages.push_back(line);
			}
		}
		ifs.close();
		
		if (userMessages.size()) {
			PVPlistValue userCategory(PVPlistValue::Dictionary);
			userCategory.setKeyValue("Name", [LFLSTR(@"User Defined") UTF8String]);
			PVPlistValue messages(PVPlistValue::Array);
			for (vector<string>::iterator umi = userMessages.begin() ; umi != userMessages.end() ; ++umi) {
				PVPlistValue msg(*umi);
				messages.addArrayElement(&msg);
			}
			userCategory.setKeyValue("Messages", &messages);
			msgArray.addArrayElement(&userCategory);
		}    
		
		PVPlistValue newData(PVPlistValue::Dictionary);
		newData.setKeyValue("CannedMessages", &msgArray);    
	
		stringstream sst;
		sst << newData;
		
		const string &s = sst.str();
		const char *ndc = s.c_str();
		
	
		NSData *cmData = [NSData dataWithBytesNoCopy:(void*)ndc length:s.length() freeWhenDone:NO];		
		id cmPlist = [NSPropertyListSerialization propertyListFromData:cmData mutabilityOption:NSPropertyListMutableContainersAndLeaves format:NULL errorDescription:NULL];
		if (cmPlist) {
			NSArray *a = [cmPlist objectForKey:@"CannedMessages"];
			if (a) {
				if ([a isKindOfClass:[NSArray class]]) {
					[_mergedCannedMessagesArray addObjectsFromArray:a];
				}
			}
		}
	}
	
	[[NSNotificationCenter defaultCenter] postNotificationName:CVLoaderUpdateCannedMessagesNotification object:self];	
}

- (NSArray *)mergedCannedMessagesArray;
{
	@synchronized(self) {
		return _mergedCannedMessagesArray;
	}
}

- (void)syncUserCannedMessages
{
    // The feature settings are shared with the Preferences helper.
    static NSArray *lastLocalSettings = nil;
    NSArray *localSettings = @[LKKFeatureList(@"FavoriteSymbols"), LKKFeatureList(@"CustomSymbols"), LKKFeatureList(@"QuickPhrases")];
    BOOL localChanged = ![lastLocalSettings isEqualToArray:localSettings];
    if (localChanged) {
        [lastLocalSettings release];
        lastLocalSettings = [localSettings copy];
    }
	string path = [self userFreeCannedMessagePath];
	
	if (!OVPathHelper::PathExists(path)) {
		// populate the file with UTF-8 BOM
		FILE* stream = OVFileHelper::OpenStream(path, "w");
		if (stream) {
			NSString *BOMLine = LFLSTR(@"BOM-LINE");
			NSString *exampleLine = LFLSTR(@"EXAMPLE-LINE");
			
			fputs([BOMLine UTF8String], stream);
			fputs("\n", stream);
			fputs([exampleLine UTF8String], stream);
			fputs("\n", stream);
			
			fclose(stream);
		}
	}
	
	bool shouldMerge = localChanged;
	OVFileTimestamp newTS = OVPathHelper::TimestampForPath(path);

	if (newTS > *_userFreeCannedMessageFileTimestamp) {
		*_userFreeCannedMessageFileTimestamp = newTS;
		shouldMerge = true;
	}
	
	if (_userCannedMessagePlist->shouldReadSync()) {
		_userCannedMessagePlist->readSync();
		shouldMerge = true;
	}
	
	if (shouldMerge) {
		[self mergeCannedMessagesData];
	}
}

- (const string)userFreeCannedMessagePath
{
    string appDataDir = OVDirectoryHelper::UserApplicationSupportDataDirectory(_loaderPolicy->loaderName());
    OVDirectoryHelper::CheckDirectory(appDataDir);    
    return OVPathHelper::PathCat(appDataDir, "UserCannedMessages.txt");        
}

- (void)mergeOneKeyData
{
    @synchronized (self) {
        // Do not read or execute historical vendor services.
        _mergedOneKeyData->removeAllKeysAndValues();
        PVPlistValue features(PVPlistValue::Array);
        PVPlistValue symbols(PVPlistValue::Dictionary);
        PVPlistValue titles(PVPlistValue::Dictionary);
        titles.setKeyValue("en", "Symbols");
        titles.setKeyValue("zh_TW", "符號表");
        titles.setKeyValue("zh_CN", "符号表");
        symbols.setKeyValue("Title", &titles);
        symbols.setKeyValue("Action", "OpenSymbols");
        symbols.setKeyValue("IsVendorFeature", "true");
        features.addArrayElement(&symbols);
        PVPlistValue searchFeature(PVPlistValue::Dictionary);
        PVPlistValue searchTitles(PVPlistValue::Dictionary);
        searchTitles.setKeyValue("en", "Emoji search");
        searchTitles.setKeyValue("zh_TW", "Emoji 搜尋");
        searchTitles.setKeyValue("zh_CN", "Emoji 搜索");
        searchFeature.setKeyValue("Title", &searchTitles);
        searchFeature.setKeyValue("Action", "EmojiSearch");
        searchFeature.setKeyValue("RequiresInput", "true");
        searchFeature.setKeyValue("IsVendorFeature", "true");
        PVPlistValue hint(PVPlistValue::Dictionary);
        hint.setKeyValue("en", "Type a keyword; tap Shift between Chinese and English; Enter searches");
        hint.setKeyValue("zh_TW", "輸入關鍵字，單按 Shift 切換中英，Enter 搜尋");
        hint.setKeyValue("zh_CN", "输入关键词，单按 Shift 切换中英，Enter 搜索");
        searchFeature.setKeyValue("InputPromptDescription", &hint);
        features.addArrayElement(&searchFeature);
        PVPlistValue browseFeature(PVPlistValue::Dictionary);
        PVPlistValue browseTitles(PVPlistValue::Dictionary);
        browseTitles.setKeyValue("en", "Emoji categories");
        browseTitles.setKeyValue("zh_TW", "Emoji 分類");
        browseTitles.setKeyValue("zh_CN", "Emoji 分类");
        browseFeature.setKeyValue("Title", &browseTitles);
        browseFeature.setKeyValue("Action", "EmojiBrowse");
        browseFeature.setKeyValue("IsVendorFeature", "true");
        features.addArrayElement(&browseFeature);
        PVPlistValue phrasesFeature(PVPlistValue::Dictionary);
        PVPlistValue phrasesTitles(PVPlistValue::Dictionary);
        phrasesTitles.setKeyValue("en","Quick phrases");
        phrasesTitles.setKeyValue("zh_TW","快速短語");
        phrasesTitles.setKeyValue("zh_CN","快速短语");
        phrasesFeature.setKeyValue("Title",&phrasesTitles);
        phrasesFeature.setKeyValue("Action","QuickPhrases");
        phrasesFeature.setKeyValue("IsVendorFeature","true");
        features.addArrayElement(&phrasesFeature);

        const char *tools[][5] = {{"Calculator","Calculator","快速計算","128*1.05","例如 128*1.05 或 (2+3)*4。Enter 計算，Esc 取消。"},{"Units","Unit conversion","單位／溫度換算","10 km mi","格式：數值 原單位 目標單位，例如 10 km mi 或 32 f c。"},{"Unicode","Unicode character","Unicode 字元","U+1F49C","輸入十六進位碼，例如 U+1F49C（紫色愛心）。"},{"Currency","Currency conversion","匯率換算","100 USD TWD","例如 100 USD TWD。開啟工具時檢查匯率快取，金額不傳送。"}};
        for (const auto& tool : tools) {
            PVPlistValue feature(PVPlistValue::Dictionary), title(PVPlistValue::Dictionary), prompt(PVPlistValue::Dictionary);
            title.setKeyValue("en",tool[1]); title.setKeyValue("zh_TW",tool[2]); title.setKeyValue("zh_CN",tool[2]);
            prompt.setKeyValue("en",tool[3]); prompt.setKeyValue("zh_TW",tool[4]); prompt.setKeyValue("zh_CN",tool[4]);
            feature.setKeyValue("Title",&title); feature.setKeyValue("Action",tool[0]); feature.setKeyValue("RequiresInput","true");
            feature.setKeyValue("RecordsKeyStrokeOnly","true"); feature.setKeyValue("IsVendorFeature","true"); feature.setKeyValue("InputPrompt",&title); feature.setKeyValue("InputPromptDescription",&prompt);
            features.addArrayElement(&feature);
        }
        PVPlistValue quickSearch(PVPlistValue::Dictionary),quickTitle(PVPlistValue::Dictionary);
        quickTitle.setKeyValue("en","Search quick phrases");quickTitle.setKeyValue("zh_TW","搜尋快速短語");quickTitle.setKeyValue("zh_CN","搜索快速短语");
        quickSearch.setKeyValue("Title",&quickTitle);quickSearch.setKeyValue("Action","QuickPhraseSearch");quickSearch.setKeyValue("RequiresInput","true");quickSearch.setKeyValue("IsVendorFeature","true");quickSearch.setKeyValue("InputPromptDescription",&hint);features.addArrayElement(&quickSearch);

        // Optional user snippets may only insert literal local text.
        PVPlistValue *userFeatures = _userOneKeyPlist->rootDictionary()->valueForKey("Features");
        if (userFeatures && userFeatures->type() == PVPlistValue::Array) {
            for (size_t i = 0; i < userFeatures->arraySize(); ++i) {
                PVPlistValue *feature = userFeatures->arrayElementAtIndex(i);
                if (feature && feature->type() == PVPlistValue::Dictionary &&
                    feature->stringValueForKey("Action") == "InsertText" &&
                    !feature->isKeyTrue("RequiresInput") &&
                    feature->stringValueForKey("Text").size() <= 4096)
                    features.addArrayElement(feature);
            }
        }
        _mergedOneKeyData->setKeyValue("Features", &features);
    }
}

- (PVPlistValue *)mergedOneKeyData
{
	return _mergedOneKeyData;
}

- (void)syncUserOneKeyData
{
    if (_userOneKeyPlist->shouldReadSync()) {
        _userOneKeyPlist->readSync();
		[self mergeOneKeyData];
    }
}


- (NSArray *)dynamicallyLoadedModulePackageInfo
{
	NSMutableArray *result = [NSMutableArray array];
	
	set<string> excluded;	
	vector<string> excludedList = _loader->excludedModulePackages();
	for (vector<string>::const_iterator ei = excludedList.begin() ; ei != excludedList.end() ; ++ei) {
		excluded.insert(*ei);
	}
	
	vector<string> pkgNames;
	
	pkgNames = _bundleLoadingSystem->availablePackages();
	for (vector<string>::const_iterator pi = pkgNames.begin() ; pi != pkgNames.end() ; ++pi) {
		string localizedName = *pi;
		OVPathInfo info = _bundleLoadingSystem->pathInfoForPackage(*pi, _loaderPolicy);
		
		[result addObject:[NSDictionary dictionaryWithObjectsAndKeys:
						   [NSString stringWithUTF8String:(*pi).c_str()], OVServiceLoadedModulePackageIdentifierKey,
						   [NSString stringWithUTF8String:localizedName.c_str()], OVServiceLoadedModulePackageLocalizedNameKey,
						   [NSString stringWithUTF8String:info.loadedPath.c_str()], OVServiceLoadedModulePackageBundlePathKey,
						   ((excluded.find(*pi) == excluded.end()) ? (id)kCFBooleanTrue : (id)kCFBooleanFalse), OVServiceLoadedModulePackageEnabledKey,
						   nil]];							
	}
	
	
	return result;
}

- (void)setBlackListOfPackageIdentifers:(NSArray *)inIdentifiers
{
	vector<string> list;
	NSEnumerator *ie = [inIdentifiers objectEnumerator];
	while (NSString *i = [ie nextObject]) {
		list.push_back([i UTF8String]);
	}
	
	_loader->setExcludedModulePackages(list);
}

@end


