#import <UIKit/UIKit.h>
#import "OCApiClient.h"

@protocol OCContactsDelegate <NSObject>
- (void)contactsViewControllerDidLogout:(UIViewController *)controller;
- (void)contactsViewController:(UIViewController *)controller openChatWith:(NSString *)other;
@end

@interface OCContactsViewController : UIViewController <UITableViewDelegate, UITableViewDataSource, OCApiClientDelegate> {
    UITableView *tableView_;
    NSArray *online_;
    NSString *baseURL_;
    NSString *email_;
    NSTimer *refreshTimer_;
    id <OCContactsDelegate> delegate_;
}

@property (nonatomic, assign) id <OCContactsDelegate> delegate;

- (id)initWithBaseURL:(NSString *)baseURL email:(NSString *)email;

@end
