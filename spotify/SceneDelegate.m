//
//  SceneDelegate.m
//  spotify
//

#import "SceneDelegate.h"
#import "SpotifyLoginViewController.h"

@implementation SceneDelegate

- (void)scene:(UIScene *)scene willConnectToSession:(UISceneSession *)session options:(UISceneConnectionOptions *)connectionOptions {
    UIWindowScene *windowScene = (UIWindowScene *)scene;
    if (!self.window) {
        self.window = [[UIWindow alloc] initWithWindowScene:windowScene];
    }
    self.window.backgroundColor = [UIColor blackColor];
    self.window.overrideUserInterfaceStyle = UIUserInterfaceStyleDark;
    self.window.rootViewController = [[SpotifyLoginViewController alloc] init];
    [self.window makeKeyAndVisible];
}

@end
