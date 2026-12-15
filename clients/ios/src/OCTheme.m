#import "OCTheme.h"
#import <QuartzCore/QuartzCore.h>

static UIImage *linenCache = nil;

@implementation OCTheme

+ (UIColor *)green      { return [UIColor colorWithRed:0.118f green:0.549f blue:0.118f alpha:1.0f]; }
+ (UIColor *)greenDark  { return [UIColor colorWithRed:0.078f green:0.400f blue:0.165f alpha:1.0f]; }
+ (UIColor *)greenLight { return [UIColor colorWithRed:0.184f green:0.682f blue:0.184f alpha:1.0f]; }
+ (UIColor *)paperYellow{ return [UIColor colorWithRed:1.0f   green:1.0f   blue:0.878f alpha:1.0f]; }
+ (UIColor *)gold       { return [UIColor colorWithRed:1.0f   green:0.910f blue:0.451f alpha:1.0f]; }

+ (UIImage *)linenImage {
    if (linenCache) return linenCache;
    const CGFloat S = 128.0f;
    UIGraphicsBeginImageContext(CGSizeMake(S, S));
    CGContextRef ctx = UIGraphicsGetCurrentContext();
    [[UIColor colorWithRed:0.918f green:0.906f blue:0.851f alpha:1.0f] setFill];
    CGContextFillRect(ctx, CGRectMake(0, 0, S, S));
    int i;
    for (i = 0; i < (int)S; i += 2) {
        // trama horizontal/vertical alternada, tons bem proximos (efeito linho)
        CGFloat v = (i / 2) % 2 == 0 ? 0.871f : 0.894f;
        [[UIColor colorWithWhite:v alpha:0.55f] setFill];
        CGContextFillRect(ctx, CGRectMake(0, i, S, 1));
        CGContextFillRect(ctx, CGRectMake(i, 0, 1, S));
    }
    UIImage *img = UIGraphicsGetImageFromCurrentImageContext();
    UIGraphicsEndImageContext();
    linenCache = [img retain];
    return linenCache;
}

+ (void)applyLinenBackground:(UIView *)view {
    view.backgroundColor = [UIColor colorWithPatternImage:[self linenImage]];
}

+ (void)applyPaperBackground:(UIView *)view {
    view.backgroundColor = [self paperYellow];
}

// Imagem de botao glossy 64x44 esticavel (brilho no topo + borda).
+ (UIImage *)buttonBackgroundImage:(UIColor *)top bottom:(UIColor *)bottom border:(UIColor *)border {
    const CGFloat W = 64.0f, H = 44.0f;
    UIGraphicsBeginImageContext(CGSizeMake(W, H));
    CGContextRef ctx = UIGraphicsGetCurrentContext();
    CGColorSpaceRef space = CGColorSpaceCreateDeviceRGB();
    CGFloat locs[2] = {0.0f, 1.0f};
    CGGradientRef grad = CGGradientCreateWithColorSpace(space, (CFArrayRef)
        [NSArray arrayWithObjects:(id)top.CGColor, (id)bottom.CGColor, nil], locs);
    CGContextDrawLinearGradient(ctx, grad, CGPointMake(0, 0), CGPointMake(0, H), 0);
    CGGradientRelease(grad);
    CGColorSpaceRelease(space);
    // faixa de brilho na metade superior (marca registrada skeuomorfica)
    [[UIColor colorWithWhite:1.0f alpha:0.28f] setFill];
    CGContextFillRect(ctx, CGRectMake(1, 1, W - 2, H / 2 - 1));
    [[UIColor colorWithWhite:1.0f alpha:0.35f] setFill];
    CGContextFillRect(ctx, CGRectMake(1, 1, W - 2, 1));
    [border setStroke];
    CGContextSetLineWidth(ctx, 1.0f);
    CGContextStrokeRect(ctx, CGRectMake(0.5f, 0.5f, W - 1, H - 1));
    UIImage *img = UIGraphicsGetImageFromCurrentImageContext();
    UIGraphicsEndImageContext();
    return [img stretchableImageWithLeftCapWidth:(int)(W / 2) topCapHeight:0];
}

+ (UIButton *)glossyButtonWithTitle:(NSString *)title primary:(BOOL)primary {
    UIButton *btn = [UIButton buttonWithType:UIButtonTypeCustom];
    UIColor *top = primary ? [self greenLight] : [UIColor colorWithWhite:0.98f alpha:1.0f];
    UIColor *bottom = primary ? [self green] : [UIColor colorWithWhite:0.82f alpha:1.0f];
    UIColor *border = primary ? [self greenDark] : [UIColor colorWithWhite:0.45f alpha:1.0f];
    [btn setBackgroundImage:[self buttonBackgroundImage:top bottom:bottom border:border]
                   forState:UIControlStateNormal];
    UIColor *topHi = primary ? [self green] : [UIColor colorWithWhite:0.88f alpha:1.0f];
    UIColor *botHi = primary ? [self greenDark] : [UIColor colorWithWhite:0.70f alpha:1.0f];
    [btn setBackgroundImage:[self buttonBackgroundImage:topHi bottom:botHi border:border]
                   forState:UIControlStateHighlighted];
    [btn setTitle:title forState:UIControlStateNormal];
    [btn setTitleColor:(primary ? [UIColor whiteColor] : [self greenDark]) forState:UIControlStateNormal];
    [btn setTitleColor:(primary ? [self gold] : [self greenDark]) forState:UIControlStateHighlighted];
    btn.titleLabel.font = [UIFont boldSystemFontOfSize:17];
    btn.titleLabel.shadowColor = [UIColor colorWithWhite:0.0f alpha:primary ? 0.35f : 0.15f];
    btn.titleLabel.shadowOffset = CGSizeMake(0, -1);
    return btn;
}

+ (void)applyGlossyGradientToView:(UIView *)view topColor:(UIColor *)top bottomColor:(UIColor *)bottom {
    CAGradientLayer *layer = [CAGradientLayer layer];
    layer.frame = view.bounds;
    layer.colors = [NSArray arrayWithObjects:(id)top.CGColor, (id)bottom.CGColor, nil];
    layer.startPoint = CGPointMake(0.5f, 0.0f);
    layer.endPoint = CGPointMake(0.5f, 1.0f);
    [view.layer addSublayer:layer];
    // brilho superior e sombra inferior sutis
    UIView *gloss = [[UIView alloc] initWithFrame:CGRectMake(0, 0, view.bounds.size.width, view.bounds.size.height / 2)];
    gloss.backgroundColor = [UIColor colorWithWhite:1.0f alpha:0.16f];
    gloss.userInteractionEnabled = NO;
    [view addSubview:gloss];
    [gloss release];
    view.layer.shadowColor = [UIColor blackColor].CGColor;
    view.layer.shadowOpacity = 0.25f;
    view.layer.shadowOffset = CGSizeMake(0, 1);
    view.layer.shadowRadius = 2.0f;
}

+ (UIView *)stitchedSeparator {
    UIView *sep = [[[UIView alloc] initWithFrame:CGRectMake(0, 0, 320, 2)] autorelease];
    sep.backgroundColor = [UIColor clearColor];
    // duas linhas: escura embaixo, clara em cima -> efeito "costura" bordada
    UIView *dark = [[UIView alloc] initWithFrame:CGRectMake(0, 1, 320, 1)];
    dark.backgroundColor = [UIColor colorWithWhite:0.0f alpha:0.18f];
    dark.autoresizingMask = UIViewAutoresizingFlexibleWidth;
    UIView *light = [[UIView alloc] initWithFrame:CGRectMake(0, 0, 320, 1)];
    light.backgroundColor = [UIColor colorWithWhite:1.0f alpha:0.65f];
    light.autoresizingMask = UIViewAutoresizingFlexibleWidth;
    [sep addSubview:dark];
    [sep addSubview:light];
    [dark release];
    [light release];
    return sep;
}

@end
