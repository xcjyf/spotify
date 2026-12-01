#import "SpotifyLibraryViewController.h"
#import "SpotifyCoverView.h"
#import "SpotifyMockData.h"
#import "SpotifyNowPlayingViewController.h"
#import "SpotifyPlaybackState.h"
#import "SpotifyTheme.h"
#import "Masonry.h"

static NSString * const LikedSongsTitle = @"已点赞的歌曲";

@interface SpotifyLikedArtwork : UIView
@end

@implementation SpotifyLikedArtwork
+ (Class)layerClass {
    return CAGradientLayer.class;
}

- (instancetype)initWithFrame:(CGRect)frame {
    self = [super initWithFrame:frame];
    if (!self) return nil;
    CAGradientLayer *gradient = (CAGradientLayer *)self.layer;
    gradient.startPoint = CGPointZero;
    gradient.endPoint = CGPointMake(1, 1);
    gradient.colors = @[(id)[UIColor colorWithRed:0.29 green:0.02 blue:0.96 alpha:1].CGColor,
                        (id)[UIColor colorWithRed:0.45 green:0.42 blue:0.82 alpha:1].CGColor,
                        (id)[UIColor colorWithRed:0.82 green:0.95 blue:0.91 alpha:1].CGColor];
    gradient.cornerRadius = 5;
    UIImageView *heart = [[UIImageView alloc] initWithImage:[UIImage systemImageNamed:@"heart.fill"]];
    heart.tintColor = UIColor.whiteColor;
    heart.contentMode = UIViewContentModeScaleAspectFit;
    [self addSubview:heart];
    [heart mas_makeConstraints:^(MASConstraintMaker *make) {
        make.center.equalTo(self);
        make.width.equalTo(self).multipliedBy(0.34);
        make.height.equalTo(heart.mas_width);
    }];
    return self;
}
@end

@interface SpotifyLibraryEntryView : UIView
@property (nonatomic, strong) SpotifyCoverView *cover;
@property (nonatomic, strong) SpotifyLikedArtwork *likedArtwork;
@property (nonatomic, strong) UILabel *titleLabel;
@property (nonatomic, strong) UILabel *summaryLabel;
@property (nonatomic, strong) UIImageView *pin;
- (instancetype)initWithGridLayout:(BOOL)grid;
- (void)configureWithItem:(SpotifyMediaItem *)item pinned:(BOOL)pinned;
@end

@implementation SpotifyLibraryEntryView

- (instancetype)initWithGridLayout:(BOOL)grid {
    self = [super initWithFrame:CGRectZero];
    if (!self) return nil;
    UIView *artwork = [[UIView alloc] init];
    [self addSubview:artwork];
    _cover = [[SpotifyCoverView alloc] init];
    _likedArtwork = [[SpotifyLikedArtwork alloc] init];
    for (UIView *view in @[_cover, _likedArtwork]) {
        [artwork addSubview:view];
        [view mas_makeConstraints:^(MASConstraintMaker *make) { make.edges.equalTo(artwork); }];
    }

    _titleLabel = [[UILabel alloc] init];
    _titleLabel.font = [SpotifyTheme body:grid ? 16 : 18];
    _titleLabel.textColor = [SpotifyTheme textPrimary];
    _summaryLabel = [[UILabel alloc] init];
    _summaryLabel.font = [SpotifyTheme body:14];
    _summaryLabel.textColor = [SpotifyTheme textSecondary];
    _pin = [[UIImageView alloc] initWithImage:[UIImage systemImageNamed:@"pin.fill" withConfiguration:
        [UIImageSymbolConfiguration configurationWithPointSize:13]]];
    _pin.tintColor = [SpotifyTheme accent];
    _pin.contentMode = UIViewContentModeScaleAspectFit;
    NSLayoutConstraint *pinWidth = [_pin.widthAnchor constraintEqualToConstant:14];
    pinWidth.priority = UILayoutPriorityRequired - 1;
    pinWidth.active = YES;
    UIStackView *summary = [[UIStackView alloc] initWithArrangedSubviews:@[_pin, _summaryLabel]];
    summary.alignment = UIStackViewAlignmentCenter;
    summary.spacing = 5;
    UIStackView *labels = [[UIStackView alloc] initWithArrangedSubviews:@[_titleLabel, summary]];
    labels.axis = UILayoutConstraintAxisVertical;
    labels.spacing = 5;
    [self addSubview:labels];
    [artwork mas_makeConstraints:^(MASConstraintMaker *make) {
        make.height.equalTo(artwork.mas_width);
        if (grid) {
            make.top.left.right.equalTo(self);
        } else {
            make.left.equalTo(self).offset(14);
            make.centerY.equalTo(self);
            make.width.mas_equalTo(74);
        }
    }];
    [labels mas_makeConstraints:^(MASConstraintMaker *make) {
        if (grid) {
            make.left.right.equalTo(self);
            make.top.equalTo(artwork.mas_bottom).offset(8);
        } else {
            make.left.equalTo(artwork.mas_right).offset(14);
            make.right.equalTo(self).offset(-14);
            make.centerY.equalTo(self);
        }
    }];
    return self;
}

- (void)configureWithItem:(SpotifyMediaItem *)item pinned:(BOOL)pinned {
    self.cover.hidden = pinned;
    self.likedArtwork.hidden = !pinned;
    self.pin.hidden = !pinned;
    if (!pinned) {
        [self.cover configureWithItem:item];
        if (item.itemType != SpotifyMediaItemTypeArtist) self.cover.layer.cornerRadius = 5;
    }
    self.titleLabel.text = item.title;
    self.summaryLabel.text = item.subtitle;
}

@end

@interface SpotifyLibraryEntryCell : UITableViewCell
@property (nonatomic, strong, readonly) SpotifyLibraryEntryView *entry;
@end

@implementation SpotifyLibraryEntryCell
- (instancetype)initWithStyle:(UITableViewCellStyle)style reuseIdentifier:(NSString *)identifier {
    self = [super initWithStyle:style reuseIdentifier:identifier];
    if (self) {
        self.backgroundColor = [SpotifyTheme background];
        self.selectionStyle = UITableViewCellSelectionStyleNone;
        _entry = [[SpotifyLibraryEntryView alloc] initWithGridLayout:NO];
        [self.contentView addSubview:_entry];
        [_entry mas_makeConstraints:^(MASConstraintMaker *make) { make.edges.equalTo(self.contentView); }];
    }
    return self;
}
@end

@interface SpotifyLibraryGridCell : UICollectionViewCell
@property (nonatomic, strong, readonly) SpotifyLibraryEntryView *entry;
@end

@implementation SpotifyLibraryGridCell
- (instancetype)initWithFrame:(CGRect)frame {
    self = [super initWithFrame:frame];
    if (self) {
        _entry = [[SpotifyLibraryEntryView alloc] initWithGridLayout:YES];
        [self.contentView addSubview:_entry];
        [_entry mas_makeConstraints:^(MASConstraintMaker *make) { make.edges.equalTo(self.contentView); }];
    }
    return self;
}
@end

@interface SpotifyLibraryViewController () <UITableViewDataSource, UITableViewDelegate, UICollectionViewDataSource, UICollectionViewDelegateFlowLayout, UITextFieldDelegate>
@property (nonatomic, copy) NSString *owner;
@property (nonatomic, strong) SpotifyPlaybackState *playbackState;
@property (nonatomic, copy) NSArray<SpotifyMediaItem *> *allItems;
@property (nonatomic, copy) NSArray<SpotifyMediaItem *> *items;
@property (nonatomic, strong) SpotifyMediaItem *likedSongs;
@property (nonatomic, strong) NSMutableArray<SpotifyMediaItem *> *recentlyOpened;
@property (nonatomic, strong) UITableView *tableView;
@property (nonatomic, strong) UICollectionView *gridView;
@property (nonatomic, strong) UIStackView *header;
@property (nonatomic, strong) UIStackView *filterStack;
@property (nonatomic, strong) UITextField *searchField;
@property (nonatomic, strong) UIButton *layoutButton;
@property (nonatomic, strong) UIButton *sortButton;
@property (nonatomic, strong) UILabel *emptyLabel;
@property (nonatomic, assign) SpotifyMediaItemType activeFilter;
@property (nonatomic, assign) BOOL showsGrid;
@property (nonatomic, assign) BOOL sortsByName;
@end

@implementation SpotifyLibraryViewController

- (instancetype)initWithOwner:(NSString *)owner playbackState:(SpotifyPlaybackState *)playbackState {
    self = [super init];
    if (self) {
        _owner = [owner copy];
        _playbackState = playbackState;
        _recentlyOpened = [NSMutableArray array];
    }
    return self;
}

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = [SpotifyTheme background];
    [self loadLibrary];
    [self setupHeader];
    [self setupContent];
    [self refreshLibrary];
}

- (void)viewWillAppear:(BOOL)animated {
    [super viewWillAppear:animated];
    [self refreshLibrary];
}

- (void)loadLibrary {
    NSArray<SpotifyMediaItem *> *playlists = [SpotifyMockData libraryItems];
    self.likedSongs = playlists.firstObject;
    self.likedSongs.title = LikedSongsTitle;
    NSMutableArray<SpotifyMediaItem *> *artists = [NSMutableArray array];
    for (SpotifyMediaItem *item in [SpotifyMockData popularItems]) {
        if (![item.subtitle isEqualToString:@"艺人"]) continue;
        item.itemType = SpotifyMediaItemTypeArtist;
        [artists addObject:item];
    }
    NSMutableArray<SpotifyMediaItem *> *items = [NSMutableArray array];
    for (NSUInteger index = 0; index < playlists.count; index++) {
        SpotifyMediaItem *playlist = playlists[index];
        playlist.subtitle = index == 0 ? [NSString stringWithFormat:@"歌单 · %@", self.owner] : @"歌单 · Spotify";
        [items addObject:playlist];
        if (index < artists.count) [items addObject:artists[index]];
    }
    self.allItems = items;
}

- (UIButton *)iconButton:(NSString *)symbol label:(NSString *)label action:(SEL)action {
    UIButton *button = [UIButton buttonWithType:UIButtonTypeSystem];
    button.tintColor = [SpotifyTheme textPrimary];
    button.accessibilityLabel = label;
    [button setImage:[UIImage systemImageNamed:symbol withConfiguration:
                      [UIImageSymbolConfiguration configurationWithPointSize:24]] forState:UIControlStateNormal];
    if (action) [button addTarget:self action:action forControlEvents:UIControlEventTouchUpInside];
    [button.widthAnchor constraintEqualToConstant:44].active = YES;
    [button.heightAnchor constraintEqualToConstant:44].active = YES;
    return button;
}

- (void)setupHeader {
    UIButton *account = [self iconButton:@"person.crop.circle" label:@"打开账号菜单" action:@selector(openAccountMenu)];
    UIImageView *avatar = [[UIImageView alloc] initWithImage:[UIImage imageNamed:@"cover_mood"]];
    avatar.contentMode = UIViewContentModeScaleAspectFill;
    avatar.clipsToBounds = YES;
    avatar.layer.cornerRadius = 18;
    [account setImage:nil forState:UIControlStateNormal];
    [account addSubview:avatar];
    [avatar mas_makeConstraints:^(MASConstraintMaker *make) {
        make.center.equalTo(account);
        make.width.height.mas_equalTo(36);
    }];

    UILabel *title = [[UILabel alloc] init];
    title.text = @"音乐库";
    title.font = [SpotifyTheme boldTitle:29];
    title.textColor = [SpotifyTheme textPrimary];
    title.accessibilityTraits = UIAccessibilityTraitHeader;
    UIButton *search = [self iconButton:@"magnifyingglass" label:@"在音乐库中搜索" action:@selector(toggleLibrarySearch)];
    UIButton *add = [self iconButton:@"plus" label:@"创建歌单" action:NULL];
    add.userInteractionEnabled = NO;
    add.isAccessibilityElement = NO;
    UIStackView *top = [[UIStackView alloc] initWithArrangedSubviews:@[account, title, search, add]];
    top.alignment = UIStackViewAlignmentCenter;
    top.spacing = 4;

    self.searchField = [[UITextField alloc] init];
    self.searchField.placeholder = @"在音乐库中搜索";
    self.searchField.accessibilityLabel = @"在音乐库中搜索";
    self.searchField.backgroundColor = [SpotifyTheme surfaceHighlight];
    self.searchField.textColor = [SpotifyTheme textPrimary];
    self.searchField.layer.cornerRadius = 9;
    self.searchField.leftView = [[UIView alloc] initWithFrame:CGRectMake(0, 0, 12, 1)];
    self.searchField.leftViewMode = UITextFieldViewModeAlways;
    self.searchField.clearButtonMode = UITextFieldViewModeWhileEditing;
    self.searchField.returnKeyType = UIReturnKeySearch;
    self.searchField.delegate = self;
    [self.searchField addTarget:self action:@selector(resetResults) forControlEvents:UIControlEventEditingChanged];
    NSLayoutConstraint *searchHeight = [self.searchField.heightAnchor constraintEqualToConstant:38];
    searchHeight.priority = UILayoutPriorityDefaultHigh;
    searchHeight.active = YES;
    self.searchField.hidden = YES;

    self.filterStack = [[UIStackView alloc] init];
    self.filterStack.spacing = 8;
    [self addChip:@"歌单" type:SpotifyMediaItemTypePlaylist];
    [self addChip:@"艺人" type:SpotifyMediaItemTypeArtist];
    UIView *filterRow = [[UIView alloc] init];
    [filterRow addSubview:self.filterStack];
    [self.filterStack mas_makeConstraints:^(MASConstraintMaker *make) {
        make.left.top.bottom.equalTo(filterRow);
        make.height.mas_equalTo(36);
    }];
    self.header = [[UIStackView alloc] initWithArrangedSubviews:@[top, self.searchField, filterRow]];
    self.header.axis = UILayoutConstraintAxisVertical;
    self.header.spacing = 12;
    [self.view addSubview:self.header];
    [self.header mas_makeConstraints:^(MASConstraintMaker *make) {
        make.left.equalTo(self.view.mas_safeAreaLayoutGuideLeft).offset(10);
        make.right.equalTo(self.view.mas_safeAreaLayoutGuideRight).offset(-10);
        make.top.equalTo(self.view.mas_safeAreaLayoutGuideTop).offset(7);
    }];
}

- (void)addChip:(NSString *)title type:(SpotifyMediaItemType)type {
    UIButtonConfiguration *style = [UIButtonConfiguration filledButtonConfiguration];
    style.title = title;
    style.cornerStyle = UIButtonConfigurationCornerStyleCapsule;
    style.contentInsets = NSDirectionalEdgeInsetsMake(0, 13, 0, 13);
    UIButton *chip = [UIButton buttonWithConfiguration:style primaryAction:nil];
    chip.tag = type;
    [chip addTarget:self action:@selector(filterTapped:) forControlEvents:UIControlEventTouchUpInside];
    [self.filterStack addArrangedSubview:chip];
}

- (void)setupContent {
    UIView *divider = [[UIView alloc] init];
    divider.backgroundColor = [UIColor colorWithWhite:0.085 alpha:1];
    [self.view addSubview:divider];
    [divider mas_makeConstraints:^(MASConstraintMaker *make) {
        make.left.right.equalTo(self.view);
        make.top.equalTo(self.header.mas_bottom).offset(11);
        make.height.mas_equalTo(1);
    }];

    self.sortButton = [UIButton buttonWithType:UIButtonTypeSystem];
    self.sortButton.tintColor = [SpotifyTheme textPrimary];
    self.sortButton.contentHorizontalAlignment = UIControlContentHorizontalAlignmentLeading;
    self.sortButton.showsMenuAsPrimaryAction = YES;
    self.layoutButton = [self iconButton:@"square.grid.2x2" label:@"切换到网格" action:@selector(toggleLayout)];
    UIStackView *toolbar = [[UIStackView alloc] initWithArrangedSubviews:@[self.sortButton, self.layoutButton]];
    toolbar.alignment = UIStackViewAlignmentCenter;
    [self.view addSubview:toolbar];
    [toolbar mas_makeConstraints:^(MASConstraintMaker *make) {
        make.top.equalTo(divider.mas_bottom).offset(3);
        make.left.equalTo(self.view.mas_safeAreaLayoutGuideLeft).offset(17);
        make.right.equalTo(self.view.mas_safeAreaLayoutGuideRight).offset(-10);
        make.height.mas_equalTo(48);
    }];

    self.tableView = [[UITableView alloc] initWithFrame:CGRectZero style:UITableViewStylePlain];
    self.tableView.rowHeight = 91;
    self.tableView.separatorStyle = UITableViewCellSeparatorStyleNone;
    self.tableView.dataSource = self;
    self.tableView.delegate = self;
    [self.tableView registerClass:SpotifyLibraryEntryCell.class forCellReuseIdentifier:@"Entry"];

    UICollectionViewFlowLayout *flow = [[UICollectionViewFlowLayout alloc] init];
    flow.sectionInset = UIEdgeInsetsMake(2, 14, 12, 14);
    flow.minimumInteritemSpacing = 12;
    flow.minimumLineSpacing = 13;
    self.gridView = [[UICollectionView alloc] initWithFrame:CGRectZero collectionViewLayout:flow];
    self.gridView.dataSource = self;
    self.gridView.delegate = self;
    [self.gridView registerClass:SpotifyLibraryGridCell.class forCellWithReuseIdentifier:@"Tile"];
    for (UIScrollView *scroll in @[self.tableView, self.gridView]) {
        scroll.backgroundColor = [SpotifyTheme background];
        scroll.contentInsetAdjustmentBehavior = UIScrollViewContentInsetAdjustmentNever;
        scroll.keyboardDismissMode = UIScrollViewKeyboardDismissModeOnDrag;
        scroll.contentInset = UIEdgeInsetsMake(0, 0, 8, 0);
        [self.view addSubview:scroll];
        [scroll mas_makeConstraints:^(MASConstraintMaker *make) {
            make.left.equalTo(self.view.mas_safeAreaLayoutGuideLeft);
            make.right.equalTo(self.view.mas_safeAreaLayoutGuideRight);
            make.top.equalTo(toolbar.mas_bottom);
            make.bottom.lessThanOrEqualTo(self.view.mas_safeAreaLayoutGuideBottom);
            make.bottom.equalTo(self.view.mas_safeAreaLayoutGuideBottom).priorityHigh();
        }];
        [scroll.bottomAnchor constraintLessThanOrEqualToAnchor:self.view.keyboardLayoutGuide.topAnchor].active = YES;
    }
    self.emptyLabel = [[UILabel alloc] init];
    self.emptyLabel.text = @"未找到匹配的音乐库内容";
    self.emptyLabel.textColor = [SpotifyTheme textSecondary];
    self.emptyLabel.font = [SpotifyTheme body:15];
    [self.view addSubview:self.emptyLabel];
    [self.emptyLabel mas_makeConstraints:^(MASConstraintMaker *make) {
        make.centerX.equalTo(self.view);
        make.top.equalTo(toolbar.mas_bottom).offset(40);
    }];
}

- (void)updateSortMenu {
    UIButtonConfiguration *configuration = [UIButtonConfiguration plainButtonConfiguration];
    configuration.title = self.sortsByName ? @"名称" : @"最近播放";
    configuration.image = [UIImage systemImageNamed:@"arrow.up.arrow.down"];
    configuration.imagePadding = 8;
    configuration.contentInsets = NSDirectionalEdgeInsetsZero;
    configuration.baseForegroundColor = [SpotifyTheme textPrimary];
    self.sortButton.configuration = configuration;
    __weak typeof(self) weakSelf = self;
    UIAction *recent = [UIAction actionWithTitle:@"最近播放" image:nil identifier:nil handler:^(UIAction *action) {
        weakSelf.sortsByName = NO;
        [weakSelf resetResults];
    }];
    UIAction *name = [UIAction actionWithTitle:@"名称" image:nil identifier:nil handler:^(UIAction *action) {
        weakSelf.sortsByName = YES;
        [weakSelf resetResults];
    }];
    recent.state = self.sortsByName ? UIMenuElementStateOff : UIMenuElementStateOn;
    name.state = self.sortsByName ? UIMenuElementStateOn : UIMenuElementStateOff;
    self.sortButton.menu = [UIMenu menuWithChildren:@[recent, name]];
}

- (NSUInteger)recentRankForItem:(SpotifyMediaItem *)item {
    NSUInteger opened = [self.recentlyOpened indexOfObjectIdenticalTo:item];
    if (opened != NSNotFound) return opened;
    if (item.itemType == SpotifyMediaItemTypeArtist) {
        NSArray<SpotifyMediaItem *> *recent = self.playbackState.recentItems;
        for (NSUInteger index = 0; index < recent.count; index++) {
            SpotifyMediaItem *song = recent[index];
            NSString *artists = song.artistName.length ? song.artistName : song.subtitle;
            for (NSString *artist in [artists componentsSeparatedByString:@" / "]) {
                if ([artist caseInsensitiveCompare:item.title] == NSOrderedSame) {
                    return self.recentlyOpened.count + index;
                }
            }
        }
    }
    return NSNotFound;
}

- (void)refreshLibrary {
    NSString *query = [self.searchField.text stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceAndNewlineCharacterSet];
    NSMutableArray<SpotifyMediaItem *> *visible = [NSMutableArray array];
    for (SpotifyMediaItem *item in self.allItems) {
        if (self.activeFilter != SpotifyMediaItemTypeUnknown && item.itemType != self.activeFilter) continue;
        if (query.length && ![item.title localizedCaseInsensitiveContainsString:query] &&
            ![item.subtitle localizedCaseInsensitiveContainsString:query]) continue;
        [visible addObject:item];
    }
    [visible sortWithOptions:NSSortStable usingComparator:^NSComparisonResult(SpotifyMediaItem *left, SpotifyMediaItem *right) {
        if (left == right) return NSOrderedSame;
        if (left == self.likedSongs) return NSOrderedAscending;
        if (right == self.likedSongs) return NSOrderedDescending;
        if (self.sortsByName) return [left.title localizedStandardCompare:right.title];
        NSUInteger first = [self recentRankForItem:left];
        NSUInteger second = [self recentRankForItem:right];
        if (first == second) return NSOrderedSame;
        return first < second ? NSOrderedAscending : NSOrderedDescending;
    }];
    self.items = visible;
    for (UIButton *chip in self.filterStack.arrangedSubviews) {
        BOOL selected = chip.tag == self.activeFilter;
        UIButtonConfiguration *style = chip.configuration;
        style.baseBackgroundColor = selected ? [SpotifyTheme accent] : [SpotifyTheme surfaceHighlight];
        style.baseForegroundColor = selected ? UIColor.blackColor : [SpotifyTheme textPrimary];
        chip.configuration = style;
        chip.accessibilityTraits = UIAccessibilityTraitButton | (selected ? UIAccessibilityTraitSelected : 0);
    }
    [self updateSortMenu];
    self.emptyLabel.hidden = self.items.count > 0;
    self.tableView.hidden = self.showsGrid;
    self.gridView.hidden = !self.showsGrid;
    [self.tableView reloadData];
    [self.gridView reloadData];
}

- (void)resetResults {
    [self refreshLibrary];
    [self.tableView setContentOffset:CGPointZero animated:NO];
    [self.gridView setContentOffset:CGPointZero animated:NO];
}

- (void)filterTapped:(UIButton *)chip {
    self.activeFilter = self.activeFilter == chip.tag ? SpotifyMediaItemTypeUnknown : chip.tag;
    [self resetResults];
}

- (void)toggleLayout {
    self.showsGrid = !self.showsGrid;
    self.tableView.hidden = self.showsGrid;
    self.gridView.hidden = !self.showsGrid;
    NSString *symbol = self.showsGrid ? @"list.bullet" : @"square.grid.2x2";
    [self.layoutButton setImage:[UIImage systemImageNamed:symbol withConfiguration:
                                [UIImageSymbolConfiguration configurationWithPointSize:24]] forState:UIControlStateNormal];
    self.layoutButton.accessibilityLabel = self.showsGrid ? @"切换到列表" : @"切换到网格";
}

- (void)toggleLibrarySearch {
    if (self.searchField.hidden) {
        self.searchField.hidden = NO;
        [self.searchField becomeFirstResponder];
    } else {
        [self.searchField resignFirstResponder];
        self.searchField.text = nil;
        self.searchField.hidden = YES;
        [self resetResults];
    }
}

- (BOOL)textFieldShouldReturn:(UITextField *)textField {
    [textField resignFirstResponder];
    return YES;
}

- (void)openAccountMenu {
    [self.searchField resignFirstResponder];
    if (self.accountMenuHandler) self.accountMenuHandler();
}

- (void)openItem:(SpotifyMediaItem *)item {
    [self.searchField resignFirstResponder];
    [self.recentlyOpened removeObjectIdenticalTo:item];
    [self.recentlyOpened insertObject:item atIndex:0];
    [[NSNotificationCenter defaultCenter] postNotificationName:SpotifyDidSelectMediaItemNotification object:nil userInfo:@{@"item": item, @"likedCollection": @(item == self.likedSongs)}];
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
    return self.items.count;
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    SpotifyLibraryEntryCell *cell = [tableView dequeueReusableCellWithIdentifier:@"Entry" forIndexPath:indexPath];
    SpotifyMediaItem *item = self.items[indexPath.row];
    [cell.entry configureWithItem:item pinned:item == self.likedSongs];
    return cell;
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    [tableView deselectRowAtIndexPath:indexPath animated:NO];
    [self openItem:self.items[indexPath.row]];
}

- (NSInteger)collectionView:(UICollectionView *)collectionView numberOfItemsInSection:(NSInteger)section {
    return self.items.count;
}

- (UICollectionViewCell *)collectionView:(UICollectionView *)collectionView cellForItemAtIndexPath:(NSIndexPath *)indexPath {
    SpotifyLibraryGridCell *cell = [collectionView dequeueReusableCellWithReuseIdentifier:@"Tile" forIndexPath:indexPath];
    SpotifyMediaItem *item = self.items[indexPath.item];
    [cell.entry configureWithItem:item pinned:item == self.likedSongs];
    return cell;
}

- (CGSize)collectionView:(UICollectionView *)collectionView layout:(UICollectionViewLayout *)layout sizeForItemAtIndexPath:(NSIndexPath *)indexPath {
    CGFloat width = floor((CGRectGetWidth(collectionView.bounds) - 40) / 2);
    return CGSizeMake(MAX(1, width), MAX(1, width) + 54);
}

- (void)collectionView:(UICollectionView *)collectionView didSelectItemAtIndexPath:(NSIndexPath *)indexPath {
    [collectionView deselectItemAtIndexPath:indexPath animated:NO];
    [self openItem:self.items[indexPath.item]];
}

@end
