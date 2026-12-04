// [AUTO_HEADER]

#import "CVSearchController.h"

@implementation CVSearchTextField

- (void)awakeFromNib
{
	_readingBegin = 0;
	_readingLength = 0;
	_cursorIndex = 0;
}
- (void)timerFireMethod:(NSTimer*)theTimer
{
	_cursorIsVisible = !_cursorIsVisible;
	[self setNeedsDisplay:YES];
}
- (void)startAnimatingCursor
{
	if (_timer != nil)
		[_timer invalidate];
	
	_timer = [NSTimer scheduledTimerWithTimeInterval:0.5 target:self selector:@selector(timerFireMethod:) userInfo:nil repeats:YES];
}
- (void)stopAnimatingCursor
{
	if (_timer != nil) {
		[_timer invalidate];
		_timer = nil;
	}
}
- (void)drawRect:(NSRect)aRect
{
	[super drawRect:aRect];	
	aRect=[self bounds];

	NSMutableAttributedString *cursorString = [[[NSMutableAttributedString alloc] initWithAttributedString:[self attributedStringValue]] autorelease];
	
	if (_cursorIndex > [cursorString length])
		_cursorIndex = [cursorString length];

	// draw the cursor
	[cursorString deleteCharactersInRange:NSMakeRange(_cursorIndex, [cursorString length] - _cursorIndex)];
	NSRect rect;	
	float h = aRect.size.height;
	rect = [cursorString boundingRectWithSize:NSMakeSize(1600, h) options:NSStringDrawingUsesLineFragmentOrigin];
	float w = rect.size.width;
	
	if (_cursorIsVisible) {
		[NSGraphicsContext saveGraphicsState];
		NSRectClip(aRect);
		[[NSGraphicsContext currentContext] setShouldAntialias:NO];
		w=MIN(w,MAX(0,NSWidth([self bounds])-12));
		CGFloat glyphHeight=ceil([[self font] ascender]-[[self font] descender]);
		CGFloat bottom=MAX(3,(NSHeight(aRect)-glyphHeight)/2),top=MIN(NSHeight(aRect)-3,bottom+glyphHeight);
		_cursorPosition = NSMakePoint(w + 5, top);
		
		NSBezierPath *cursorPath = [NSBezierPath bezierPath];
		[cursorPath moveToPoint:NSMakePoint(w + 5, bottom)];
		[cursorPath lineToPoint:NSMakePoint(w + 5, top)];
		[cursorPath closePath];
		[cursorPath setLineWidth:1.0];
		[[NSColor labelColor] setStroke];
		[cursorPath stroke];
		[NSGraphicsContext restoreGraphicsState];		
	}
	
	if (_readingLength < 1)
		return;
	NSMutableAttributedString *stringBeforeReading = [[[NSMutableAttributedString alloc] initWithAttributedString:[self attributedStringValue]] autorelease];
	if (_readingBegin + _readingLength > [stringBeforeReading length])
		return;
	[stringBeforeReading deleteCharactersInRange:NSMakeRange(_readingBegin, [stringBeforeReading length] - _readingBegin)];
	NSMutableAttributedString *stringBeforeEndOfReading = [[[NSMutableAttributedString alloc] initWithAttributedString:[self attributedStringValue]] autorelease];
	[stringBeforeEndOfReading deleteCharactersInRange:NSMakeRange(_readingBegin + _readingLength, [stringBeforeEndOfReading length] - (_readingBegin + _readingLength))];
	rect = [stringBeforeReading boundingRectWithSize:NSMakeSize(1600, h) options:NSStringDrawingUsesLineFragmentOrigin];	
	float widthOfStringBeforeReading = rect.size.width;
	rect = [stringBeforeEndOfReading boundingRectWithSize:NSMakeSize(1600, h) options:NSStringDrawingUsesLineFragmentOrigin];
	float widthOfStringBeforeEndOfReading = rect.size.width;
	
	NSBezierPath *underlinePath = [NSBezierPath bezierPath];
	[underlinePath moveToPoint:NSMakePoint(widthOfStringBeforeReading + 5, aRect.size.height - 5)];
	[underlinePath lineToPoint:NSMakePoint(widthOfStringBeforeEndOfReading + 5, aRect.size.height - 5)];
	[underlinePath closePath];
	[underlinePath setLineWidth:2.0];
	[NSGraphicsContext saveGraphicsState]; NSRectClip(aRect);
	[[NSColor grayColor] setStroke];
	[underlinePath stroke]; [NSGraphicsContext restoreGraphicsState];
}
- (void)setCursorIndex: (int)newIndex;
{
	_cursorIndex = newIndex;
	_cursorIsVisible = YES;
}
- (int)cursorIndex
{
	return _cursorIndex;
}
- (void)setReadingFrom:(int)begin length:(int)length
{
	_readingBegin = begin;
	_readingLength = length;
}
- (NSPoint)cursorPosition
{
	return _cursorPosition;
}

@end

@implementation CVSearchController
- (id)init
{
	self = [super init];
	if (self != nil) {
		BOOL loaded = [NSBundle loadNibNamed:@"SearchWindow" owner:self];
		NSAssert((loaded == YES), @"NIB did not load");	
	}
	return self;
}
- (void)awakeFromNib
{
	_bufferHeight = [_bufferTextField frame].size.height;
	_promptDecriptionLineHeight = [_promptDescriptionTextField frame].size.height;
	[[self window] setAlphaValue:1.0];
	[_promptTextField setFont:[NSFont systemFontOfSize:17 weight:NSFontWeightSemibold]];
	[_promptTextField setTextColor:[NSColor labelColor]];
	[_promptDescriptionTextField setFont:[NSFont systemFontOfSize:13]];
	[_promptDescriptionTextField setTextColor:[NSColor secondaryLabelColor]];
	[[_promptDescriptionTextField cell] setWraps:YES];
	[[_promptDescriptionTextField cell] setUsesSingleLineMode:NO];
	[_bufferTextField setBackgroundColor:[NSColor textBackgroundColor]];
	[_bufferTextField setTextColor:[NSColor textColor]];
	[[_bufferTextField cell] setUsesSingleLineMode:YES];
	[[_bufferTextField cell] setLineBreakMode:NSLineBreakByTruncatingHead];
	[[_bufferTextField cell] setPlaceholderString:@"請輸入內容…"];
	[[[self window] contentView] setBackgroundFillColor:[NSColor windowBackgroundColor]];
	[[[self window] contentView] setBorderColor:[NSColor separatorColor]];
}
- (void)setCursorIndex: (int)newIndex
{
	[_bufferTextField setCursorIndex:newIndex];
}
- (int)cursorIndex
{
	return [_bufferTextField cursorIndex];
}
- (void)setReadingFrom: (int)from length:(int)length
{
	[_bufferTextField setReadingFrom:from length:length];
}
- (NSPoint)cursorPosition
{
	NSPoint bufferPoint = [_bufferTextField cursorPosition];
	float x = [[self window] frame].origin.x + [_bufferTextField frame].origin.x + bufferPoint.x;
	float y = [[self window] frame].origin.y + [_bufferTextField frame].origin.y;  
	NSPoint cursorPosition = NSMakePoint(x, y);
	return cursorPosition;
}
- (void)autoSize
{
	CGFloat width=460, padding=18;
	NSAttributedString *desc=[_promptDescriptionTextField attributedStringValue];
	CGFloat descHeight=MAX(27,ceil([desc boundingRectWithSize:NSMakeSize(width-2*padding,160) options:NSStringDrawingUsesLineFragmentOrigin|NSStringDrawingUsesFontLeading].size.height)+12);
	CGFloat bufferHeight=MAX(42,_bufferHeight+16);
	CGFloat height=padding+descHeight+10+bufferHeight+12+30+padding;
	NSRect frame=[[self window] frame]; frame.size=NSMakeSize(width,height); [[self window] setFrame:frame display:YES];
	[_promptDescriptionTextField setFrame:NSMakeRect(padding,padding,width-2*padding,descHeight)];
	[_bufferTextField setFrame:NSMakeRect(padding,padding+descHeight+10,width-2*padding,bufferHeight)];
	[_promptTextField setFrame:NSMakeRect(padding,padding+descHeight+10+bufferHeight+12,width-2*padding,30)];
	[[[self window] contentView] setNeedsDisplay:YES];
}
- (void)autoLocation: (NSPoint)point
{
	if (point.y == 0 && point.x == 0)
		return;
	point.y -= [_bufferTextField frame].origin.y + 10;
	point.x -= [_bufferTextField frame].origin.x;
	NSScreen *screen=[NSScreen mainScreen];for(NSScreen *s in [NSScreen screens])if(NSPointInRect(point,[s frame])){screen=s;break;}
	NSRect available=[screen visibleFrame],frame=[[self window] frame];
	point.x=MAX(NSMinX(available),MIN(point.x,NSMaxX(available)-frame.size.width));
	point.y=MAX(NSMinY(available),MIN(point.y,NSMaxY(available)-frame.size.height));
	[[self window] setFrameOrigin:point];
}
- (void)setBufferHeight: (float)newHeight
{
	newHeight=20.0;
	NSFont *font = [NSFont systemFontOfSize:newHeight weight:NSFontWeightMedium];
	[_bufferTextField setFont:font];
	_bufferHeight = newHeight;
}
- (float)bufferHeight
{
	return [_bufferTextField frame].size.height;
}
- (void)setPrompt: (NSString *)prompt
{
	[_promptTextField setStringValue:prompt];
}
- (NSString *)prompt
{
	return [_promptTextField stringValue];
}
- (void)setBuffer: (NSString *)buffer
{
	[_bufferTextField setStringValue:buffer];
}
- (NSString *)buffer
{
	return [_bufferTextField stringValue];
}
- (void)setPromptDescription: (NSString *)promptDescription
{
	[_promptDescriptionTextField setStringValue:promptDescription];
}
- (NSString *)promptDesciption
{
	return [_promptDescriptionTextField stringValue];
}
- (void)showWithPrompt:(NSString *)prompt promptDescription:(NSString *)promptDescription buffer:(NSString *)buffer point: (NSPoint)point readingFrom:(int)from readingLength:(int)length cursorIndex:(int)cursor
{
	[self setPrompt:prompt];
	[self setPromptDescription:promptDescription];
	[self setBuffer:buffer];
	[self setReadingFrom:from length:length];
	[self setCursorIndex:cursor];
	[self autoSize];
	[self autoLocation:point];
	[self show];
}
- (void)showWithPrompt:(NSString *)prompt promptDescription:(NSString *)promptDescription buffer:(NSString *)buffer readingFrom:(int)from readingLength:(int)length cursorIndex:(int)cursor
{
	[self setPrompt:prompt];
	[self setPromptDescription:promptDescription];
	[self setBuffer:buffer];
	[self setReadingFrom:from length:length];
	[self setCursorIndex:cursor];
	[self autoSize];
	[[self window] center];
	[self show];
}
- (void)show
{
	[[self window] orderFront:self];
	[_bufferTextField setNeedsDisplay:YES];	
	[_bufferTextField startAnimatingCursor];
}
- (void)hide
{
	[[self window] orderOut:self];
	[_bufferTextField stopAnimatingCursor];
}


@end
