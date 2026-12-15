// OCApiClient.h - cliente HTTP da API JSON do Old.Chat (iOS 4.2.1+)
// Usa NSURLConnection assincrono (URLSession so existe no iOS 7+).
// Mesmos endpoints dos clientes Android/J2ME/macOS:
//   POST /api/login     {email}
//   POST /api/heartbeat {email}
//   GET  /api/online
//   GET  /api/messages?me=...&with=...&wait=1   (long-polling, 20s no servidor)
//   POST /api/message   {from, to, text}
#import <Foundation/Foundation.h>

@class OCApiClient;

@protocol OCApiClientDelegate <NSObject>
- (void)apiClient:(OCApiClient *)client didFinishAction:(SEL)action
       withObject:(id)object error:(NSError *)error context:(id)context;
@end

@interface OCApiClient : NSObject {
    NSString *baseURL_;
    id <OCApiClientDelegate> delegate_;
    SEL action_;
    id context_;
    NSMutableData *data_;
    NSURLConnection *connection_;
    NSInteger statusCode_;
}

+ (id)clientWithBaseURL:(NSString *)baseURL delegate:(id <OCApiClientDelegate>)delegate;
+ (NSString *)escapedParam:(NSString *)value; // percent-escape para query string

- (void)getPath:(NSString *)path timeout:(NSTimeInterval)timeout action:(SEL)action context:(id)context;
- (void)postPath:(NSString *)path jsonObject:(id)jsonObject action:(SEL)action context:(id)context;
- (void)cancel;

@end
