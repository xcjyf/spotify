#import "SpotifyArtistPickerViewController.h"
#import "SpotifyAPIClient.h"
#import "SpotifyCoverView.h"
#import "SpotifyTheme.h"
#import "Masonry.h"

@interface SpotifyArtistPickerViewController ()
@property (nonatomic, copy) NSArray<NSDictionary *> *artists;
@property (nonatomic, copy) void (^onSelection)(NSDictionary *artist);
@property (nonatomic, strong) UIControl *backdrop;
@property (nonatomic, strong) UIView *panel;
@property (nonatomic, strong) UILabel *heading;
@property (nonatomic) BOOL closing;
@end

@implementation SpotifyArtistPickerViewController

- (instancetype)initWithArtists:(NSArray<NSDictionary *> *)artists
                   onSelection:(void (^)(NSDictionary *))onSelection {
    self = [super initWithNibName:nil bundle:nil];
    if (self) {
        _artists = [artists filteredArrayUsingPredicate:[NSPredicate predicateWithBlock:^BOOL(id artist, NSDictionary *bindings) {
            if (![artist isKindOfClass:NSDictionary.class] || ![artist[@"name"] isKindOfClass:NSString.class]) return NO;
            id identifier = artist[@"id"];
            return [identifier respondsToSelector:@selector(longLongValue)] && [identifier longLongValue] > 0;
        }]];
        _onSelection = [onSelection copy];
        self.modalPresentationStyle = UIModalPresentationOverFullScreen;
        self.overrideUserInterfaceStyle = UIUserInterfaceStyleDark;
    }
    return self;
}

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.accessibilityViewIsModal = YES;
    self.backdrop = [UIControl new];
    self.backdrop.backgroundColor = [UIColor colorWithWhite:0 alpha:0.65];
    [self.backdrop addTarget:self action:@selector(close) forControlEvents:UIControlEventTouchUpInside];
    [self.view addSubview:self.backdrop];
    [self.backdrop mas_makeConstraints:^(MASConstraintMaker *make) { make.edges.equalTo(self.view); }];

    self.panel = [UIView new];
    self.panel.backgroundColor = [SpotifyTheme surfaceHighlight];
    self.panel.layer.cornerRadius = 20;
    self.panel.layer.cornerCurve = kCACornerCurveContinuous;
    self.panel.clipsToBounds = YES;
    self.panel.accessibilityIdentifier = @"spotify.artistPicker.panel";
    [self.view addSubview:self.panel];
    [self.panel mas_makeConstraints:^(MASConstraintMaker *make) {
        make.left.equalTo(self.view.mas_safeAreaLayoutGuideLeft).offset(10);
        make.right.equalTo(self.view.mas_safeAreaLayoutGuideRight).offset(-10);
        make.top.greaterThanOrEqualTo(self.view.mas_safeAreaLayoutGuideTop).offset(12);
        make.bottom.equalTo(self.view.mas_safeAreaLayoutGuideBottom).offset(-8);
    }];

    UIView *handle = [UIView new];
    handle.backgroundColor = [[SpotifyTheme textSecondary] colorWithAlphaComponent:0.45];
    handle.layer.cornerRadius = 2;
    [self.panel addSubview:handle];
    [handle mas_makeConstraints:^(MASConstraintMaker *make) {
        make.top.equalTo(self.panel).offset(9);
        make.centerX.equalTo(self.panel);
        make.size.mas_equalTo(CGSizeMake(32,4));
    }];

    self.heading = [UILabel new];
    self.heading.text = @"选择歌手";
    self.heading.font = [[UIFontMetrics metricsForTextStyle:UIFontTextStyleHeadline] scaledFontForFont:[SpotifyTheme boldTitle:22]];
    self.heading.adjustsFontForContentSizeCategory = YES;
    self.heading.textColor = [SpotifyTheme textPrimary];
    self.heading.accessibilityTraits |= UIAccessibilityTraitHeader;
    [self.panel addSubview:self.heading];
    [self.heading mas_makeConstraints:^(MASConstraintMaker *make) {
        make.top.equalTo(handle.mas_bottom).offset(16);
        make.left.equalTo(self.panel).offset(20);
    }];

    UIButton *close = [UIButton buttonWithType:UIButtonTypeSystem];
    close.accessibilityLabel = @"关闭歌手选择";
    close.accessibilityIdentifier = @"spotify.artistPicker.close";
    close.tintColor = [SpotifyTheme textPrimary];
    close.backgroundColor = [[SpotifyTheme textPrimary] colorWithAlphaComponent:0.09];
    close.layer.cornerRadius = 22;
    UIImageSymbolConfiguration *symbol = [UIImageSymbolConfiguration configurationWithPointSize:15 weight:UIImageSymbolWeightSemibold];
    [close setImage:[UIImage systemImageNamed:@"xmark" withConfiguration:symbol] forState:UIControlStateNormal];
    [close addTarget:self action:@selector(close) forControlEvents:UIControlEventTouchUpInside];
    [self.panel addSubview:close];
    [close mas_makeConstraints:^(MASConstraintMaker *make) {
        make.centerY.equalTo(self.heading);
        make.right.equalTo(self.panel).offset(-14);
        make.size.mas_equalTo(CGSizeMake(44,44));
        make.left.greaterThanOrEqualTo(self.heading.mas_right).offset(12);
    }];

    UIView *swipeArea = [UIView new];
    [self.panel insertSubview:swipeArea atIndex:0];
    [swipeArea mas_makeConstraints:^(MASConstraintMaker *make) {
        make.top.left.right.equalTo(self.panel);
        make.bottom.equalTo(close.mas_bottom);
    }];
    UISwipeGestureRecognizer *swipe = [[UISwipeGestureRecognizer alloc] initWithTarget:self action:@selector(close)];
    swipe.direction = UISwipeGestureRecognizerDirectionDown;
    [swipeArea addGestureRecognizer:swipe];

    [self buildArtistListBelow:close];
    self.backdrop.alpha = 0;
    self.panel.alpha = 0;
}

- (void)buildArtistListBelow:(UIView *)headerButton {
    UIScrollView *scroll = [UIScrollView new];
    scroll.contentInsetAdjustmentBehavior = UIScrollViewContentInsetAdjustmentNever;
    scroll.alwaysBounceVertical = NO;
    scroll.indicatorStyle = UIScrollViewIndicatorStyleWhite;
    [self.panel addSubview:scroll];

    UIStackView *rows = [UIStackView new];
    rows.axis = UILayoutConstraintAxisVertical;
    [scroll addSubview:rows];
    rows.translatesAutoresizingMaskIntoConstraints = NO;
    [NSLayoutConstraint activateConstraints:@[
        [rows.leftAnchor constraintEqualToAnchor:scroll.contentLayoutGuide.leftAnchor],
        [rows.rightAnchor constraintEqualToAnchor:scroll.contentLayoutGuide.rightAnchor],
        [rows.topAnchor constraintEqualToAnchor:scroll.contentLayoutGuide.topAnchor],
        [rows.bottomAnchor constraintEqualToAnchor:scroll.contentLayoutGuide.bottomAnchor],
        [rows.widthAnchor constraintEqualToAnchor:scroll.frameLayoutGuide.widthAnchor]
    ]];
    [scroll mas_makeConstraints:^(MASConstraintMaker *make) {
        make.top.equalTo(headerButton.mas_bottom).offset(8);
        make.left.right.equalTo(self.panel).inset(8);
        make.bottom.equalTo(self.panel).offset(-12);
        make.height.equalTo(rows.mas_height).priorityHigh();
        make.height.greaterThanOrEqualTo(@0);
    }];

    [self.artists enumerateObjectsUsingBlock:^(NSDictionary *artist, NSUInteger index, BOOL *stop) {
        [rows addArrangedSubview:[self rowForArtist:artist atIndex:index]];
    }];
    if (!self.artists.count) {
        UILabel *message = [UILabel new];
        message.text = @"暂时无法获取歌手资料";
        message.font = [UIFont preferredFontForTextStyle:UIFontTextStyleSubheadline];
        message.adjustsFontForContentSizeCategory = YES;
        message.textColor = [SpotifyTheme textSecondary];
        message.textAlignment = NSTextAlignmentCenter;
        [rows addArrangedSubview:message];
        [message mas_makeConstraints:^(MASConstraintMaker *make) { make.height.greaterThanOrEqualTo(@56); }];
    }
}

- (UIButton *)rowForArtist:(NSDictionary *)artist atIndex:(NSUInteger)index {
    NSString *name = artist[@"name"];
    NSArray *aliases = [artist[@"alias"] isKindOfClass:NSArray.class] ? artist[@"alias"] : @[];
    NSString *alias = [aliases componentsJoinedByString:@" · "];

    UIButton *row = [UIButton buttonWithType:UIButtonTypeCustom];
    row.tag = index;
    row.accessibilityIdentifier = [@"spotify.artistPicker.row." stringByAppendingString:[artist[@"id"] description] ?: @""];
    row.accessibilityLabel = alias.length ? [NSString stringWithFormat:@"%@，%@", name, alias] : name;
    row.accessibilityHint = @"打开歌手主页";
    row.layer.cornerRadius = 12;
    [row addTarget:self action:@selector(selectArtist:) forControlEvents:UIControlEventTouchUpInside];
    [row addTarget:self action:@selector(highlightRow:) forControlEvents:UIControlEventTouchDown | UIControlEventTouchDragEnter];
    [row addTarget:self action:@selector(unhighlightRow:) forControlEvents:UIControlEventTouchCancel | UIControlEventTouchDragExit | UIControlEventTouchUpOutside | UIControlEventTouchUpInside];
    [row mas_makeConstraints:^(MASConstraintMaker *make) { make.height.greaterThanOrEqualTo(@64); }];

    SpotifyCoverView *portrait = [SpotifyCoverView new];
    portrait.userInteractionEnabled = NO;
    [row addSubview:portrait];
    [portrait mas_makeConstraints:^(MASConstraintMaker *make) {
        make.left.equalTo(row).offset(12);
        make.centerY.equalTo(row);
        make.size.mas_equalTo(CGSizeMake(44,44));
    }];
    SpotifyMediaItem *item = [SpotifyMediaItem itemWithTitle:name subtitle:@"" symbol:@"person.fill"
                                                    colors:@[[SpotifyTheme background], [SpotifyTheme surface]]];
    item.itemType = SpotifyMediaItemTypeArtist;
    for (NSString *key in @[@"avatar", @"img1v1Url", @"picUrl", @"cover"]) {
        NSString *url = artist[key];
        if ([url isKindOfClass:NSString.class] && url.length) {
            item.coverURL = url;
            break;
        }
    }
    [portrait configureWithItem:item];
    if (!item.coverURL.length) {
        NSString *identifier = [artist[@"id"] description];
        __weak SpotifyCoverView *weakPortrait = portrait;
        if (identifier.length) [[SpotifyAPIClient shared] fetchPortraitForArtist:identifier completion:^(NSString *url) {
            if (!url.length) return;
            item.coverURL = url;
            [weakPortrait configureWithItem:item];
        }];
    }

    UILabel *title = [UILabel new];
    title.text = name;
    title.font = [[UIFontMetrics metricsForTextStyle:UIFontTextStyleBody] scaledFontForFont:[SpotifyTheme title:17]];
    title.adjustsFontForContentSizeCategory = YES;
    title.textColor = [SpotifyTheme textPrimary];
    title.numberOfLines = 2;
    UIStackView *labels = [[UIStackView alloc] initWithArrangedSubviews:@[title]];
    labels.axis = UILayoutConstraintAxisVertical;
    labels.spacing = 3;
    labels.userInteractionEnabled = NO;
    if (alias.length) {
        UILabel *subtitle = [UILabel new];
        subtitle.text = alias;
        subtitle.font = [UIFont preferredFontForTextStyle:UIFontTextStyleFootnote];
        subtitle.adjustsFontForContentSizeCategory = YES;
        subtitle.textColor = [SpotifyTheme textSecondary];
        [labels addArrangedSubview:subtitle];
    }
    [row addSubview:labels];

    UIImageSymbolConfiguration *symbol = [UIImageSymbolConfiguration configurationWithPointSize:12 weight:UIImageSymbolWeightSemibold];
    UIImageView *arrow = [[UIImageView alloc] initWithImage:[UIImage systemImageNamed:@"chevron.right" withConfiguration:symbol]];
    arrow.tintColor = [SpotifyTheme textSecondary];
    [row addSubview:arrow];
    [arrow mas_makeConstraints:^(MASConstraintMaker *make) {
        make.centerY.equalTo(row);
        make.right.equalTo(row).offset(-14);
    }];
    [labels mas_makeConstraints:^(MASConstraintMaker *make) {
        make.left.equalTo(portrait.mas_right).offset(12);
        make.right.equalTo(arrow.mas_left).offset(-12);
        make.centerY.equalTo(row);
        make.top.greaterThanOrEqualTo(row).offset(8);
        make.bottom.lessThanOrEqualTo(row).offset(-8);
    }];
    return row;
}

- (void)viewDidAppear:(BOOL)animated {
    [super viewDidAppear:animated];
    if (self.closing || self.panel.alpha == 1) return;
    [self.view layoutIfNeeded];
    BOOL reduceMotion = UIAccessibilityIsReduceMotionEnabled();
    if (!reduceMotion) self.panel.transform = CGAffineTransformMakeTranslation(0, self.slideDistance);
    [UIView animateWithDuration:reduceMotion ? 0.12 : 0.26 delay:0 options:UIViewAnimationOptionCurveEaseOut animations:^{
        self.panel.alpha = 1;
        self.panel.transform = CGAffineTransformIdentity;
        self.backdrop.alpha = 1;
    } completion:^(BOOL finished) {
        if (finished && !self.closing) UIAccessibilityPostNotification(UIAccessibilityScreenChangedNotification, self.heading);
    }];
}

- (CGFloat)slideDistance {
    return CGRectGetHeight(self.panel.bounds) + self.view.safeAreaInsets.bottom + 8;
}

- (void)highlightRow:(UIButton *)row { row.backgroundColor = [[SpotifyTheme textPrimary] colorWithAlphaComponent:0.08]; }
- (void)unhighlightRow:(UIButton *)row { row.backgroundColor = UIColor.clearColor; }

- (void)selectArtist:(UIButton *)sender {
    [self dismissWithArtist:self.artists[(NSUInteger)sender.tag]];
}

- (void)close { [self dismissWithArtist:nil]; }

- (void)dismissWithArtist:(NSDictionary *)artist {
    if (self.closing) return;
    self.closing = YES;
    self.view.userInteractionEnabled = NO;
    BOOL reduceMotion = UIAccessibilityIsReduceMotionEnabled();
    [UIView animateWithDuration:reduceMotion ? 0.12 : 0.19 delay:0 options:UIViewAnimationOptionBeginFromCurrentState | UIViewAnimationOptionCurveEaseIn animations:^{
        if (!reduceMotion) self.panel.transform = CGAffineTransformMakeTranslation(0, self.slideDistance);
        self.panel.alpha = 0;
        self.backdrop.alpha = 0;
    } completion:^(BOOL finished) {
        void (^selection)(NSDictionary *) = self.onSelection;
        [self dismissViewControllerAnimated:NO completion:^{
            if (artist && selection) selection(artist);
            else UIAccessibilityPostNotification(UIAccessibilityScreenChangedNotification, nil);
        }];
    }];
}

- (BOOL)accessibilityPerformEscape {
    [self close];
    return YES;
}

@end
