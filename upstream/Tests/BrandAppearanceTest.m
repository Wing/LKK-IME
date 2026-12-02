#import <Cocoa/Cocoa.h>
#import "../Loaders/OSX-IMK/LKKBrandAppearance.h"

int main(void) {
    @autoreleasepool {
        NSAppearance *light = [NSAppearance appearanceNamed:NSAppearanceNameAqua];
        NSAppearance *dark = [NSAppearance appearanceNamed:NSAppearanceNameDarkAqua];
        if (LKKBrandIsDevilForMode(0, light) || !LKKBrandIsDevilForMode(0, dark)) return 1;
        if (LKKBrandIsDevilForMode(1, dark) || LKKBrandIsDevilForMode(1, light)) return 2;
        if (!LKKBrandIsDevilForMode(2, dark) || !LKKBrandIsDevilForMode(2, light)) return 3;
        puts("PASS: follow system, always angel, always devil");
    }
    return 0;
}
