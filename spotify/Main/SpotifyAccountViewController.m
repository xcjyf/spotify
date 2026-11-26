#import "SpotifyAccountViewController.h"
#import "SpotifyLibraryCell.h"
#import "SpotifyPlaybackState.h"
#import "SpotifyTheme.h"
#import "Masonry.h"

@interface SpotifyAccountViewController () <UITableViewDataSource>
@property (nonatomic, assign) SpotifyAccountPage page;
@property (nonatomic, copy) NSString *displayName;
@property (nonatomic, strong) SpotifyPlaybackState *playbackState;
@property (nonatomic, copy) NSArray<SpotifyMediaItem *> *recentItems;
@property (nonatomic, strong) UITableView *historyTable;
@property (nonatomic, strong) UILabel *emptyHistory;
@property (nonatomic, strong) UILabel *statisticsCount;
@end

@implementation SpotifyAccountViewController

- (instancetype)initWithPage:(SpotifyAccountPage)page displayName:(NSString *)name playbackState:(SpotifyPlaybackState *)playbackState {
    self = [super init];
    if (self) {
        _page = page;
        _displayName = [name copy];
        _playbackState = playbackState;
    }
    return self;
}

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = [SpotifyTheme background];
    UIStackView *content = [self setupHeader];
    switch (self.page) {
        case SpotifyAccountPageProfile:
            break;
        case SpotifyAccountPageHistory:
            [self setupHistoryBelow:content];
            break;
        case SpotifyAccountPageAddAccount:
            break;
        case SpotifyAccountPagePremium:
            [self addDetail:@"Family · 演示方案" description:@"此应用使用本地演示账号，未关联 Spotify 订阅。" toStack:content];
            break;
        case SpotifyAccountPageStatistics:
            self.statisticsCount = [self labelWithText:@"" font:[SpotifyTheme title:20] color:[SpotifyTheme textPrimary]];
            [content addArrangedSubview:self.statisticsCount];
            [content addArrangedSubview:[self labelWithText:@"根据本次会话的选曲记录统计。"
                                                       font:[SpotifyTheme body:15] color:[SpotifyTheme textSecondary]]];
            break;
        case SpotifyAccountPageUpdates:
            [self addDetail:@"暂无更新" description:nil toStack:content];
            break;
        case SpotifyAccountPageSettings:
            break;
    }
    if (self.historyTable || self.statisticsCount) {
        [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(playbackChanged:)
                                                     name:SpotifyPlaybackStateDidChangeNotification object:self.playbackState];
        [self refreshPlaybackDetails];
    }

}

- (void)viewDidAppear:(BOOL)animated {
    [super viewDidAppear:animated];
    [self refreshPlaybackDetails];
}

- (void)playbackChanged:(NSNotification *)notification {
    [self refreshPlaybackDetails];
}

- (void)refreshPlaybackDetails {
    if (!self.historyTable && !self.statisticsCount) return;
    NSArray<SpotifyMediaItem *> *items = self.playbackState.recentItems;
    if ([self.recentItems isEqualToArray:items]) return;
    self.recentItems = items;
    self.emptyHistory.hidden = items.count > 0;
    self.historyTable.hidden = items.count == 0;
    [self.historyTable reloadData];
    self.statisticsCount.text = [NSString stringWithFormat:@"%lu 首不同歌曲", (unsigned long)items.count];
}

- (UILabel *)labelWithText:(NSString *)text font:(UIFont *)font color:(UIColor *)color {
    UILabel *label = [[UILabel alloc] init];
    label.text = text;
    label.font = font;
    label.textColor = color;
    label.numberOfLines = 0;
    return label;
}

- (UIStackView *)setupHeader {
    NSArray<NSString *> *titles = @[@"个人资料", @"最近播放", @"添加账号", @"你的 Premium", @"收听统计信息", @"你的更新", @"设置和隐私"];
    UILabel *heading = [self labelWithText:titles[self.page] font:[SpotifyTheme boldTitle:30] color:[SpotifyTheme textPrimary]];
    heading.accessibilityTraits |= UIAccessibilityTraitHeader;
    UIButton *back = [UIButton buttonWithType:UIButtonTypeSystem];
    back.tintColor = [SpotifyTheme textPrimary];
    back.accessibilityLabel = @"返回";
    back.contentHorizontalAlignment = UIControlContentHorizontalAlignmentLeading;
    [back setImage:[UIImage systemImageNamed:@"chevron.left"] forState:UIControlStateNormal];
    [back addTarget:self action:@selector(goBack) forControlEvents:UIControlEventTouchUpInside];
    [back.heightAnchor constraintEqualToConstant:44].active = YES;

    UIStackView *content = [[UIStackView alloc] initWithArrangedSubviews:@[back, heading]];
    content.axis = UILayoutConstraintAxisVertical;
    content.spacing = 16;
    [self.view addSubview:content];
    [content mas_makeConstraints:^(MASConstraintMaker *make) {
        make.top.equalTo(self.view.mas_safeAreaLayoutGuideTop).offset(6);
        make.left.equalTo(self.view.mas_safeAreaLayoutGuideLeft).offset(20);
        make.right.equalTo(self.view.mas_safeAreaLayoutGuideRight).offset(-20);
    }];
    return content;
}

- (void)setupHistoryBelow:(UIStackView *)header {
    self.emptyHistory = [self labelWithText:@"暂无播放记录" font:[SpotifyTheme body:16] color:[SpotifyTheme textSecondary]];
    [header addArrangedSubview:self.emptyHistory];
    UITableView *table = [[UITableView alloc] initWithFrame:CGRectZero style:UITableViewStylePlain];
    self.historyTable = table;
    table.backgroundColor = [SpotifyTheme background];
    table.rowHeight = 64;
    table.separatorStyle = UITableViewCellSeparatorStyleNone;
    table.allowsSelection = NO;
    table.dataSource = self;
    [table registerClass:[SpotifyLibraryCell class] forCellReuseIdentifier:@"Track"];
    [self.view addSubview:table];
    [table mas_makeConstraints:^(MASConstraintMaker *make) {
        make.top.equalTo(header.mas_bottom).offset(12);
        make.left.right.equalTo(self.view);
        make.bottom.equalTo(self.view.mas_safeAreaLayoutGuideBottom);
    }];
}

- (void)addDetail:(NSString *)title description:(NSString *)description toStack:(UIStackView *)content {
    [content addArrangedSubview:[self labelWithText:title font:[SpotifyTheme title:20] color:[SpotifyTheme textPrimary]]];
    if (description.length) {
        [content addArrangedSubview:[self labelWithText:description font:[SpotifyTheme body:15] color:[SpotifyTheme textSecondary]]];
    }
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
    return self.recentItems.count;
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    SpotifyLibraryCell *cell = [tableView dequeueReusableCellWithIdentifier:@"Track" forIndexPath:indexPath];
    [cell configureWithItem:self.recentItems[indexPath.row]];
    return cell;
}

- (void)goBack {
    [self.navigationController popViewControllerAnimated:YES];
}

@end
