#import <UIKit/UIKit.h>
#import "OCApiClient.h"

@interface OCChatViewController : UIViewController <UITableViewDelegate, UITableViewDataSource,
    OCApiClientDelegate, UITextViewDelegate> {
    UITableView *tableView_;
    UIView *composeBar_;
    UITextView *textView_;
    UIButton *sendButton_;
    NSArray *messages_;
    NSString *baseURL_;
    NSString *email_;
    NSString *other_;
    OCApiClient *pollClient_;
    NSTimer *retryTimer_;
    BOOL polling_;
    BOOL stopped_;
}

- (id)initWithBaseURL:(NSString *)baseURL email:(NSString *)email other:(NSString *)other;

@end
