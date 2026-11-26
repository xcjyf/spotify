#import "SpotifyCreateMenuView.h"
#import "SpotifyTheme.h"
#import "Masonry.h"

@interface SpotifyCreateMenuView ()
@property (nonatomic, strong) UIControl *backdrop;
@property (nonatomic, strong) UIView *panel;
@property (nonatomic, strong) UIButton *closeButton;
@property (nonatomic, weak) UITabBar *tabBar;
@property (nonatomic) BOOL dismissing;
@end

@implementation SpotifyCreateMenuView

- (instancetype)initWithFrame:(CGRect)frame {
    self = [super initWithFrame:frame];
    if (self) {
        self.accessibilityViewIsModal = YES;
        [self setupBackdrop];
        [self setupPanel];
        [self setupCloseButton];
    }
    return self;
}

- (void)setupBackdrop {
    self.backdrop = [[UIControl alloc] init];
    self.backdrop.backgroundColor = [UIColor colorWithWhite:0 alpha:0.65];
    [self.backdrop addTarget:self action:@selector(dismiss) forControlEvents:UIControlEventTouchUpInside];
    [self addSubview:self.backdrop];
    [self.backdrop mas_makeConstraints:^(MASConstraintMaker *make) { make.edges.equalTo(self); }];
}

- (void)setupPanel {
    self.panel = [[UIView alloc] init];
    self.panel.backgroundColor = [UIColor colorWithWhite:0.13 alpha:1];
    self.panel.layer.cornerRadius = 19;
    self.panel.clipsToBounds = YES;
    [self addSubview:self.panel];

    UIScrollView *scroll = [[UIScrollView alloc] init];
    scroll.contentInsetAdjustmentBehavior = UIScrollViewContentInsetAdjustmentNever;
    [self.panel addSubview:scroll];
    [scroll mas_makeConstraints:^(MASConstraintMaker *make) { make.edges.equalTo(self.panel); }];

    NSArray<UIView *> *rows = @[
        [self rowWithTitle:@"歌单" subtitle:@"创建包含歌曲或单集的歌单" symbol:@"music.note" beta:NO],
        [self rowWithTitle:@"共建歌单" subtitle:@"与好友一起创建歌单" symbol:@"person.3.fill" beta:NO],
        [self rowWithTitle:@"合辑歌单" subtitle:@"创建过渡效果流畅的歌曲合辑" symbol:@"slider.vertical.3" beta:YES],
        [self rowWithTitle:@"共享合辑" subtitle:@"将好友的音乐喜好合并为一个歌单" symbol:nil beta:NO],
        [self rowWithTitle:@"Jam" subtitle:@"随时随地一起畅听" symbol:@"shareplay" beta:NO]
    ];
    UIStackView *stack = [[UIStackView alloc] initWithArrangedSubviews:rows];
    stack.axis = UILayoutConstraintAxisVertical;
    stack.translatesAutoresizingMaskIntoConstraints = NO;
    [scroll addSubview:stack];

    UILayoutGuide *content = scroll.contentLayoutGuide;
    [NSLayoutConstraint activateConstraints:@[
        [stack.leadingAnchor constraintEqualToAnchor:content.leadingAnchor],
        [stack.trailingAnchor constraintEqualToAnchor:content.trailingAnchor],
        [stack.topAnchor constraintEqualToAnchor:content.topAnchor constant:8],
        [stack.bottomAnchor constraintEqualToAnchor:content.bottomAnchor constant:-8],
        [stack.widthAnchor constraintEqualToAnchor:scroll.frameLayoutGuide.widthAnchor]
    ]];
}

- (UIView *)rowWithTitle:(NSString *)title subtitle:(NSString *)subtitle symbol:(NSString *)symbol beta:(BOOL)beta {
    UIView *row = [[UIView alloc] init];
    [row mas_makeConstraints:^(MASConstraintMaker *make) { make.height.mas_equalTo(73); }];

    UIView *icon = [self iconWithSymbol:symbol];
    [row addSubview:icon];
    [icon mas_makeConstraints:^(MASConstraintMaker *make) {
        make.left.equalTo(row).offset(18);
        make.centerY.equalTo(row);
        make.width.height.mas_equalTo(54);
    }];

    UILabel *titleLabel = [[UILabel alloc] init];
    titleLabel.text = title;
    titleLabel.font = [SpotifyTheme title:18];
    titleLabel.textColor = [SpotifyTheme textPrimary];

    UIStackView *heading = [[UIStackView alloc] initWithArrangedSubviews:@[titleLabel]];
    heading.alignment = UIStackViewAlignmentCenter;
    heading.spacing = 8;
    if (beta) [heading addArrangedSubview:[self betaBadge]];

    UILabel *subtitleLabel = [[UILabel alloc] init];
    subtitleLabel.text = subtitle;
    subtitleLabel.font = [SpotifyTheme body:15];
    subtitleLabel.textColor = [SpotifyTheme textSecondary];
    subtitleLabel.numberOfLines = 2;

    UIStackView *labels = [[UIStackView alloc] initWithArrangedSubviews:@[heading, subtitleLabel]];
    labels.axis = UILayoutConstraintAxisVertical;
    labels.alignment = UIStackViewAlignmentLeading;
    labels.spacing = 6;
    [row addSubview:labels];
    [labels mas_makeConstraints:^(MASConstraintMaker *make) {
        make.left.equalTo(icon.mas_right).offset(14);
        make.right.equalTo(row).offset(-18);
        make.centerY.equalTo(row);
    }];
    return row;
}

- (UIView *)iconWithSymbol:(NSString *)symbol {
    UIView *circle = [[UIView alloc] init];
    circle.backgroundColor = [UIColor colorWithWhite:0.25 alpha:1];
    circle.layer.cornerRadius = 27;
    if (symbol) {
        UIImageSymbolConfiguration *configuration = [UIImageSymbolConfiguration configurationWithPointSize:24
                                                                                                   weight:UIImageSymbolWeightSemibold];
        UIImageView *image = [[UIImageView alloc] initWithImage:[UIImage systemImageNamed:symbol withConfiguration:configuration]];
        image.tintColor = [SpotifyTheme textSecondary];
        [circle addSubview:image];
        [image mas_makeConstraints:^(MASConstraintMaker *make) { make.center.equalTo(circle); }];
    } else {
        for (NSInteger direction = -1; direction <= 1; direction += 2) {
            UIView *disc = [[UIView alloc] init];
            disc.backgroundColor = [UIColor colorWithWhite:0.78 alpha:0.77];
            disc.layer.cornerRadius = 8;
            [circle addSubview:disc];
            [disc mas_makeConstraints:^(MASConstraintMaker *make) {
                make.centerX.equalTo(circle).offset(direction * 4);
                make.centerY.equalTo(circle).offset(-direction * 4);
                make.width.height.mas_equalTo(16);
            }];
        }
    }
    return circle;
}

- (UIView *)betaBadge {
    UIView *badge = [[UIView alloc] init];
    badge.backgroundColor = [UIColor colorWithWhite:0.22 alpha:1];
    badge.layer.cornerRadius = 4;
    UILabel *label = [[UILabel alloc] init];
    label.text = @"测试版";
    label.textColor = [SpotifyTheme textSecondary];
    label.font = [SpotifyTheme title:12];
    [badge addSubview:label];
    [label mas_makeConstraints:^(MASConstraintMaker *make) {
        make.edges.equalTo(badge).insets(UIEdgeInsetsMake(3, 5, 3, 5));
    }];
    return badge;
}

- (void)setupCloseButton {
    self.closeButton = [UIButton buttonWithType:UIButtonTypeSystem];
    self.closeButton.backgroundColor = UIColor.whiteColor;
    self.closeButton.tintColor = UIColor.blackColor;
    self.closeButton.layer.cornerRadius = 23;
    self.closeButton.accessibilityLabel = @"关闭创建菜单";
    UIImageSymbolConfiguration *configuration = [UIImageSymbolConfiguration configurationWithPointSize:24
                                                                                               weight:UIImageSymbolWeightRegular];
    [self.closeButton setImage:[UIImage systemImageNamed:@"xmark" withConfiguration:configuration] forState:UIControlStateNormal];
    [self.closeButton addTarget:self action:@selector(dismiss) forControlEvents:UIControlEventTouchUpInside];
    [self addSubview:self.closeButton];
}

- (void)showInView:(UIView *)view aboveTabBar:(UITabBar *)tabBar {
    self.tabBar = tabBar;
    [view addSubview:self];
    [self mas_makeConstraints:^(MASConstraintMaker *make) { make.edges.equalTo(view); }];
    [self.panel mas_makeConstraints:^(MASConstraintMaker *make) {
        make.left.equalTo(self.mas_safeAreaLayoutGuideLeft).offset(9);
        make.right.equalTo(self.mas_safeAreaLayoutGuideRight).offset(-9);
        make.top.greaterThanOrEqualTo(self.mas_safeAreaLayoutGuideTop).offset(8);
        make.bottom.equalTo(tabBar.mas_top).offset(-10);
        make.height.mas_equalTo(381).priorityHigh();
    }];

    UILayoutGuide *createSlot = [[UILayoutGuide alloc] init];
    [self addLayoutGuide:createSlot];
    self.closeButton.translatesAutoresizingMaskIntoConstraints = NO;
    [NSLayoutConstraint activateConstraints:@[
        [createSlot.widthAnchor constraintEqualToAnchor:tabBar.widthAnchor multiplier:0.25],
        [createSlot.trailingAnchor constraintEqualToAnchor:tabBar.trailingAnchor],
        [createSlot.topAnchor constraintEqualToAnchor:tabBar.topAnchor],
        [createSlot.bottomAnchor constraintEqualToAnchor:view.safeAreaLayoutGuide.bottomAnchor],
        [self.closeButton.centerXAnchor constraintEqualToAnchor:createSlot.centerXAnchor],
        [self.closeButton.centerYAnchor constraintEqualToAnchor:createSlot.centerYAnchor],
        [self.closeButton.widthAnchor constraintEqualToConstant:46],
        [self.closeButton.heightAnchor constraintEqualToConstant:46]
    ]];
    [view layoutIfNeeded];

    BOOL reduceMotion = UIAccessibilityIsReduceMotionEnabled();
    if (!reduceMotion) self.panel.transform = self.offscreenTransform;
    self.backdrop.alpha = 0;
    self.closeButton.alpha = 0;
    [UIView animateWithDuration:reduceMotion ? 0 : 0.22 delay:0
                        options:UIViewAnimationOptionCurveEaseOut | UIViewAnimationOptionAllowUserInteraction
                     animations:^{
        self.panel.transform = CGAffineTransformIdentity;
        self.backdrop.alpha = 1;
        self.closeButton.alpha = 1;
    } completion:^(BOOL finished) {
        if (finished && !self.dismissing) {
            UIAccessibilityPostNotification(UIAccessibilityScreenChangedNotification, self.closeButton);
        }
    }];
}

- (CGAffineTransform)offscreenTransform {
    CGFloat distance = CGRectGetHeight(self.bounds) - CGRectGetMinY(self.panel.frame);
    return CGAffineTransformMakeTranslation(0, MAX(distance, CGRectGetHeight(self.panel.bounds)));
}

- (void)dismiss {
    if (self.dismissing) return;
    self.dismissing = YES;
    BOOL reduceMotion = UIAccessibilityIsReduceMotionEnabled();
    [UIView animateWithDuration:reduceMotion ? 0 : 0.18 delay:0
                        options:UIViewAnimationOptionCurveEaseIn | UIViewAnimationOptionBeginFromCurrentState
                     animations:^{
        if (!reduceMotion) self.panel.transform = self.offscreenTransform;
        self.backdrop.alpha = 0;
        self.closeButton.alpha = 0;
    } completion:^(BOOL finished) {
        UITabBar *tabBar = self.tabBar;
        [self removeFromSuperview];
        UIAccessibilityPostNotification(UIAccessibilityScreenChangedNotification, tabBar);
    }];
}

- (BOOL)accessibilityPerformEscape {
    [self dismiss];
    return YES;
}
@end
