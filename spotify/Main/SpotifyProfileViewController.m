#import "SpotifyProfileViewController.h"
#import "SpotifyLibraryCell.h"
#import "SpotifyPlaybackState.h"
#import "SpotifyNowPlayingViewController.h"
#import "SpotifyTheme.h"
#import "Masonry.h"

@interface SpotifyProfileHero : UIView
@end

@implementation SpotifyProfileHero

+ (Class)layerClass {
    return CAGradientLayer.class;
}

- (instancetype)initWithFrame:(CGRect)frame {
    self = [super initWithFrame:frame];
    if (self) {
        CAGradientLayer *gradient = (CAGradientLayer *)self.layer;
        gradient.startPoint = CGPointMake(0.5, 0);
        gradient.endPoint = CGPointMake(0.5, 1);
        gradient.colors = @[
            (id)[UIColor colorWithRed:0.65 green:0.55 blue:0.72 alpha:1].CGColor,
            (id)[UIColor colorWithRed:0.27 green:0.23 blue:0.30 alpha:1].CGColor,
            (id)[SpotifyTheme background].CGColor
        ];
        gradient.locations = @[@0, @0.63, @1];
    }
    return self;
}

@end

@interface SpotifyProfileViewController () <UITableViewDataSource, UITableViewDelegate>
@property (nonatomic, copy) NSString *displayName;
@property (nonatomic, assign) BOOL isGuest;
@property (nonatomic, strong) SpotifyPlaybackState *playbackState;
@property (nonatomic, copy) NSArray<SpotifyMediaItem *> *likedSongs;
@property (nonatomic, strong) UILabel *followCountLabel;
@property (nonatomic, strong) UILabel *likedCountLabel;
@property (nonatomic, strong) UITableView *table;
@property (nonatomic, strong) UIView *profileHeader;
@end

@implementation SpotifyProfileViewController

- (instancetype)initWithDisplayName:(NSString *)displayName
                            isGuest:(BOOL)isGuest
                      playbackState:(SpotifyPlaybackState *)playbackState {
    self = [super init];
    if (self) {
        _displayName = [displayName copy];
        _isGuest = isGuest;
        _playbackState = playbackState;
    }
    return self;
}

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = [SpotifyTheme background];
    [self setupTable];
    [NSNotificationCenter.defaultCenter addObserver:self selector:@selector(likedSongsChanged:)
        name:SpotifyLikedSongsDidChangeNotification object:self.playbackState];
    [self refreshProfile];
}

- (void)viewWillAppear:(BOOL)animated {
    [super viewWillAppear:animated];
    [self refreshProfile];
}

- (void)likedSongsChanged:(NSNotification *)notification {
    [self refreshProfile];
}

- (void)refreshProfile {
    self.likedSongs = self.playbackState.likedSongs;
    self.followCountLabel.text = [NSString stringWithFormat:@"关注 %lu 位艺人", (unsigned long)self.playbackState.followedArtistCount];
    self.likedCountLabel.text = [NSString stringWithFormat:@"%lu 首", (unsigned long)self.likedSongs.count];
    if (!self.likedSongs.count) {
        UILabel *empty = [self labelWithText:@"还没有已点赞的歌曲" font:[SpotifyTheme body:15] color:[SpotifyTheme textSecondary]];
        empty.frame = CGRectMake(0, 0, 0, 64);
        empty.textAlignment = NSTextAlignmentCenter;
        self.table.tableFooterView = empty;
    } else {
        self.table.tableFooterView = nil;
    }
    [self.table reloadData];
}

- (void)setupTable {
    self.table = [[UITableView alloc] initWithFrame:CGRectZero style:UITableViewStylePlain];
    self.table.backgroundColor = [SpotifyTheme background];
    self.table.separatorStyle = UITableViewCellSeparatorStyleNone;
    self.table.contentInsetAdjustmentBehavior = UIScrollViewContentInsetAdjustmentNever;
    self.table.rowHeight = 74;
    self.table.dataSource = self;
    self.table.delegate = self;
    self.table.accessibilityIdentifier = @"spotify.profile.likedSongs";
    [self.table registerClass:SpotifyLibraryCell.class forCellReuseIdentifier:@"ProfileLikedTrack"];
    self.profileHeader = [self setupProfileHeader];
    self.table.tableHeaderView = self.profileHeader;
    [self.view addSubview:self.table];
    [self.table mas_makeConstraints:^(MASConstraintMaker *make) {
        make.top.left.right.equalTo(self.view);
        make.bottom.equalTo(self.view.mas_safeAreaLayoutGuideBottom);
    }];
}

- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];
    CGSize size = CGSizeMake(CGRectGetWidth(self.table.bounds), self.view.safeAreaInsets.top + 300);
    if (CGSizeEqualToSize(self.profileHeader.bounds.size, size)) return;
    self.profileHeader.frame = (CGRect){CGPointZero, size};
    self.table.tableHeaderView = self.profileHeader;
}

- (UILabel *)labelWithText:(NSString *)text font:(UIFont *)font color:(UIColor *)color {
    UILabel *label = [[UILabel alloc] init];
    label.text = text;
    label.font = font;
    label.textColor = color;
    return label;
}

- (UIButton *)iconButton:(NSString *)symbol label:(NSString *)label {
    UIButton *button = [UIButton buttonWithType:UIButtonTypeSystem];
    [button setImage:[UIImage systemImageNamed:symbol withConfiguration:
        [UIImageSymbolConfiguration configurationWithPointSize:23]] forState:UIControlStateNormal];
    button.tintColor = [SpotifyTheme textPrimary];
    button.accessibilityLabel = label;
    [button.widthAnchor constraintEqualToConstant:44].active = YES;
    [button.heightAnchor constraintEqualToConstant:44].active = YES;
    return button;
}

- (UIButton *)moreButtonWithLabel:(NSString *)label {
    UIButton *button = [self iconButton:@"ellipsis" label:label];
    [button setImage:nil forState:UIControlStateNormal];
    UIImageView *dots = [[UIImageView alloc] initWithImage:[UIImage systemImageNamed:@"ellipsis"
        withConfiguration:[UIImageSymbolConfiguration configurationWithPointSize:21 weight:UIImageSymbolWeightMedium]]];
    dots.tintColor = [SpotifyTheme textSecondary];
    dots.contentMode = UIViewContentModeCenter;
    dots.transform = CGAffineTransformMakeRotation(M_PI_2);
    [button addSubview:dots];
    [dots mas_makeConstraints:^(MASConstraintMaker *make) {
        make.center.equalTo(button);
        make.width.height.mas_equalTo(24);
    }];
    return button;
}

- (UIView *)setupProfileHeader {
    UIView *header = [[UIView alloc] initWithFrame:CGRectMake(0, 0, CGRectGetWidth(self.view.bounds), 300)];
    SpotifyProfileHero *hero = [[SpotifyProfileHero alloc] init];
    [header addSubview:hero];

    UIButton *back = [self iconButton:@"arrow.left" label:@"返回"];
    [back addTarget:self action:@selector(goBack) forControlEvents:UIControlEventTouchUpInside];
    [hero addSubview:back];

    UIImageView *avatar = [[UIImageView alloc] initWithImage:[UIImage imageNamed:@"cover_mood"]];
    avatar.contentMode = UIViewContentModeScaleAspectFill;
    avatar.clipsToBounds = YES;
    avatar.layer.cornerRadius = 61;
    [hero addSubview:avatar];

    UILabel *name = [self labelWithText:self.displayName font:[SpotifyTheme boldTitle:28] color:[SpotifyTheme textPrimary]];
    name.numberOfLines = 2;
    name.accessibilityTraits |= UIAccessibilityTraitHeader;
    UILabel *account = [self labelWithText:self.isGuest ? @"本地游客" : @"本地演示账号"
                                      font:[SpotifyTheme body:15] color:[SpotifyTheme textSecondary]];
    self.followCountLabel = [self labelWithText:@"" font:[SpotifyTheme body:14] color:[SpotifyTheme textSecondary]];
    UILabel *followers = [self labelWithText:@"粉丝 · 暂不可用" font:[SpotifyTheme body:14] color:[SpotifyTheme textSecondary]];
    UIStackView *identity = [[UIStackView alloc] initWithArrangedSubviews:@[name, account, self.followCountLabel, followers]];
    identity.axis = UILayoutConstraintAxisVertical;
    identity.spacing = 5;
    [hero addSubview:identity];

    UILabel *editTitle = [self labelWithText:@"编辑" font:[SpotifyTheme title:15] color:[SpotifyTheme textPrimary]];
    editTitle.textAlignment = NSTextAlignmentCenter;
    editTitle.layer.cornerRadius = 18;
    editTitle.layer.borderColor = [UIColor colorWithWhite:1 alpha:0.4].CGColor;
    editTitle.layer.borderWidth = 1;
    [editTitle.widthAnchor constraintEqualToConstant:68].active = YES;

    UIButton *settings = [self iconButton:@"gearshape" label:@"设置和隐私"];
    [settings addTarget:self action:@selector(openSettings) forControlEvents:UIControlEventTouchUpInside];
    UIButton *more = [self moreButtonWithLabel:@"更多个人资料选项"];
    __weak typeof(self) weakSelf = self;
    more.menu = [UIMenu menuWithChildren:@[
        [UIAction actionWithTitle:@"复制账号名称" image:[UIImage systemImageNamed:@"doc.on.doc"]
            identifier:nil handler:^(__kindof UIAction *action) {
                UIPasteboard.generalPasteboard.string = weakSelf.displayName;
            }]
    ]];
    more.showsMenuAsPrimaryAction = YES;
    UIStackView *actions = [[UIStackView alloc] initWithArrangedSubviews:@[editTitle, settings, more]];
    actions.alignment = UIStackViewAlignmentCenter;
    actions.spacing = 13;
    [editTitle.heightAnchor constraintEqualToConstant:36].active = YES;
    [hero addSubview:actions];

    UILabel *heading = [self labelWithText:@"已点赞的歌曲" font:[SpotifyTheme boldTitle:24] color:[SpotifyTheme textPrimary]];
    heading.accessibilityTraits |= UIAccessibilityTraitHeader;
    self.likedCountLabel = [self labelWithText:@"" font:[SpotifyTheme body:15] color:[SpotifyTheme textSecondary]];
    [header addSubview:heading];
    [header addSubview:self.likedCountLabel];

    [hero mas_makeConstraints:^(MASConstraintMaker *make) {
        make.top.left.right.equalTo(header);
        make.bottom.equalTo(header).offset(-48);
    }];
    [back mas_makeConstraints:^(MASConstraintMaker *make) {
        make.left.equalTo(hero.mas_safeAreaLayoutGuideLeft).offset(10);
        make.bottom.equalTo(avatar.mas_top).offset(-4);
    }];
    [avatar mas_makeConstraints:^(MASConstraintMaker *make) {
        make.left.equalTo(hero.mas_safeAreaLayoutGuideLeft).offset(18);
        make.width.height.mas_equalTo(122);
        make.bottom.equalTo(actions.mas_top).offset(-18);
    }];
    [identity mas_makeConstraints:^(MASConstraintMaker *make) {
        make.left.equalTo(avatar.mas_right).offset(17);
        make.right.equalTo(hero.mas_safeAreaLayoutGuideRight).offset(-18);
        make.centerY.equalTo(avatar);
    }];
    [actions mas_makeConstraints:^(MASConstraintMaker *make) {
        make.left.equalTo(avatar);
        make.bottom.equalTo(hero).offset(-13);
    }];
    [heading mas_makeConstraints:^(MASConstraintMaker *make) {
        make.left.equalTo(avatar);
        make.centerY.equalTo(hero.mas_bottom).offset(24);
    }];
    [self.likedCountLabel mas_makeConstraints:^(MASConstraintMaker *make) {
        make.right.equalTo(identity);
        make.centerY.equalTo(heading);
    }];
    return header;
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
    return self.likedSongs.count;
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    SpotifyLibraryCell *cell = [tableView dequeueReusableCellWithIdentifier:@"ProfileLikedTrack" forIndexPath:indexPath];
    [cell configureWithItem:self.likedSongs[indexPath.row]];
    return cell;
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    [tableView deselectRowAtIndexPath:indexPath animated:NO];
    NSArray<SpotifyMediaItem *> *songs = self.likedSongs;
    [[NSNotificationCenter defaultCenter] postNotificationName:SpotifyDidSelectMediaItemNotification
                                                       object:self
                                                     userInfo:@{@"item":songs[indexPath.row], @"queue":songs,
                                                                @"index":@(indexPath.row), @"source":@"已点赞的歌曲"}];
}

- (void)openSettings {
    if (self.settingsHandler) self.settingsHandler();
}

- (void)goBack {
    [self.navigationController popViewControllerAnimated:YES];
}

@end
