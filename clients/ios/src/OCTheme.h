// OCTheme.h - visual skeuomorfico estilo iOS 6 (gloss, gradientes, linho)
// Paleta MSN do Old.Chat: verde #1e8c1e/#14662a, amarelo-claro #ffffe0,
// dourado #ffe873. Nada de Auto Layout, storyboards ou iOS 7+ aqui:
// apenas UIKit/CoreGraphics disponiveis desde o iOS 4.2.1.
#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>

@interface OCTheme : NSObject

+ (UIColor *)green;
+ (UIColor *)greenDark;
+ (UIColor *)greenLight;
+ (UIColor *)paperYellow;
+ (UIColor *)gold;

+ (UIImage *)linenImage;                                   // textura de linho (cache)
+ (void)applyLinenBackground:(UIView *)view;
+ (void)applyPaperBackground:(UIView *)view;

// Aplica gradiente vertical glossy com linha de luz no topo a view ja dimensionada.
+ (void)applyGlossyGradientToView:(UIView *)view topColor:(UIColor *)top bottomColor:(UIColor *)bottom;

// Botao estilo iOS 6: gradiente, brilho no topo, borda escura e sombra no titulo.
// Retorna autoreleased; o chamador ajusta o frame depois.
+ (UIButton *)glossyButtonWithTitle:(NSString *)title primary:(BOOL)primary;

// Linha de separacao "costurada" (tracejado claro/escuro) estilo iOS antigo.
+ (UIView *)stitchedSeparator;

@end
