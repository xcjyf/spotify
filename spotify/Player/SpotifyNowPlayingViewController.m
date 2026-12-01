#import "SpotifyNowPlayingViewController.h"
#import "SpotifyPlaybackState.h"
#import "SpotifyPlayerTransition.h"
#import "SpotifyTheme.h"
#import "SpotifyCoverView.h"
#import "Masonry.h"
#import "SpotifyLibraryCell.h"
#import <CoreImage/CoreImage.h>
#import <AVKit/AVKit.h>
#import "SpotifyAPIClient.h"
#import "SpotifyArtistPickerViewController.h"
#import "SpotifyImageLoader.h"

NSNotificationName const SpotifyDidSelectMediaItemNotification = @"SpotifyDidSelectMediaItemNotification";

@interface SpotifyProgressSlider : UISlider
@end

@implementation SpotifyProgressSlider

- (CGRect)trackRectForBounds:(CGRect)bounds {
    CGRect track = [super trackRectForBounds:bounds];
    return CGRectMake(CGRectGetMinX(track), CGRectGetMidY(track) - 1.5, CGRectGetWidth(track), 3);
}

@end

@interface SpotifyQueueViewController : UITableViewController
@property (nonatomic, strong) SpotifyPlaybackState *playbackState;
@property (nonatomic, copy) NSArray<SpotifyMediaItem *> *displayedQueue;
@property (nonatomic) NSInteger displayedIndex;
@property (nonatomic) NSInteger displayedRepeat;
@property (nonatomic, copy) NSArray<NSNumber *> *upcoming;
@end

@implementation SpotifyQueueViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.title = @"播放队列";
    UIBarButtonItem *close = [[UIBarButtonItem alloc] initWithImage:[UIImage systemImageNamed:@"xmark"]
                                                              style:UIBarButtonItemStylePlain
                                                             target:self action:@selector(closeQueue)];
    close.accessibilityLabel = @"关闭";
    self.navigationItem.rightBarButtonItem = close;
    self.tableView.backgroundColor = [SpotifyTheme background];
    self.tableView.separatorStyle = UITableViewCellSeparatorStyleNone;
    self.tableView.rowHeight = 68;
    self.tableView.sectionHeaderTopPadding = 0;
    self.tableView.contentInset = UIEdgeInsetsMake(6, 0, 16, 0);
    [self.tableView registerClass:SpotifyLibraryCell.class forCellReuseIdentifier:@"queueTrack"];
    [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(stateChanged:)
                                                 name:SpotifyPlaybackStateDidChangeNotification object:self.playbackState];
    [self stateChanged:nil];
}

- (void)stateChanged:(NSNotification *)note {
    if (self.displayedQueue == self.playbackState.queue && self.displayedIndex == self.playbackState.queueIndex && self.displayedRepeat == self.playbackState.repeatMode) return;
    self.displayedQueue = self.playbackState.queue;
    self.displayedIndex = self.playbackState.queueIndex;
    self.displayedRepeat = self.playbackState.repeatMode;
    NSMutableArray *indices = [NSMutableArray array];
    if (self.displayedRepeat == 2 && self.displayedQueue.count) [indices addObject:@(self.displayedIndex)];
    else {
        for (NSInteger i = self.displayedIndex + 1; i < (NSInteger)self.displayedQueue.count; i++) [indices addObject:@(i)];
        if (self.displayedRepeat == 1) for (NSInteger i = 0; i <= self.displayedIndex; i++) [indices addObject:@(i)];
    }
    self.upcoming = indices;
    [self.tableView reloadData];
}

- (NSInteger)numberOfSectionsInTableView:(UITableView *)tableView {
    return 2;
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
    if (self.displayedQueue.count == 0) return 0;
    return section == 0 ? 1 : self.upcoming.count;
}

- (UIView *)tableView:(UITableView *)tableView viewForHeaderInSection:(NSInteger)section {
    UIView *header = [[UIView alloc] init];
    header.backgroundColor = [SpotifyTheme background];

    UILabel *title = [[UILabel alloc] init];
    title.text = section == 0 ? @"正在播放" : @"接下来播放";
    title.textColor = [SpotifyTheme textPrimary];
    title.font = [SpotifyTheme title:18];
    title.accessibilityTraits |= UIAccessibilityTraitHeader;
    [header addSubview:title];
    [title mas_makeConstraints:^(MASConstraintMaker *make) {
        make.left.equalTo(header).offset(16);
        make.right.equalTo(header).offset(-16);
        make.centerY.equalTo(header);
    }];
    return header;
}

- (CGFloat)tableView:(UITableView *)tableView heightForHeaderInSection:(NSInteger)section {
    return 42;
}

- (NSString *)tableView:(UITableView *)tableView titleForFooterInSection:(NSInteger)section {
    if (section == 1 && [self tableView:tableView numberOfRowsInSection:section] == 0) return @"没有后续歌曲";
    return nil;
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)path {
    SpotifyLibraryCell *cell = [tableView dequeueReusableCellWithIdentifier:@"queueTrack" forIndexPath:path];
    BOOL current = path.section == 0;
    NSInteger index = current ? self.displayedIndex : self.upcoming[path.row].integerValue;
    [cell configureQueueItem:self.displayedQueue[index] current:current];
    cell.accessoryView = nil;
    if (current) {
        UIImage *image = [UIImage systemImageNamed:@"waveform"
                                withConfiguration:[UIImageSymbolConfiguration configurationWithPointSize:17]];
        UIImageView *indicator = [[UIImageView alloc] initWithImage:image];
        indicator.tintColor = [SpotifyTheme accent];
        cell.accessoryView = indicator;
    }
    return cell;
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)path {
    [tableView deselectRowAtIndexPath:path animated:NO];
    if (path.section == 1 && path.row < (NSInteger)self.upcoming.count) {
        [self.playbackState playAtIndex:self.upcoming[path.row].integerValue];
    }
}

- (NSIndexPath *)tableView:(UITableView *)tableView willSelectRowAtIndexPath:(NSIndexPath *)path {
    return path.section == 1 ? path : nil;
}

- (void)closeQueue {
    [self dismissViewControllerAnimated:YES completion:nil];
}
@end

@interface SpotifyNowPlayingViewController () <UIScrollViewDelegate>
@property (nonatomic, strong) UIScrollView *scroll;
@property (nonatomic, strong) UIView *controls;
@property (nonatomic, strong) UIView *compact;
@property (nonatomic, strong) UILabel *caption;
@property (nonatomic, strong) UILabel *compactArtist;
@property (nonatomic, strong) UIButton *compactTitle;
@property (nonatomic, strong) UIButton *compactPlay;
@property (nonatomic, strong) UIProgressView *compactProgress;
@property (nonatomic, strong) UIButton *compactLike;
@property (nonatomic, strong) UIButton *like;
@property (nonatomic, strong) UIButton *shuffle;
@property (nonatomic, strong) UIButton *loop;
@property (nonatomic, strong) UIStackView *cards;
@property (nonatomic, strong) UIStackView *dna;
@property (nonatomic, strong) SpotifyMediaItem *shownNext;
@property (nonatomic, copy) NSArray<NSDictionary *> *credits;
@property (nonatomic, strong) UIColor *cardTint;

@property (nonatomic, strong) SpotifyPlayerTransition *playerTransition;
@property (nonatomic, strong) SpotifyPlaybackState *playbackState;
@property (nonatomic, strong) CAGradientLayer *backgroundGradient;
@property (nonatomic, strong) UISlider *progressSlider;
@property (nonatomic, strong) UILabel *elapsedLabel;
@property (nonatomic, strong) UILabel *durationLabel;
@property (nonatomic, strong) UILabel *playbackStatusLabel;
@property (nonatomic, strong) UIButton *playButton;
@property (nonatomic, strong) UIImage *currentArtwork;
@property (nonatomic, strong) SpotifyMediaItem *displayedItem;
@property (nonatomic, strong) SpotifyCoverView *cover;
@property (nonatomic, strong) UILabel *songTitle;
@property (nonatomic, strong) UILabel *artistLabel;
@property (nonatomic) BOOL resolvingArtist;
@property (nonatomic, strong) UILabel *sourceLabel;
@property (nonatomic, strong) UIButton *previousButton;
@property (nonatomic, strong) UIButton *nextButton;
@end

@implementation SpotifyNowPlayingViewController

- (instancetype)initWithPlaybackState:(SpotifyPlaybackState *)playbackState {
    self = [super init];
    if (self) _playbackState = playbackState;
    return self;
}

- (void)configureTransitionFromMiniPlayer:(SpotifyMiniPlayerView *)miniPlayer {
    self.playerTransition = [[SpotifyPlayerTransition alloc] initWithMiniPlayer:miniPlayer];
    self.modalPresentationStyle = UIModalPresentationCustom;
    self.transitioningDelegate = self.playerTransition;
}

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = [SpotifyTheme background];
    [self setupBackground];
    [self setupContent];
    [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(refreshPlayback:)
                                                 name:SpotifyPlaybackStateDidChangeNotification object:self.playbackState];
    [self refreshPlayback:nil];
}

- (void)setupBackground {
    self.backgroundGradient = [CAGradientLayer layer];
    self.backgroundGradient.locations = @[@0, @0.53, @1];
    [self.view.layer insertSublayer:self.backgroundGradient atIndex:0];
}

- (void)applyBackgroundColor:(UIColor *)color {
    CGFloat hue, saturation, brightness;
    if ([color getHue:&hue saturation:&saturation brightness:&brightness alpha:nil]) {
        color = [UIColor colorWithHue:hue saturation:saturation brightness:MIN(brightness, 0.47) alpha:1];
    }
    self.cardTint = [color colorWithAlphaComponent:0.8];
    self.compact.backgroundColor = color;
    self.dna.backgroundColor = self.cardTint;
    self.backgroundGradient.colors = @[(id)[color colorWithAlphaComponent:0.79].CGColor,
                                       (id)[color colorWithAlphaComponent:0.43].CGColor,
                                       (id)[SpotifyTheme background].CGColor];
}

- (void)updateBackgroundFromArtwork:(UIImage *)image {
    if (!image.CGImage) return;
    self.currentArtwork = image;
    static CIContext *context;
    static NSCache<UIImage *, UIColor *> *colors;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        context = [CIContext contextWithOptions:nil];
        colors = [[NSCache alloc] init];
        colors.countLimit = 32;
    });

    UIColor *cached = [colors objectForKey:image];
    if (cached) {
        [self applyBackgroundColor:cached];
        return;
    }

    __weak typeof(self) weakSelf = self;
    dispatch_async(dispatch_get_global_queue(QOS_CLASS_USER_INITIATED, 0), ^{
        CIImage *source = [CIImage imageWithCGImage:image.CGImage];
        CIFilter *filter = [CIFilter filterWithName:@"CIAreaAverage" withInputParameters:@{
            kCIInputImageKey: source,
            kCIInputExtentKey: [CIVector vectorWithCGRect:source.extent]
        }];
        CIImage *average = filter.outputImage;
        if (!average) return;
        uint8_t pixel[4] = {0};
        CGColorSpaceRef colorSpace = CGColorSpaceCreateWithName(kCGColorSpaceSRGB);
        [context render:average toBitmap:pixel rowBytes:4 bounds:CGRectMake(0, 0, 1, 1)
                 format:kCIFormatRGBA8 colorSpace:colorSpace];
        CGColorSpaceRelease(colorSpace);
        UIColor *color = [UIColor colorWithRed:pixel[0] / 255.0 green:pixel[1] / 255.0
                                          blue:pixel[2] / 255.0 alpha:1];
        [colors setObject:color forKey:image];
        dispatch_async(dispatch_get_main_queue(), ^{
            if (weakSelf.currentArtwork == image) [weakSelf applyBackgroundColor:color];
        });
    });
}

- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];
    self.backgroundGradient.frame = self.view.bounds;
    CALayer *artworkFrame = self.cover.superview.layer;
    artworkFrame.shadowPath = [UIBezierPath bezierPathWithRoundedRect:artworkFrame.bounds
                                                         cornerRadius:self.cover.layer.cornerRadius].CGPath;
}

- (UILabel *)labelWithText:(NSString *)text size:(CGFloat)size secondary:(BOOL)secondary {
    UILabel *label = [[UILabel alloc] init];
    label.text = text;
    label.textColor = secondary ? [SpotifyTheme textSecondary] : [SpotifyTheme textPrimary];
    label.font = secondary ? [SpotifyTheme body:size] : [SpotifyTheme title:size];
    label.numberOfLines = 2;
    label.lineBreakMode = NSLineBreakByTruncatingTail;
    return label;
}

- (void)setupContent {
    UIView *header = [self setupHeader];

    UIScrollView *scroll = [[UIScrollView alloc] init];
    self.scroll = scroll;
    scroll.delegate = self;
    scroll.contentInsetAdjustmentBehavior = UIScrollViewContentInsetAdjustmentNever;
    scroll.showsVerticalScrollIndicator = NO;
    [self.view addSubview:scroll];
    [scroll mas_makeConstraints:^(MASConstraintMaker *make) {
        make.left.equalTo(self.view.mas_safeAreaLayoutGuideLeft);
        make.right.equalTo(self.view.mas_safeAreaLayoutGuideRight);
        make.top.equalTo(header.mas_bottom);
        make.bottom.equalTo(self.view.mas_safeAreaLayoutGuideBottom);
    }];

    UIStackView *content = [[UIStackView alloc] init];
    content.axis = UILayoutConstraintAxisVertical;
    content.translatesAutoresizingMaskIntoConstraints = NO;
    UIView *canvas = [[UIView alloc] init];
    canvas.translatesAutoresizingMaskIntoConstraints = NO;
    [scroll addSubview:canvas];
    [canvas addSubview:content];
    NSLayoutConstraint *width = [content.widthAnchor constraintEqualToAnchor:scroll.frameLayoutGuide.widthAnchor constant:-48];
    width.priority = UILayoutPriorityDefaultHigh;
    [NSLayoutConstraint activateConstraints:@[
        [canvas.leadingAnchor constraintEqualToAnchor:scroll.contentLayoutGuide.leadingAnchor],
        [canvas.trailingAnchor constraintEqualToAnchor:scroll.contentLayoutGuide.trailingAnchor],
        [canvas.topAnchor constraintEqualToAnchor:scroll.contentLayoutGuide.topAnchor],
        [canvas.bottomAnchor constraintEqualToAnchor:scroll.contentLayoutGuide.bottomAnchor],
        [canvas.widthAnchor constraintEqualToAnchor:scroll.frameLayoutGuide.widthAnchor],
        [canvas.heightAnchor constraintGreaterThanOrEqualToAnchor:scroll.frameLayoutGuide.heightAnchor],
        [content.topAnchor constraintEqualToAnchor:canvas.topAnchor],
        [content.bottomAnchor constraintEqualToAnchor:canvas.bottomAnchor constant:-8],
        [content.centerXAnchor constraintEqualToAnchor:canvas.centerXAnchor],
        [content.widthAnchor constraintLessThanOrEqualToConstant:440],
        [content.widthAnchor constraintLessThanOrEqualToAnchor:scroll.frameLayoutGuide.widthAnchor constant:-48],
        width
    ]];

    [content setLayoutMargins:UIEdgeInsetsMake(40, 0, 28, 0)];
    content.layoutMarginsRelativeArrangement = YES;
    [self setupArtworkInStack:content];
    [content setCustomSpacing:40 afterView:self.cover.superview];
    [self setupTrackDetailsInStack:content];
    [self setupControlsInStack:content];
    [self setupTools:content];
    self.cards = [[UIStackView alloc] init];
    self.cards.axis = UILayoutConstraintAxisVertical;
    self.cards.spacing = 16;
    [content addArrangedSubview:self.cards];
    [self setupCompactOver:header];
    [self.playerTransition attachToPlayer:self artwork:self.cover header:header content:scroll];
}

- (UIView *)setupHeader {
    UIView *header = [[UIView alloc] init];
    [self.view addSubview:header];
    [header mas_makeConstraints:^(MASConstraintMaker *make) {
        make.top.equalTo(self.view.mas_safeAreaLayoutGuideTop).offset(4);
        make.left.equalTo(self.view.mas_safeAreaLayoutGuideLeft).offset(16);
        make.right.equalTo(self.view.mas_safeAreaLayoutGuideRight).offset(-16);
        make.height.mas_equalTo(48);
    }];

    UIButton *dismiss = [self buttonWithSymbol:@"chevron.down" label:@"收起正在播放" action:@selector(dismissSelf)];
    [header addSubview:dismiss];
    [dismiss mas_makeConstraints:^(MASConstraintMaker *make) {
        make.left.centerY.equalTo(header);
        make.width.height.mas_equalTo(44);
    }];

    UILabel *caption = [self labelWithText:@"正在播放" size:14 secondary:NO];
    self.caption = caption;
    caption.accessibilityTraits |= UIAccessibilityTraitHeader;
    self.sourceLabel = [self labelWithText:@"" size:13 secondary:YES];
    self.sourceLabel.numberOfLines = 1;
    UIStackView *heading = [[UIStackView alloc] initWithArrangedSubviews:@[caption, self.sourceLabel]];
    heading.axis = UILayoutConstraintAxisVertical;
    heading.alignment = UIStackViewAlignmentCenter;
    heading.spacing = 2;
    [header addSubview:heading];
    [heading mas_makeConstraints:^(MASConstraintMaker *make) {
        make.center.equalTo(header);
        make.width.lessThanOrEqualTo(header.mas_width).offset(-96);
        make.top.greaterThanOrEqualTo(header).offset(4);
    }];
    UIButton *more = [self buttonWithSymbol:@"ellipsis" label:@"更多" action:@selector(showMore)];
    [header addSubview:more];
    [more mas_makeConstraints:^(MASConstraintMaker *make) {
        make.right.centerY.equalTo(header);
        make.width.height.mas_equalTo(44);
    }];
    return header;
}

- (void)setupArtworkInStack:(UIStackView *)content {
    UIView *frame = [[UIView alloc] init];
    frame.layer.shadowColor = UIColor.blackColor.CGColor;
    frame.layer.shadowOpacity = 0.32;
    frame.layer.shadowRadius = 14;
    frame.layer.shadowOffset = CGSizeMake(0, 6);
    [content addArrangedSubview:frame];
    [content setCustomSpacing:28 afterView:frame];

    self.cover = [[SpotifyCoverView alloc] init];
    self.cover.layer.cornerRadius = 8;
    self.cover.isAccessibilityElement = YES;
    self.cover.accessibilityLabel = @"专辑封面";
    self.cover.accessibilityTraits = UIAccessibilityTraitImage;
    __weak typeof(self) weakSelf = self;
    self.cover.artworkDidChange = ^(UIImage *image) {
        [weakSelf updateBackgroundFromArtwork:image];
    };
    [frame addSubview:self.cover];
    [self.cover mas_makeConstraints:^(MASConstraintMaker *make) {
        make.edges.equalTo(frame);
        make.height.equalTo(self.cover.mas_width);
    }];
}

- (void)setupTrackDetailsInStack:(UIStackView *)content {
    self.songTitle = [self labelWithText:@"" size:28 secondary:NO];
    self.songTitle.font = [[UIFontMetrics metricsForTextStyle:UIFontTextStyleTitle1] scaledFontForFont:self.songTitle.font];
    self.songTitle.adjustsFontForContentSizeCategory = YES;
    self.artistLabel = [self labelWithText:@"" size:16 secondary:YES];
    self.artistLabel.font = [[UIFontMetrics metricsForTextStyle:UIFontTextStyleSubheadline] scaledFontForFont:self.artistLabel.font];
    self.artistLabel.adjustsFontForContentSizeCategory = YES;
    [self.artistLabel.heightAnchor constraintGreaterThanOrEqualToConstant:44].active = YES;
    self.like = [self buttonWithSymbol:@"plus.circle" label:@"收藏歌曲" action:@selector(toggleLike)];
    UIStackView *track = [[UIStackView alloc] initWithArrangedSubviews:@[self.songTitle, self.like]];
    track.spacing = 12;
    [self.like.widthAnchor constraintEqualToConstant:44].active = YES;
    [self.like.heightAnchor constraintGreaterThanOrEqualToConstant:44].active = YES;
    [content addArrangedSubview:track];
    [content setCustomSpacing:4 afterView:track];
    UIButton *artistButton = [UIButton buttonWithType:UIButtonTypeCustom];
    artistButton.accessibilityIdentifier = @"spotify.player.artist";
    [artistButton addTarget:self action:@selector(chooseArtist) forControlEvents:UIControlEventTouchUpInside];
    self.artistLabel.userInteractionEnabled = NO;
    self.artistLabel.isAccessibilityElement = NO;
    [artistButton addSubview:self.artistLabel];
    [self.artistLabel mas_makeConstraints:^(MASConstraintMaker *make){ make.edges.equalTo(artistButton); }];
    [content addArrangedSubview:artistButton];
    [content setCustomSpacing:10 afterView:artistButton];

    self.progressSlider = [[SpotifyProgressSlider alloc] init];
    self.progressSlider.minimumTrackTintColor = UIColor.whiteColor;
    self.progressSlider.maximumTrackTintColor = [UIColor colorWithWhite:1 alpha:0.27];
    self.progressSlider.accessibilityLabel = @"播放进度";
    self.progressSlider.continuous = NO;
    UIGraphicsImageRenderer *renderer = [[UIGraphicsImageRenderer alloc] initWithSize:CGSizeMake(13, 13)];
    UIImage *thumb = [renderer imageWithActions:^(UIGraphicsImageRendererContext *context) {
        [UIColor.whiteColor setFill];
        [[UIBezierPath bezierPathWithOvalInRect:CGRectMake(0, 0, 13, 13)] fill];
    }];
    [self.progressSlider setThumbImage:thumb forState:UIControlStateNormal];
    [self.progressSlider addTarget:self action:@selector(seek:) forControlEvents:UIControlEventValueChanged];
    [content addArrangedSubview:self.progressSlider];
    [self.progressSlider.heightAnchor constraintEqualToConstant:36].active = YES;

    self.elapsedLabel = [self labelWithText:@"" size:12 secondary:YES];
    self.durationLabel = [self labelWithText:@"" size:12 secondary:YES];
    UIFont *timeFont = [UIFont monospacedDigitSystemFontOfSize:12 weight:UIFontWeightRegular];
    self.elapsedLabel.font = timeFont;
    self.durationLabel.font = timeFont;
    self.elapsedLabel.accessibilityIdentifier = @"spotify.player.elapsed";
    self.durationLabel.accessibilityIdentifier = @"spotify.player.duration";
    UIStackView *times = [[UIStackView alloc] initWithArrangedSubviews:@[self.elapsedLabel, self.durationLabel]];
    times.distribution = UIStackViewDistributionEqualSpacing;
    [content addArrangedSubview:times];
    self.playbackStatusLabel = [self labelWithText:@"" size:13 secondary:YES];
    self.playbackStatusLabel.hidden = YES;
    [content addArrangedSubview:self.playbackStatusLabel];
    [content setCustomSpacing:16 afterView:times];
    [content setCustomSpacing:16 afterView:self.playbackStatusLabel];
}

- (void)setupControlsInStack:(UIStackView *)content {
    self.playButton = [UIButton buttonWithType:UIButtonTypeSystem];
    self.playButton.accessibilityIdentifier = @"spotify.player.play";
    self.playButton.backgroundColor = UIColor.whiteColor;
    self.playButton.tintColor = UIColor.blackColor;
    self.playButton.layer.cornerRadius = 36;
    [self.playButton addTarget:self action:@selector(togglePlay) forControlEvents:UIControlEventTouchUpInside];

    self.previousButton = [self buttonWithSymbol:@"backward.end.fill" label:@"上一首" action:@selector(previous)];
    self.nextButton = [self buttonWithSymbol:@"forward.end.fill" label:@"下一首" action:@selector(next)];

    UIView *controls = [[UIView alloc] init];
    self.controls = controls;
    self.shuffle = [self buttonWithSymbol:@"shuffle" label:@"随机播放" action:@selector(toggleShuffle)];
    self.loop = [self buttonWithSymbol:@"repeat" label:@"循环播放" action:@selector(cycleRepeat)];
    [controls addSubview:self.shuffle];
    [controls addSubview:self.loop];
    [self.shuffle mas_makeConstraints:^(MASConstraintMaker *make) {
        make.left.centerY.equalTo(controls); make.width.height.mas_equalTo(44);
    }];
    [self.loop mas_makeConstraints:^(MASConstraintMaker *make) {
        make.right.centerY.equalTo(controls); make.width.height.mas_equalTo(44);
    }];
    [controls addSubview:self.previousButton];
    [controls addSubview:self.playButton];
    [controls addSubview:self.nextButton];
    [content addArrangedSubview:controls];
    [self.playButton mas_makeConstraints:^(MASConstraintMaker *make) {
        make.centerX.top.bottom.equalTo(controls);
        make.width.height.mas_equalTo(72);
    }];
    [self.previousButton mas_makeConstraints:^(MASConstraintMaker *make) {
        make.centerY.equalTo(controls);
        make.right.equalTo(self.playButton.mas_left).offset(-16);
        make.width.height.mas_equalTo(48);
    }];
    [self.nextButton mas_makeConstraints:^(MASConstraintMaker *make) {
        make.centerY.equalTo(controls);
        make.left.equalTo(self.playButton.mas_right).offset(16);
        make.width.height.mas_equalTo(48);
    }];
}

- (UIButton *)buttonWithSymbol:(NSString *)symbol label:(NSString *)label action:(SEL)action {
    UIButton *button = [UIButton buttonWithType:UIButtonTypeSystem];
    button.tintColor = UIColor.whiteColor;
    button.accessibilityLabel = label;
    [button setImage:[UIImage systemImageNamed:symbol withConfiguration:
                      [UIImageSymbolConfiguration configurationWithPointSize:22]] forState:UIControlStateNormal];
    [button addTarget:self action:action forControlEvents:UIControlEventTouchUpInside];
    return button;
}

- (void)previous {
    [self.playbackState playAtIndex:self.playbackState.previousIndex];
}

- (void)next {
    [self.playbackState playAtIndex:self.playbackState.nextIndex];
}

- (void)openQueue {
    if (self.presentedViewController || !self.playbackState.item) return;
    SpotifyQueueViewController *queue = [[SpotifyQueueViewController alloc] initWithStyle:UITableViewStylePlain];
    queue.playbackState = self.playbackState;
    UINavigationController *panel = [[UINavigationController alloc] initWithRootViewController:queue];
    panel.overrideUserInterfaceStyle = UIUserInterfaceStyleDark;
    panel.navigationBar.tintColor = UIColor.whiteColor;
    panel.modalPresentationStyle = UIModalPresentationPageSheet;
    UINavigationBarAppearance *appearance = [[UINavigationBarAppearance alloc] init];
    [appearance configureWithOpaqueBackground];
    appearance.backgroundColor = [SpotifyTheme background];
    appearance.shadowColor = UIColor.clearColor;
    panel.navigationBar.standardAppearance = appearance;
    panel.navigationBar.scrollEdgeAppearance = appearance;
    panel.sheetPresentationController.detents = @[[UISheetPresentationControllerDetent mediumDetent],
                                                 [UISheetPresentationControllerDetent largeDetent]];
    panel.sheetPresentationController.prefersGrabberVisible = YES;
    [self presentViewController:panel animated:YES completion:nil];
}

- (NSString *)timeString:(NSInteger)seconds {
    return [NSString stringWithFormat:@"%ld:%02ld", (long)(seconds / 60), (long)(seconds % 60)];
}

- (void)refreshPlayback:(NSNotification *)notification {
    SpotifyMediaItem *item = self.playbackState.item;
    BOOL changed = item != self.displayedItem;
    if (changed) {
        self.displayedItem = item;
        self.currentArtwork = nil;
        [self applyBackgroundColor:item.colors.firstObject ?: [SpotifyTheme surfaceHighlight]];
        [self.cover configureWithItem:item];
        self.songTitle.text = item.title;
        self.artistLabel.text = item.artistName.length ? item.artistName : item.subtitle;
        self.artistLabel.superview.accessibilityLabel = [NSString stringWithFormat:@"查看 %@ 的歌手主页",self.artistLabel.text];
    }
    self.sourceLabel.text = self.playbackState.sourceTitle;
    self.sourceLabel.hidden = self.sourceLabel.text.length == 0;
    self.caption.text = self.playbackState.sourceKind ?: @"正在播放";
    self.previousButton.enabled = self.playbackState.previousIndex != NSNotFound;
    self.nextButton.enabled = self.playbackState.nextIndex != NSNotFound;
    self.previousButton.alpha = self.previousButton.enabled ? 1 : 0.33;
    self.nextButton.alpha = self.nextButton.enabled ? 1 : 0.33;
    SpotifyPlaybackState *state = self.playbackState;
    BOOL pause = state.isPlaying || state.isLoading;
    NSString *label = state.isLoading ? @"取消加载" : pause ? @"暂停" : state.playbackError ? @"重试播放" : @"播放";
    if (![self.playButton.accessibilityLabel isEqualToString:label]) {
        UIImageSymbolConfiguration *configuration = [UIImageSymbolConfiguration configurationWithPointSize:28];
        [self.playButton setImage:[UIImage systemImageNamed:pause ? @"pause.fill" : @"play.fill"
                                          withConfiguration:configuration] forState:UIControlStateNormal];
        self.playButton.accessibilityLabel = label;
    }
    self.playButton.enabled = item.identifier.length > 0;
    self.playButton.alpha = self.playButton.enabled ? 1 : 0.5;

    NSString *status = state.statusMessage;
    self.playbackStatusLabel.text = status;
    self.playbackStatusLabel.hidden = status.length == 0;
    [self refreshAdditionalControls:changed];
    self.progressSlider.enabled = state.canSeek;
    if (!self.progressSlider.tracking) self.progressSlider.value = state.progress;
    self.elapsedLabel.text = [self timeString:(NSInteger)state.elapsedTime];
    self.durationLabel.text = state.duration > 0 ? [self timeString:(NSInteger)state.duration] : @"—:—";
}

- (void)seek:(UISlider *)sender {
    [self.playbackState seekToProgress:sender.value];
}

- (void)togglePlay {
    [self.playbackState togglePlaying];
}

- (void)setupTools:(UIStackView *)content {
    AVRoutePickerView *route = [[AVRoutePickerView alloc] init];
    route.tintColor = UIColor.whiteColor;
    route.accessibilityLabel = @"音频输出";
    UIButton *share = [self buttonWithSymbol:@"square.and.arrow.up" label:@"分享" action:@selector(shareSong)];
    UIButton *queue = [self buttonWithSymbol:@"list.bullet" label:@"播放队列" action:@selector(openQueue)];
    UIStackView *tools = [[UIStackView alloc] initWithArrangedSubviews:@[route, [UIView new], share, queue]];
    tools.spacing = 10;
    for (UIView *v in @[route, share, queue]) [v.widthAnchor constraintEqualToConstant:44].active = YES;
    [tools.heightAnchor constraintEqualToConstant:48].active = YES;
    [content addArrangedSubview:tools];
    [content setCustomSpacing:18 afterView:tools];
}

- (void)setupCompactOver:(UIView *)header {
    self.compact = [UIView new];
    [self.view addSubview:self.compact];
    [self.compact mas_makeConstraints:^(MASConstraintMaker *make) {
        make.left.right.top.equalTo(self.view);
        make.bottom.equalTo(header.mas_bottom);
    }];
    self.compactTitle = [UIButton buttonWithType:UIButtonTypeSystem];
    self.compactTitle.contentHorizontalAlignment = UIControlContentHorizontalAlignmentLeft;
    self.compactTitle.tintColor = UIColor.whiteColor;
    self.compactTitle.titleLabel.lineBreakMode = NSLineBreakByTruncatingTail;
    [self.compactTitle addTarget:self action:@selector(scrollToTop) forControlEvents:UIControlEventTouchUpInside];
    self.compactArtist = [self labelWithText:@"" size:13 secondary:YES];
    self.compactArtist.numberOfLines = 1;
    UIStackView *labels = [[UIStackView alloc] initWithArrangedSubviews:@[self.compactTitle,self.compactArtist]];
    labels.axis = UILayoutConstraintAxisVertical;
    self.compactLike = [self buttonWithSymbol:@"plus.circle" label:@"收藏歌曲" action:@selector(toggleLike)];
    self.compactPlay = [self buttonWithSymbol:@"play.fill" label:@"播放" action:@selector(togglePlay)];
    self.compactPlay.accessibilityIdentifier = @"spotify.compact.play";
    UIStackView *bar = [[UIStackView alloc] initWithArrangedSubviews:@[labels,self.compactLike,self.compactPlay]];
    [self.compact addSubview:bar];
    [bar mas_makeConstraints:^(MASConstraintMaker *make) {
        make.edges.equalTo(header);
    }];
    for (UIView *v in @[self.compactLike,self.compactPlay]) [v.widthAnchor constraintEqualToConstant:44].active = YES;
    self.compactProgress = [[UIProgressView alloc] initWithProgressViewStyle:UIProgressViewStyleDefault];
    self.compactProgress.progressTintColor = UIColor.whiteColor;
    [self.compact addSubview:self.compactProgress];
    [self.compactProgress mas_makeConstraints:^(MASConstraintMaker *make) { make.left.right.bottom.equalTo(self.compact); }];
    self.compact.alpha = 0;
    self.compact.accessibilityElementsHidden = YES;
}

- (void)scrollToTop { [self.scroll setContentOffset:CGPointZero animated:YES]; }

- (void)scrollViewDidScroll:(UIScrollView *)scrollView {
    if (!self.controls.window) return;
    CGFloat bottom = CGRectGetMaxY([self.controls convertRect:self.controls.bounds toView:scrollView]) - scrollView.contentOffset.y;
    CGFloat alpha = MIN(1, MAX(0, (20 - bottom) / 20));
    scrollView.backgroundColor = [[SpotifyTheme background] colorWithAlphaComponent:MIN(1, MAX(0, scrollView.contentOffset.y / MAX(1, scrollView.bounds.size.height * 0.65)))];
    self.compact.alpha = alpha;
    self.compact.accessibilityElementsHidden = alpha < 0.5;
    self.compact.userInteractionEnabled = alpha >= 0.5;
}

- (void)toggleLike { [self.playbackState toggleLiked]; }
- (void)toggleShuffle { [self.playbackState toggleShuffle]; }
- (void)cycleRepeat { [self.playbackState cycleRepeat]; }

- (void)shareSong {
    SpotifyMediaItem *song = self.playbackState.item;
    NSMutableArray *items = [NSMutableArray arrayWithObject:[NSString stringWithFormat:@"%@ · %@", song.title, song.artistName ?: song.subtitle]];
    if (song.identifier.longLongValue > 0) [items addObject:[NSURL URLWithString:[NSString stringWithFormat:@"https://music.163.com/song?id=%lld",song.identifier.longLongValue]]];
    [self presentViewController:[[UIActivityViewController alloc] initWithActivityItems:items applicationActivities:nil] animated:YES completion:nil];
}

- (void)showMore {
    UIAlertController *menu = [UIAlertController alertControllerWithTitle:self.playbackState.item.title message:nil preferredStyle:UIAlertControllerStyleActionSheet];
    UIAlertAction *like = [UIAlertAction actionWithTitle:self.playbackState.liked ? @"取消收藏" : @"收藏歌曲" style:0 handler:^(UIAlertAction *a){ [self toggleLike]; }];
    like.enabled = self.playbackState.item.identifier.length > 0;
    [menu addAction:like];
    [menu addAction:[UIAlertAction actionWithTitle:@"分享" style:0 handler:^(UIAlertAction *a){ [self shareSong]; }]];
    [menu addAction:[UIAlertAction actionWithTitle:@"播放队列" style:0 handler:^(UIAlertAction *a){ [self openQueue]; }]];
    [menu addAction:[UIAlertAction actionWithTitle:@"取消" style:UIAlertActionStyleCancel handler:nil]];
    [self presentViewController:menu animated:YES completion:nil];
}

- (void)refreshAdditionalControls:(BOOL)changed {
    SpotifyPlaybackState *state = self.playbackState;
    for (UIButton *b in @[self.like,self.compactLike]) {
        b.enabled = state.item.identifier.length > 0;
        b.tintColor = state.liked ? [SpotifyTheme accent] : UIColor.whiteColor;
        b.accessibilityLabel = state.liked ? @"取消收藏" : @"收藏歌曲";
        [b setImage:[UIImage systemImageNamed:state.liked ? @"checkmark.circle.fill" : @"plus.circle"] forState:0];
    }
    self.shuffle.tintColor = state.shuffled ? [SpotifyTheme accent] : UIColor.whiteColor;
    self.shuffle.accessibilityValue = state.shuffled ? @"开启" : @"关闭";
    self.loop.tintColor = state.repeatMode ? [SpotifyTheme accent] : UIColor.whiteColor;
    [self.loop setImage:[UIImage systemImageNamed:state.repeatMode == 2 ? @"repeat.1" : @"repeat"] forState:0];
    self.loop.accessibilityValue = @[@"关闭",@"列表循环",@"单曲循环"][state.repeatMode];
    self.compactProgress.progress = state.progress;
    self.compactPlay.enabled = self.playButton.enabled;
    self.compactPlay.accessibilityLabel = self.playButton.accessibilityLabel;
    [self.compactPlay setImage:[self.playButton imageForState:0] forState:0];
    NSInteger index = state.upcomingIndex;
    SpotifyMediaItem *next = index == NSNotFound ? nil : state.queue[index];
    BOOL needsCards = changed || self.shownNext != next;
    self.shownNext = next;
    if (changed) {
        [self.compactTitle setTitle:state.item.title forState:0];
        self.compactArtist.text = self.artistLabel.text;
        NSMutableArray *initial = [NSMutableArray array];
        for (NSString *name in [self.artistLabel.text componentsSeparatedByString:@" / "]) {
            if (name.length) [initial addObject:@{@"name":name,@"roles":@[@"主要艺人"],@"id":@""}];
        }
        self.credits = initial;
        SpotifyMediaItem *song = state.item;
        __weak typeof(self) weakSelf = self;
        [[SpotifyAPIClient shared] fetchCreditsForSong:song completion:^(NSArray *credits) {
            if (weakSelf.playbackState.item != song || !credits.count) return;
            weakSelf.credits = credits;
            [weakSelf rebuildCards];
        }];
    }
    if (needsCards) [self rebuildCards];
}

- (UIStackView *)cardWithTitle:(NSString *)title action:(NSString *)action selector:(SEL)selector {
    UIStackView *card = [UIStackView new];
    card.axis = UILayoutConstraintAxisVertical;
    card.spacing = 12;
    card.layoutMarginsRelativeArrangement = YES;
    card.layoutMargins = UIEdgeInsetsMake(18,16,18,16);
    card.layer.cornerRadius = 16;
    card.backgroundColor = [SpotifyTheme surfaceHighlight];
    UILabel *label = [self labelWithText:title size:19 secondary:NO];
    UIStackView *row = [[UIStackView alloc] initWithArrangedSubviews:@[label]];
    if (action) {
        UIButton *button = [UIButton buttonWithType:UIButtonTypeSystem];
        [button setTitle:action forState:0];
        button.tintColor = [SpotifyTheme accent];
        [button addTarget:self action:selector forControlEvents:UIControlEventTouchUpInside];
        [row addArrangedSubview:button];
        [button setContentHuggingPriority:UILayoutPriorityRequired forAxis:UILayoutConstraintAxisHorizontal];
    }
    [card addArrangedSubview:row];
    [self.cards addArrangedSubview:card];
    return card;
}

- (void)rebuildCards {
    for (UIView *v in self.cards.arrangedSubviews.copy) [v removeFromSuperview];
    SpotifyMediaItem *song = self.playbackState.item;
    self.dna = [self cardWithTitle:@"SongDNA" action:nil selector:NULL];
    self.dna.backgroundColor = self.cardTint ?: [SpotifyTheme surface];
    UIStackView *heading = (UIStackView *)self.dna.arrangedSubviews.firstObject;
    heading.spacing = 8;
    heading.alignment = UIStackViewAlignmentCenter;
    UILabel *badge = [self labelWithText:@" 测试版 " size:12 secondary:NO];
    badge.backgroundColor = [SpotifyTheme accent];
    badge.textColor = UIColor.blackColor;
    [heading addArrangedSubview:badge];
    [heading addArrangedSubview:[UIView new]];
    UIStackView *portraits = [UIStackView new];
    portraits.spacing = 12;
    portraits.distribution = UIStackViewDistributionFillEqually;
    [self.dna addArrangedSubview:portraits];
    for (NSDictionary *person in self.credits) {
        if (portraits.arrangedSubviews.count >= 2) break;
        UIStackView *column = [UIStackView new];
        column.axis = UILayoutConstraintAxisVertical;
        column.spacing = 4;
        column.alignment = UIStackViewAlignmentCenter;
        [portraits addArrangedSubview:column];
        UIImageView *photo = [[UIImageView alloc] initWithImage:[UIImage systemImageNamed:@"person.crop.circle.fill"]];
        photo.contentMode = UIViewContentModeScaleAspectFill;
        photo.clipsToBounds = YES;
        photo.tintColor = UIColor.lightGrayColor;
        [column addArrangedSubview:photo];
        CGFloat size = MIN(150, (self.view.bounds.size.width - 112) / 2);
        [photo.widthAnchor constraintEqualToConstant:size].active = YES;
        [photo.heightAnchor constraintEqualToConstant:size].active = YES;
        photo.layer.cornerRadius = size/2;
        [column addArrangedSubview:[self labelWithText:person[@"name"] size:16 secondary:NO]];
        [column addArrangedSubview:[self labelWithText:[person[@"roles"] componentsJoinedByString:@" · "] size:13 secondary:YES]];
        if ([person[@"id"] length]) {
            __weak UIImageView *target = photo;
            [[SpotifyAPIClient shared] fetchPortraitForArtist:person[@"id"] completion:^(NSString *url){
                if (!target || !url.length) return;
                [[SpotifyImageLoader shared] loadImageWithURL:url completion:^(UIImage *image){ if (image) target.image = image; }];
            }];
        }
    }
    UIStackView *songInfo = [[UIStackView alloc] initWithArrangedSubviews:@[
        [self labelWithText:song.title size:22 secondary:NO],
        [self labelWithText:[NSString stringWithFormat:@"%lu 位参与者", (unsigned long)self.credits.count] size:14 secondary:YES]]];
    songInfo.axis = UILayoutConstraintAxisVertical;
    UIButton *explore = [UIButton buttonWithType:UIButtonTypeSystem];
    [explore setTitle:@"探索" forState:UIControlStateNormal];
    explore.tintColor = UIColor.whiteColor;
    explore.layer.borderColor = [UIColor colorWithWhite:1 alpha:0.45].CGColor;
    explore.layer.borderWidth = 1;
    explore.layer.cornerRadius = 18;
    [explore.widthAnchor constraintEqualToConstant:68].active = YES;
    [explore.heightAnchor constraintEqualToConstant:36].active = YES;
    [explore addTarget:self action:@selector(showCredits) forControlEvents:UIControlEventTouchUpInside];
    UIStackView *summary = [[UIStackView alloc] initWithArrangedSubviews:@[songInfo, explore]];
    summary.alignment = UIStackViewAlignmentCenter;
    [self.dna addArrangedSubview:summary];
    [self.dna addArrangedSubview:[self labelWithText:@"探索歌曲的幕后创作者。" size:14 secondary:YES]];

    UIStackView *next = [self cardWithTitle:@"下一首播放" action:@"开启队列" selector:@selector(openQueue)];
    if (self.shownNext) {
        SpotifyCoverView *art = [SpotifyCoverView new];
        [art configureWithItem:self.shownNext];
        [art.widthAnchor constraintEqualToConstant:68].active = YES;
        [art.heightAnchor constraintEqualToConstant:68].active = YES;
        UIStackView *labels = [[UIStackView alloc] initWithArrangedSubviews:@[[self labelWithText:self.shownNext.title size:18 secondary:NO], [self labelWithText:self.shownNext.subtitle size:14 secondary:YES]]];
        labels.axis = UILayoutConstraintAxisVertical;
        UIStackView *row = [[UIStackView alloc] initWithArrangedSubviews:@[art,labels]];
        row.alignment = UIStackViewAlignmentCenter;
        row.spacing = 12;
        [next addArrangedSubview:row];
        [row addGestureRecognizer:[[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(playUpcoming)]];
        row.isAccessibilityElement = YES;
        row.accessibilityLabel = self.shownNext.title;
        row.accessibilityTraits = UIAccessibilityTraitButton;
    } else [next addArrangedSubview:[self labelWithText:@"没有后续歌曲" size:15 secondary:YES]];

    NSArray *makers = [self.credits filteredArrayUsingPredicate:[NSPredicate predicateWithBlock:^BOOL(NSDictionary *p, NSDictionary *bindings) {
        return [p[@"roles"] count] > 1 || ![p[@"roles"] containsObject:@"主要艺人"];
    }]];
    if (makers.count) {
        UIStackView *producers = [self cardWithTitle:@"制作人" action:@"显示全部" selector:@selector(showCredits)];
        for (NSDictionary *person in [makers subarrayWithRange:NSMakeRange(0, MIN(2, makers.count))]) {
            UIStackView *line = [[UIStackView alloc] initWithArrangedSubviews:@[[self labelWithText:person[@"name"] size:18 secondary:NO]]];
            [producers addArrangedSubview:line];
            if ([person[@"id"] length]) [line addArrangedSubview:[self followButton:person]];
            [producers addArrangedSubview:[self labelWithText:[person[@"roles"] componentsJoinedByString:@" · "] size:14 secondary:YES]];
        }
    }
    NSString *artist = self.credits.firstObject[@"name"];
    if (!artist.length) return;
    UIStackView *artistCard = [self cardWithTitle:[@"探索 " stringByAppendingString:artist] action:nil selector:NULL];
    UIButton *tile = [UIButton buttonWithType:UIButtonTypeCustom];
    tile.clipsToBounds = YES;
    tile.layer.cornerRadius = 10;
    [tile.heightAnchor constraintEqualToConstant:176].active = YES;
    UIView *tiles = [UIView new];
    [artistCard addArrangedSubview:tiles];
    [tiles addSubview:tile];
    [tile mas_makeConstraints:^(MASConstraintMaker *make){
        make.left.top.bottom.equalTo(tiles);
        make.width.equalTo(tile.mas_height).multipliedBy(0.68);
    }];
    SpotifyCoverView *art = [SpotifyCoverView new];
    [art configureWithItem:song];
    art.userInteractionEnabled = NO;
    [tile addSubview:art];
    [art mas_makeConstraints:^(MASConstraintMaker *make){ make.edges.equalTo(tile); }];
    UILabel *text = [self labelWithText:[artist stringByAppendingString:@" 的歌曲"] size:19 secondary:NO];
    CAGradientLayer *shade = [CAGradientLayer layer];
    shade.colors = @[(id)UIColor.clearColor.CGColor, (id)[UIColor colorWithWhite:0 alpha:0.85].CGColor];
    shade.frame = CGRectMake(0, 56, 120, 120);
    [tile.layer addSublayer:shade];
    text.font = [SpotifyTheme title:15];
    [tile addSubview:text];
    [text mas_makeConstraints:^(MASConstraintMaker *make){ make.left.equalTo(tile).offset(8); make.right.bottom.equalTo(tile).offset(-8); }];
    tile.accessibilityLabel = text.text;
    [tile addTarget:self action:@selector(exploreArtist) forControlEvents:UIControlEventTouchUpInside];
}

- (void)playUpcoming { [self.playbackState playAtIndex:self.playbackState.upcomingIndex]; }

- (UIButton *)followButton:(NSDictionary *)person {
    NSString *key = [NSString stringWithFormat:@"SpotifyFollow.%@.%@",self.playbackState.accountKey,person[@"id"]];
    UIButton *button = [UIButton buttonWithType:UIButtonTypeSystem];
    [button setTitle:[NSUserDefaults.standardUserDefaults boolForKey:key] ? @"已关注" : @"关注" forState:0];
    button.tintColor = UIColor.whiteColor;
    [button addAction:[UIAction actionWithHandler:^(UIAction *action){
        BOOL followed = ![NSUserDefaults.standardUserDefaults boolForKey:key];
        [NSUserDefaults.standardUserDefaults setBool:followed forKey:key];
        [(UIButton *)action.sender setTitle:followed ? @"已关注" : @"关注" forState:0];
    }] forControlEvents:UIControlEventTouchUpInside];
    return button;
}

- (void)showCredits {
    NSMutableArray *lines = [NSMutableArray array];
    for (NSDictionary *p in self.credits) [lines addObject:[NSString stringWithFormat:@"%@   %@",p[@"name"],[p[@"roles"] componentsJoinedByString:@" · "]]];
    UIAlertController *sheet = [UIAlertController alertControllerWithTitle:@"歌曲署名" message:[lines componentsJoinedByString:@"\n\n"] preferredStyle:UIAlertControllerStyleActionSheet];
    [sheet addAction:[UIAlertAction actionWithTitle:@"关闭" style:UIAlertActionStyleCancel handler:nil]];
    [self presentViewController:sheet animated:YES completion:nil];
}

- (void)exploreArtist {
    NSString *artist = self.credits.firstObject[@"name"];
    SpotifyMediaItem *song = self.playbackState.item;
    if (!artist.length) return;
    [[SpotifyAPIClient shared] searchSongsWithKeyword:artist limit:30 completion:^(NSArray<SpotifyMediaItem *> *items, NSError *error){
        if (self.playbackState.item != song || self.presentedViewController || !self.view.window) return;
        NSArray *matches = [items filteredArrayUsingPredicate:[NSPredicate predicateWithBlock:^BOOL(SpotifyMediaItem *track, NSDictionary *bindings){
            return [[track.artistName componentsSeparatedByString:@" / "] containsObject:artist];
        }]];
        UIAlertController *sheet = [UIAlertController alertControllerWithTitle:artist message:matches.count ? nil : @"暂未找到可播放的作品" preferredStyle:UIAlertControllerStyleActionSheet];
        [matches enumerateObjectsUsingBlock:^(SpotifyMediaItem *track, NSUInteger i, BOOL *stop){
            [sheet addAction:[UIAlertAction actionWithTitle:track.title style:0 handler:^(UIAlertAction *a){
                self.playbackState.sourceKind = @"播放自艺人";
                [self.playbackState playQueue:matches atIndex:i sourceTitle:artist];
            }]];
        }];
        [sheet addAction:[UIAlertAction actionWithTitle:@"关闭" style:UIAlertActionStyleCancel handler:nil]];
        [self presentViewController:sheet animated:YES completion:nil];
    }];
}

- (void)chooseArtist {
    if (self.resolvingArtist || self.presentedViewController || self.isBeingDismissed) return;
    SpotifyMediaItem *song = self.playbackState.item;
    self.resolvingArtist = YES;
    [[SpotifyAPIClient shared] artistsForSong:song completion:^(NSArray<NSDictionary *> *artists) {
        self.resolvingArtist = NO;
        if (self.playbackState.item != song || !self.view.window || self.isBeingDismissed) return;
        if (artists.count == 1 && self.openArtist) { self.openArtist(artists.firstObject); return; }
        if (self.presentedViewController) return;
        __weak typeof(self) weakSelf = self;
        SpotifyArtistPickerViewController *picker = [[SpotifyArtistPickerViewController alloc] initWithArtists:artists onSelection:^(NSDictionary *artist) {
            typeof(self) self = weakSelf;
            if (self.openArtist && self.playbackState.item == song && self.view.window) self.openArtist(artist);
        }];
        [self presentViewController:picker animated:NO completion:nil];
    }];
}

- (void)dismissSelf {
    if (self.isBeingPresented || self.isBeingDismissed || self.presentedViewController) return;
    [self dismissViewControllerAnimated:YES completion:nil];
}

@end
