// SPDX-License-Identifier: BSD-3-Clause
#pragma once
#import <Foundation/Foundation.h>

// An empty opener means the first segment already owns the left delimiter.
// Keep the closer marked until the engine has no remaining composition.
static NSString *LKKPairedSegment(NSString **opener, NSString *closer, NSString *text, BOOL continues)
{
    if (!*opener) return text;
    NSString *result = [NSString stringWithFormat:@"%@%@%@", *opener, text, continues ? @"" : closer];
    if (continues) {
        [*opener release];
        *opener = @"";
    }
    return result;
}
