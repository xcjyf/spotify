#import "SpotifyPlaylistDetailViewController.h"
#import "SpotifyTheme.h"
#import "SpotifyPlaybackState.h"
#import "SpotifyCoverView.h"
#import "SpotifyLibraryCell.h"
#import "SpotifyAPIClient.h"
#import "SpotifyMockData.h"
#import "SpotifyNowPlayingViewController.h"
#import "Masonry.h"

@interface SpotifyPlaylistDetailViewController () <UITableViewDataSource, UITableViewDelegate>
@property (nonatomic, strong) SpotifyMediaItem *playlist;
@property (nonatomic, strong) UITableView *tableView;
@property (nonatomic, strong) UIView *playlistHeader;
@property (nonatomic, strong) UIButton *playButton;
@property (nonatomic, strong) UIButton *backButton;
@property (nonatomic, strong) NSArray<SpotifyMediaItem *> *tracks;
@end

@implementation SpotifyPlaylistDetailViewController

- (instancetype)initWithPlaylist:(SpotifyMediaItem *)playlist {
    self = [super init];
    if (self) {
        _playlist = playlist;
    }
    return self;
}

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = [SpotifyTheme background];
    [self setupTopBar];
    [self setupTableView];
    [self setupHeader];
    if (self.favoritesState) {
        [NSNotificationCenter.defaultCenter addObserver:self selector:@selector(likedSongsChanged:) name:SpotifyLikedSongsDidChangeNotification object:self.favoritesState];
    }
    [self loadTracks];
}

- (void)likedSongsChanged:(NSNotification *)note {
    [self loadTracks];
}

- (void)viewWillAppear:(BOOL)animated {
    [super viewWillAppear:animated];
    if (self.favoritesState) [self loadTracks];
}

- (void)setupTopBar {
    UIButton *back = [UIButton buttonWithType:UIButtonTypeSystem];
    self.backButton = back;
    back.accessibilityLabel = @"返回";
    back.tintColor = [SpotifyTheme textPrimary];
    [back setImage:[UIImage systemImageNamed:@"chevron.left"] forState:UIControlStateNormal];
    [back addTarget:self action:@selector(close) forControlEvents:UIControlEventTouchUpInside];
    [self.view addSubview:back];

    UILabel *title = [[UILabel alloc] init];
    title.text = self.playlist.itemType == SpotifyMediaItemTypeRadio ? @"电台" : @"歌单";
    title.font = [UIFont systemFontOfSize:13 weight:UIFontWeightSemibold];
    title.textColor = [SpotifyTheme textSecondary];
    title.textAlignment = NSTextAlignmentCenter;
    [self.view addSubview:title];

    [back mas_makeConstraints:^(MASConstraintMaker *make) {
        make.left.equalTo(self.view).offset(12);
        make.top.equalTo(self.view.mas_safeAreaLayoutGuideTop).offset(6);
        make.width.height.mas_equalTo(44);
    }];
    [title mas_makeConstraints:^(MASConstraintMaker *make) {
        make.centerX.equalTo(self.view);
        make.centerY.equalTo(back);
    }];
}

- (void)setupHeader {
    UIView *header = [[UIView alloc] init];
    self.playlistHeader = header;
    UIColor *coverColor = self.playlist.colors.lastObject ?: [SpotifyTheme surface];
    header.backgroundColor = [coverColor colorWithAlphaComponent:0.42];

    SpotifyCoverView *cover = [[SpotifyCoverView alloc] init];
    if (self.playlist.itemType == SpotifyMediaItemTypeRadio) [cover configureWithItem:self.playlist thumbnailPixelSize:760];
    else [cover configureWithItem:self.playlist];
    [header addSubview:cover];

    UILabel *name = [[UILabel alloc] init];
    name.text = self.playlist.title;
    name.font = [SpotifyTheme boldTitle:28];
    name.textColor = [SpotifyTheme textPrimary];
    name.numberOfLines = 0;
    [header addSubview:name];

    UILabel *description = [[UILabel alloc] init];
    description.text = self.playlist.subtitle.length ? self.playlist.subtitle : @"歌单";
    description.font = [SpotifyTheme body:14];
    description.textColor = [SpotifyTheme textSecondary];
    description.numberOfLines = 0;
    [header addSubview:description];

    self.playButton = [UIButton buttonWithType:UIButtonTypeSystem];
    self.playButton.backgroundColor = [SpotifyTheme accent];
    self.playButton.tintColor = UIColor.blackColor;
    self.playButton.layer.cornerRadius = 27;
    self.playButton.accessibilityLabel = self.playlist.itemType == SpotifyMediaItemTypeRadio ? @"播放电台" : @"播放歌单";
    [self.playButton setImage:[UIImage systemImageNamed:@"play.fill"] forState:UIControlStateNormal];
    [self.playButton addTarget:self action:@selector(playPlaylist) forControlEvents:UIControlEventTouchUpInside];
    [header addSubview:self.playButton];

    [cover mas_makeConstraints:^(MASConstraintMaker *make) {
        make.top.equalTo(header).offset(12);
        make.centerX.equalTo(header);
        make.width.equalTo(header).multipliedBy(0.56).priorityHigh();
        make.width.lessThanOrEqualTo(@248);
        make.height.equalTo(cover.mas_width);
    }];
    [name mas_makeConstraints:^(MASConstraintMaker *make) {
        make.left.equalTo(header).offset(16);
        make.right.equalTo(header).offset(-16);
        make.top.equalTo(cover.mas_bottom).offset(16);
    }];
    [description mas_makeConstraints:^(MASConstraintMaker *make) {
        make.left.equalTo(name);
        make.right.equalTo(self.playButton.mas_left).offset(-12);
        make.centerY.equalTo(self.playButton);
        make.top.greaterThanOrEqualTo(name.mas_bottom).offset(8);
        make.bottom.lessThanOrEqualTo(header).offset(-12);
    }];
    [self.playButton mas_makeConstraints:^(MASConstraintMaker *make) {
        make.right.equalTo(name);
        make.top.greaterThanOrEqualTo(name.mas_bottom).offset(8);
        make.bottom.equalTo(header).offset(-12);
        make.width.height.mas_equalTo(54);
    }];
}

- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];
    CGFloat width = self.tableView.bounds.size.width;
    if (width <= 0) return;
    CGSize size = [self.playlistHeader systemLayoutSizeFittingSize:CGSizeMake(width, 0)
                                   withHorizontalFittingPriority:UILayoutPriorityRequired
                                         verticalFittingPriority:UILayoutPriorityFittingSizeLevel];
    CGRect frame = CGRectMake(0, 0, width, ceil(size.height));
    if (self.tableView.tableHeaderView != self.playlistHeader || !CGRectEqualToRect(self.playlistHeader.frame, frame)) {
        self.playlistHeader.frame = frame;
        self.tableView.tableHeaderView = self.playlistHeader;
    }
}

- (void)setupTableView {
    self.tableView = [[UITableView alloc] initWithFrame:CGRectZero style:UITableViewStylePlain];
    self.tableView.backgroundColor = [SpotifyTheme background];
    self.tableView.separatorStyle = UITableViewCellSeparatorStyleNone;
    self.tableView.rowHeight = 64;
    self.tableView.contentInsetAdjustmentBehavior = UIScrollViewContentInsetAdjustmentNever;
    self.tableView.dataSource = self;
    self.tableView.delegate = self;
    [self.tableView registerClass:[SpotifyLibraryCell class] forCellReuseIdentifier:@"TrackCell"];
    [self.view addSubview:self.tableView];

    [self.tableView mas_makeConstraints:^(MASConstraintMaker *make) {
        make.left.right.equalTo(self.view);
        make.bottom.equalTo(self.view.mas_safeAreaLayoutGuideBottom);
        make.top.equalTo(self.backButton.mas_bottom).offset(2);
    }];
}

- (void)loadRadioPrograms {
    self.playButton.enabled = NO;
    UILabel *status = [[UILabel alloc] initWithFrame:CGRectMake(0, 0, 0, 48)];
    status.text = @"正在加载节目…";
    status.textColor = [SpotifyTheme textSecondary];
    status.textAlignment = NSTextAlignmentCenter;
    self.tableView.tableFooterView = status;

    __weak typeof(self) weakSelf = self;
    [[SpotifyAPIClient shared] fetchRadioProgramsWithID:self.playlist.identifier limit:50 completion:^(NSArray<SpotifyMediaItem *> *items, NSError *error) {
        typeof(self) self = weakSelf;
        if (!self) return;
        self.tracks = items;
        self.playButton.enabled = items.count > 0;
        if (error) {
            UIButton *retry = [UIButton buttonWithType:UIButtonTypeSystem];
            retry.frame = status.frame;
            retry.tintColor = [SpotifyTheme textPrimary];
            [retry setTitle:@"节目加载失败，点此重试" forState:UIControlStateNormal];
            [retry addTarget:self action:@selector(loadRadioPrograms) forControlEvents:UIControlEventTouchUpInside];
            self.tableView.tableFooterView = retry;
        } else {
            status.text = @"这座电台暂无节目";
            self.tableView.tableFooterView = items.count ? nil : status;
        }
        [self.tableView reloadData];
    }];
}

- (void)loadTracks {
    if (self.playlist.itemType == SpotifyMediaItemTypeRadio) {
        [self loadRadioPrograms];
        return;
    }
    if (self.favoritesState) {
        self.tracks = self.favoritesState.likedSongs;
        self.playButton.enabled = self.tracks.count > 0;
        UILabel *empty = [[UILabel alloc] initWithFrame:CGRectMake(0, 0, 0, 60)];
        empty.text = @"还没有已点赞的歌曲";
        empty.textColor = [SpotifyTheme textSecondary];
        empty.textAlignment = NSTextAlignmentCenter;
        self.tableView.tableFooterView = self.tracks.count ? nil : empty;
        [self.tableView reloadData];
        return;
    }
    self.tracks = [SpotifyMockData newSongItems];
    UILabel *status = [[UILabel alloc] initWithFrame:CGRectMake(0, 0, 0, 40)];
    status.text = self.playlist.identifier.length ? @"正在获取曲目 · 下方为演示歌曲" : @"演示曲目";
    status.textAlignment = NSTextAlignmentCenter;
    status.font = [SpotifyTheme body:12];
    status.textColor = [SpotifyTheme textSecondary];
    self.tableView.tableFooterView = status;
    self.playButton.enabled = self.tracks.count > 0;
    [self.tableView reloadData];
    if (self.playlist.identifier.length == 0) return;
    __weak typeof(self) weakSelf = self;
    [[SpotifyAPIClient shared] fetchPlaylistTracksWithId:self.playlist.identifier limit:100 completion:^(NSArray<SpotifyMediaItem *> *items, NSError *error) {
        if (!weakSelf) return;
        if (items.count == 0) {
            status.text = error ? @"暂时无法获取曲目 · 当前为演示歌曲" : @"歌单暂无曲目 · 当前为演示歌曲";
            return;
        }
        weakSelf.tableView.tableFooterView = nil;
        weakSelf.tracks = items;
        [weakSelf.tableView reloadData];
    }];
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
    return self.tracks.count;
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    SpotifyLibraryCell *cell = [tableView dequeueReusableCellWithIdentifier:@"TrackCell" forIndexPath:indexPath];
    [cell configureWithItem:self.tracks[indexPath.row]];
    return cell;
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    [tableView deselectRowAtIndexPath:indexPath animated:YES];
    [self playTrackAtIndex:indexPath.row];
}

- (void)playPlaylist {
    [self playTrackAtIndex:0];
}

- (void)playTrackAtIndex:(NSInteger)index {
    if (index >= self.tracks.count) return;
    [[NSNotificationCenter defaultCenter] postNotificationName:SpotifyDidSelectMediaItemNotification
                                                        object:nil
                                                      userInfo:@{@"item": self.tracks[index], @"queue": self.tracks,
                                                                 @"index": @(index), @"source": self.playlist.title ?: @"",
                                                                 @"origin": self.playlist.itemType == SpotifyMediaItemTypeRadio ? @"播放自电台" : @"播放自歌单"}];
}

- (void)close {
    [self.navigationController popViewControllerAnimated:YES];
}

@end
