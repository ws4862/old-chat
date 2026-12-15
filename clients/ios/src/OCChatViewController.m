#import "OCChatViewController.h"
#import "OCTheme.h"
#import <QuartzCore/QuartzCore.h>
#import <math.h>

static const CGFloat kBubbleMaxWidth = 228.0f;
static const CGFloat kComposeBarHeight = 52.0f;

static NSString *trimmed(NSString *s) {
    if (!s) return @"";
    return [s stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
}

// Celula com bolha desenhada em CoreGraphics: gradiente glossy + rabinho,
// exatamente no espirito skeuomorfico do iOS 6 (verde para mim, cinza para o outro).
@interface OCMessageCell : UITableViewCell {
    UILabel *textLabel_;
    UILabel *metaLabel_;
    CGRect bubbleRect_;
    BOOL mine_;
}
- (void)setText:(NSString *)text meta:(NSString *)meta mine:(BOOL)mine width:(CGFloat)width;
+ (CGFloat)heightForText:(NSString *)text width:(CGFloat)width;
@end

@implementation OCMessageCell

- (id)initWithStyle:(UITableViewCellStyle)style reuseIdentifier:(NSString *)identifier {
    self = [super initWithStyle:style reuseIdentifier:identifier];
    if (self) {
        self.selectionStyle = UITableViewCellSelectionStyleNone;
        self.backgroundColor = [UIColor clearColor];
        textLabel_ = [[UILabel alloc] init];
        textLabel_.numberOfLines = 0;
        textLabel_.lineBreakMode = UILineBreakModeWordWrap;
        textLabel_.font = [UIFont systemFontOfSize:15];
        textLabel_.backgroundColor = [UIColor clearColor];
        metaLabel_ = [[UILabel alloc] init];
        metaLabel_.font = [UIFont systemFontOfSize:10];
        metaLabel_.backgroundColor = [UIColor clearColor];
        [self.contentView addSubview:textLabel_];
        [self.contentView addSubview:metaLabel_];
    }
    return self;
}

- (void)dealloc {
    [textLabel_ release];
    [metaLabel_ release];
    [super dealloc];
}

+ (CGSize)textSize:(NSString *)text maxWidth:(CGFloat)maxWidth {
    UIFont *font = [UIFont systemFontOfSize:15];
    return [text sizeWithFont:font constrainedToSize:CGSizeMake(maxWidth, 10000)
               lineBreakMode:UILineBreakModeWordWrap];
}

+ (CGFloat)heightForText:(NSString *)text width:(CGFloat)width {
    CGSize size = [self textSize:text
                      maxWidth:kBubbleMaxWidth - 24];
    return size.height + 30; // padding + linha da hora
}

- (void)setText:(NSString *)text meta:(NSString *)meta mine:(BOOL)mine width:(CGFloat)width {
    mine_ = mine;
    CGSize size = [[self class] textSize:text maxWidth:kBubbleMaxWidth - 24];
    CGFloat bubbleW = size.width + 24;
    if (bubbleW < 44) bubbleW = 44;
    CGFloat bubbleH = size.height + 30;
    CGFloat x = mine_ ? (width - bubbleW - 10) : 10;
    bubbleRect_ = CGRectMake(x, 4, bubbleW, bubbleH);
    textLabel_.frame = CGRectMake(x + 12, 8, bubbleW - 24, size.height);
    textLabel_.text = text;
    textLabel_.textColor = mine_ ? [UIColor whiteColor] : [UIColor blackColor];
    textLabel_.shadowColor = [UIColor colorWithWhite:1.0f alpha:mine_ ? 0.15f : 0.5f];
    textLabel_.shadowOffset = CGSizeMake(0, 1);
    metaLabel_.frame = CGRectMake(x + 12, bubbleH - 4, bubbleW - 24, 13);
    metaLabel_.textAlignment = mine_ ? UITextAlignmentRight : UITextAlignmentLeft;
    metaLabel_.text = meta;
    metaLabel_.textColor = mine_ ? [UIColor colorWithRed:0.85f green:0.95f blue:0.85f alpha:1.0f]
                                 : [UIColor grayColor];
    [self setNeedsDisplay];
}

- (void)drawRect:(CGRect)rect {
    [super drawRect:rect];
    if (CGRectIsEmpty(bubbleRect_)) return;
    CGContextRef ctx = UIGraphicsGetCurrentContext();
    CGRect r = CGRectInset(bubbleRect_, 0.5f, 0.5f);
    const CGFloat radius = 12.0f;
    CGMutablePathRef path = CGPathCreateMutable();
    CGPathMoveToPoint(path, NULL, r.origin.x + radius, r.origin.y);
    CGPathAddLineToPoint(path, NULL, r.origin.x + r.size.width - radius, r.origin.y);
    CGPathAddArc(path, NULL, r.origin.x + r.size.width - radius, r.origin.y + radius,
                 radius, -M_PI / 2, 0, 0);
    CGPathAddLineToPoint(path, NULL, r.origin.x + r.size.width, r.origin.y + r.size.height - radius);
    CGPathAddArc(path, NULL, r.origin.x + r.size.width - radius, r.origin.y + r.size.height - radius,
                 radius, 0, M_PI / 2, 0);
    // rabinho inferior apontando para a lateral de quem enviou
    CGFloat tailX = mine_ ? r.origin.x + r.size.width - 14 : r.origin.x + 14;
    CGPathAddLineToPoint(path, NULL, tailX + 8, r.origin.y + r.size.height);
    CGPathAddLineToPoint(path, NULL, tailX, r.origin.y + r.size.height + 5);
    CGPathAddLineToPoint(path, NULL, tailX - 8, r.origin.y + r.size.height);
    CGPathAddArc(path, NULL, r.origin.x + radius, r.origin.y + r.size.height - radius,
                 radius, M_PI / 2, M_PI, 0);
    CGPathAddLineToPoint(path, NULL, r.origin.x, r.origin.y + radius);
    CGPathAddArc(path, NULL, r.origin.x + radius, r.origin.y + radius,
                 radius, M_PI, 3 * M_PI / 2, 0);
    CGPathCloseSubpath(path);

    CGContextSaveGState(ctx);
    CGContextAddPath(ctx, path);
    CGContextClip(ctx);
    // sombra interna projetada dentro da bolha
    CGContextSetShadowWithColor(ctx, CGSizeMake(0, 1), 1,
        [UIColor colorWithWhite:1.0f alpha:0.6f].CGColor);
    UIColor *top = mine_ ? [OCTheme greenLight]
                         : [UIColor colorWithWhite:0.99f alpha:1.0f];
    UIColor *bottom = mine_ ? [OCTheme green]
                            : [UIColor colorWithWhite:0.88f alpha:1.0f];
    CGColorSpaceRef space = CGColorSpaceCreateDeviceRGB();
    CGFloat locs[3] = {0.0f, 0.5f, 1.0f};
    UIColor *mid = mine_ ? [UIColor colorWithRed:0.16f green:0.62f blue:0.16f alpha:1.0f]
                         : [UIColor colorWithWhite:0.94f alpha:1.0f];
    CGGradientRef grad = CGGradientCreateWithColorSpace(space, (CFArrayRef)
        [NSArray arrayWithObjects:(id)top.CGColor, (id)mid.CGColor, (id)bottom.CGColor, nil], locs);
    CGContextDrawLinearGradient(ctx, grad, CGPointMake(0, r.origin.y),
                                CGPointMake(0, r.origin.y + r.size.height), 0);
    CGGradientRelease(grad);
    CGColorSpaceRelease(space);
    // gloss: metade superior mais clara (assinatura skeuomorfica)
    [[UIColor colorWithWhite:1.0f alpha:mine_ ? 0.20f : 0.35f] setFill];
    CGContextFillRect(ctx, CGRectMake(r.origin.x, r.origin.y, r.size.width, r.size.height / 2));
    CGContextRestoreGState(ctx);

    [[OCTheme greenDark] setStroke];
    if (!mine_) [[UIColor colorWithWhite:0.55f alpha:1.0f] setStroke];
    CGContextSetLineWidth(ctx, 1.0f);
    CGContextAddPath(ctx, path);
    CGContextStrokePath(ctx);
    CGPathRelease(path);
}

@end

@implementation OCChatViewController

- (id)initWithBaseURL:(NSString *)baseURL email:(NSString *)email other:(NSString *)other {
    self = [super init];
    if (self) {
        baseURL_ = [baseURL copy];
        email_ = [email copy];
        other_ = [other copy];
        messages_ = [[NSArray alloc] init];
        self.title = other;
    }
    return self;
}

- (void)dealloc {
    stopped_ = YES;
    [retryTimer_ invalidate];
    [pollClient_ cancel];
    [pollClient_ release];
    [tableView_ release];
    [composeBar_ release];
    [textView_ release];
    [sendButton_ release];
    [messages_ release];
    [baseURL_ release];
    [email_ release];
    [other_ release];
    [[NSNotificationCenter defaultCenter] removeObserver:self];
    [super dealloc];
}

- (void)loadView {
    UIView *root = [[UIView alloc] initWithFrame:CGRectMake(0, 0, 320, 480)];
    [OCTheme applyLinenBackground:root];
    CGFloat h = root.bounds.size.height;
    CGFloat w = root.bounds.size.width;

    tableView_ = [[UITableView alloc] initWithFrame:CGRectMake(0, 0, w, h - kComposeBarHeight)
                                              style:UITableViewStylePlain];
    tableView_.delegate = self;
    tableView_.dataSource = self;
    tableView_.backgroundColor = [UIColor clearColor];
    tableView_.separatorStyle = UITableViewCellSeparatorStyleNone;
    tableView_.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    [root addSubview:tableView_];

    composeBar_ = [[UIView alloc] initWithFrame:CGRectMake(0, h - kComposeBarHeight, w, kComposeBarHeight)];
    [OCTheme applyGlossyGradientToView:composeBar_ topColor:[OCTheme paperYellow]
                          bottomColor:[UIColor colorWithRed:0.93f green:0.89f blue:0.68f alpha:1.0f]];
    composeBar_.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleTopMargin;

    textView_ = [[UITextView alloc] initWithFrame:CGRectMake(6, 6, w - 82, kComposeBarHeight - 12)];
    textView_.font = [UIFont systemFontOfSize:16];
    textView_.delegate = self;
    textView_.returnKeyType = UIReturnKeyDefault;
    textView_.autoresizingMask = UIViewAutoresizingFlexibleWidth;
    textView_.layer.cornerRadius = 8;
    textView_.layer.borderWidth = 1;
    textView_.layer.borderColor = [UIColor colorWithWhite:0.55f alpha:1.0f].CGColor;
    textView_.layer.masksToBounds = YES;
    [composeBar_ addSubview:textView_];

    sendButton_ = [[OCTheme glossyButtonWithTitle:@"Enviar" primary:YES] retain];
    sendButton_.frame = CGRectMake(w - 76, 8, 70, kComposeBarHeight - 16);
    sendButton_.titleLabel.font = [UIFont boldSystemFontOfSize:16];
    sendButton_.autoresizingMask = UIViewAutoresizingFlexibleLeftMargin;
    [sendButton_ addTarget:self action:@selector(sendTapped) forControlEvents:UIControlEventTouchUpInside];
    [composeBar_ addSubview:sendButton_];
    [root addSubview:composeBar_];

    self.view = root;
    [root release];
}

- (void)viewWillAppear:(BOOL)animated {
    [super viewWillAppear:animated];
    stopped_ = NO;
    [[NSNotificationCenter defaultCenter] addObserver:self
        selector:@selector(keyboardWillChange:) name:UIKeyboardWillShowNotification object:nil];
    [[NSNotificationCenter defaultCenter] addObserver:self
        selector:@selector(keyboardWillChange:) name:UIKeyboardWillHideNotification object:nil];
    [self startPoll];
}

- (void)viewWillDisappear:(BOOL)animated {
    [super viewWillDisappear:animated];
    stopped_ = YES;
    [[NSNotificationCenter defaultCenter] removeObserver:self];
    [retryTimer_ invalidate];
    retryTimer_ = nil;
    [pollClient_ cancel];
    [pollClient_ release];
    pollClient_ = nil;
    polling_ = NO;
}

- (void)keyboardWillChange:(NSNotification *)notification {
    NSDictionary *info = [notification userInfo];
    NSValue *frameValue = [info objectForKey:UIKeyboardFrameEndUserInfoKey];
    if (!frameValue) frameValue = [info objectForKey:UIKeyboardFrameBeginUserInfoKey];
    CGRect kb = [frameValue CGRectValue];
    BOOL showing = [notification.name isEqualToString:UIKeyboardWillShowNotification];
    CGFloat barY = showing ? (self.view.bounds.size.height - kb.size.height - kComposeBarHeight)
                            : (self.view.bounds.size.height - kComposeBarHeight);
    [UIView beginAnimations:nil context:nil];
    [UIView setAnimationDuration:0.25];
    composeBar_.frame = CGRectMake(0, barY, self.view.bounds.size.width, kComposeBarHeight);
    tableView_.frame = CGRectMake(0, 0, self.view.bounds.size.width, barY);
    [UIView commitAnimations];
    if (showing) [self scrollToBottom];
}

// -- long-polling (mesmo protocolo do Android/J2ME/macOS) --

- (void)startPoll {
    if (stopped_ || polling_) return;
    polling_ = YES;
    NSString *path = [NSString stringWithFormat:@"/api/messages?me=%@&with=%@&wait=1",
        [OCApiClient escapedParam:email_], [OCApiClient escapedParam:other_]];
    [pollClient_ release];
    pollClient_ = [[OCApiClient clientWithBaseURL:baseURL_ delegate:self] retain];
    [pollClient_ getPath:path timeout:30 action:@selector(pollFinished:) context:nil];
}

- (void)scheduleRetry {
    [retryTimer_ invalidate];
    retryTimer_ = [NSTimer scheduledTimerWithTimeInterval:2.0 target:self
        selector:@selector(startPoll) userInfo:nil repeats:NO];
}

- (void)pollFinished:(SEL)action withObject:(id)object error:(NSError *)error context:(id)context {
    polling_ = NO;
    if (stopped_) return;
    if (error || ![object isKindOfClass:[NSDictionary class]]) {
        [self scheduleRetry];
        return;
    }
    NSArray *list = [(NSDictionary *)object objectForKey:@"messages"];
    if (![list isKindOfClass:[NSArray class]]) { [self scheduleRetry]; return; }
    // assinatura simples: so recarrega se mudou (igual ao JS do servidor web)
    NSString *oldSig = nil;
    if ([messages_ count] > 0) {
        NSDictionary *last = [messages_ lastObject];
        oldSig = [NSString stringWithFormat:@"%d:%@%@%@", (int)[messages_ count],
            [last objectForKey:@"from"], [last objectForKey:@"text"], [last objectForKey:@"time"]];
    }
    NSString *newSig = nil;
    if ([list count] > 0) {
        NSDictionary *last = [list lastObject];
        newSig = [NSString stringWithFormat:@"%d:%@%@%@", (int)[list count],
            [last objectForKey:@"from"], [last objectForKey:@"text"], [last objectForKey:@"time"]];
    }
    if (![oldSig isEqualToString:newSig]) {
        [messages_ release];
        messages_ = [[NSArray alloc] initWithArray:list];
        [tableView_ reloadData];
        [self scrollToBottom];
    }
    [self startPoll]; // o servidor ja segurou ate 20s; pede a proxima na hora
}

- (void)scrollToBottom {
    if ([messages_ count] == 0) return;
    NSIndexPath *last = [NSIndexPath indexPathForRow:[messages_ count] - 1 inSection:0];
    [tableView_ scrollToRowAtIndexPath:last atScrollPosition:UITableViewScrollPositionBottom animated:NO];
}

- (void)sendTapped {
    NSString *text = trimmed(textView_.text);
    if ([text length] == 0) return;
    NSDictionary *body = [NSDictionary dictionaryWithObjectsAndKeys:
        email_, @"from", other_, @"to", text, @"text", nil];
    OCApiClient *client = [OCApiClient clientWithBaseURL:baseURL_ delegate:self];
    [client postPath:@"/api/message" jsonObject:body action:@selector(sendFinished:) context:nil];
}

- (void)sendFinished:(SEL)action withObject:(id)object error:(NSError *)error context:(id)context {
    if (error) {
        UIAlertView *alert = [[UIAlertView alloc] initWithTitle:@"Old.Chat"
            message:@"Nao consegui enviar. Verifique a rede e tente de novo."
            delegate:nil cancelButtonTitle:@"OK" otherButtonTitles:nil];
        [alert show];
        [alert release];
        return;
    }
    textView_.text = @"";
    // forca leitura imediata: cancela o poll pendurado e comeca outro
    [pollClient_ cancel];
    [pollClient_ release];
    pollClient_ = nil;
    polling_ = NO;
    [self startPoll];
}

// -- UITableView --

- (NSInteger)numberOfSectionsInTableView:(UITableView *)tableView { return 1; }

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
    return (NSInteger)[messages_ count];
}

- (CGFloat)tableView:(UITableView *)tableView heightForRowAtIndexPath:(NSIndexPath *)indexPath {
    NSDictionary *msg = [messages_ objectAtIndex:indexPath.row];
    return [OCMessageCell heightForText:[msg objectForKey:@"text"]
                                  width:tableView.bounds.size.width] + 5;
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    static NSString *cellId = @"OldChatMessage";
    OCMessageCell *cell = (OCMessageCell *)[tableView dequeueReusableCellWithIdentifier:cellId];
    if (!cell)
        cell = [[[OCMessageCell alloc] initWithStyle:UITableViewCellStyleDefault
            reuseIdentifier:cellId] autorelease];
    NSDictionary *msg = [messages_ objectAtIndex:indexPath.row];
    BOOL mine = [[msg objectForKey:@"from"] isEqualToString:email_];
    [cell setText:[msg objectForKey:@"text"] meta:[msg objectForKey:@"time"]
             mine:mine width:tableView.bounds.size.width];
    return cell;
}

// -- UITextView: Enter envia (como no page do macOS/Android) --

- (BOOL)textView:(UITextView *)textView shouldChangeTextInRange:(NSRange)range
     replacementText:(NSString *)text {
    if ([text isEqualToString:@"\n"]) {
        [self sendTapped];
        return NO;
    }
    return YES;
}

- (void)viewDidUnload {
    [super viewDidUnload];
    tableView_ = nil; composeBar_ = nil; textView_ = nil; sendButton_ = nil;
}

@end
