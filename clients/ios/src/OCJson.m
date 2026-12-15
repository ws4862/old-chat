#import "OCJson.h"

@interface OCJsonParser : NSObject {
    const unichar *buf_;
    NSUInteger len_;
    NSUInteger pos_;
}
- (id)initWithString:(NSString *)text;
- (id)parseValue;
@end

@implementation OCJsonParser

- (id)initWithString:(NSString *)text {
    self = [super init];
    if (self) {
        // buf_ aponta para o conteudo; o chamador mantem a string viva ate o parse terminar (sincrono)
        buf_ = CFStringGetCharactersPtr((CFStringRef)text);
        if (!buf_) {
            // string nao em formato compativel: copia para buffer proprio
            NSUInteger n = [text length];
            unichar *copy = (unichar *)malloc(sizeof(unichar) * (n ? n : 1));
            if (n) [text getCharacters:copy range:NSMakeRange(0, n)];
            buf_ = copy;
        }
        len_ = [text length];
        pos_ = 0;
    }
    return self;
}

- (void)skipWhitespace {
    while (pos_ < len_) {
        unichar c = buf_[pos_];
        if (c == ' ' || c == '\t' || c == '\n' || c == '\r') pos_++;
        else break;
    }
}

- (id)parseValue {
    [self skipWhitespace];
    if (pos_ >= len_) return nil;
    unichar c = buf_[pos_];
    if (c == '{') return [self parseObject];
    if (c == '[') return [self parseArray];
    if (c == '"') return [self parseString];
    if (c == 't' || c == 'f') return [self parseBool];
    if (c == 'n') { pos_ += 4; return [NSNull null]; }
    if (c == '-' || (c >= '0' && c <= '9')) return [self parseNumber];
    pos_++;
    return nil;
}

- (id)parseObject {
    NSMutableDictionary *dict = [NSMutableDictionary dictionary];
    pos_++; // {
    [self skipWhitespace];
    if (pos_ < len_ && buf_[pos_] == '}') { pos_++; return dict; }
    while (pos_ < len_) {
        [self skipWhitespace];
        NSString *key = [self parseString];
        [self skipWhitespace];
        if (pos_ < len_ && buf_[pos_] == ':') pos_++;
        id value = [self parseValue];
        if (key && value) [dict setObject:value forKey:key];
        [self skipWhitespace];
        if (pos_ < len_ && buf_[pos_] == ',') { pos_++; continue; }
        if (pos_ < len_ && buf_[pos_] == '}') pos_++;
        break;
    }
    return dict;
}

- (id)parseArray {
    NSMutableArray *arr = [NSMutableArray array];
    pos_++; // [
    [self skipWhitespace];
    if (pos_ < len_ && buf_[pos_] == ']') { pos_++; return arr; }
    while (pos_ < len_) {
        id value = [self parseValue];
        if (value) [arr addObject:value];
        [self skipWhitespace];
        if (pos_ < len_ && buf_[pos_] == ',') { pos_++; continue; }
        if (pos_ < len_ && buf_[pos_] == ']') pos_++;
        break;
    }
    return arr;
}

- (NSString *)parseString {
    if (pos_ >= len_ || buf_[pos_] != '"') return nil;
    pos_++;
    NSMutableString *out = [NSMutableString string];
    while (pos_ < len_) {
        unichar c = buf_[pos_++];
        if (c == '"') break;
        if (c == '\\' && pos_ < len_) {
            unichar e = buf_[pos_++];
            if (e == '"') [out appendString:@"\""];
            else if (e == '\\') [out appendString:@"\\"];
            else if (e == '/') [out appendString:@"/"];
            else if (e == 'b') [out appendString:@"\b"];
            else if (e == 'f') [out appendString:@"\f"];
            else if (e == 'n') [out appendString:@"\n"];
            else if (e == 'r') [out appendString:@"\r"];
            else if (e == 't') [out appendString:@"\t"];
            else if (e == 'u' && pos_ + 4 <= len_) {
                unsigned code = 0;
                int i;
                for (i = 0; i < 4; i++) {
                    unichar h = buf_[pos_++];
                    code <<= 4;
                    if (h >= '0' && h <= '9') code += (h - '0');
                    else if (h >= 'a' && h <= 'f') code += (h - 'a' + 10);
                    else if (h >= 'A' && h <= 'F') code += (h - 'A' + 10);
                }
                // par surrogado \uD800-\uDBFF seguido de \uDC00-\uDFFF
                if (code >= 0xD800 && code <= 0xDBFF && pos_ + 6 <= len_
                    && buf_[pos_] == '\\' && buf_[pos_ + 1] == 'u') {
                    unsigned low = 0;
                    int i2;
                    pos_ += 2;
                    for (i2 = 0; i2 < 4; i2++) {
                        unichar h = buf_[pos_++];
                        low <<= 4;
                        if (h >= '0' && h <= '9') low += (h - '0');
                        else if (h >= 'a' && h <= 'f') low += (h - 'a' + 10);
                        else if (h >= 'A' && h <= 'F') low += (h - 'A' + 10);
                    }
                    if (low >= 0xDC00 && low <= 0xDFFF)
                        code = 0x10000 + ((code - 0xD800) << 10) + (low - 0xDC00);
                }
                unichar ch = (unichar)code;
                [out appendString:[NSString stringWithCharacters:&ch length:1]];
            }
        } else {
            [out appendString:[NSString stringWithCharacters:&c length:1]];
        }
    }
    return out;
}

- (id)parseBool {
    if (pos_ + 4 <= len_ && buf_[pos_] == 't') { pos_ += 4; return [NSNumber numberWithBool:YES]; }
    if (pos_ + 5 <= len_) { pos_ += 5; return [NSNumber numberWithBool:NO]; }
    return nil;
}

- (id)parseNumber {
    NSUInteger start = pos_;
    while (pos_ < len_) {
        unichar c = buf_[pos_];
        if ((c >= '0' && c <= '9') || c == '-' || c == '+' || c == '.' || c == 'e' || c == 'E') pos_++;
        else break;
    }
    NSString *num = [NSString stringWithCharacters:(buf_ + start) length:(pos_ - start)];
    return [NSNumber numberWithDouble:[num doubleValue]];
}

@end

@implementation OCJson

+ (id)objectFromJSONString:(NSString *)text {
    if (!text || [text length] == 0) return nil;
    OCJsonParser *parser = [[OCJsonParser alloc] initWithString:text];
    id value = [parser parseValue];
    [parser release];
    return value;
}

+ (void)appendEscaped:(NSString *)s toString:(NSMutableString *)out {
    NSUInteger i, n = [s length];
    [out appendString:@"\""];
    for (i = 0; i < n; i++) {
        unichar c = [s characterAtIndex:i];
        if (c == '"') [out appendString:@"\\\""];
        else if (c == '\\') [out appendString:@"\\\\"];
        else if (c == '\n') [out appendString:@"\\n"];
        else if (c == '\r') [out appendString:@"\\r"];
        else if (c == '\t') [out appendString:@"\\t"];
        else if (c < 0x20) [out appendFormat:@"\\u%04x", c];
        else [out appendString:[NSString stringWithCharacters:&c length:1]];
    }
    [out appendString:@"\""];
}

+ (void)appendValue:(id)value toString:(NSMutableString *)out {
    if ([value isKindOfClass:[NSDictionary class]]) {
        BOOL first = YES;
        [out appendString:@"{"];
        for (id key in (NSDictionary *)value) {
            if (!first) [out appendString:@","];
            first = NO;
            [self appendEscaped:[key description] toString:out];
            [out appendString:@":"];
            [self appendValue:[(NSDictionary *)value objectForKey:key] toString:out];
        }
        [out appendString:@"}"];
    } else if ([value isKindOfClass:[NSArray class]]) {
        BOOL first = YES;
        [out appendString:@"["];
        for (id item in (NSArray *)value) {
            if (!first) [out appendString:@","];
            first = NO;
            [self appendValue:item toString:out];
        }
        [out appendString:@"]"];
    } else if ([value isKindOfClass:[NSNumber class]]) {
        [out appendString:[value description]];
    } else if (value == [NSNull null] || value == nil) {
        [out appendString:@"null"];
    } else {
        [self appendEscaped:[value description] toString:out];
    }
}

+ (NSString *)JSONStringFromObject:(id)object {
    NSMutableString *out = [NSMutableString string];
    [self appendValue:object toString:out];
    return out;
}

@end
