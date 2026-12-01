#import "SpotifyArtistViewController.h"
#import "SpotifyAPIClient.h"
#import "SpotifyPlaybackState.h"
#import "SpotifyCoverView.h"
#import "SpotifyImageLoader.h"
#import "SpotifyNowPlayingViewController.h"
#import "Masonry.h"


static UILabel *Label(NSString *text, CGFloat size, BOOL bold) {
    UILabel *label = [UILabel new];
    label.text = text;
    label.textColor = UIColor.whiteColor;
    label.font = [UIFont systemFontOfSize:size weight:bold ? UIFontWeightBold : UIFontWeightRegular];
    label.numberOfLines = 0;
    return label;
}

static UIButton *Button(NSString *title, NSString *symbol, id target, SEL action) {
    UIButton *button = [UIButton buttonWithType:UIButtonTypeSystem];
    button.tintColor = UIColor.whiteColor;
    button.accessibilityLabel = title;
    if (symbol) [button setImage:[UIImage systemImageNamed:symbol] forState:UIControlStateNormal];
    else [button setTitle:title forState:UIControlStateNormal];
    [button addTarget:target action:action forControlEvents:UIControlEventTouchUpInside];
    return button;
}

typedef NS_ENUM(NSInteger, SpotifyArtistArtworkRank) {
    SpotifyArtistArtworkRankAvatar = 1,
    SpotifyArtistArtworkRankCataloguePhoto,
    SpotifyArtistArtworkRankProfileCover,
};

static UIColor *Green(void) { return [UIColor colorWithRed:0.12 green:0.84 blue:0.37 alpha:1]; }

@interface SpotifyArtistViewController () <UITableViewDelegate,UITableViewDataSource>
@property NSString *artistID, *artistName;
@property SpotifyPlaybackState *state;
@property UITableView *table;
@property UIView *bar, *hero;
@property UILabel *barTitle, *heroName;
@property UIImageView *photo;
@property CAGradientLayer *shade;
@property UIButton *play, *shuffle, *follow, *fresh;
@property UIView *stickyTabs;
@property SpotifyCoverView *freshCover;
@property NSDictionary *profile;
@property NSDictionary *initialArtist;
@property NSMutableDictionary<NSString *, NSNumber *> *requestedArtwork;
@property SpotifyArtistArtworkRank displayedArtworkRank;
@property NSArray<SpotifyMediaItem *> *tracks;
@property NSArray *albums, *similar, *videos, *rows;
@property NSMutableSet *failures;
@property BOOL expanded, catalogue, fullBio, videoTab, moreAlbums, loadingAlbums;
@property NSString *lastTrack;
@property BOOL lastPlaying;
@end

@implementation SpotifyArtistViewController
- (instancetype)initWithArtist:(NSDictionary *)artist state:(SpotifyPlaybackState *)state {
    if ((self = [super init])) {
        _artistID = [artist[@"id"] description];
        _artistName = [artist[@"name"] copy];
        _initialArtist = [artist copy];
        _requestedArtwork = [NSMutableDictionary dictionary];
        _state = state;
        _failures = [NSMutableSet set];
    }
    return self;
}

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = [UIColor colorWithWhite:0.065 alpha:1];
    self.table = [[UITableView alloc] initWithFrame:CGRectZero style:UITableViewStylePlain];
    self.table.contentInsetAdjustmentBehavior = UIScrollViewContentInsetAdjustmentNever;
    self.table.backgroundColor = UIColor.clearColor;
    self.table.separatorStyle = UITableViewCellSeparatorStyleNone;
    self.table.sectionHeaderTopPadding = 0;
    self.table.dataSource = self;
    self.table.delegate = self;
    self.table.estimatedRowHeight = 76;
    [self.view addSubview:self.table];
    [self.table mas_makeConstraints:^(MASConstraintMaker *m) {
        m.top.left.right.equalTo(self.view);
        m.bottom.equalTo(self.view.mas_safeAreaLayoutGuideBottom);
    }];
    [self buildHero];
    [self loadCatalogueArtwork:self.initialArtist];
    self.initialArtist = nil;
    [self buildBar];
    self.stickyTabs = [UIView new];
    self.stickyTabs.backgroundColor = self.view.backgroundColor;
    [self.view insertSubview:self.stickyTabs belowSubview:self.bar];
    [self.stickyTabs mas_makeConstraints:^(MASConstraintMaker *m) {
        m.top.equalTo(self.bar.mas_bottom);
        m.left.right.equalTo(self.view);
        m.height.mas_equalTo(46);
    }];
    [self rebuild];
    for (NSString *part in @[@"资料",@"热门",@"发行",@"相关艺人",@"视频"]) [self loadPart:part];
    [NSNotificationCenter.defaultCenter addObserver:self selector:@selector(playbackChanged) name:SpotifyPlaybackStateDidChangeNotification object:self.state];
}

- (void)viewDidDisappear:(BOOL)animated {
    [super viewDidDisappear:animated];
    if (self.isMovingFromParentViewController && self.onReturn) {
        void (^resume)(void) = self.onReturn;
        self.onReturn = nil;
        dispatch_async(dispatch_get_main_queue(),resume);
    }
}

- (void)buildHero {
    self.hero = [UIView new];
    self.photo = [UIImageView new];
    self.photo.backgroundColor = [UIColor colorWithRed:0.09 green:0.16 blue:0.16 alpha:1];
    self.photo.contentMode = UIViewContentModeScaleAspectFill;
    self.photo.clipsToBounds = YES;
    [self.hero addSubview:self.photo];
    [self.photo mas_makeConstraints:^(MASConstraintMaker *m){
        m.top.left.right.equalTo(self.hero);
        m.height.equalTo(self.hero.mas_width).multipliedBy(0.75);
    }];
    self.shade = [CAGradientLayer layer];
    self.shade.colors = @[(id)UIColor.clearColor.CGColor,(id)[UIColor colorWithWhite:0 alpha:0.65].CGColor];
    [self.photo.layer addSublayer:self.shade];
    self.heroName = Label(self.artistName,44,YES);
    [self.hero addSubview:self.heroName];
    [self.heroName mas_makeConstraints:^(MASConstraintMaker *m){
        m.left.equalTo(self.hero).offset(18); m.right.equalTo(self.hero).offset(-18);
        m.bottom.equalTo(self.photo).offset(-16);
    }];
    self.follow = Button(@"关注",nil,self,@selector(toggleFollow));
    self.follow.layer.cornerRadius = 17;
    self.follow.layer.borderWidth = 1;
    self.follow.layer.borderColor = UIColor.grayColor.CGColor;
    self.shuffle = Button(@"随机播放",@"shuffle",self,@selector(changeShuffle));
    self.play = Button(@"播放",@"play.fill",self,@selector(playArtist));
    self.play.backgroundColor = Green();
    self.play.tintColor = UIColor.blackColor;
    self.play.layer.cornerRadius = 27;
    for (UIView *view in @[self.follow,self.shuffle,self.play]) [self.hero addSubview:view];
    [self.play mas_makeConstraints:^(MASConstraintMaker *m){
        m.top.equalTo(self.photo.mas_bottom).offset(14); m.right.equalTo(self.hero).offset(-18); m.size.mas_equalTo(CGSizeMake(54,54));
    }];
    [self.shuffle mas_makeConstraints:^(MASConstraintMaker *m){
        m.right.equalTo(self.play.mas_left).offset(-8); m.centerY.equalTo(self.play); m.size.mas_equalTo(CGSizeMake(44,44));
    }];
    [self.follow mas_makeConstraints:^(MASConstraintMaker *m){
        m.left.equalTo(self.hero).offset(18); m.centerY.equalTo(self.play); m.size.mas_equalTo(CGSizeMake(82,34));
    }];
    self.fresh = Button(@"聆听全新曲目  ›",nil,self,@selector(openNewest));
    self.fresh.backgroundColor = [UIColor colorWithWhite:0.17 alpha:1];
    self.fresh.layer.cornerRadius = 6;
    self.freshCover = [SpotifyCoverView new];
    self.freshCover.userInteractionEnabled = NO;
    self.freshCover.layer.cornerRadius = 4;
    [self.fresh addSubview:self.freshCover];
    [self.freshCover mas_makeConstraints:^(MASConstraintMaker *m) {
        m.left.equalTo(self.fresh).offset(9);
        m.centerY.equalTo(self.fresh);
        m.size.mas_equalTo(CGSizeMake(28,28));
    }];
    [self.hero addSubview:self.fresh];
    [self.fresh mas_makeConstraints:^(MASConstraintMaker *m){
        m.top.equalTo(self.play.mas_bottom).offset(12); m.left.right.equalTo(self.hero).inset(18); m.height.mas_equalTo(44);
    }];
}

- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];
    CGFloat width = self.table.bounds.size.width;
    if (!width) return;
    CGFloat height = round(width * 0.75) + (self.albums.count ? 139 : 84);
    if (self.hero.frame.size.height != height || self.hero.frame.size.width != width) {
        self.hero.frame = CGRectMake(0,0,width,height);
        self.table.tableHeaderView = self.hero;
        [self.hero layoutIfNeeded];
    }
    self.shade.frame = self.photo.bounds;
    [self scrollViewDidScroll:self.table];
}

- (void)buildBar {
    self.bar = [UIView new];
    [self.view addSubview:self.bar];
    [self.bar mas_makeConstraints:^(MASConstraintMaker *m){
        m.left.top.right.equalTo(self.view); m.bottom.equalTo(self.view.mas_safeAreaLayoutGuideTop).offset(46);
    }];
    UIButton *back = Button(@"返回",@"arrow.left",self,@selector(back));
    UIButton *more = Button(@"更多",@"ellipsis",self,@selector(artistMenu));
    for (UIButton *button in @[back,more]) {
        button.backgroundColor = [UIColor colorWithWhite:0 alpha:0.38];
        button.layer.cornerRadius = 20;
        [self.bar addSubview:button];
        [button mas_makeConstraints:^(MASConstraintMaker *m){
            m.bottom.equalTo(self.bar).offset(-3); m.size.mas_equalTo(CGSizeMake(40,40));
            if (button == back) m.left.equalTo(self.bar).offset(16);
            else m.right.equalTo(self.bar).offset(-16);
        }];
    }
    self.barTitle = Label(self.artistName,18,YES);
    self.barTitle.numberOfLines = 1;
    self.barTitle.textAlignment = NSTextAlignmentCenter;
    [self.bar addSubview:self.barTitle];
    [self.barTitle mas_makeConstraints:^(MASConstraintMaker *m){
        m.centerY.equalTo(back); m.left.equalTo(back.mas_right).offset(8); m.right.equalTo(more.mas_left).offset(-8);
    }];
    self.barTitle.alpha = 0;
}
- (void)back { [self.navigationController popViewControllerAnimated:YES]; }

- (void)scrollViewDidScroll:(UIScrollView *)scrollView {
    CGFloat offset = scrollView.contentOffset.y;
    CGFloat alpha = MIN(1,MAX(0,(offset - self.table.bounds.size.width * 0.75 + self.bar.bounds.size.height + 50)/50));
    self.bar.backgroundColor = [UIColor colorWithWhite:0.14 alpha:alpha];
    self.barTitle.alpha = alpha;
    CGFloat distance = offset + self.bar.bounds.size.height - self.hero.bounds.size.height;
    self.stickyTabs.hidden = distance < 0;
    [self.table headerViewForSection:0].accessibilityElementsHidden = !self.stickyTabs.hidden;
}

- (void)loadPart:(NSString *)part {
    NSDictionary *paths = @{@"资料":@"/artist/detail",@"热门":@"/artists",@"发行":@"/artist/album",@"相关艺人":@"/simi/artist",@"视频":@"/artist/mv"};
    NSMutableDictionary *query = [@{@"id":self.artistID} mutableCopy];
    if ([part isEqual:@"发行"]) {
        if (self.loadingAlbums) return;
        self.loadingAlbums = YES;
        query[@"limit"] = @50; query[@"offset"] = @(self.albums.count);
    }
    [[SpotifyAPIClient shared] artistRequest:paths[part] query:query completion:^(NSDictionary *json,NSError *error){
        if ([part isEqual:@"发行"]) self.loadingAlbums = NO;
        if (error) [self.failures addObject:part];
        else {
            [self.failures removeObject:part];
            if ([part isEqual:@"资料"]) {
                self.profile = json[@"data"][@"artist"];
                [self loadArtworkURL:self.profile[@"cover"] rank:SpotifyArtistArtworkRankProfileCover];
                [self loadArtworkURL:self.profile[@"avatar"] rank:SpotifyArtistArtworkRankAvatar];
            } else if ([part isEqual:@"热门"]) {
                [self loadCatalogueArtwork:json[@"artist"]];
                NSArray *songs = [[SpotifyAPIClient shared] songsFromResponse:json[@"hotSongs"]];
                self.tracks = [songs subarrayWithRange:NSMakeRange(0,MIN(songs.count,10))];
            } else if ([part isEqual:@"发行"]) {
                NSArray *page = json[@"hotAlbums"];
                self.albums = [(self.albums ?: @[]) arrayByAddingObjectsFromArray:page ?: @[]];
                self.moreAlbums = page.count && [json[@"more"] boolValue];
            } else if ([part isEqual:@"相关艺人"]) self.similar = json[@"artists"];
            else self.videos = json[@"mvs"];
        }
        [self rebuild];
    }];
}

- (void)loadCatalogueArtwork:(NSDictionary *)artist {
    if (![artist isKindOfClass:NSDictionary.class] || ![[artist[@"id"] description] isEqualToString:self.artistID]) return;
    [self loadArtworkURL:artist[@"picUrl"] rank:SpotifyArtistArtworkRankCataloguePhoto];
    [self loadArtworkURL:artist[@"img1v1Url"] rank:SpotifyArtistArtworkRankAvatar];
}

- (void)loadArtworkURL:(NSString *)url rank:(SpotifyArtistArtworkRank)rank {
    if (![url isKindOfClass:NSString.class] || !url.length || rank <= self.displayedArtworkRank) return;
    NSURLComponents *components = [NSURLComponents componentsWithString:url];
    if ([components.scheme.lowercaseString isEqualToString:@"http"]) components.scheme = @"https";
    if (![components.scheme.lowercaseString isEqualToString:@"https"] || !components.host.length) return;
    NSString *original = components.URL.absoluteString;
    if (!original || self.requestedArtwork[original].integerValue >= rank) return;
    self.requestedArtwork[original] = @(rank);

    [self loadArtworkFromComponents:components rank:rank];
    // Both provider hosts can serve the same artwork key. Give the primary a head start.
    NSDictionary *mirrorHosts = @{@"p1.music.126.net":@"p2.music.126.net", @"p2.music.126.net":@"p1.music.126.net"};
    NSString *mirrorHost = mirrorHosts[components.host.lowercaseString];
    if (!mirrorHost) return;
    NSURLComponents *backup = [components copy];
    backup.host = mirrorHost;
    NSString *backupURL = backup.URL.absoluteString;
    if (!backupURL) return;
    __weak typeof(self) weakSelf = self;
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(1.5 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        typeof(self) self = weakSelf;
        if (!self || rank <= self.displayedArtworkRank || self.requestedArtwork[backupURL].integerValue >= rank) return;
        self.requestedArtwork[backupURL] = @(rank);
        [self loadArtworkFromComponents:backup rank:rank];
    });
}

- (void)loadArtworkFromComponents:(NSURLComponents *)components rank:(SpotifyArtistArtworkRank)rank {
    NSString *original = components.URL.absoluteString;
    NSURLComponents *resized = [components copy];
    NSString *host = components.host.lowercaseString;
    if (!components.percentEncodedQuery && ([host isEqualToString:@"p1.music.126.net"] || [host isEqualToString:@"p2.music.126.net"])) {
        NSString *size = rank == SpotifyArtistArtworkRankAvatar ? @"512y512" : @"960y720";
        resized.queryItems = @[[NSURLQueryItem queryItemWithName:@"param" value:size]];
    }
    NSString *preview = resized.URL.absoluteString ?: original;
    __weak typeof(self) weakSelf = self;
    void (^display)(UIImage *) = ^(UIImage *image) {
        typeof(self) self = weakSelf;
        if (!self || !image || rank <= self.displayedArtworkRank) return;
        self.displayedArtworkRank = rank;
        self.photo.image = image;
        [self.table reloadData];
    };
    [[SpotifyImageLoader shared] loadImageWithURL:preview completion:^(UIImage *image) {
        if (image) {
            display(image);
        } else if (weakSelf && rank > weakSelf.displayedArtworkRank && ![preview isEqualToString:original]) {
            [[SpotifyImageLoader shared] loadImageWithURL:original completion:display];
        }
    }];
}

- (NSDictionary *)newest {
    NSDictionary *latest = nil;
    for (NSDictionary *album in self.albums)
        if ([album[@"publishTime"] longLongValue] > [latest[@"publishTime"] longLongValue]) latest = album;
    return latest;
}
- (void)openNewest { if (self.newest) [self openAlbum:self.newest]; }

- (void)rebuild {
    NSMutableArray *rows = [NSMutableArray array];
    if (self.videoTab) {
        for (NSDictionary *video in self.videos) [rows addObject:@[@"video",video]];
    } else {
        if (self.tracks.count) {
            [rows addObject:@[@"title",@"热门"]];
            NSUInteger count = self.expanded ? self.tracks.count : MIN(5,self.tracks.count);
            for (NSUInteger i=0;i<count;i++) [rows addObject:@[@"song",@(i)]];
            if (self.tracks.count > 5) [rows addObject:@[@"expand",self.expanded ? @"收起" : @"显示更多"]];
        }
        if (self.albums.count) {
            [rows addObject:@[@"title",self.catalogue ? @"唱片目录" : @"热门新歌"]];
            NSUInteger count = self.catalogue ? self.albums.count : MIN(self.albums.count,4);
            for (NSUInteger i=0;i<count;i++) [rows addObject:@[@"album",self.albums[i]]];
            if (!self.catalogue && (self.moreAlbums || count < self.albums.count)) [rows addObject:@[@"catalogue",@"查看唱片目录"]];
            if (self.catalogue && self.moreAlbums) [rows addObject:@[@"more",@"加载更多发行作品"]];
        }
        if ([self.profile[@"briefDesc"] isKindOfClass:NSString.class] && [self.profile[@"briefDesc"] length]) {
            [rows addObject:@[@"title",@"关于"]]; [rows addObject:@[@"bio",self.profile[@"briefDesc"]]];
        }
        if (self.similar.count) { [rows addObject:@[@"title",@"粉丝也喜欢"]]; [rows addObject:@[@"similar",self.similar]]; }
    }
    for (NSString *part in [self.failures.allObjects sortedArrayUsingSelector:@selector(compare:)])
        [rows addObject:@[@"retry",part]];
    self.rows = rows;
    NSDictionary *newest = self.newest;
    self.fresh.hidden = newest == nil;
    if (newest) {
        SpotifyMediaItem *item = [SpotifyMediaItem itemWithTitle:newest[@"name"] subtitle:@"" symbol:@"music.note" colors:@[UIColor.darkGrayColor]];
        item.coverURL = newest[@"picUrl"];
        [self.freshCover configureWithItem:item];
    }
    [self configureTabsInView:self.stickyTabs];
    [self.view setNeedsLayout];
    [self.table reloadData];
    [self playbackChanged];
}

- (NSString *)followKey { return [NSString stringWithFormat:@"SpotifyFollow.%@.%@",self.state.accountKey,self.artistID]; }
- (NSString *)followTitle { return [NSUserDefaults.standardUserDefaults boolForKey:self.followKey] ? @"已关注" : @"关注"; }
- (void)toggleFollow {
    [NSUserDefaults.standardUserDefaults setBool:![NSUserDefaults.standardUserDefaults boolForKey:self.followKey] forKey:self.followKey];
    [self rebuild];
}
- (BOOL)ownsQueue { return [self.state.sourceArtistID isEqual:self.artistID]; }
- (void)playArtist {
    if (self.ownsQueue) [self.state togglePlaying];
    else if (self.tracks.count) [self startSongs:self.tracks index:0 source:self.artistName];
}
- (void)changeShuffle { [self.state toggleShuffle]; }
- (void)startSongs:(NSArray *)songs index:(NSInteger)index source:(NSString *)source {
    [NSNotificationCenter.defaultCenter postNotificationName:SpotifyDidSelectMediaItemNotification object:self userInfo:@{@"item":songs[index],@"queue":songs,@"index":@(index),@"source":source,@"origin":@"播放自艺人",@"artistID":self.artistID}];
    [self playbackChanged];
}
- (void)playbackChanged {
    BOOL playing = self.state.isPlaying;
    [self.play setImage:[UIImage systemImageNamed:self.ownsQueue && playing ? @"pause.fill" : @"play.fill"] forState:0];
    self.play.accessibilityLabel = self.ownsQueue && playing ? @"暂停" : @"播放";
    self.play.enabled = self.tracks.count || self.ownsQueue;
    self.shuffle.enabled = self.state.item != nil;
    self.shuffle.tintColor = self.state.shuffled ? Green() : UIColor.lightGrayColor;
    [self.follow setTitle:self.followTitle forState:0];
    NSString *track = self.state.item.identifier ?: @"";
    if ([track isEqual:self.lastTrack] && playing == self.lastPlaying) return;
    self.lastTrack = track; self.lastPlaying = playing;
    for (NSIndexPath *path in self.table.indexPathsForVisibleRows) {
        if (path.row < self.rows.count && [self.rows[path.row][0] isEqual:@"song"])
            [self.table reloadRowsAtIndexPaths:@[path] withRowAnimation:UITableViewRowAnimationNone];
    }
}
- (void)artistMenu {
    UIAlertController *menu = [UIAlertController alertControllerWithTitle:self.artistName message:nil preferredStyle:UIAlertControllerStyleActionSheet];
    [menu addAction:[UIAlertAction actionWithTitle:self.followTitle style:UIAlertActionStyleDefault handler:^(UIAlertAction *a){ [self toggleFollow]; }]];
    [menu addAction:[UIAlertAction actionWithTitle:@"取消" style:UIAlertActionStyleCancel handler:nil]];
    [self presentViewController:menu animated:YES completion:nil];
}

- (NSInteger)tableView:(UITableView *)table numberOfRowsInSection:(NSInteger)section { return self.rows.count; }
- (CGFloat)tableView:(UITableView *)table heightForHeaderInSection:(NSInteger)section { return 46; }
- (UIView *)tableView:(UITableView *)table viewForHeaderInSection:(NSInteger)section {
    UITableViewHeaderFooterView *header = [UITableViewHeaderFooterView new];
    [self configureTabsInView:header.contentView];
    return header;
}

- (void)configureTabsInView:(UIView *)view {
    for (UIView *subview in view.subviews.copy) [subview removeFromSuperview];
    view.backgroundColor = self.view.backgroundColor;
    UIStackView *stack = [UIStackView new];
    stack.spacing = 16;
    [view addSubview:stack];
    [stack mas_makeConstraints:^(MASConstraintMaker *m) { m.left.equalTo(view).offset(18); m.top.bottom.equalTo(view); }];
    NSArray *labels = self.videos.count ? @[@"音乐",@"视频"] : @[@"音乐"];
    for (NSString *text in labels) {
        BOOL selected = [text isEqual:self.videoTab ? @"视频" : @"音乐"];
        UIButton *button = [UIButton buttonWithType:UIButtonTypeCustom];
        [button setTitle:text forState:UIControlStateNormal];
        [button setTitleColor:selected ? UIColor.whiteColor : UIColor.lightGrayColor forState:UIControlStateNormal];
        button.titleLabel.font = [UIFont systemFontOfSize:17 weight:selected ? UIFontWeightBold : UIFontWeightRegular];
        if (selected) button.accessibilityTraits |= UIAccessibilityTraitSelected;
        [button addTarget:self action:@selector(tabTapped:) forControlEvents:UIControlEventTouchUpInside];
        [button.widthAnchor constraintEqualToConstant:52].active = YES;
        [stack addArrangedSubview:button];
        if (selected) {
            UIView *line = [UIView new]; line.backgroundColor = Green();
            line.userInteractionEnabled = NO;
            [button addSubview:line];
            [line mas_makeConstraints:^(MASConstraintMaker *m) { m.left.right.bottom.equalTo(button); m.height.mas_equalTo(2); }];
        }
    }
}
- (void)tabTapped:(UIButton *)sender {
    self.videoTab = [sender.currentTitle isEqual:@"视频"];
    [self rebuild];
    if (self.table.contentOffset.y > self.hero.bounds.size.height - self.bar.bounds.size.height)
        [self.table setContentOffset:CGPointMake(0,MAX(0,self.hero.bounds.size.height-self.bar.bounds.size.height)) animated:NO];
}

- (UITableViewCell *)tableView:(UITableView *)table cellForRowAtIndexPath:(NSIndexPath *)path {
    NSArray *row = self.rows[path.row];
    NSString *kind = row.firstObject;
    UITableViewCell *cell = [table dequeueReusableCellWithIdentifier:kind];
    if (!cell) cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:kind];
    for (UIView *view in cell.contentView.subviews.copy) if (view.tag == 401) [view removeFromSuperview];
    cell.backgroundColor = UIColor.clearColor;
    cell.accessoryView = nil;
    cell.selectionStyle = UITableViewCellSelectionStyleNone;
    if ([kind isEqual:@"similar"] || [kind isEqual:@"bio"]) {
        UIView *view = [kind isEqual:@"similar"] ? [self relatedStrip] : [self biography];
        view.tag = 401; [cell.contentView addSubview:view];
        [view mas_makeConstraints:^(MASConstraintMaker *m){ m.edges.equalTo(cell.contentView).insets(UIEdgeInsetsMake(6,18,14,18)); }];
        return cell;
    }
    BOOL track = [kind isEqual:@"song"];
    BOOL album = [kind isEqual:@"album"], video = [kind isEqual:@"video"];
    UIListContentConfiguration *config = [UIListContentConfiguration subtitleCellConfiguration];
    config.textProperties.color = UIColor.whiteColor;
    config.secondaryTextProperties.color = UIColor.lightGrayColor;
    if (track || album || video) {
        NSInteger index = track ? [row[1] integerValue] : 0;
        SpotifyMediaItem *item = track ? self.tracks[index] : nil;
        NSDictionary *record = track ? nil : row[1];
        NSString *url = track ? item.coverURL : record[video ? @"imgurl" : @"picUrl"];
        CGFloat size = track ? 54 : 86;
        UIView *wrapper = [UIView new]; wrapper.tag = 401;
        [cell.contentView addSubview:wrapper];
        [wrapper mas_makeConstraints:^(MASConstraintMaker *m){ m.edges.equalTo(cell.contentView).insets(UIEdgeInsetsMake(8,18,8,8)); }];
        SpotifyCoverView *cover = [SpotifyCoverView new]; [wrapper addSubview:cover];
        if (!item) {
            item = [SpotifyMediaItem itemWithTitle:record[@"name"] ?: @"" subtitle:@"" symbol:@"music.note" colors:@[UIColor.darkGrayColor, UIColor.blackColor]];
            item.coverURL = url;
        }
        [cover configureWithItem:item];
        [cover mas_makeConstraints:^(MASConstraintMaker *m){ m.left.equalTo(wrapper).offset(track ? 30 : 0); m.top.bottom.equalTo(wrapper); m.size.mas_equalTo(CGSizeMake(size,size)); }];
        if (track) {
            UILabel *rank = Label([@(index+1) stringValue],14,NO);
            [wrapper addSubview:rank]; [rank mas_makeConstraints:^(MASConstraintMaker *m){ m.left.centerY.equalTo(wrapper); }];
        }
        BOOL current = track && [item.identifier isEqual:self.state.item.identifier];
        UILabel *name = Label(current && self.state.isPlaying ? [@"▮▮▮  " stringByAppendingString:item.title] : item.title,17,NO);
        name.numberOfLines = 2;
        if (current) name.textColor = Green();
        UIStackView *labels = [[UIStackView alloc] initWithArrangedSubviews:@[name]];
        labels.axis = UILayoutConstraintAxisVertical; labels.spacing = 4;
        if (album) {
            NSMutableArray *parts = [NSMutableArray array];
            NSString *type = record[@"type"];
            NSDictionary *typeNames = @{@"Single":@"单曲", @"Album":@"专辑", @"EP":@"EP"};
            if ([type isKindOfClass:NSString.class] && type.length) [parts addObject:typeNames[type] ?: type];
            if ([record[@"publishTime"] longLongValue] > 0) {
                NSDate *date = [NSDate dateWithTimeIntervalSince1970:[record[@"publishTime"] doubleValue]/1000];
                [parts addObject:@([[NSCalendar currentCalendar] component:NSCalendarUnitYear fromDate:date]).stringValue];
            }
            UILabel *sub = Label([parts componentsJoinedByString:@" · "],14,NO); sub.textColor = UIColor.lightGrayColor;
            [labels addArrangedSubview:sub];
        }
        [wrapper addSubview:labels]; [labels mas_makeConstraints:^(MASConstraintMaker *m){ m.left.equalTo(cover.mas_right).offset(12); m.right.centerY.equalTo(wrapper); }];
        if (track) {
            UIButton *more = Button(@"歌曲操作",@"ellipsis",self,@selector(trackMenu:)); more.tag = index;
            more.frame = CGRectMake(0,0,42,44); cell.accessoryView = more;
        }
        return cell;
    }
    config.text = [kind isEqual:@"retry"] ? [NSString stringWithFormat:@"%@加载失败 · 点此重试",row[1]] : row[1];
    config.textProperties.font = [UIFont systemFontOfSize:[kind isEqual:@"title"] ? 23 : 15 weight:[kind isEqual:@"title"] ? UIFontWeightBold : UIFontWeightRegular];
    cell.contentConfiguration = config;
    return cell;
}
- (UIView *)biography {
    UIStackView *card = [UIStackView new]; card.axis = UILayoutConstraintAxisVertical; card.spacing = 12;
    card.layoutMargins = UIEdgeInsetsMake(16,16,16,16); card.layoutMarginsRelativeArrangement = YES;
    card.backgroundColor = [UIColor colorWithWhite:0.15 alpha:1]; card.layer.cornerRadius = 14;
    if (self.photo.image) {
        UIImageView *image = [[UIImageView alloc] initWithImage:self.photo.image];
        image.contentMode = UIViewContentModeScaleAspectFill; image.clipsToBounds = YES;
        [card addArrangedSubview:image]; [image.heightAnchor constraintEqualToAnchor:image.widthAnchor multiplier:0.64].active = YES;
    }
    UIStackView *line = [[UIStackView alloc] initWithArrangedSubviews:@[Label(self.artistName,21,YES),Button(self.followTitle,nil,self,@selector(toggleFollow))]];
    [card addArrangedSubview:line];
    UILabel *desc = Label(self.profile[@"briefDesc"],15,NO);
    desc.textColor = UIColor.lightGrayColor; desc.numberOfLines = self.fullBio ? 0 : 3;
    [card addArrangedSubview:desc];
    [card addArrangedSubview:Button(self.fullBio ? @"收起" : @"查看更多",nil,self,@selector(toggleBio))];
    return card;
}
- (void)toggleBio { self.fullBio = !self.fullBio; [self rebuild]; }
- (UIView *)relatedStrip {
    UIScrollView *scroll = [UIScrollView new]; scroll.showsHorizontalScrollIndicator = NO;
    [scroll.heightAnchor constraintEqualToConstant:150].active = YES;
    UIStackView *stack = [UIStackView new]; stack.spacing = 14;
    [scroll addSubview:stack]; [stack mas_makeConstraints:^(MASConstraintMaker *m){ m.edges.equalTo(scroll); }];
    // Limit the inline carousel so its requests do not delay the hero and visible tracks.
    NSArray *people = [self.similar subarrayWithRange:NSMakeRange(0,MIN(8,self.similar.count))];
    for (NSDictionary *person in people) {
        UIButton *tile = [UIButton buttonWithType:UIButtonTypeCustom];
        tile.accessibilityLabel = person[@"name"]; [stack addArrangedSubview:tile];
        [tile.widthAnchor constraintEqualToConstant:112].active = YES;
        [tile.heightAnchor constraintEqualToConstant:148].active = YES;
        UIImageView *portrait = [UIImageView new]; portrait.layer.cornerRadius = 56; portrait.clipsToBounds = YES;
        portrait.backgroundColor = UIColor.darkGrayColor; portrait.contentMode = UIViewContentModeScaleAspectFill;
        [tile addSubview:portrait]; [portrait mas_makeConstraints:^(MASConstraintMaker *m){ m.left.right.top.equalTo(tile); m.height.mas_equalTo(112); }];
        [[SpotifyImageLoader shared] loadImageWithURL:person[@"img1v1Url"] completion:^(UIImage *image){ portrait.image = image; }];
        UILabel *name = Label(person[@"name"],14,YES); name.numberOfLines = 1; name.textAlignment = NSTextAlignmentCenter;
        [tile addSubview:name]; [name mas_makeConstraints:^(MASConstraintMaker *m){ m.left.right.bottom.equalTo(tile); }];
        __weak typeof(self) weakSelf = self;
        [tile addAction:[UIAction actionWithHandler:^(UIAction *a){
            SpotifyArtistViewController *next = [[SpotifyArtistViewController alloc] initWithArtist:person state:weakSelf.state];
            [weakSelf.navigationController pushViewController:next animated:YES];
        }] forControlEvents:UIControlEventTouchUpInside];
    }
    return scroll;
}

- (void)tableView:(UITableView *)table didSelectRowAtIndexPath:(NSIndexPath *)path {
    NSArray *row = self.rows[path.row]; NSString *kind = row.firstObject;
    if ([kind isEqual:@"song"]) [self startSongs:self.tracks index:[row[1] integerValue] source:self.artistName];
    else if ([kind isEqual:@"expand"]) { self.expanded = !self.expanded; [self rebuild]; }
    else if ([kind isEqual:@"catalogue"]) { self.catalogue = YES; [self rebuild]; }
    else if ([kind isEqual:@"more"]) [self loadPart:@"发行"];
    else if ([kind isEqual:@"album"]) [self openAlbum:row[1]];
    else if ([kind isEqual:@"video"]) [self openVideo:row[1]];
    else if ([kind isEqual:@"retry"]) [self loadPart:row[1]];
}
- (void)trackMenu:(UIButton *)sender {
    NSInteger index = sender.tag;
    UIAlertController *sheet = [UIAlertController alertControllerWithTitle:self.tracks[index].title message:nil preferredStyle:UIAlertControllerStyleActionSheet];
    [sheet addAction:[UIAlertAction actionWithTitle:@"播放此曲" style:UIAlertActionStyleDefault handler:^(UIAlertAction *a){ [self startSongs:self.tracks index:index source:self.artistName]; }]];
    [sheet addAction:[UIAlertAction actionWithTitle:@"取消" style:UIAlertActionStyleCancel handler:nil]];
    [self presentViewController:sheet animated:YES completion:nil];
}
- (void)openAlbum:(NSDictionary *)album {
    [[SpotifyAPIClient shared] artistRequest:@"/album" query:@{@"id":album[@"id"]} completion:^(NSDictionary *json,NSError *error){
        if (!self.view.window || self.presentedViewController || self.navigationController.topViewController != self) return;
        NSArray *songs = [[SpotifyAPIClient shared] songsFromResponse:json[@"songs"]];
        UIAlertController *sheet = [UIAlertController alertControllerWithTitle:album[@"name"] message:songs.count ? nil : @"暂时没有可用曲目" preferredStyle:UIAlertControllerStyleActionSheet];
        [songs enumerateObjectsUsingBlock:^(SpotifyMediaItem *song,NSUInteger index,BOOL *stop){
            [sheet addAction:[UIAlertAction actionWithTitle:song.title style:UIAlertActionStyleDefault handler:^(UIAlertAction *a){ [self startSongs:songs index:index source:album[@"name"]]; }]];
        }];
        [sheet addAction:[UIAlertAction actionWithTitle:@"关闭" style:UIAlertActionStyleCancel handler:nil]];
        [self presentViewController:sheet animated:YES completion:nil];
    }];
}
- (void)openVideo:(NSDictionary *)video {
    // Open the provider's public MV page without creating a second in-app playback engine.
    NSURLComponents *link = [NSURLComponents componentsWithString:@"https://music.163.com/mv"];
    link.queryItems = @[[NSURLQueryItem queryItemWithName:@"id" value:[video[@"id"] description]]];
    [UIApplication.sharedApplication openURL:link.URL options:@{} completionHandler:nil];
}
@end
