#import <Cocoa/Cocoa.h>
#import "../Loaders/OSX-IMK/LKKBrandAppearance.h"
#import "../Loaders/OSX-IMK/LKKModeIcon.h"

int main(int argc, const char *argv[]) {
    @autoreleasepool {
        NSAppearance *light = [NSAppearance appearanceNamed:NSAppearanceNameAqua];
        NSAppearance *dark = [NSAppearance appearanceNamed:NSAppearanceNameDarkAqua];
        if (LKKBrandIsDevilForMode(0, light) || !LKKBrandIsDevilForMode(0, dark)) return 1;
        if (LKKBrandIsDevilForMode(1, dark) || LKKBrandIsDevilForMode(1, light)) return 2;
        if (!LKKBrandIsDevilForMode(2, dark) || !LKKBrandIsDevilForMode(2, light)) return 3;
        for(int integrated=0; integrated<2; integrated++) for(int devil=0;devil<2;devil++) for(int english=0;english<2;english++) {
            NSImage *wing=nil;
            if(argc>1) {
                NSString *directory=[NSString stringWithUTF8String:argv[1]];
                wing=[[[NSImage alloc] initWithContentsOfFile:[directory stringByAppendingPathComponent:devil?@"menu-devil.png":@"menu-angel.png"]] autorelease];
                if(!wing) return 7;
            }
            NSImage *icon=LKKModeIconWithWing(devil,english,integrated,wing);
            if (!icon || icon.isTemplate || icon.size.width!=(integrated?38:20) || icon.size.height!=20) return 4;
            NSData *tiff=[icon TIFFRepresentation];
            if (!tiff.length) return 5;
            NSBitmapImageRep *bitmap=[NSBitmapImageRep imageRepWithData:tiff];
            if(!bitmap || bitmap.pixelsWide<=0 || bitmap.pixelsHigh<=0) return 8;
            if(argc>2) {
                NSString *file=[[NSString stringWithUTF8String:argv[2]] stringByAppendingPathComponent:[NSString stringWithFormat:@"%@-%@-%@.png", integrated?@"B":@"A",devil?@"devil":@"angel",english?@"en":@"zh"]];
                if(![[bitmap representationUsingType:NSBitmapImageFileTypePNG properties:@{}] writeToFile:file atomically:YES]) return 9;
            }
        }
        CGRect ink=CGRectMake(-1.5,-2,11,13);
        CGPoint center=CGPointMake(29.25,10), origin=LKKModeGlyphOrigin(ink,center);
        if(fabs(origin.x+CGRectGetMidX(ink)-center.x)>.001 || fabs(origin.y+CGRectGetMidY(ink)-center.y)>.001) return 6;
        puts("PASS: eight menu icon variants and ink-centered alignment");
        puts("PASS: follow system, always angel, always devil");
    }
    return 0;
}
