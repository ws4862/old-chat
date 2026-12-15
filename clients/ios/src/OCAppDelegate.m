#import "OCAppDelegate.h"
#import "OCTheme.h"
#import "OCChatViewController.h"

@implementation OCAppDelegate

- (void)dealloc {
    [heartbeatTimer_ invalidate];
    [window_ release];
    [navController_ release];
    [baseURL_ release];
    [email_ release];
    [login_ release];
    [super dealloc];
}

- (BOOL)application:(UIApplication *)application didFinishLaunchingWithOptions:(NSDictionary *)launchOptions {
    window_ = [[UIWindow alloc] initWithFrame:[[UIScreen mainScreen] bounds]];
    navController_ = [[UINavigationController alloc] init];
    // Barra verde glossy estilo iOS 6 (tintColor existe desde o iOS 2)
    navController_.navigationBar.tintColor = [OCTheme green];
    [[UIApplication sharedApplication] setStatusBarStyle:UIStatusBarStyleBlackTranslucent animated:NO];

    login_ = [[OCLoginViewController alloc] init];
    login_.title = @"Old.Chat";
    login_.delegate = self;
    navController_.viewControllers = [NSArray arrayWithObject:login_];

    // rootViewController so existe no iOS 5+: no 4.2 a nav view vai direto na window.
    // performSelector evita exigir a propriedade nos headers do SDK antigo (Xcode 4.6).
    if ([window_ respondsToSelector:@selector(setRootViewController:)])
        [window_ performSelector:@selector(setRootViewController:) withObject:navController_];
    else
        [window_ addSubview:navController_.view];
    [window_ makeKeyAndVisible];
    return YES;
}

- (void)startHeartbeat {
    [heartbeatTimer_ invalidate];
    heartbeatTimer_ = [NSTimer scheduledTimerWithTimeInterval:10.0 target:self
        selector:@selector(sendHeartbeat) userInfo:nil repeats:YES];
    [self sendHeartbeat];
}

- (void)sendHeartbeat {
    if (!email_ || !baseURL_) return;
    OCApiClient *client = [OCApiClient clientWithBaseURL:baseURL_ delegate:nil];
    NSDictionary *body = [NSDictionary dictionaryWithObject:email_ forKey:@"email"];
    [client postPath:@"/api/heartbeat" jsonObject:body action:NULL context:nil];
}

// -- OCLoginDelegate --

- (void)loginViewController:(UIViewController *)controller didLoginWithBaseURL:(NSString *)baseURL email:(NSString *)email {
    [baseURL_ release];
    baseURL_ = [baseURL copy];
    [email_ release];
    email_ = [email copy];
    OCContactsViewController *contacts = [[[OCContactsViewController alloc]
        initWithBaseURL:baseURL_ email:email_] autorelease];
    contacts.delegate = self;
    navController_.viewControllers = [NSArray arrayWithObject:contacts];
    [self startHeartbeat];
}

// -- OCContactsDelegate --

- (void)contactsViewController:(UIViewController *)controller openChatWith:(NSString *)other {
    OCChatViewController *chat = [[[OCChatViewController alloc]
        initWithBaseURL:baseURL_ email:email_ other:other] autorelease];
    [navController_ pushViewController:chat animated:YES];
}

- (void)contactsViewControllerDidLogout:(UIViewController *)controller {
    [heartbeatTimer_ invalidate];
    heartbeatTimer_ = nil;
    [email_ release];
    email_ = nil;
    [baseURL_ release];
    baseURL_ = nil;
    [login_ release];
    login_ = [[OCLoginViewController alloc] init];
    login_.title = @"Old.Chat";
    login_.delegate = self;
    navController_.viewControllers = [NSArray arrayWithObject:login_];
}

@end
