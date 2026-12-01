#import "SpotifyHomeViewController.h"
#import "SpotifyTheme.h"
#import "SpotifyNowPlayingViewController.h"
#import "SpotifyMockData.h"
#import "SpotifyMediaCardCell.h"
#import "SpotifyRadioCell.h"
#import "SpotifyShortcutCell.h"
#import "SpotifySectionHeaderView.h"
#import "Masonry.h"
#import "SpotifyAPIClient.h"
#import "SpotifyReleaseCardCell.h"
#import "SpotifyHomeTrackCell.h"
#import "SpotifyPodcastCells.h"

typedef NS_ENUM(NSInteger, SpotifyHomeFilter) {
    SpotifyHomeFilterAll,
    SpotifyHomeFilterMusic,
    SpotifyHomeFilterFollowing,
    SpotifyHomeFilterPodcasts,
    SpotifyHomeFilterPodcastFollowing,
    SpotifyHomeFilterPlaylists,
    SpotifyHomeFilterNewSongs
};

static const NSInteger SpotifyHomeListeningSection = 4;

@interface SpotifyHomeViewController () <UICollectionViewDataSource, UICollectionViewDelegate>
@property (nonatomic, strong) UICollectionView *collectionView;
@property (nonatomic, strong) NSArray<NSArray<SpotifyMediaItem *> *> *sections;
@property (nonatomic, strong) NSArray<NSString *> *sectionTitles;
@property (nonatomic, copy) NSArray<SpotifyMediaItem *> *shortcutPlaylists;
@property (nonatomic, copy) NSArray<SpotifyMediaItem *> *shortcutArtists;
@property (nonatomic, strong) UIScrollView *filterScrollView;
@property (nonatomic, strong) UIStackView *musicChips;
@property (nonatomic, strong) UIStackView *podcastChips;
@property (nonatomic, copy) NSArray<NSDictionary<NSString *, NSString *> *> *episodes;
@property (nonatomic, copy) NSArray<UIButton *> *filterButtons;
@property (nonatomic) SpotifyHomeFilter selectedFilter;
@property (nonatomic, copy) NSArray<NSDictionary<NSString *, id> *> *releases;
@property (nonatomic, strong) NSArray<NSNumber *> *visibleSections;
@end

@implementation SpotifyHomeViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = [SpotifyTheme background];
    self.episodes = @[
        @{@"preview": @"podcast_interview", @"title": @"EP51：難做既野都係要做",
          @"subtitle": @"格物電台 · 4月28日", @"duration": @"1:17:28"},
        @{@"preview": @"podcast_lecture", @"title": @"從文字看文化",
          @"subtitle": @"人文講堂 · 4月21日", @"duration": @"27:46"}
    ];
    [self setupHeader];
    [self setupCollectionView];
    [self loadReleases];
    [self loadData];
}

- (void)setupHeader {
    UIImageView *avatar = [[UIImageView alloc] initWithImage:[UIImage imageNamed:@"cover_mood"]];
    avatar.contentMode = UIViewContentModeScaleAspectFill;
    avatar.layer.cornerRadius = 18;
    avatar.clipsToBounds = YES;
    avatar.tintColor = [SpotifyTheme textPrimary];
    UIButton *accountButton = [UIButton buttonWithType:UIButtonTypeCustom];
    accountButton.accessibilityLabel = @"打开账号菜单";
    [accountButton addTarget:self action:@selector(avatarTapped) forControlEvents:UIControlEventTouchUpInside];
    [self.view addSubview:accountButton];
    [accountButton addSubview:avatar];

    [accountButton mas_makeConstraints:^(MASConstraintMaker *make) {
        make.left.equalTo(self.view).offset(12);
        make.top.equalTo(self.view.mas_safeAreaLayoutGuideTop).offset(4);
        make.width.height.mas_equalTo(44);
    }];
    [avatar mas_makeConstraints:^(MASConstraintMaker *make) {
        make.center.equalTo(accountButton);
        make.width.height.mas_equalTo(36);
    }];
    [self setupFiltersBesideAvatar:avatar];
}

- (void)setupFiltersBesideAvatar:(UIView *)avatar {
    self.filterScrollView = [[UIScrollView alloc] init];
    self.filterScrollView.showsHorizontalScrollIndicator = NO;
    self.filterScrollView.contentInsetAdjustmentBehavior = UIScrollViewContentInsetAdjustmentNever;
    [self.view addSubview:self.filterScrollView];
    [self.filterScrollView mas_makeConstraints:^(MASConstraintMaker *make) {
        make.left.equalTo(avatar.mas_right).offset(12);
        make.right.equalTo(self.view.mas_safeAreaLayoutGuideRight);
        make.centerY.equalTo(avatar);
        make.height.mas_equalTo(44);
    }];

    NSArray<NSString *> *titles = @[@"全部", @"音乐", @"关注中", @"播客", @"关注中", @"歌单", @"新歌"];
    NSMutableArray<UIButton *> *buttons = [NSMutableArray arrayWithCapacity:titles.count];
    [titles enumerateObjectsUsingBlock:^(NSString *title, NSUInteger index, BOOL *stop) {
        UIButton *chip = [UIButton buttonWithType:UIButtonTypeSystem];
        chip.tag = index;
        [chip setTitle:title forState:UIControlStateNormal];
        chip.titleLabel.font = [UIFont systemFontOfSize:15 weight:UIFontWeightMedium];
        chip.contentEdgeInsets = UIEdgeInsetsMake(0, 17, 0, 17);
        chip.layer.cornerRadius = 18;
        chip.layer.masksToBounds = YES;
        [chip addTarget:self action:@selector(chipTapped:) forControlEvents:UIControlEventTouchUpInside];
        [buttons addObject:chip];
    }];
    self.filterButtons = buttons;

    self.musicChips = [[UIStackView alloc] initWithArrangedSubviews:@[
        buttons[SpotifyHomeFilterMusic], buttons[SpotifyHomeFilterFollowing]
    ]];
    self.musicChips.layer.cornerRadius = 18;
    self.musicChips.clipsToBounds = YES;

    self.podcastChips = [[UIStackView alloc] initWithArrangedSubviews:@[
        buttons[SpotifyHomeFilterPodcasts], buttons[SpotifyHomeFilterPodcastFollowing]
    ]];
    self.podcastChips.layer.cornerRadius = 18;
    self.podcastChips.clipsToBounds = YES;

    UIStackView *stack = [[UIStackView alloc] initWithArrangedSubviews:@[
        buttons[SpotifyHomeFilterAll], self.musicChips, self.podcastChips, buttons[SpotifyHomeFilterPlaylists], buttons[SpotifyHomeFilterNewSongs]
    ]];
    stack.spacing = 8;
    stack.translatesAutoresizingMaskIntoConstraints = NO;
    [self.filterScrollView addSubview:stack];
    UILayoutGuide *content = self.filterScrollView.contentLayoutGuide;
    [NSLayoutConstraint activateConstraints:@[
        [stack.leadingAnchor constraintEqualToAnchor:content.leadingAnchor],
        [stack.trailingAnchor constraintEqualToAnchor:content.trailingAnchor constant:-18],
        [stack.topAnchor constraintEqualToAnchor:content.topAnchor constant:4],
        [stack.bottomAnchor constraintEqualToAnchor:content.bottomAnchor constant:-4],
        [stack.heightAnchor constraintEqualToConstant:36],
        [content.heightAnchor constraintEqualToAnchor:self.filterScrollView.frameLayoutGuide.heightAnchor]
    ]];
    [self updateFilterAppearance];
}

- (void)avatarTapped {
    if (self.openAccountMenu) self.openAccountMenu();
}

- (BOOL)isPodcastFilter {
    return self.selectedFilter == SpotifyHomeFilterPodcasts || self.selectedFilter == SpotifyHomeFilterPodcastFollowing;
}

- (void)updateFilterAppearance {
    BOOL follows = self.selectedFilter == SpotifyHomeFilterFollowing;
    BOOL musicActive = self.selectedFilter == SpotifyHomeFilterMusic || follows;
    UIColor *musicGreen = [UIColor colorWithRed:0.12 green:0.84 blue:0.38 alpha:1];
    UIColor *followingGreen = [UIColor colorWithRed:0.09 green:0.74 blue:0.32 alpha:1];
    self.musicChips.backgroundColor = follows ? followingGreen : [SpotifyTheme surfaceHighlight];

    self.podcastChips.backgroundColor = self.selectedFilter == SpotifyHomeFilterPodcastFollowing ? followingGreen : [SpotifyTheme surfaceHighlight];
    for (UIButton *chip in self.filterButtons) {
        BOOL activeCategory = (chip.tag == SpotifyHomeFilterMusic && musicActive) ||
                              (chip.tag == SpotifyHomeFilterPodcasts && self.isPodcastFilter);
        BOOL selected = chip.tag == self.selectedFilter || activeCategory;
        chip.accessibilityTraits = UIAccessibilityTraitButton | (selected ? UIAccessibilityTraitSelected : 0);
        chip.titleLabel.font = [UIFont systemFontOfSize:15 weight:selected ? UIFontWeightSemibold : UIFontWeightMedium];
        if (chip.tag == SpotifyHomeFilterFollowing || chip.tag == SpotifyHomeFilterPodcastFollowing) {
            chip.backgroundColor = UIColor.clearColor;
        } else if (activeCategory) {
            chip.backgroundColor = musicGreen;
        } else {
            chip.backgroundColor = selected ? [SpotifyTheme accent] : [SpotifyTheme surfaceHighlight];
        }
        [chip setTitleColor:selected ? UIColor.blackColor : [SpotifyTheme textPrimary]
                   forState:UIControlStateNormal];
    }
    self.filterButtons[SpotifyHomeFilterFollowing].hidden = !musicActive;
    self.filterButtons[SpotifyHomeFilterPodcastFollowing].hidden = !self.isPodcastFilter;
}

- (void)chipTapped:(UIButton *)sender {
    SpotifyHomeFilter filter = (SpotifyHomeFilter)sender.tag;
    if (filter == SpotifyHomeFilterFollowing && self.selectedFilter == SpotifyHomeFilterFollowing) {
        filter = SpotifyHomeFilterMusic;
    }
    if (filter == SpotifyHomeFilterPodcastFollowing && self.selectedFilter == filter) filter = SpotifyHomeFilterPodcasts;
    [self selectFilter:filter];
}

- (void)selectFilter:(SpotifyHomeFilter)filter {
    if (filter == self.selectedFilter) return;
    self.selectedFilter = filter;
    [self updateVisibleSections];
    [self updateFilterAppearance];
    [self.view layoutIfNeeded];
    UIView *visible = self.filterButtons[filter];
    if (self.isPodcastFilter) visible = self.podcastChips;
    if (filter == SpotifyHomeFilterMusic || filter == SpotifyHomeFilterFollowing) visible = self.musicChips;
    [self.filterScrollView scrollRectToVisible:[visible convertRect:visible.bounds toView:self.filterScrollView] animated:NO];
    self.collectionView.allowsSelection = filter != SpotifyHomeFilterFollowing && !self.isPodcastFilter;
    [self.collectionView.collectionViewLayout invalidateLayout];
    [self.collectionView reloadData];
    [self.collectionView setContentOffset:CGPointZero animated:NO];
    if (filter == SpotifyHomeFilterAll) [self.filterScrollView setContentOffset:CGPointZero animated:NO];
}

- (void)updateVisibleSections {
    NSArray<NSNumber *> *sections;
    switch (self.selectedFilter) {
        case SpotifyHomeFilterAll:
            sections = @[@0, @1, @2, @3];
            break;
        case SpotifyHomeFilterMusic:
            sections = @[@0, @(SpotifyHomeListeningSection), @1, @2];
            break;
        case SpotifyHomeFilterPlaylists:
            sections = @[@1, @2];
            break;
        case SpotifyHomeFilterNewSongs:
            sections = @[@3];
            break;
        case SpotifyHomeFilterFollowing:
        case SpotifyHomeFilterPodcasts:
        case SpotifyHomeFilterPodcastFollowing:
            return;
    }
    if (self.sections[2].count) {
        self.visibleSections = sections;
    } else {
        NSMutableArray<NSNumber *> *availableSections = [sections mutableCopy];
        [availableSections removeObject:@2];
        self.visibleSections = availableSections;
    }
}

- (NSCollectionLayoutSection *)releasesLayout {
    NSCollectionLayoutDimension *width = [NSCollectionLayoutDimension fractionalWidthDimension:1];
    NSCollectionLayoutSize *cardSize = [NSCollectionLayoutSize sizeWithWidthDimension:width
                                                                    heightDimension:[NSCollectionLayoutDimension estimatedDimension:250]];
    NSCollectionLayoutItem *item = [NSCollectionLayoutItem itemWithLayoutSize:cardSize];
    NSCollectionLayoutGroup *group = [NSCollectionLayoutGroup verticalGroupWithLayoutSize:cardSize subitems:@[item]];
    NSCollectionLayoutSection *section = [NSCollectionLayoutSection sectionWithGroup:group];
    section.contentInsets = NSDirectionalEdgeInsetsMake(0, 18, 8, 18);
    section.interGroupSpacing = 36;

    NSCollectionLayoutSize *headerSize = [NSCollectionLayoutSize sizeWithWidthDimension:width
                                                                      heightDimension:[NSCollectionLayoutDimension absoluteDimension:60]];
    NSCollectionLayoutBoundarySupplementaryItem *header =
        [NSCollectionLayoutBoundarySupplementaryItem boundarySupplementaryItemWithLayoutSize:headerSize
                                                                                 elementKind:UICollectionElementKindSectionHeader
                                                                                   alignment:NSRectAlignmentTop];
    section.boundarySupplementaryItems = @[header];
    return section;
}

- (NSCollectionLayoutSection *)listeningLayout {
    NSCollectionLayoutDimension *width = [NSCollectionLayoutDimension fractionalWidthDimension:1];
    NSCollectionLayoutSize *rowSize = [NSCollectionLayoutSize sizeWithWidthDimension:width
                                                                    heightDimension:[NSCollectionLayoutDimension absoluteDimension:72]];
    NSCollectionLayoutItem *row = [NSCollectionLayoutItem itemWithLayoutSize:rowSize];
    NSCollectionLayoutGroup *group = [NSCollectionLayoutGroup verticalGroupWithLayoutSize:rowSize subitems:@[row]];
    NSCollectionLayoutSection *section = [NSCollectionLayoutSection sectionWithGroup:group];
    section.contentInsets = NSDirectionalEdgeInsetsMake(0, 18, 26, 18);

    NSCollectionLayoutSize *headerSize = [NSCollectionLayoutSize sizeWithWidthDimension:width
                                                                      heightDimension:[NSCollectionLayoutDimension absoluteDimension:62]];
    NSCollectionLayoutBoundarySupplementaryItem *header =
        [NSCollectionLayoutBoundarySupplementaryItem boundarySupplementaryItemWithLayoutSize:headerSize
                                                                                 elementKind:UICollectionElementKindSectionHeader
                                                                                   alignment:NSRectAlignmentTop];
    section.boundarySupplementaryItems = @[header];
    return section;
}

- (NSCollectionLayoutSection *)podcastLayoutWithWidth:(CGFloat)width {
    BOOL empty = self.selectedFilter == SpotifyHomeFilterPodcastFollowing;
    CGFloat height = empty ? 275 : ceil(width * 9 / 16) + 130;
    NSCollectionLayoutDimension *full = [NSCollectionLayoutDimension fractionalWidthDimension:1];
    NSCollectionLayoutSize *size = [NSCollectionLayoutSize sizeWithWidthDimension:full
                                                                  heightDimension:[NSCollectionLayoutDimension absoluteDimension:height]];
    NSCollectionLayoutItem *item = [NSCollectionLayoutItem itemWithLayoutSize:size];
    NSCollectionLayoutGroup *group = [NSCollectionLayoutGroup verticalGroupWithLayoutSize:size subitems:@[item]];
    NSCollectionLayoutSection *section = [NSCollectionLayoutSection sectionWithGroup:group];
    if (empty) {
        section.contentInsets = NSDirectionalEdgeInsetsMake(0, 18, 8, 18);
        NSCollectionLayoutSize *headerSize = [NSCollectionLayoutSize sizeWithWidthDimension:full
                                                                          heightDimension:[NSCollectionLayoutDimension absoluteDimension:48]];
        section.boundarySupplementaryItems = @[[NSCollectionLayoutBoundarySupplementaryItem
            boundarySupplementaryItemWithLayoutSize:headerSize elementKind:UICollectionElementKindSectionHeader alignment:NSRectAlignmentTop]];
    }
    return section;
}

- (void)setupCollectionView {
    __weak typeof(self) weakSelf = self;
    UICollectionViewCompositionalLayout *layout = [[UICollectionViewCompositionalLayout alloc] initWithSectionProvider:^NSCollectionLayoutSection *(NSInteger section, id<NSCollectionLayoutEnvironment> environment) {
        if (weakSelf.isPodcastFilter) return section == 0 ? [weakSelf podcastLayoutWithWidth:environment.container.effectiveContentSize.width] : nil;
        if (weakSelf.selectedFilter == SpotifyHomeFilterFollowing) return section == 0 ? [weakSelf releasesLayout] : nil;
        NSArray<NSNumber *> *visibleSections = weakSelf.visibleSections;
        if (section >= visibleSections.count) return nil;
        NSInteger contentSection = visibleSections[section].integerValue;
        if (contentSection == SpotifyHomeListeningSection) return [weakSelf listeningLayout];
        if (contentSection == 0) {
            NSCollectionLayoutSize *itemSize = [NSCollectionLayoutSize sizeWithWidthDimension:[NSCollectionLayoutDimension fractionalWidthDimension:0.5]
                                                                              heightDimension:[NSCollectionLayoutDimension absoluteDimension:64]];
            NSCollectionLayoutItem *item = [NSCollectionLayoutItem itemWithLayoutSize:itemSize];
            item.contentInsets = NSDirectionalEdgeInsetsMake(0, 4, 8, 4);
            NSCollectionLayoutSize *groupSize = [NSCollectionLayoutSize sizeWithWidthDimension:[NSCollectionLayoutDimension fractionalWidthDimension:1.0]
                                                                               heightDimension:[NSCollectionLayoutDimension absoluteDimension:64]];
            NSCollectionLayoutGroup *group = [NSCollectionLayoutGroup horizontalGroupWithLayoutSize:groupSize subitems:@[item, item]];
            NSCollectionLayoutSection *sectionLayout = [NSCollectionLayoutSection sectionWithGroup:group];
            sectionLayout.contentInsets = NSDirectionalEdgeInsetsMake(10, 12, 22, 12);
            return sectionLayout;
        }

        NSCollectionLayoutSize *headerSize = [NSCollectionLayoutSize sizeWithWidthDimension:[NSCollectionLayoutDimension fractionalWidthDimension:1.0]
                                                                          heightDimension:[NSCollectionLayoutDimension absoluteDimension:42]];
        NSCollectionLayoutBoundarySupplementaryItem *header =
            [NSCollectionLayoutBoundarySupplementaryItem boundarySupplementaryItemWithLayoutSize:headerSize
                                                                                  elementKind:UICollectionElementKindSectionHeader
                                                                                    alignment:NSRectAlignmentTop];

        CGFloat cardWidth = MIN(192, floor(environment.container.effectiveContentSize.width * 0.40));
        NSCollectionLayoutSize *itemSize = [NSCollectionLayoutSize sizeWithWidthDimension:[NSCollectionLayoutDimension absoluteDimension:cardWidth]
                                                                          heightDimension:[NSCollectionLayoutDimension absoluteDimension:cardWidth + 54]];
        NSCollectionLayoutItem *item = [NSCollectionLayoutItem itemWithLayoutSize:itemSize];
        NSCollectionLayoutSize *groupSize = [NSCollectionLayoutSize sizeWithWidthDimension:[NSCollectionLayoutDimension absoluteDimension:cardWidth]
                                                                           heightDimension:[NSCollectionLayoutDimension absoluteDimension:cardWidth + 54]];
        NSCollectionLayoutGroup *group = [NSCollectionLayoutGroup horizontalGroupWithLayoutSize:groupSize subitems:@[item]];
        NSCollectionLayoutSection *sectionLayout = [NSCollectionLayoutSection sectionWithGroup:group];
        sectionLayout.orthogonalScrollingBehavior = UICollectionLayoutSectionOrthogonalScrollingBehaviorContinuous;
        sectionLayout.interGroupSpacing = 12;
        sectionLayout.contentInsets = NSDirectionalEdgeInsetsMake(0, 16, 26, 16);
        sectionLayout.boundarySupplementaryItems = @[header];
        return sectionLayout;
    }];

    self.collectionView = [[UICollectionView alloc] initWithFrame:CGRectZero collectionViewLayout:layout];
    self.collectionView.backgroundColor = UIColor.clearColor;
    self.collectionView.dataSource = self;
    self.collectionView.delegate = self;
    self.collectionView.showsVerticalScrollIndicator = NO;
    self.collectionView.contentInsetAdjustmentBehavior = UIScrollViewContentInsetAdjustmentNever;
    [self.collectionView registerClass:SpotifyPodcastVideoCell.class forCellWithReuseIdentifier:@"PodcastVideo"];
    [self.collectionView registerClass:SpotifyPodcastFollowingCell.class forCellWithReuseIdentifier:@"PodcastFollowing"];
    [self.collectionView registerClass:[SpotifyHomeTrackCell class] forCellWithReuseIdentifier:@"ListeningTrack"];
    [self.collectionView registerClass:[SpotifyReleaseCardCell class] forCellWithReuseIdentifier:@"ReleaseCard"];
    [self.collectionView registerClass:[SpotifyRadioCell class] forCellWithReuseIdentifier:@"RadioCell"];
    [self.collectionView registerClass:[SpotifyShortcutCell class] forCellWithReuseIdentifier:@"ShortcutCell"];
    [self.collectionView registerClass:[SpotifyMediaCardCell class] forCellWithReuseIdentifier:@"MediaCell"];
    [self.collectionView registerClass:[SpotifySectionHeaderView class]
            forSupplementaryViewOfKind:UICollectionElementKindSectionHeader
                   withReuseIdentifier:@"SectionHeader"];
    [self.view addSubview:self.collectionView];

    [self.collectionView mas_makeConstraints:^(MASConstraintMaker *make) {
        make.left.right.equalTo(self.view);
        make.bottom.equalTo(self.view);
        make.top.equalTo(self.filterScrollView.mas_bottom).offset(7);
    }];
}

- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];
    CGFloat bottom = self.view.safeAreaInsets.bottom + 8;
    self.collectionView.contentInset = UIEdgeInsetsMake(0, 0, bottom, 0);
    self.collectionView.verticalScrollIndicatorInsets = self.collectionView.contentInset;
}

- (void)loadReleases {
    self.releases = @[
        @{@"artist": @"HOYO-MiX",
          @"album": @"映憶流歌 (遊戲《崩壞3rd》原聲音樂)",
          @"date": @"1 周前",
          @"count": @9,
          @"tracks": @[@"When Sakura Falls, My Heart Follows", @"A Fair Night, a Fair Lady",
                        @"Evangelion, Ablaze in Red", @"The Falling Petals"],
          @"color": [UIColor colorWithRed:0.25 green:0.19 blue:0.34 alpha:1]},
        @{@"artist": @"HOYO-MiX",
          @"album": @"於未來彼端回眸 (遊戲《崩壞3rd》原聲音樂)",
          @"date": @"1 周前",
          @"count": @22,
          @"tracks": @[@"The Banquet Operative", @"Lonely Pluto", @"A Stirring Tango",
                        @"Sinking Night", @"Halt the Ocean Breach"],
          @"color": [UIColor colorWithRed:0.16 green:0.13 blue:0.22 alpha:1]},
        @{@"artist": @"Sān-Z, HOYO-MiX",
          @"album": @"Gambit (遊戲《絕區零》原聲音樂 · 主題曲、伴奏與特別收錄曲目完整版)",
          @"date": @"2 周前",
          @"count": @2,
          @"tracks": @[@"Gambit", @"Gambit - Instrumental"],
          @"color": [UIColor colorWithRed:0.12 green:0.24 blue:0.38 alpha:1]}
    ];
}

- (void)loadData {
    self.sections = @[@[], @[], @[], [SpotifyMockData newSongItems]];
    self.sectionTitles = @[@"", @"推荐电台", @"回味无穷", @"新歌速递"];
    [self updateVisibleSections];
    [self.collectionView reloadData];
    [self loadShortcutData];
    [self loadRadioStations];
    [self loadAPIData];
}

- (void)loadRadioStations {
    __weak typeof(self) weakSelf = self;
    [[SpotifyAPIClient shared] fetchRecommendedRadioStationsWithLimit:3 completion:^(NSArray<SpotifyMediaItem *> *items, NSError *error) {
        typeof(self) self = weakSelf;
        if (!self || !items.count) return;
        NSMutableArray *sections = [self.sections mutableCopy];
        sections[1] = items;
        self.sections = sections;
        NSUInteger index = [self.visibleSections indexOfObject:@1];
        if (index != NSNotFound && !self.isPodcastFilter && self.selectedFilter != SpotifyHomeFilterFollowing) {
            [self.collectionView reloadSections:[NSIndexSet indexSetWithIndex:index]];
        }
    }];
}

- (void)loadShortcutData {
    __weak typeof(self) weakSelf = self;
    SpotifyAPIClient *api = [SpotifyAPIClient shared];
    [api fetchTopPlaylistsWithLimit:6 completion:^(NSArray<SpotifyMediaItem *> *items, NSError *error) {
        if (error) return;
        weakSelf.shortcutPlaylists = items;
        [weakSelf updateShortcuts];
    }];
    [api fetchTopArtistsWithLimit:2 completion:^(NSArray<SpotifyMediaItem *> *items, NSError *error) {
        if (error) return;
        weakSelf.shortcutArtists = items;
        [weakSelf updateShortcuts];
    }];
}

- (void)updateShortcuts {
    NSMutableArray *sections = [self.sections mutableCopy];
    sections[0] = [(self.shortcutPlaylists ?: @[]) arrayByAddingObjectsFromArray:self.shortcutArtists ?: @[]];
    self.sections = sections;
    NSUInteger visibleSection = [self.visibleSections indexOfObject:@0];
    if (visibleSection != NSNotFound && !self.isPodcastFilter && self.selectedFilter != SpotifyHomeFilterFollowing) {
        [self.collectionView reloadSections:[NSIndexSet indexSetWithIndex:visibleSection]];
    }
}

- (void)loadAPIData {
    __weak typeof(self) weakSelf = self;
    [[SpotifyAPIClient shared] fetchRecommendPlaylistsWithLimit:6 completion:^(NSArray<SpotifyMediaItem *> *items, NSError *error) {
        if (!weakSelf || items.count == 0) return;
        NSMutableArray *sections = [weakSelf.sections mutableCopy];
        sections[2] = items;
        weakSelf.sections = sections;
        [weakSelf updateVisibleSections];
        if (!weakSelf.isPodcastFilter && weakSelf.selectedFilter != SpotifyHomeFilterFollowing) {
            [weakSelf.collectionView.collectionViewLayout invalidateLayout];
            [weakSelf.collectionView reloadData];
        }
    }];
    [[SpotifyAPIClient shared] fetchNewSongsWithLimit:6 completion:^(NSArray<SpotifyMediaItem *> *items, NSError *error) {
        if (!weakSelf || items.count == 0) return;
        NSMutableArray *sections = [weakSelf.sections mutableCopy];
        sections[3] = items;
        weakSelf.sections = sections;
        if (!weakSelf.isPodcastFilter && weakSelf.selectedFilter != SpotifyHomeFilterFollowing) [weakSelf.collectionView reloadData];
    }];
}

- (NSInteger)numberOfSectionsInCollectionView:(UICollectionView *)collectionView {
    return self.isPodcastFilter || self.selectedFilter == SpotifyHomeFilterFollowing ? 1 : self.visibleSections.count;
}

- (NSInteger)collectionView:(UICollectionView *)collectionView numberOfItemsInSection:(NSInteger)section {
    if (self.selectedFilter == SpotifyHomeFilterPodcasts) return self.episodes.count;
    if (self.selectedFilter == SpotifyHomeFilterPodcastFollowing) return 1;
    if (self.selectedFilter == SpotifyHomeFilterFollowing) return self.releases.count;
    NSInteger contentSection = self.visibleSections[section].integerValue;
    if (contentSection == SpotifyHomeListeningSection) return MIN(3, self.sections[3].count);
    return self.sections[contentSection].count;
}

- (SpotifyMediaItem *)itemForHomeIndexPath:(NSIndexPath *)indexPath {
    NSInteger section = self.visibleSections[indexPath.section].integerValue;
    return self.sections[section == SpotifyHomeListeningSection ? 3 : section][indexPath.item];
}

- (UICollectionViewCell *)collectionView:(UICollectionView *)collectionView cellForItemAtIndexPath:(NSIndexPath *)indexPath {
    if (self.selectedFilter == SpotifyHomeFilterPodcasts) {
        SpotifyPodcastVideoCell *cell = [collectionView dequeueReusableCellWithReuseIdentifier:@"PodcastVideo" forIndexPath:indexPath];
        NSDictionary *episode = self.episodes[indexPath.item];
        [cell configureWithPreview:episode[@"preview"] title:episode[@"title"]
                          subtitle:episode[@"subtitle"] duration:episode[@"duration"] showsControls:indexPath.item == 0];
        return cell;
    }
    if (self.selectedFilter == SpotifyHomeFilterPodcastFollowing) {
        SpotifyPodcastFollowingCell *cell = [collectionView dequeueReusableCellWithReuseIdentifier:@"PodcastFollowing" forIndexPath:indexPath];
        __weak typeof(self) weakSelf = self;
        cell.browseHandler = ^{ [weakSelf selectFilter:SpotifyHomeFilterPodcasts]; };
        return cell;
    }
    if (self.selectedFilter == SpotifyHomeFilterFollowing) {
        SpotifyReleaseCardCell *cell = [collectionView dequeueReusableCellWithReuseIdentifier:@"ReleaseCard" forIndexPath:indexPath];
        NSDictionary<NSString *, id> *release = self.releases[indexPath.item];
        NSString *albumDetails = [NSString stringWithFormat:@"%@ · %@", release[@"album"], release[@"date"]];
        [cell configureWithArtist:release[@"artist"]
                     albumDetails:albumDetails
                       trackCount:[release[@"count"] integerValue]
                      trackTitles:release[@"tracks"]
                            color:release[@"color"]];
        return cell;
    }
    NSInteger section = self.visibleSections[indexPath.section].integerValue;
    SpotifyMediaItem *item = [self itemForHomeIndexPath:indexPath];
    if (section == SpotifyHomeListeningSection) {
        SpotifyHomeTrackCell *cell = [collectionView dequeueReusableCellWithReuseIdentifier:@"ListeningTrack" forIndexPath:indexPath];
        [cell configureWithItem:item];
        return cell;
    }
    if (section == 0) {
        SpotifyShortcutCell *cell = [collectionView dequeueReusableCellWithReuseIdentifier:@"ShortcutCell" forIndexPath:indexPath];
        [cell configureWithItem:item];
        return cell;
    }
    if (section == 1) {
        SpotifyRadioCell *cell = [collectionView dequeueReusableCellWithReuseIdentifier:@"RadioCell" forIndexPath:indexPath];
        [cell configureWithItem:item];
        return cell;
    }
    SpotifyMediaCardCell *cell = [collectionView dequeueReusableCellWithReuseIdentifier:@"MediaCell" forIndexPath:indexPath];
    [cell configureWithItem:item];
    return cell;
}

- (UICollectionReusableView *)collectionView:(UICollectionView *)collectionView viewForSupplementaryElementOfKind:(NSString *)kind atIndexPath:(NSIndexPath *)indexPath {
    SpotifySectionHeaderView *header = [collectionView dequeueReusableSupplementaryViewOfKind:kind withReuseIdentifier:@"SectionHeader" forIndexPath:indexPath];
    if (self.selectedFilter == SpotifyHomeFilterPodcastFollowing) {
        [header configureWithTitle:@"最新单集"];
    } else if (self.selectedFilter == SpotifyHomeFilterFollowing) {
        [header configureWithTitle:@"最新发布" prominent:YES];
    } else {
        NSInteger section = self.visibleSections[indexPath.section].integerValue;
        if (section == SpotifyHomeListeningSection) {
            [header configureWithTitle:@"开始收听" subtitle:@"体验根据你的音乐品味打造的专属歌单"];
        } else {
            [header configureWithTitle:self.sectionTitles[section]];
        }
    }
    return header;
}


- (void)collectionView:(UICollectionView *)collectionView didSelectItemAtIndexPath:(NSIndexPath *)indexPath {
    if (self.isPodcastFilter || self.selectedFilter == SpotifyHomeFilterFollowing) return;
    SpotifyMediaItem *item = [self itemForHomeIndexPath:indexPath];
    [[NSNotificationCenter defaultCenter] postNotificationName:SpotifyDidSelectMediaItemNotification object:nil userInfo:@{@"item": item}];
}

@end
