#import "OCApiClient.h"
#import "OCJson.h"

@implementation OCApiClient

+ (id)clientWithBaseURL:(NSString *)baseURL delegate:(id <OCApiClientDelegate>)delegate {
    OCApiClient *client = [[[OCApiClient alloc] init] autorelease];
    client->baseURL_ = [baseURL copy];
    client->delegate_ = delegate;
    return client;
}

+ (NSString *)escapedParam:(NSString *)value {
    if (!value) return @"";
    NSData *utf8 = [value dataUsingEncoding:NSUTF8StringEncoding];
    const unsigned char *bytes = [utf8 bytes];
    NSUInteger i, n = [utf8 length];
    NSMutableString *out = [NSMutableString stringWithCapacity:n];
    for (i = 0; i < n; i++) {
        unsigned char c = bytes[i];
        BOOL ok = (c >= 'A' && c <= 'Z') || (c >= 'a' && c <= 'z') || (c >= '0' && c <= '9')
               || c == '-' || c == '.' || c == '_' || c == '~' || c == '@';
        if (ok) { unichar uc = (unichar)c; [out appendString:[NSString stringWithCharacters:&uc length:1]]; }
        else [out appendFormat:@"%%%02X", c];
    }
    return out;
}

- (void)dealloc {
    [self cancel];
    [baseURL_ release];
    [context_ release];
    [data_ release];
    [super dealloc];
}

- (void)cancel {
    if (connection_) {
        [connection_ cancel];
        [connection_ release];
        connection_ = nil;
    }
}

- (void)startRequest:(NSURLRequest *)request action:(SEL)action context:(id)context {
    [self cancel];
    action_ = action;
    [context_ release];
    context_ = [context retain];
    [data_ release];
    data_ = [[NSMutableData alloc] init];
    statusCode_ = 0;
    connection_ = [[NSURLConnection alloc] initWithRequest:request delegate:self startImmediately:YES];
    if (!connection_) {
        NSError *error = [NSError errorWithDomain:@"OldChat" code:0
            userInfo:[NSDictionary dictionaryWithObject:@"Sem conexao" forKey:NSLocalizedDescriptionKey]];
        [self finishWithObject:nil error:error];
    }
}

- (void)getPath:(NSString *)path timeout:(NSTimeInterval)timeout action:(SEL)action context:(id)context {
    NSString *urlString = [baseURL_ stringByAppendingString:path];
    NSURL *url = [NSURL URLWithString:urlString];
    NSMutableURLRequest *request = [NSMutableURLRequest requestWithURL:url
        cachePolicy:NSURLRequestReloadIgnoringLocalCacheData timeoutInterval:timeout];
    [request setValue:@"OldChat-iOS/1.0" forHTTPHeaderField:@"User-Agent"];
    [request setValue:@"no-cache" forHTTPHeaderField:@"Cache-Control"];
    [self startRequest:request action:action context:context];
}

- (void)postPath:(NSString *)path jsonObject:(id)jsonObject action:(SEL)action context:(id)context {
    NSString *urlString = [baseURL_ stringByAppendingString:path];
    NSURL *url = [NSURL URLWithString:urlString];
    NSMutableURLRequest *request = [NSMutableURLRequest requestWithURL:url
        cachePolicy:NSURLRequestReloadIgnoringLocalCacheData timeoutInterval:15];
    [request setHTTPMethod:@"POST"];
    [request setValue:@"application/json; charset=utf-8" forHTTPHeaderField:@"Content-Type"];
    [request setValue:@"OldChat-iOS/1.0" forHTTPHeaderField:@"User-Agent"];
    [request setValue:@"no-cache" forHTTPHeaderField:@"Cache-Control"];
    NSString *body = [OCJson JSONStringFromObject:jsonObject];
    [request setHTTPBody:[body dataUsingEncoding:NSUTF8StringEncoding]];
    [self startRequest:request action:action context:context];
}

// Repassa o resultado ao delegado. Chamar so a partir dos callbacks, com
// connection_ ja liberado (o delegado pode liberar este cliente aqui).
- (void)finishWithObject:(id)object error:(NSError *)error {
    id <OCApiClientDelegate> delegate = delegate_;
    SEL action = action_;
    id context = [context_ retain];
    [connection_ release];
    connection_ = nil;
    [context_ release];
    context_ = nil;
    if (delegate && action) {
        [delegate apiClient:self didFinishAction:action withObject:object error:error context:context];
    }
    [context release];
}

// -- NSURLConnection delegate (metodos informais, compativeis com iOS 4.2) --

- (void)connection:(NSURLConnection *)connection didReceiveResponse:(NSURLResponse *)response {
    if ([response isKindOfClass:[NSHTTPURLResponse class]])
        statusCode_ = [(NSHTTPURLResponse *)response statusCode];
    [data_ setLength:0];
}

- (void)connection:(NSURLConnection *)connection didReceiveData:(NSData *)data {
    [data_ appendData:data];
}

- (void)connectionDidFinishLoading:(NSURLConnection *)connection {
    NSString *text = [[[NSString alloc] initWithData:data_ encoding:NSUTF8StringEncoding] autorelease];
    if (statusCode_ >= 400) {
        NSError *error = [NSError errorWithDomain:@"OldChat" code:statusCode_
            userInfo:[NSDictionary dictionaryWithObject:
                [NSString stringWithFormat:@"HTTP %d", (int)statusCode_] forKey:NSLocalizedDescriptionKey]];
        [self finishWithObject:nil error:error];
        return;
    }
    id object = [OCJson objectFromJSONString:text];
    [self finishWithObject:object error:nil];
}

- (void)connection:(NSURLConnection *)connection didFailWithError:(NSError *)error {
    [self finishWithObject:nil error:error];
}

@end
