#import <UIKit/UIKit.h>
#import "OCLoginViewController.h"
#import "OCContactsViewController.h"
#import "OCApiClient.h"

@interface OCAppDelegate : NSObject <UIApplicationDelegate, OCLoginDelegate, OCContactsDelegate> {
    UIWindow *window_;
    UINavigationController *navController_;
    NSString *baseURL_;
    NSString *email_;
    NSTimer *heartbeatTimer_;
    OCLoginViewController *login_;
}

@end
