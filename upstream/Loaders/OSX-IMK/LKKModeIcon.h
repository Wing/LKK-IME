// SPDX-License-Identifier: BSD-3-Clause
#ifndef LKK_MODE_ICON_H
#define LKK_MODE_ICON_H
#import <Cocoa/Cocoa.h>
#import <CoreText/CoreText.h>

// Center actual ink rather than font metrics (Latin and CJK have different
// ascenders, descenders and side bearings).
static CGPoint LKKModeGlyphOrigin(CGRect ink, CGPoint center) {
    return CGPointMake(center.x-CGRectGetMidX(ink), center.y-CGRectGetMidY(ink));
}

static NSImage *LKKModeIconWithWing(BOOL devil, BOOL english, BOOL integrated, NSImage *wing) {
    NSSize size=NSMakeSize(integrated?38:20,20);
    NSImage *image=[NSImage imageWithSize:size flipped:NO drawingHandler:^BOOL(NSRect frame){
        NSRect capsule=NSInsetRect(frame,0.5,0.5);
        NSBezierPath *path=[NSBezierPath bezierPathWithRoundedRect:capsule xRadius:5.5 yRadius:5.5];
        NSColor *top=devil?[NSColor colorWithSRGBRed:.36 green:.23 blue:.58 alpha:1]:[NSColor colorWithSRGBRed:.50 green:.38 blue:.89 alpha:1];
        NSColor *bottom=devil?[NSColor colorWithSRGBRed:.19 green:.12 blue:.32 alpha:1]:[NSColor colorWithSRGBRed:.36 green:.20 blue:.73 alpha:1];
        NSGradient *gradient=[[[NSGradient alloc] initWithStartingColor:bottom endingColor:top] autorelease];
        [gradient drawInBezierPath:path angle:90];
        if(integrated){
            [wing drawInRect:NSMakeRect(2.5,2,16,16) fromRect:NSZeroRect operation:NSCompositingOperationSourceOver fraction:1];
            [[NSColor colorWithWhite:1 alpha:.32] setStroke];
            NSBezierPath *divider=[NSBezierPath bezierPath];divider.lineWidth=.6;[divider moveToPoint:NSMakePoint(20.5,4)];[divider lineToPoint:NSMakePoint(20.5,16)];[divider stroke];
        }
        NSString *glyph=english?@"A":@"中";
        NSDictionary *attrs=@{NSFontAttributeName:[NSFont systemFontOfSize:12 weight:NSFontWeightSemibold],NSForegroundColorAttributeName:[NSColor whiteColor]};
        NSAttributedString *string=[[[NSAttributedString alloc] initWithString:glyph attributes:attrs] autorelease];
        CTLineRef line=CTLineCreateWithAttributedString((CFAttributedStringRef)string);
        CGContextRef context=[[NSGraphicsContext currentContext] CGContext];
        CGContextSaveGState(context);CGContextSetTextMatrix(context,CGAffineTransformIdentity);CGContextSetTextPosition(context,0,0);
        CGRect ink=CTLineGetImageBounds(line,context);
        CGPoint origin=LKKModeGlyphOrigin(ink,CGPointMake(integrated?29.25:10,10));
        CGContextSetTextPosition(context,origin.x,origin.y);CTLineDraw(line,context);
        CGContextRestoreGState(context);CFRelease(line);
        return YES;
    }];
    [image setTemplate:NO];
    return image;
}
static NSImage *LKKModeIcon(BOOL devil, BOOL english, BOOL integrated) {
    NSString *name=devil?@"menu-devil":@"menu-angel";
    NSString *resource=[[NSBundle mainBundle] pathForResource:name ofType:@"png" inDirectory:@"Brand"];
    NSImage *wing=resource?[[[NSImage alloc] initWithContentsOfFile:resource] autorelease]:nil;
    return LKKModeIconWithWing(devil,english,integrated && wing!=nil,wing);
}
#endif
