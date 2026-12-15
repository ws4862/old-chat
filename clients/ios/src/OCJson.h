// OCJson.h - parser/serializador JSON minimo para iOS 4.2.1
// NSJSONSerialization so existe no iOS 5+, por isso o cliente iOS antigo
// usa este parser proprio (sem dependencias). Suporta objetos, listas,
// strings (com \uXXXX e pares surrogados), numeros, true/false/null.
#import <Foundation/Foundation.h>

@interface OCJson : NSObject
+ (id)objectFromJSONString:(NSString *)text;
+ (NSString *)JSONStringFromObject:(id)object; // dict/array de strings
@end
