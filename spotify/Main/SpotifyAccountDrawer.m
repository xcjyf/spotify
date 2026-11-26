#import "SpotifyAccountDrawer.h"
#import "SpotifyTheme.h"
#import "Masonry.h"

@interface SpotifyAccountDrawer () <UIGestureRecognizerDelegate>
@property (nonatomic, strong) UIView *panel;
@property (nonatomic, strong) UIButton *backdrop;
@property (nonatomic, strong) UIButton *profileButton;
@property (nonatomic, strong) UIStackView *menu;
@property (nonatomic, strong) UIStackView *accountCard;
@property (nonatomic, assign) BOOL opening;
@property (nonatomic, assign) BOOL closing;
@property (nonatomic, assign) BOOL expanded;
@property (nonatomic, assign) CGFloat panelWidth;
@property (nonatomic, weak) UIView *pageView;
@property (nonatomic, assign) CGAffineTransform originalPageTransform;
@end

@implementation SpotifyAccountDrawer

- (instancetype)initWithDisplayName:(NSString *)displayName {
    self = [super initWithFrame:CGRectZero];
    if (self) {
        self.accessibilityViewIsModal = YES;
        [self setupPanel];
        [self setupIdentity:displayName];
        [self addMenuRow:@"你的 Premium" symbol:nil page:SpotifyAccountPagePremium];
        [self addMenuRow:@"收听统计信息" symbol:@"chart.xyaxis.line" page:SpotifyAccountPageStatistics];
        [self addMenuRow:@"最近播放" symbol:@"clock.arrow.circlepath" page:SpotifyAccountPageHistory];
        [self addMenuRow:@"你的更新" symbol:@"megaphone" page:SpotifyAccountPageUpdates];
        [self addMenuRow:@"设置和隐私" symbol:@"gearshape" page:SpotifyAccountPageSettings];
    }
    return self;
}

- (void)setupPanel {
    self.backdrop = [UIButton buttonWithType:UIButtonTypeCustom];
    self.backdrop.backgroundColor = [UIColor colorWithWhite:0 alpha:0.62];
    self.backdrop.alpha = 0;
    self.backdrop.accessibilityLabel = @"关闭账号菜单";
    [self.backdrop addTarget:self action:@selector(close) forControlEvents:UIControlEventTouchUpInside];
    [self addSubview:self.backdrop];
    self.panel = [[UIView alloc] init];
    self.panel.backgroundColor = [UIColor colorWithWhite:0.125 alpha:1];
    self.panel.layer.shadowColor = UIColor.blackColor.CGColor;
    self.panel.layer.shadowOpacity = 0.35;
    self.panel.layer.shadowRadius = 12;
    self.panel.layer.shadowOffset = CGSizeMake(3, 0);
    [self addSubview:self.panel];
    [self.panel mas_makeConstraints:^(MASConstraintMaker *make) {
        make.left.top.bottom.equalTo(self);
        make.width.equalTo(self).multipliedBy(0.9).priorityHigh();
        make.width.lessThanOrEqualTo(@400);
    }];
    [self.backdrop mas_makeConstraints:^(MASConstraintMaker *make) {
        make.edges.equalTo(self);
    }];
    UIPanGestureRecognizer *pan = [[UIPanGestureRecognizer alloc] initWithTarget:self action:@selector(dragPanel:)];
    pan.delegate = self;
    [self.panel addGestureRecognizer:pan];
}

- (void)setupIdentity:(NSString *)name {
    self.menu = [[UIStackView alloc] init];
    self.menu.axis = UILayoutConstraintAxisVertical;
    UIScrollView *scroll = [[UIScrollView alloc] init];
    scroll.contentInsetAdjustmentBehavior = UIScrollViewContentInsetAdjustmentNever;
    scroll.showsVerticalScrollIndicator = NO;
    [self.panel addSubview:scroll];
    [scroll mas_makeConstraints:^(MASConstraintMaker *make) {
        make.top.equalTo(self.panel.mas_safeAreaLayoutGuideTop);
        make.bottom.equalTo(self.panel.mas_safeAreaLayoutGuideBottom);
        make.left.right.equalTo(self.panel);
    }];
    [scroll addSubview:self.menu];
    self.menu.translatesAutoresizingMaskIntoConstraints = NO;
    [NSLayoutConstraint activateConstraints:@[
        [self.menu.topAnchor constraintEqualToAnchor:scroll.contentLayoutGuide.topAnchor constant:8],
        [self.menu.bottomAnchor constraintEqualToAnchor:scroll.contentLayoutGuide.bottomAnchor constant:-12],
        [self.menu.leadingAnchor constraintEqualToAnchor:scroll.contentLayoutGuide.leadingAnchor constant:9],
        [self.menu.trailingAnchor constraintEqualToAnchor:scroll.contentLayoutGuide.trailingAnchor constant:-9],
        [self.menu.widthAnchor constraintEqualToAnchor:scroll.frameLayoutGuide.widthAnchor constant:-18]
    ]];
    self.accountCard = [[UIStackView alloc] init];
    self.accountCard.axis = UILayoutConstraintAxisVertical;
    self.accountCard.backgroundColor = [SpotifyTheme surfaceHighlight];
    self.accountCard.layer.cornerRadius = 10;
    self.accountCard.clipsToBounds = YES;
    [self.menu addArrangedSubview:self.accountCard];

    self.profileButton = [UIButton buttonWithType:UIButtonTypeSystem];
    self.profileButton.tag = SpotifyAccountPageProfile;
    self.profileButton.accessibilityLabel = [NSString stringWithFormat:@"%@，查看个人资料", name];
    [self.profileButton addTarget:self action:@selector(openPage:) forControlEvents:UIControlEventTouchUpInside];
    [self.accountCard addArrangedSubview:self.profileButton];

    UIImageView *avatar = [[UIImageView alloc] initWithImage:[UIImage imageNamed:@"cover_mood"]];
    avatar.contentMode = UIViewContentModeScaleAspectFill;
    avatar.clipsToBounds = YES;
    avatar.layer.cornerRadius = 26;
    [self.profileButton addSubview:avatar];
    UILabel *nameLabel = [[UILabel alloc] init];
    nameLabel.text = name;
    nameLabel.font = [SpotifyTheme title:23];
    nameLabel.textColor = [SpotifyTheme textPrimary];
    nameLabel.numberOfLines = 2;
    UILabel *subtitle = [[UILabel alloc] init];
    subtitle.text = @"查看个人资料";
    subtitle.font = [SpotifyTheme body:15];
    subtitle.textColor = [SpotifyTheme textSecondary];
    UIStackView *labels = [[UIStackView alloc] initWithArrangedSubviews:@[nameLabel, subtitle]];
    labels.axis = UILayoutConstraintAxisVertical;
    labels.spacing = 4;
    labels.userInteractionEnabled = NO;
    [self.profileButton addSubview:labels];
    [avatar mas_makeConstraints:^(MASConstraintMaker *make) {
        make.left.equalTo(self.profileButton).offset(10);
        make.centerY.equalTo(self.profileButton);
        make.width.height.mas_equalTo(52);
    }];
    [labels mas_makeConstraints:^(MASConstraintMaker *make) {
        make.left.equalTo(avatar.mas_right).offset(14);
        make.right.equalTo(self.profileButton).offset(-20);
        make.centerY.equalTo(self.profileButton);
        make.top.greaterThanOrEqualTo(self.profileButton).offset(12);
        make.bottom.lessThanOrEqualTo(self.profileButton).offset(-12);
    }];
    [self.profileButton.heightAnchor constraintGreaterThanOrEqualToConstant:74].active = YES;
    UIView *line = [[UIView alloc] init];
    line.backgroundColor = [UIColor colorWithWhite:1 alpha:0.13];
    [self.accountCard addArrangedSubview:line];
    [line.heightAnchor constraintEqualToConstant:1.0 / UIScreen.mainScreen.scale].active = YES;
    [self addMenuRow:@"添加账号" symbol:@"plus.circle.fill" page:SpotifyAccountPageAddAccount];
}

- (void)addMenuRow:(NSString *)title symbol:(NSString *)symbol page:(SpotifyAccountPage)page {
    UIButton *button = [UIButton buttonWithType:UIButtonTypeSystem];
    button.tag = page;
    button.accessibilityLabel = title;
    [button addTarget:self action:@selector(openPage:) forControlEvents:UIControlEventTouchUpInside];
    BOOL addingAccount = page == SpotifyAccountPageAddAccount;
    UIStackView *stack = addingAccount ? self.accountCard : self.menu;
    [stack addArrangedSubview:button];
    [button.heightAnchor constraintEqualToConstant:addingAccount ? 54 : 64].active = YES;

    UIImageSymbolConfiguration *configuration = [UIImageSymbolConfiguration configurationWithPointSize:24 weight:UIImageSymbolWeightRegular];
    UIImage *image = symbol ? [UIImage systemImageNamed:symbol withConfiguration:configuration]
                           : [[UIImage imageNamed:@"SpotifyLogo"] imageWithRenderingMode:UIImageRenderingModeAlwaysTemplate];
    UIImageView *icon = [[UIImageView alloc] initWithImage:image];
    icon.tintColor = addingAccount ? [SpotifyTheme textSecondary] : [SpotifyTheme textPrimary];
    icon.contentMode = UIViewContentModeScaleAspectFit;
    [button addSubview:icon];

    UILabel *name = [[UILabel alloc] init];
    name.text = title;
    name.textColor = [SpotifyTheme textPrimary];
    name.font = [SpotifyTheme body:18];
    name.adjustsFontSizeToFitWidth = YES;
    [button addSubview:name];
    [icon mas_makeConstraints:^(MASConstraintMaker *make) {
        make.left.equalTo(button).offset(10);
        make.centerY.equalTo(button);
        make.width.height.mas_equalTo(27);
    }];
    [name mas_makeConstraints:^(MASConstraintMaker *make) {
        make.left.equalTo(icon.mas_right).offset(14);
        make.centerY.equalTo(button);
        make.right.lessThanOrEqualTo(button).offset(-10);
    }];

    if (page == SpotifyAccountPagePremium) {
        UILabel *badge = [[UILabel alloc] init];
        badge.text = @"Family";
        badge.textAlignment = NSTextAlignmentCenter;
        badge.backgroundColor = [UIColor colorWithRed:0.84 green:0.64 blue:0.97 alpha:1];
        badge.textColor = UIColor.blackColor;
        badge.font = [SpotifyTheme body:15];
        badge.layer.cornerRadius = 7;
        badge.clipsToBounds = YES;
        button.accessibilityValue = @"Family 演示";
        [button addSubview:badge];
        [badge mas_makeConstraints:^(MASConstraintMaker *make) {
            make.centerY.equalTo(button);
            make.right.equalTo(button).offset(-10);
            make.left.greaterThanOrEqualTo(name.mas_right).offset(8);
            make.width.mas_equalTo(67);
            make.height.mas_equalTo(30);
        }];
    }
}

- (void)openPage:(UIButton *)sender {
    void (^handler)(SpotifyAccountPage) = self.pageHandler;
    if (self.opening || self.closing || !handler) return;
    SpotifyAccountPage page = sender.tag;
    self.closing = YES;
    handler(page);
}

- (void)showInView:(UIView *)host {
    UIWindow *window = host.window;
    if (!window || self.superview) return;
    self.pageView = host;
    self.originalPageTransform = host.transform;
    [window addSubview:self];
    [self mas_makeConstraints:^(MASConstraintMaker *make) { make.edges.equalTo(window); }];
    [window layoutIfNeeded];

    self.opening = YES;
    [self animateExpanded:YES completion:^{
        self.opening = NO;
        if (!self.closing) {
            UIAccessibilityPostNotification(UIAccessibilityScreenChangedNotification, self.profileButton);
        }
    }];
}

- (void)layoutSubviews {
    [super layoutSubviews];
    CGRect panelBounds = self.panel.bounds;
    self.panel.layer.shadowPath = [UIBezierPath bezierPathWithRect:panelBounds].CGPath;
    CGFloat width = CGRectGetWidth(panelBounds);
    if (self.panelWidth != width) {
        self.panelWidth = width;
        [self applyExpandedPosition];
    }
}

- (void)applyExpandedPosition {
    CGFloat offset = self.expanded ? self.panelWidth : 0;
    CGAffineTransform pageTransform = self.originalPageTransform;
    pageTransform.tx += offset;
    self.pageView.transform = pageTransform;
    self.panel.transform = CGAffineTransformMakeTranslation(offset - self.panelWidth, 0);
    self.backdrop.transform = CGAffineTransformMakeTranslation(offset, 0);
    self.backdrop.alpha = self.expanded ? 1 : 0;
}

- (void)animateExpanded:(BOOL)expanded completion:(void (^)(void))completion {
    self.expanded = expanded;
    if (UIAccessibilityIsReduceMotionEnabled()) {
        [self applyExpandedPosition];
        completion();
        return;
    }

    [UIView animateWithDuration:expanded ? 0.35 : 0.25
                          delay:0
                        options:UIViewAnimationOptionCurveEaseInOut | UIViewAnimationOptionBeginFromCurrentState
                     animations:^{
        [self applyExpandedPosition];
    } completion:^(BOOL finished) {
        completion();
    }];
}

- (void)willMoveToSuperview:(UIView *)newSuperview {
    if (!newSuperview && self.pageView) {
        self.pageView.transform = self.originalPageTransform;
        self.pageView = nil;
    }
    [super willMoveToSuperview:newSuperview];
}

- (BOOL)gestureRecognizerShouldBegin:(UIGestureRecognizer *)gestureRecognizer {
    CGPoint velocity = [(UIPanGestureRecognizer *)gestureRecognizer velocityInView:self];
    return !self.opening && !self.closing && velocity.x < -fabs(velocity.y);
}

- (BOOL)gestureRecognizer:(UIGestureRecognizer *)gestureRecognizer
        shouldRecognizeSimultaneouslyWithGestureRecognizer:(UIGestureRecognizer *)other {
    return [other.view isKindOfClass:[UIScrollView class]];
}

- (void)dragPanel:(UIPanGestureRecognizer *)pan {
    if (self.closing || pan.state != UIGestureRecognizerStateEnded) return;
    CGFloat width = CGRectGetWidth(self.panel.bounds);
    if (-[pan translationInView:self].x > width * 0.25 || [pan velocityInView:self].x < -500) {
        [self close];
    }
}

- (void)close {
    if (self.closing) return;
    self.closing = YES;
    [self animateExpanded:NO completion:^{
        [self removeFromSuperview];
        UIAccessibilityPostNotification(UIAccessibilityScreenChangedNotification, nil);
    }];
}

- (BOOL)accessibilityPerformEscape {
    [self close];
    return YES;
}

@end
