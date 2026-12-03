// SPDX-License-Identifier: BSD-3-Clause
#include <PlainVanilla/PlainVanilla.h>
#include "YKAFWordCount.h"
#include <iostream>
using namespace OpenVanilla;
int main() {
    PVPlistValue dictionary(PVPlistValue::Dictionary);
    OVKeyValueMap map = dictionary.keyValueMap();
    YKAFWordCount counter;
    YKAFWordCountContext context(&counter);
    context.startSession(nullptr);
    context.handleDirectText("你好", nullptr, nullptr, nullptr, nullptr);
    counter.saveConfig(&map, nullptr);
    if (map.intValueForKey("TotalCount") != 2 || map.intValueForKey("TodayCount") != 2) return 1;
    counter.saveConfig(&map, nullptr);
    if (map.intValueForKey("TotalCount") != 2) return 2;
    context.handleDirectText("測試", nullptr, nullptr, nullptr, nullptr);
    counter.saveConfig(&map, nullptr);
    if (map.intValueForKey("TotalCount") != 4 || map.intValueForKey("WeeklyCount") != 4) return 3;
    if (map.stringValueForKey("MonthlyRecord").find(",4")==std::string::npos) return 5;
    for (const char *key : {"TotalCount","TodayCount","WeeklyCount","WeeklyRecord","TodayTimestamp","MonthlyRecord"})
        map.setKeyStringValue(key,"0");
    counter.saveConfig(&map,nullptr);
    if (map.intValueForKey("TotalCount") != 0 || map.intValueForKey("TodayCount") != 0) return 4;
    std::cout << "PASS: optional aggregate word count, flush, no double counting and clear\n";
    return 0;
}
