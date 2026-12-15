#import <UIKit/UIKit.h>
#import <Foundation/Foundation.h>
#import "OCAppDelegate.h"

int main(int argc, char *argv[]) {
    NSAutoreleasePool *pool = [[NSAutoreleasePool alloc] init];
    int result = UIApplicationMain(argc, argv, nil, NSStringFromClass([OCAppDelegate class]));
    [pool release];
    return result;
}
