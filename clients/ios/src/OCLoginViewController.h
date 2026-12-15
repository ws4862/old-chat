#import <UIKit/UIKit.h>
#import "OCApiClient.h"

@protocol OCLoginDelegate <NSObject>
- (void)loginViewController:(UIViewController *)controller didLoginWithBaseURL:(NSString *)baseURL email:(NSString *)email;
@end

@interface OCLoginViewController : UIViewController <OCApiClientDelegate, UITextFieldDelegate> {
    UITextField *hostField_;
    UITextField *portField_;
    UISegmentedControl *protoControl_;
    UITextField *emailField_;
    UIButton *enterButton_;
    UIActivityIndicatorView *spinner_;
    id <OCLoginDelegate> delegate_;
    BOOL logging_;
}

@property (nonatomic, assign) id <OCLoginDelegate> delegate;

@end
