// SPDX-License-Identifier: BSD-3-Clause
// Tests the original loader, context and candidate panel without registering an IME.
#define OV_USE_SQLITE
#include <PlainVanilla/PlainVanilla.h>
#include "OVIMMandarinPackage.h"
#include "OVIMGenericPackage.h"
#include "YKAFOneKeyPackage.h"
#include "BPMFUserPhraseHelper.h"
#include <memory>
#include <fstream>
#include <sstream>
#include <stdexcept>

using namespace OpenVanilla;

class TestEmojiHook : public PVLoaderHookedServiceDelegate {
public:
    bool selected = false;
    bool configuredPhrases = false;
    void* loaderSpecificDataObjectForName(const std::string& name) override {
        if (name == "LKKEmojiCandidates:你好")
            return new std::vector<std::string>{"💜"};
        if (name == "LKKEmojiSelected:💜") selected = true;
        if (name == "LKKEmojiGroups") return new std::vector<std::string>{"Smileys & Emotion\t表情"};
        if (name == "LKKEmojiGroup:Smileys & Emotion" || name == "LKKEmojiSearch:你好" || name == "LKKEmojiSearch:heart")
            return new std::vector<std::string>{"💜\t紫色愛心"};
        if (name == "LKKLocalTool:Calculator:128*1.05") return new std::vector<std::string>{"134.4"};
        if (name == "LKKSymbolGroups") return new std::vector<std::string>{"0\t標點符號"};
        if (name == "LKKSymbolGroup:0") return new std::vector<std::string>{"，","。","、"};
        if (name == "LKKQuickPhrases") return configuredPhrases ? new std::vector<std::string>{"測試短語"} : new std::vector<std::string>;
        if (name == "LKKQuickPhrasesSearch:hello") return new std::vector<std::string>{"hello world"};
        if (name == "OneKeyDataCopy") {
            auto* data = new PVPlistValue(PVPlistValue::Dictionary);
            PVPlistValue features(PVPlistValue::Array);
            for (const auto& action : {"EmojiBrowse","EmojiSearch","Calculator","OpenSymbols","QuickPhrases","QuickPhraseSearch"}) {
                PVPlistValue feature(PVPlistValue::Dictionary);
                feature.setKeyValue("Title",action);
                feature.setKeyValue("Action",action);
                feature.setKeyValue("IsVendorFeature","true");
                if (std::string(action)=="EmojiSearch" || std::string(action)=="Calculator" || std::string(action)=="QuickPhraseSearch") feature.setKeyValue("RequiresInput","true");
                if (std::string(action)=="Calculator") feature.setKeyValue("RecordsKeyStrokeOnly","true");
                features.addArrayElement(&feature);
            }
            data->setKeyValue("Features",&features);
            return data;
        }
        return nullptr;
    }
};
class TestPolicy : public PVLoaderPolicy {
    std::string root;
public:
    explicit TestPolicy(const std::string& path) : PVLoaderPolicy({}), root(path) {}
    const OVPathInfo modulePackagePathInfoFromPath(const std::string&) override {
        return {root, root, root};
    }
    const std::string propertyListPathFromIdentifier(const std::string& id) override {
        return root + "/" + id + ".plist";
    }
    const std::string propertyListPathForLoader() override {
        return root + "/loader.plist";
    }
};

static void require(bool condition, const char* message) {
    if (!condition) throw std::runtime_error(message);
}

static bool press(PVLoaderContext& context, unsigned int key, unsigned int modifiers = 0) {
    OVKey event(new PVKeyImpl(key, modifiers));
    return context.handleKeyEvent(&event);
}

// Hand-authored, synthetic examples; no user text or corpus is read.
static void measureCandidateBaseline(PVLoaderContext& context, const char* corpusPath) {
    using namespace Formosa::Mandarin;
    const std::vector<std::pair<std::string,std::vector<std::string>>> corpus={
        {"你好",{"ㄋㄧˇ","ㄏㄠˇ"}},{"台灣",{"ㄊㄞˊ","ㄨㄢ"}},{"今天",{"ㄐㄧㄣ","ㄊㄧㄢ"}},
        {"明天",{"ㄇㄧㄥˊ","ㄊㄧㄢ"}},{"謝謝",{"ㄒㄧㄝˋ","ㄒㄧㄝˋ"}},{"工作",{"ㄍㄨㄥ","ㄗㄨㄛˋ"}},
        {"會議",{"ㄏㄨㄟˋ","ㄧˋ"}},{"學習",{"ㄒㄩㄝˊ","ㄒㄧˊ"}},{"輸入法",{"ㄕㄨ","ㄖㄨˋ","ㄈㄚˇ"}},
        {"電腦",{"ㄉㄧㄢˋ","ㄋㄠˇ"}},{"快樂",{"ㄎㄨㄞˋ","ㄌㄜˋ"}},{"朋友",{"ㄆㄥˊ","ㄧㄡˇ"}}
    };
    using Sample = std::pair<std::string, std::vector<std::string>>;
    const std::vector<Sample> homophones = {
        {"權利", {"ㄑㄩㄢˊ","ㄌㄧˋ"}}, {"試驗", {"ㄕˋ","ㄧㄢˋ"}},
        {"公式", {"ㄍㄨㄥ","ㄕˋ"}}, {"聚會", {"ㄐㄩˋ","ㄏㄨㄟˋ"}}
    };
    const std::vector<Sample> contextPhrases = {
        {"公式推導", {"ㄍㄨㄥ","ㄕˋ","ㄊㄨㄟ","ㄉㄠˇ"}},
        {"重設密碼", {"ㄔㄨㄥˊ","ㄕㄜˋ","ㄇㄧˋ","ㄇㄚˇ"}},
        {"行使權利", {"ㄒㄧㄥˊ","ㄕˇ","ㄑㄩㄢˊ","ㄌㄧˋ"}},
        {"掌握權力", {"ㄓㄤˇ","ㄨㄛˋ","ㄑㄩㄢˊ","ㄌㄧˋ"}},
        {"進行試驗", {"ㄐㄧㄣˋ","ㄒㄧㄥˊ","ㄕˋ","ㄧㄢˋ"}},
        {"公開實驗", {"ㄍㄨㄥ","ㄎㄞ","ㄕˊ","ㄧㄢˋ"}},
        {"數學公式", {"ㄕㄨˋ","ㄒㄩㄝˊ","ㄍㄨㄥ","ㄕˋ"}},
        {"安排聚會", {"ㄢ","ㄆㄞˊ","ㄐㄩˋ","ㄏㄨㄟˋ"}},
        {"明天早上一起開會", {"ㄇㄧㄥˊ","ㄊㄧㄢ","ㄗㄠˇ","ㄕㄤˋ","ㄧˋ","ㄑㄧˇ","ㄎㄞ","ㄏㄨㄟˋ"}}
    };
    const std::vector<Sample> properNames = {
        {"台北車站", {"ㄊㄞˊ","ㄅㄟˇ","ㄔㄜ","ㄓㄢˋ"}},
        {"日月潭", {"ㄖˋ","ㄩㄝˋ","ㄊㄢˊ"}},
        {"中央研究院", {"ㄓㄨㄥ","ㄧㄤ","ㄧㄢˊ","ㄐㄧㄡˋ","ㄩㄢˋ"}},
        {"台灣銀行", {"ㄊㄞˊ","ㄨㄢ","ㄧㄣˊ","ㄏㄤˊ"}}
    };
    const auto* layout = BopomofoKeyboardLayout::StandardLayout();
    const auto measure = [&](const char* label, const std::vector<Sample>& samples) {
        size_t exact = 0;
        for (const auto& sample : samples) {
            context.clear();
            for (const auto& reading : sample.second) {
                auto syllable = BPMF::FromComposedString(reading);
                for (char key : layout->keySequenceFromSyllable(syllable))
                    require(press(context, key), "Synthetic candidate key failed");
                if (!syllable.toneMarkerComponent())
                    require(press(context, ' '), "Synthetic first tone failed");
            }
            const auto actual = context.composingText()->composedText();
            if (actual == sample.first)
                ++exact;
            else
                std::cout << "METRIC: " << label << " expected=" << sample.first << " actual=" << actual << '\n';
        }
        context.clear();
        std::cout << "METRIC: " << label << " top prediction " << exact << "/" << samples.size() << '\n';
        return exact;
    };
    require(measure("common phrases", corpus) == corpus.size(), "Known synthetic phrase baseline regressed");
    measure("homophones", homophones);
    if (corpusPath) {
        std::ifstream input(corpusPath);
        std::vector<Sample> lexicon;
        std::string line;
        while (std::getline(input, line)) {
            std::istringstream fields(line);
            Sample row;
            fields >> row.first;
            std::string reading;
            while (fields >> reading) row.second.push_back(reading);
            lexicon.push_back(row);
        }
        require(lexicon.size() == 500, "Expected 500 public dictionary samples");
        measure("lexicon", lexicon);
    }
    require(measure("context phrases", contextPhrases) == contextPhrases.size(), "Context disambiguation regressed");
    require(measure("proper names", properNames) == properNames.size(), "Proper name baseline regressed");
}

static void setupUserDB(OVSQLiteConnection& db) {
    require(db.execute("CREATE TABLE user_unigrams(qstring, current, probability, backoff)") == SQLITE_OK, "User unigram schema failed");
    require(db.execute("CREATE TABLE user_bigram_cache(qstring, previous, current, probability)") == SQLITE_OK, "User bigram schema failed");
    require(db.execute("CREATE TABLE user_candidate_override_cache(qstring, current)") == SQLITE_OK, "User override schema failed");
}

static void testPhraseRoundTrip(const std::string& root) {
    using Manjusri::BPMFUserPhraseHelper;
    std::unique_ptr<OVSQLiteConnection> from(OVSQLiteConnection::Open(":memory:"));
    std::unique_ptr<OVSQLiteConnection> to(OVSQLiteConnection::Open(":memory:"));
    require(from && to, "User phrase test database failed");
    setupUserDB(*from);
    setupUserDB(*to);
    auto q = BPMFUserPhraseHelper::QString("ㄋㄧˇ,ㄏㄠˇ");
    require(from->execute("INSERT INTO user_unigrams VALUES(%Q,'你好',-1,0)", q.first.c_str()) == SQLITE_OK, "Synthetic phrase insert failed");
    require(from->execute("INSERT INTO user_candidate_override_cache VALUES('test','你好')") == SQLITE_OK, "Synthetic cache insert failed");
    require(to->execute("INSERT INTO user_candidate_override_cache VALUES('existing','保留')") == SQLITE_OK, "Existing cache setup failed");
    const std::string path = root + "/phrases.txt";
    require(BPMFUserPhraseHelper::Export(from.get(), path), "Phrase export failed");
    require(BPMFUserPhraseHelper::Import(to.get(), path), "Phrase import failed");
    std::unique_ptr<OVSQLiteStatement> phrase(to->prepare("SELECT current FROM user_unigrams"));
    require(phrase && phrase->step() == SQLITE_ROW && std::string(phrase->textOfColumn(0)) == "你好", "Phrase round trip mismatch");
    std::unique_ptr<OVSQLiteStatement> cache(to->prepare("SELECT current FROM user_candidate_override_cache WHERE qstring='test'"));
    require(cache && cache->step() == SQLITE_ROW && std::string(cache->textOfColumn(0)) == "你好", "Learning cache round trip mismatch");
    std::unique_ptr<OVSQLiteStatement> existing(to->prepare("SELECT current FROM user_candidate_override_cache WHERE qstring='existing'"));
    require(existing && existing->step() == SQLITE_ROW && std::string(existing->textOfColumn(0)) == "保留", "Existing learning must be preserved");
}

static void testLearningAndContext(const std::string& modelPath) {
    using Manjusri::BPMFUserPhraseHelper;
    using Manjusri::LanguageModel;
    std::unique_ptr<OVSQLiteConnection> conn(OVSQLiteConnection::Open(modelPath));
    require(bool(conn), "Context model unavailable");
    auto left = BPMFUserPhraseHelper::QString("ㄋㄧˇ").first;
    auto right = BPMFUserPhraseHelper::QString("ㄏㄠˇ").first;
    {
        LanguageModel model(conn.get(), nullptr, false, false, false);
        auto edges = model.findBigrams(model.combineBigramQueryString(left, right));
        bool attested = false;
        for (const auto& edge : edges)
            if (edge.previous == "你" && edge.current == "好") attested = true;
        require(attested, "Expected phrase-derived context for 你好");
    }
    std::unique_ptr<OVSQLiteConnection> local(OVSQLiteConnection::Open(":memory:"));
    require(bool(local), "Local learning fixture unavailable");
    setupUserDB(*local);
    require(local->execute("CREATE TABLE unigrams(qstring,current,probability,backoff)") == SQLITE_OK, "Learning fixture unigram schema failed");
    require(local->execute("CREATE TABLE bigrams(qstring,previous,current,probability)") == SQLITE_OK, "Learning fixture bigram schema failed");
    require(local->execute("INSERT INTO unigrams VALUES('*','',-99,0),('!','',0,0),('$','',0,0)") == SQLITE_OK, "Learning fixture boundary setup failed");
    {
        LanguageModel learned(local.get(), nullptr, false, false, false, true, true);
        learned.cacheOverrideSelection(right, "郝");
        learned.cacheUserBigram(learned.combineBigramQueryString(left,right), "你", "郝");
        learned.setLearningSuppressed(true);
        learned.cacheOverrideSelection(right,"好");
        learned.removeCachedSelection(right);
        learned.cacheUserBigram(learned.combineBigramQueryString(left,right),"你","好");
        require(learned.fetchCachedOverrideSelection(right)=="郝","Privacy mode must preserve existing learning without recording new selections");
        require(learned.saveUserBigramCacheAndCandidateOverrideCache(true,true), "Could not save learned selection");
    }
    {
        LanguageModel reopened(local.get(), nullptr, false, false, false, true, true);
        reopened.loadUserCandidateOverrideCache();
        reopened.loadUserBigramCache();
        require(reopened.fetchCachedOverrideSelection(right) == "郝", "Learned candidate did not reload");
        auto choices = reopened.findBigrams(reopened.combineBigramQueryString(left,right));
        require(!choices.empty() && choices[0].current == "郝", "Learned bigram did not reload");
    }
    std::cout << "PASS: phrase-derived context and persisted local learning\n";
    Manjusri::DataCache<std::string,std::string> cache(2);
    cache.forcePush("a","old"); cache.forcePush("b","b"); cache.forcePush("a","new"); cache.forcePush("c","c");
    require(cache.find("a")!=cache.end() && cache.find("a")->second=="new" && cache.find("b")==cache.end(),"Recently refreshed candidate cache must not be evicted by duplicate queue entry");
}

int main(int argc, char** argv) {
    try {
        require(argc == 3 || argc == 4, "Expected a test database and isolated writable directory");
        TestPolicy policy(argv[2]);
        std::unique_ptr<OVSQLiteDatabaseService> db(OVSQLiteDatabaseService::Create(argv[1]));
        require(bool(db), "Could not load database");
        PVLoaderService service("zh_TW", nullptr, db.get());
        OVPathInfo paths = policy.modulePackagePathInfoFromPath("");
        PVStaticModulePackageLoadingSystem packages(paths, true);
        auto* mandarin = new OVIMMandarinPackage;
        require(mandarin->initialize(&paths, &service), "Mandarin package failed");
        packages.addInitializedPackage("OVIMMandarinPackage", mandarin);
        auto* generic = new OVIMGenericPackage;
        require(generic->initialize(&paths, &service), "Generic package failed");
        packages.addInitializedPackage("OVIMGenericPackage", generic);
        auto* oneKey = new YKAFOneKeyPackage;
        require(oneKey->initialize(&paths,&service),"One-Key package failed");
        packages.addInitializedPackage("YKAFOneKeyPackage",oneKey);
        PVLoader loader(&policy, &service, {&packages});
        for (const auto* id : {"SmartMandarin", "TraditionalMandarin", "Generic-cj-cin", "Generic-simplex-cin"})
            require(!loader.isFailedModule(id), "An input mode failed to initialize");
        loader.setPrimaryInputMethod("SmartMandarin");
        std::unique_ptr<PVLoaderContext> context(loader.createContext());
        context->activate();
        for (char key : std::string("su3cl3")) require(press(*context, key), "Bopomofo key not handled");
        require(context->composingText()->composedText() == "你好", "Expected 你好");
        require(press(*context, OVKeyCode::Return), "Return not handled");
        require(context->composingText()->composedCommittedText() == "你好", "Commit failed");
        context->composingText()->finishCommit();
        measureCandidateBaseline(*context, argc > 3 ? argv[3] : nullptr);
        size_t partialCommits = 0;
        for (int i = 0; i < 24; ++i) {
            for (char key : std::string("su3cl3")) {
                require(press(*context, key), "Long composition key failed");
                auto* buffer = context->composingText();
                if (!buffer->isCommitted()) continue;
                require(!buffer->isEmpty(), "Overflow must retain an editable suffix");
                ++partialCommits;
                buffer->finishCommit();
            }
        }
        require(partialCommits > 1, "Expected repeated composition overflow");
        require(press(*context, OVKeyCode::Return), "Long composition return failed");
        require(context->composingText()->isCommitted() && context->composingText()->isEmpty(), "Final commit must close the pair");
        context->composingText()->finishCommit();
        context->clear();
        std::cout << "PASS: long composition overflow segments " << partialCommits << std::endl;

        // The added suggestion must not alter native candidates or retain
        // any surrounding text: it is available only for a whole keyword.
        TestEmojiHook emojiHook;
        service.setHookedServiceDelegate(&emojiHook);
        for (char key : std::string("su3cl3")) require(press(*context,key), "Emoji keyword typing failed");
        require(press(*context,OVKeyCode::Down), "Emoji candidate opening failed");
        auto* emojiPanel = context->candidateService()->accessVerticalCandidatePanel();
        require(emojiPanel->isInControl(), "Emoji candidate panel unavailable");
        size_t emojiIndex = emojiPanel->candidateList()->size();
        for (size_t i=0;i<emojiPanel->candidateList()->size();i++)
            if (emojiPanel->candidateList()->candidateAtIndex(i) == "💜") { emojiIndex=i; break; }
        require(emojiIndex < emojiPanel->currentPageCandidateCount(), "Emoji should be accessible on the first page");
        emojiPanel->setHighlightIndex(emojiIndex);
        require(press(*context,OVKeyCode::Return), "Emoji candidate selection failed");
        require(emojiHook.selected && context->composingText()->composedCommittedText()=="💜", "Emoji must commit exactly the selected sequence");
        context->composingText()->finishCommit();
        context->clear();
        service.setHookedServiceDelegate(nullptr);

        for (char key : std::string("g4")) require(press(*context, key), "Bopomofo key not handled");
        require(press(*context, OVKeyCode::Down), "Candidate key not handled");
        auto* panel = context->candidateService()->accessVerticalCandidatePanel();
        require(panel->isInControl() && panel->pageCount() > 1, "Expected multiple candidate pages");
        size_t firstPageCount = panel->currentPageCandidateCount();
        for (size_t i = 0; i < firstPageCount; ++i) require(press(*context, OVKeyCode::Down), "Down not handled");
        require(panel->currentPage() == 1 && panel->currentHightlightIndex() == 0, "Down must cross to the next page");
        require(press(*context, OVKeyCode::Up), "Up not handled");
        require(panel->currentPage() == 0 && panel->currentHightlightIndex() == firstPageCount - 1, "Up must cross to the previous page");
        context->clear();

        for (const auto& item : std::vector<std::pair<char, std::string>>{{':', "："}, {'<', "，"}, {'\'', "、"}, {'"', "；"}}) {
            require(press(*context, item.first, item.first == '\'' ? 0 : OVKeyMask::Shift), "Punctuation key not handled");
            auto* punctuationPanel = context->candidateService()->accessVerticalCandidatePanel();
            std::string value = context->composingText()->composedText();
            if (punctuationPanel->isInControl()) {
                require(press(*context, OVKeyCode::Return), "Punctuation selection failed");
                value = context->composingText()->composedText();
            }
            if (value.empty()) value = context->composingText()->composedCommittedText();
            if (value != item.second) std::cerr << "Punctuation " << item.first << ": expected " << item.second << ", got " << value << '\n';
            require(value == item.second, "Expected upstream full-width punctuation");
            context->clear();
        }
        context->deactivate();
        context.reset();
        for (const auto* id : {"TraditionalMandarin", "Generic-cj-cin", "Generic-simplex-cin"}) {
            loader.setPrimaryInputMethod(id);
            context.reset(loader.createContext());
            context->activate();
            if (std::string(id) == "TraditionalMandarin") {
                for (char key : std::string("su3")) require(press(*context, key), "Traditional phonetic key not handled");
            } else {
                require(press(*context, 'a'), "Cangjie/Simplex key not handled");
                require(press(*context, OVKeyCode::Space), "Cangjie/Simplex space not handled");
            }
            auto* selection = context->candidateService()->accessVerticalCandidatePanel();
            require(selection->isInControl() || !context->composingText()->composedText().empty() || context->composingText()->isCommitted(), "Expected candidate or committed text in an input mode");
            context->deactivate();
            context.reset();
        }
        testPhraseRoundTrip(argv[2]);
        testLearningAndContext(argv[1]);
        service.setHookedServiceDelegate(&emojiHook);
        loader.setPrimaryInputMethod("SmartMandarin");
        if (!loader.isAroundFilterActivated("OneKey")) loader.toggleAroundFilter("OneKey");
        context.reset(loader.createContext());
        context->activate();
        require(press(*context,'`'),"One-Key menu failed");
        auto* browse = context->candidateService()->accessVerticalCandidatePanel();
        require(browse->isInControl(),"One-Key menu missing");
        require(press(*context,'1') && browse->isInControl(),"Emoji categories must retain candidate control");
        require(press(*context,'1') && browse->isInControl() && service.oneKeyEmojiGrid(),"Emoji category must open grid results");
        require(press(*context,'1'),"Emoji result selection failed");
        require(context->composingText()->composedCommittedText()=="💜" && !service.oneKeyEmojiGrid(),"Emoji browse commit or grid state mismatch");
        context->composingText()->finishCommit();
        context->clear();
        require(press(*context,'`') && press(*context,'2'),"Emoji query entry failed");
        for (char key : std::string("su3cl3")) require(press(*context,key),"Emoji query Bopomofo failed");
        require(press(*context,OVKeyCode::Return),"Emoji query text commit failed");
        require(press(*context,OVKeyCode::Return),"Emoji query search failed");
        require(browse->isInControl() && press(*context,'1'),"Emoji search results unavailable");
        require(context->composingText()->composedCommittedText()=="💜","Emoji search commit mismatch");
        context->composingText()->finishCommit(); context->clear();
        require(press(*context,'`') && press(*context,'2') && service.oneKeyTextQuery(),"Emoji bilingual prompt failed");
        service.setOneKeyLatin(true);
        for(char key:std::string("hearz"))require(press(*context,key),"Latin Emoji query key failed");
        require(press(*context,OVKeyCode::Backspace) && press(*context,'t'),"Latin Emoji backspace failed");
        require(press(*context,OVKeyCode::Return) && browse->isInControl() && press(*context,'1'),"Latin Emoji search result unavailable");
        require(context->composingText()->composedCommittedText()=="💜" && !service.ownsOneKeyEvents() && !service.oneKeyLatin(),"Latin Emoji query failed to commit or reset");
        context->composingText()->finishCommit(); context->clear();
        require(press(*context,'`') && press(*context,'3'),"One-Key Calculator entry failed");
        require(service.ownsOneKeyEvents(),"Tool prompt must own keyboard events");
        require(press(*context,OVKeyCode::Up) && press(*context,OVKeyCode::Down) && press(*context,OVKeyCode::Left) && press(*context,OVKeyCode::Right),"Tool navigation must not escape to client");
        require(press(*context,'x',OVKeyMask::Ctrl),"Tool modified key must not escape");
        for(char key:std::string("128*1.04"))require(press(*context,key,key=='*'?OVKeyMask::Shift:0),"Calculator key failed");
        require(press(*context,OVKeyCode::Backspace) && press(*context,'5'),"Calculator backspace failed");
        require(press(*context,OVKeyCode::Return) && browse->isInControl() && service.ownsOneKeyEvents() && press(*context,'1'),"Calculator result panel failed");
        require(context->composingText()->composedCommittedText()=="134.4","One-Key Calculator commit mismatch");
        require(!service.ownsOneKeyEvents(),"Event ownership must end after committing result");
        context->composingText()->finishCommit();context->clear();
        require(press(*context,'`')&&press(*context,'4')&&browse->isInControl()&&service.ownsOneKeyEvents(),"Symbol categories must retain focus");
        require(press(*context,'1')&&browse->isInControl()&&press(*context,'3'),"Symbol result selection failed");
        require(context->composingText()->composedCommittedText()=="、"&&!service.ownsOneKeyEvents(),"Symbol commit failed");
        context->composingText()->finishCommit();context->clear();
        require(press(*context,'`')&&press(*context,'5')&&service.loaderFeatureKey()=="LKKEditQuickPhrases"&&!service.ownsOneKeyEvents(),"Empty quick phrases must open editor");
        context->clear();service.resetState();emojiHook.configuredPhrases=true;
        require(press(*context,'`')&&press(*context,'5')&&browse->isInControl()&&press(*context,'1'),"Configured phrase selection failed");
        require(context->composingText()->composedCommittedText()=="測試短語"&&!service.ownsOneKeyEvents(),"Quick phrase commit failed");
        context->composingText()->finishCommit();context->clear();
        require(press(*context,'`')&&press(*context,'6')&&service.oneKeyTextQuery(),"Quick phrase search entry failed");service.setOneKeyLatin(true);
        for(char key:std::string("hello"))require(press(*context,key),"Quick phrase search query failed");
        require(press(*context,OVKeyCode::Return)&&browse->isInControl()&&!service.oneKeyEmojiGrid()&&press(*context,'1'),"Quick phrase search results failed");
        require(context->composingText()->composedCommittedText()=="hello world"&&!service.ownsOneKeyEvents(),"Quick phrase search commit failed");
        context->composingText()->finishCommit();context->clear();
        require(press(*context,'`')&&service.ownsOneKeyEvents()&&press(*context,OVKeyCode::Esc)&&!service.ownsOneKeyEvents(),"Cancel must release modal event ownership");
        context->deactivate();
        context.reset();
        service.setHookedServiceDelegate(nullptr);
        std::cout << "PASS: One-Key Emoji browse and Traditional Chinese search through the original candidate panel\n";
        std::cout << "PASS: original four input modes, commit, cross-page selection, full-width punctuation and user phrase round trip\n";
        return 0;
    } catch (const std::exception& error) {
        std::cerr << "FAIL: " << error.what() << '\n';
        return 1;
    }
}
