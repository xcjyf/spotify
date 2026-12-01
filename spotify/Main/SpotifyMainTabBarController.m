//
//  SpotifyMainTabBarController.m
//  spotify
//

#import "SpotifyMainTabBarController.h"
#import "SpotifyTheme.h"
#import "SpotifyCreateMenuView.h"
#import "SpotifyAccountDrawer.h"
#import "SpotifyAccountViewController.h"
#import "SpotifyProfileViewController.h"
#import "SpotifySettingsViewController.h"
#import "SpotifyLoginViewController.h"
#import "SpotifyHomeViewController.h"
#import "SpotifySearchBrowseViewController.h"
#import "SpotifyLibraryViewController.h"
#import "SpotifyNowPlayingViewController.h"
#import "SpotifyMiniPlayerView.h"
#import "SpotifyPlaylistDetailViewController.h"
#import "SpotifyPlaybackState.h"
#import "SpotifyArtistViewController.h"
#import "SpotifyAPIClient.h"
#import "SpotifyArtistPickerViewController.h"
#import "Masonry.h"

@interface SpotifyMainTabBarController () <UITabBarControllerDelegate>
@property (nonatomic, copy) NSString *displayName;
@property (nonatomic, copy) NSString *accountIdentifier;
@property (nonatomic, weak) SpotifyAccountDrawer *drawer;
@property (nonatomic, strong) SpotifyMiniPlayerView *miniPlayer;
@property (nonatomic, weak) UIViewController *createTab;
@property (nonatomic, weak) SpotifyCreateMenuView *createMenu;
@property (nonatomic, strong) SpotifyPlaybackState *playbackState;
@property (nonatomic) BOOL resolvingLibraryArtist;
@property (nonatomic) BOOL accountIdentityReady;
@end

@implementation SpotifyMainTabBarController

- (instancetype)initWithDisplayName:(NSString *)displayName accountIdentifier:(NSString *)accountIdentifier {
    self = [super init];
    if (self) {
        _displayName = [displayName copy];
        _accountIdentifier = [accountIdentifier copy];
        _accountIdentityReady = YES;
        if (self.isViewLoaded) [self setupAccountSession];
    }
    return self;
}

- (void)viewDidLoad {
    [super viewDidLoad];
    if (self.accountIdentityReady) [self setupAccountSession];
}

- (void)setupAccountSession {
    if (self.playbackState) return;
    self.view.backgroundColor = [SpotifyTheme background];
    self.playbackState = [[SpotifyPlaybackState alloc] init];
    self.playbackState.accountKey = self.accountIdentifier.length ? [@"account." stringByAppendingString:self.accountIdentifier.lowercaseString] : @"guest";
    [self setupTabs];
    [self setupTabBarAppearance];
    [self setupMiniPlayer];
    [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(selectMediaItem:) name:SpotifyDidSelectMediaItemNotification object:nil];
}

- (void)setupTabs {
    SpotifyHomeViewController *home = [[SpotifyHomeViewController alloc] init];
    __weak typeof(self) weakSelf = self;
    home.openAccountMenu = ^{ [weakSelf openAccountDrawer]; };
    SpotifySearchBrowseViewController *search = [[SpotifySearchBrowseViewController alloc]
        initWithAccountIdentifier:self.accountIdentifier];
    search.accountMenuHandler = ^{ [weakSelf openAccountDrawer]; };
    SpotifyLibraryViewController *library = [[SpotifyLibraryViewController alloc]
        initWithOwner:self.displayName ?: @"游客" playbackState:self.playbackState];
    library.accountMenuHandler = ^{ [weakSelf openAccountDrawer]; };

    UINavigationController *homeNav = [[UINavigationController alloc] initWithRootViewController:home];
    UINavigationController *searchNav = [[UINavigationController alloc] initWithRootViewController:search];
    UINavigationController *libraryNav = [[UINavigationController alloc] initWithRootViewController:library];

    homeNav.navigationBarHidden = YES;
    searchNav.navigationBarHidden = YES;
    libraryNav.navigationBarHidden = YES;

    homeNav.tabBarItem = [[UITabBarItem alloc] initWithTitle:@"首页"
                                                      image:[UIImage systemImageNamed:@"house"]
                                              selectedImage:[UIImage systemImageNamed:@"house.fill"]];
    searchNav.tabBarItem = [[UITabBarItem alloc] initWithTitle:@"搜索"
                                                        image:[UIImage systemImageNamed:@"magnifyingglass"]
                                                selectedImage:[UIImage systemImageNamed:@"magnifyingglass"]];
    libraryNav.tabBarItem = [[UITabBarItem alloc] initWithTitle:@"音乐库"
                                                         image:[UIImage systemImageNamed:@"books.vertical"]
                                                 selectedImage:[UIImage systemImageNamed:@"books.vertical.fill"]];

    UIViewController *create = [[UIViewController alloc] init];
    UIImage *plus = [[UIImage systemImageNamed:@"plus"] imageWithTintColor:[SpotifyTheme textPrimary]
                                                             renderingMode:UIImageRenderingModeAlwaysOriginal];
    create.tabBarItem = [[UITabBarItem alloc] initWithTitle:@"创建" image:plus selectedImage:nil];
    self.createTab = create;
    self.delegate = self;
    self.viewControllers = @[homeNav, searchNav, libraryNav, create];
}

- (BOOL)tabBarController:(UITabBarController *)tabBarController shouldSelectViewController:(UIViewController *)controller {
    if (controller != self.createTab) return YES;

    if (!self.createMenu && !self.drawer && !self.presentedViewController) {
        SpotifyCreateMenuView *menu = [[SpotifyCreateMenuView alloc] init];
        self.createMenu = menu;
        [menu showInView:self.view aboveTabBar:self.tabBar];
    }
    return NO;
}

- (void)openAccountDrawer {
    if (self.drawer || self.createMenu || self.presentedViewController) return;
    SpotifyAccountDrawer *drawer = [[SpotifyAccountDrawer alloc] initWithDisplayName:self.displayName ?: @"游客"];
    self.drawer = drawer;
    __weak typeof(self) weakSelf = self;
    drawer.pageHandler = ^(SpotifyAccountPage page) { [weakSelf openAccountPage:page]; };
    [drawer showInView:self.view];
}

- (UIImage *)accountTransitionImageForWindow:(UIWindow *)window afterUpdates:(BOOL)afterUpdates {
    UIGraphicsImageRendererFormat *format = [UIGraphicsImageRendererFormat defaultFormat];
    format.opaque = YES;
    UIGraphicsImageRenderer *renderer = [[UIGraphicsImageRenderer alloc] initWithSize:window.bounds.size format:format];
    __block BOOL captured;
    UIImage *image = [renderer imageWithActions:^(UIGraphicsImageRendererContext *context) {
        captured = [window drawViewHierarchyInRect:window.bounds afterScreenUpdates:afterUpdates];
    }];
    return captured ? image : nil;
}

- (UIWindow *)accountTransitionWindowOverWindow:(UIWindow *)window {
    if (UIAccessibilityIsReduceMotionEnabled() || !window.windowScene || CGRectIsEmpty(window.bounds)) return nil;
    UIImage *source = [self accountTransitionImageForWindow:window afterUpdates:NO];
    if (!source) return nil;

    // A separate non-key window keeps the drawer image above both push and modal destinations.
    UIWindow *cover = [[UIWindow alloc] initWithWindowScene:window.windowScene];
    cover.frame = window.frame;
    cover.windowLevel = window.windowLevel + 1;
    cover.rootViewController = [[UIViewController alloc] init];
    UIView *content = cover.rootViewController.view;
    content.backgroundColor = [SpotifyTheme background];
    content.clipsToBounds = YES;
    content.accessibilityViewIsModal = YES;
    UIImageView *sourceView = [[UIImageView alloc] initWithImage:source];
    [content addSubview:sourceView];
    [sourceView mas_makeConstraints:^(MASConstraintMaker *make) { make.edges.equalTo(content); }];
    cover.hidden = NO;
    return cover;
}

- (void)finishAccountTransition:(UIWindow *)cover overWindow:(UIWindow *)window {
    if (!cover) return;
    [window layoutIfNeeded];
    UIImage *destination = [self accountTransitionImageForWindow:window afterUpdates:YES];
    if (!destination) {
        cover.hidden = YES;
        return;
    }

    UIView *content = cover.rootViewController.view;
    UIImageView *incoming = [[UIImageView alloc] initWithImage:destination];
    [content addSubview:incoming];
    [incoming mas_makeConstraints:^(MASConstraintMaker *make) { make.edges.equalTo(content); }];
    [content layoutIfNeeded];
    incoming.transform = CGAffineTransformMakeTranslation(CGRectGetWidth(content.bounds), 0);
    [UIView animateWithDuration:0.25 delay:0 options:UIViewAnimationOptionCurveEaseOut animations:^{
        incoming.transform = CGAffineTransformIdentity;
    } completion:^(BOOL finished) {
        cover.hidden = YES;
        UIAccessibilityPostNotification(UIAccessibilityScreenChangedNotification, nil);
    }];
}

- (void)openAccountPage:(SpotifyAccountPage)page {
    SpotifyAccountDrawer *drawer = self.drawer;
    UIWindow *window = self.view.window;
    UIWindow *cover = [self accountTransitionWindowOverWindow:window];
    if (page == SpotifyAccountPageAddAccount) {
        SpotifyLoginViewController *form = [SpotifyLoginViewController accountForm];
        form.modalPresentationStyle = UIModalPresentationFullScreen;
        [self presentViewController:form animated:NO completion:^{
            [drawer removeFromSuperview];
            [self finishAccountTransition:cover overWindow:window];
        }];
        return;
    }
    UIViewController *controller;
    if (page == SpotifyAccountPageSettings) {
        controller = [self settingsController];
    } else if (page == SpotifyAccountPageProfile) {
        SpotifyProfileViewController *profile = [[SpotifyProfileViewController alloc]
            initWithDisplayName:self.displayName ?: @"游客" isGuest:self.accountIdentifier.length == 0
            playbackState:self.playbackState];
        __weak typeof(self) weakSelf = self;
        profile.settingsHandler = ^{
            UINavigationController *navigation = (UINavigationController *)weakSelf.selectedViewController;
            [navigation pushViewController:[weakSelf settingsController] animated:YES];
        };
        controller = profile;
    } else {
        controller = [[SpotifyAccountViewController alloc]
            initWithPage:page displayName:self.displayName ?: @"游客" playbackState:self.playbackState];
    }
    UINavigationController *navigation = (UINavigationController *)self.selectedViewController;
    [navigation pushViewController:controller animated:NO];
    [self.view layoutIfNeeded];
    [drawer removeFromSuperview];
    [self finishAccountTransition:cover overWindow:window];
}

- (SpotifySettingsViewController *)settingsController {
    SpotifySettingsViewController *settings = [[SpotifySettingsViewController alloc] init];
    __weak typeof(self) weakSelf = self;
    settings.logoutHandler = ^{ [weakSelf logout]; };
    return settings;
}

- (void)logout {
    UIWindow *window = self.view.window;
    if (window.rootViewController != self) return;
    [self.playbackState stop];
    // The main controller owns the session, including its playback state and navigation stacks.
    [UIView transitionWithView:window duration:0.25 options:UIViewAnimationOptionTransitionCrossDissolve animations:^{
        window.rootViewController = [[SpotifyLoginViewController alloc] init];
    } completion:nil];
}

- (void)setupTabBarAppearance {
    UITabBarAppearance *appearance = [[UITabBarAppearance alloc] init];
    [appearance configureWithTransparentBackground];
    appearance.backgroundColor = [UIColor colorWithWhite:0 alpha:0.64];
    appearance.backgroundEffect = [UIBlurEffect effectWithStyle:UIBlurEffectStyleSystemUltraThinMaterialDark];
    appearance.shadowColor = [UIColor colorWithWhite:1 alpha:0.08];

    self.tabBar.standardAppearance = appearance;
    self.tabBar.scrollEdgeAppearance = appearance;
    self.tabBar.tintColor = [SpotifyTheme textPrimary];
    self.tabBar.unselectedItemTintColor = [SpotifyTheme textSecondary];
    self.tabBar.translucent = YES;
}


- (void)selectMediaItem:(NSNotification *)notification {
    SpotifyMediaItem *item = notification.userInfo[@"item"];
    if (!item) return;
    if (item.itemType == SpotifyMediaItemTypeArtist) {
        UINavigationController *nav = (id)self.selectedViewController;
        UIViewController *origin = nav.topViewController;
        if (item.identifier.longLongValue > 0) {
            [self showArtist:@{@"id":item.identifier, @"name":item.title} player:nil];
        } else if (!self.resolvingLibraryArtist && !self.presentedViewController) {
            self.resolvingLibraryArtist = YES;
            __weak typeof(self) weakSelf = self;
            [[SpotifyAPIClient shared] artistRequest:@"/cloudsearch" query:@{@"keywords":item.title, @"type":@100, @"limit":@10} completion:^(NSDictionary *json, NSError *error) {
                typeof(self) self = weakSelf;
                self.resolvingLibraryArtist = NO;
                if (!self.view.window || self.selectedViewController != nav || nav.topViewController != origin ||
                    self.presentedViewController || self.drawer || self.createMenu) return;
                NSDictionary *result = [json[@"result"] isKindOfClass:NSDictionary.class] ? json[@"result"] : nil;
                NSArray *matches = [result[@"artists"] isKindOfClass:NSArray.class] ? result[@"artists"] : @[];
                SpotifyArtistPickerViewController *picker = [[SpotifyArtistPickerViewController alloc] initWithArtists:matches onSelection:^(NSDictionary *artist) {
                    typeof(self) self = weakSelf;
                    if (self.selectedViewController == nav && nav.topViewController == origin) [self showArtist:artist player:nil];
                }];
                [self presentViewController:picker animated:NO completion:nil];
            }];
        }
        return;
    }
    if (item.itemType == SpotifyMediaItemTypePlaylist || item.itemType == SpotifyMediaItemTypeRadio) {
        SpotifyPlaylistDetailViewController *vc = [[SpotifyPlaylistDetailViewController alloc] initWithPlaylist:item];
        if ([notification.userInfo[@"likedCollection"] boolValue]) vc.favoritesState = self.playbackState;
        UINavigationController *nav = (UINavigationController *)self.selectedViewController;
        [nav pushViewController:vc animated:YES];
        return;
    }
    if (item.itemType == SpotifyMediaItemTypeCategory) return;
    NSArray *queue = notification.userInfo[@"queue"];
    self.playbackState.sourceKind = notification.userInfo[@"origin"] ?: (queue.count ? @"播放自歌单" : @"正在播放");
    if (queue.count) {
        [self.playbackState playQueue:queue atIndex:[notification.userInfo[@"index"] integerValue]
                         sourceTitle:notification.userInfo[@"source"]];
    } else {
        [self.playbackState playItem:item];
    }
    self.playbackState.sourceArtistID = notification.userInfo[@"artistID"];
    self.miniPlayer.hidden = NO;
    [self updatePlayerInsets];
}

- (void)showArtist:(NSDictionary *)artist player:(SpotifyNowPlayingViewController *)player {
    UINavigationController *nav = (id)self.selectedViewController;
    if (nav.transitionCoordinator || (player && (self.presentedViewController != player || player.isBeingDismissed))) return;
    SpotifyArtistViewController *page = [[SpotifyArtistViewController alloc] initWithArtist:artist state:self.playbackState];
    if (player) {
        __weak typeof(self) weakSelf = self;
        page.onReturn = ^{
            [weakSelf presentViewController:player animated:NO completion:nil];
        };
    }
    [nav pushViewController:page animated:player == nil];
    if (player) [self dismissViewControllerAnimated:NO completion:nil];
}

- (void)openNowPlaying {
    if (!self.playbackState.item || self.presentedViewController) return;
    SpotifyNowPlayingViewController *vc = [[SpotifyNowPlayingViewController alloc] initWithPlaybackState:self.playbackState];
    __weak typeof(self) weakSelf = self;
    __weak typeof(vc) weakPlayer = vc;
    vc.openArtist = ^(NSDictionary *artist) { [weakSelf showArtist:artist player:weakPlayer]; };
    [vc configureTransitionFromMiniPlayer:self.miniPlayer];
    [self presentViewController:vc animated:YES completion:nil];
}

- (void)dealloc {
    [[NSNotificationCenter defaultCenter] removeObserver:self];
}


- (void)updatePlayerInsets {
    CGFloat bottom = self.miniPlayer.hidden ? 0 : 72;
    for (UIViewController *controller in self.viewControllers) {
        UIEdgeInsets insets = controller.additionalSafeAreaInsets;
        insets.bottom = bottom;
        controller.additionalSafeAreaInsets = insets;
    }
}

- (void)setupMiniPlayer {
    self.miniPlayer = [[SpotifyMiniPlayerView alloc] initWithPlaybackState:self.playbackState];
    self.miniPlayer.hidden = YES;
    __weak typeof(self) weakSelf = self;
    self.miniPlayer.openHandler = ^{
        [weakSelf openNowPlaying];
    };
    self.miniPlayer.layer.cornerRadius = 8;
    self.miniPlayer.clipsToBounds = YES;
    [self.view addSubview:self.miniPlayer];
    [self.miniPlayer mas_makeConstraints:^(MASConstraintMaker *make) {
        make.left.equalTo(self.view.mas_safeAreaLayoutGuideLeft).offset(8);
        make.right.equalTo(self.view.mas_safeAreaLayoutGuideRight).offset(-8);
        make.bottom.equalTo(self.tabBar.mas_top).offset(-6);
        make.height.mas_equalTo(60);
    }];
}

@end
