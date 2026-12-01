#import "SpotifySearchBrowseViewController.h"
#import "SpotifySearchViewController.h"
#import "SpotifyCategoryCell.h"
#import "SpotifyCoverView.h"
#import "SpotifyAPIClient.h"
#import "SpotifyNowPlayingViewController.h"
#import "SpotifySectionHeaderView.h"
#import "SpotifyTheme.h"
#import "Masonry.h"

static UIColor *BrowseColor(NSUInteger rgb) {
    return [UIColor colorWithRed:((rgb >> 16) & 255) / 255.0 green:((rgb >> 8) & 255) / 255.0
                            blue:(rgb & 255) / 255.0 alpha:1];
}

@interface SpotifySearchCoverScrim : UIView
@end

@implementation SpotifySearchCoverScrim
+ (Class)layerClass { return CAGradientLayer.class; }
@end

@interface SpotifySearchPlaylistCard : UICollectionViewCell
@property (nonatomic, strong) SpotifyCoverView *cover;
@property (nonatomic, strong) UIView *backing;
@property (nonatomic, strong) UILabel *titleLabel;
@property (nonatomic, strong) UILabel *detailLabel;
- (void)configureWithItem:(SpotifyMediaItem *)item accent:(UIColor *)accent;
@end

@implementation SpotifySearchPlaylistCard

- (instancetype)initWithFrame:(CGRect)frame {
    self = [super initWithFrame:frame];
    if (!self) return nil;
    _backing = [UIView new];
    _backing.layer.cornerRadius = 11;
    _backing.layer.cornerCurve = kCACornerCurveContinuous;
    [self.contentView addSubview:_backing];

    _cover = [SpotifyCoverView new];
    _cover.layer.cornerRadius = 11;
    _cover.layer.cornerCurve = kCACornerCurveContinuous;
    [self.contentView addSubview:_cover];

    SpotifySearchCoverScrim *shade = [SpotifySearchCoverScrim new];
    shade.userInteractionEnabled = NO;
    CAGradientLayer *gradient = (CAGradientLayer *)shade.layer;
    gradient.colors = @[(id)[UIColor colorWithWhite:0 alpha:0].CGColor,
                        (id)[UIColor colorWithWhite:0 alpha:0.49].CGColor,
                        (id)[UIColor colorWithWhite:0 alpha:0.96].CGColor];
    gradient.locations = @[@0.28, @0.67, @1];
    [_cover addSubview:shade];
    [shade mas_makeConstraints:^(MASConstraintMaker *make) { make.edges.equalTo(self.cover); }];

    _titleLabel = [UILabel new];
    _titleLabel.font = [SpotifyTheme boldTitle:18];
    _titleLabel.textColor = [SpotifyTheme textPrimary];
    _titleLabel.numberOfLines = 2;

    _detailLabel = [UILabel new];
    _detailLabel.font = [SpotifyTheme body:12];
    _detailLabel.textColor = [SpotifyTheme textSecondary];

    UIStackView *info = [[UIStackView alloc] initWithArrangedSubviews:@[_titleLabel, _detailLabel]];
    info.axis = UILayoutConstraintAxisVertical;
    info.spacing = 3;
    [self.contentView addSubview:info];
    self.isAccessibilityElement = YES;
    self.accessibilityTraits = UIAccessibilityTraitButton;
    self.accessibilityHint = @"打开歌单";

    [_backing mas_makeConstraints:^(MASConstraintMaker *make) {
        make.top.equalTo(self.contentView).offset(11);
        make.left.equalTo(self.contentView).offset(8);
        make.right.equalTo(self.contentView);
        make.bottom.equalTo(self.contentView).offset(-8);
    }];
    [_cover mas_makeConstraints:^(MASConstraintMaker *make) {
        make.top.left.bottom.equalTo(self.contentView);
        make.right.equalTo(self.contentView).offset(-9);
    }];
    [info mas_makeConstraints:^(MASConstraintMaker *make) {
        make.left.equalTo(self.cover).offset(11);
        make.right.equalTo(self.cover).offset(-10);
        make.bottom.equalTo(self.cover).offset(-12);
    }];
    return self;
}

- (void)configureWithItem:(SpotifyMediaItem *)item accent:(UIColor *)accent {
    SpotifyMediaItem *artwork = [SpotifyMediaItem itemWithTitle:item.title subtitle:@"" symbol:item.symbolName
                                                         colors:@[[accent colorWithAlphaComponent:0.66], [SpotifyTheme background]]];
    artwork.coverURL = item.coverURL;
    [self.cover configureWithItem:artwork thumbnailPixelSize:560];
    self.backing.backgroundColor = accent;
    self.titleLabel.text = item.title;
    self.detailLabel.text = item.subtitle;
    self.detailLabel.hidden = !item.subtitle.length;
    self.accessibilityLabel = item.title;
    self.accessibilityValue = item.subtitle;
}

- (void)setHighlighted:(BOOL)highlighted {
    [super setHighlighted:highlighted];
    self.contentView.alpha = highlighted ? 0.72 : 1;
}

@end

@interface SpotifySearchBrowseViewController () <UICollectionViewDataSource, UICollectionViewDelegate>
@property (nonatomic, copy) NSString *accountIdentifier;
@property (nonatomic, copy) NSArray<SpotifyMediaItem *> *categories;
@property (nonatomic, copy) NSArray<SpotifyMediaItem *> *recommendations;
@property (nonatomic, strong) UICollectionView *collectionView;
@end

@implementation SpotifySearchBrowseViewController

- (instancetype)initWithAccountIdentifier:(NSString *)identifier {
    self = [super init];
    if (self) _accountIdentifier = [identifier copy];
    return self;
}

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = [SpotifyTheme background];
    [self setupData];
    [self setupCollectionBelow:[self setupHeader]];
    [self loadBrowseArtwork];
}

- (void)setupData {
    NSArray<NSArray *> *values = @[
        @[@"音乐", @"music.note", @0xe11586, @0xb20d6e],
        @[@"播客", @"mic.fill", @0x087b68, @0x045345],
        @[@"有声书", @"book.fill", @0x394fc6, @0x25327f],
        @[@"现场活动", @"music.mic", @0x9907ed, @0x6407af],
        @[@"为你打造", @"sparkles", @0x9674ba, @0x654684],
        @[@"健身", @"figure.run", @0x647477, @0x414c51]
    ];
    NSMutableArray<SpotifyMediaItem *> *categories = [NSMutableArray array];
    for (NSArray *value in values) {
        NSArray *colors = @[BrowseColor([value[2] unsignedIntegerValue]), BrowseColor([value[3] unsignedIntegerValue])];
        SpotifyMediaItem *item = [SpotifyMediaItem itemWithTitle:value[0] subtitle:@"" symbol:value[1] colors:colors];
        item.itemType = SpotifyMediaItemTypeCategory;
        [categories addObject:item];
    }
    self.categories = categories;
    self.recommendations = @[];
}

- (void)loadBrowseArtwork {
    __weak typeof(self) weakSelf = self;
    SpotifyAPIClient *api = [SpotifyAPIClient shared];
    [api fetchRecommendPlaylistsWithLimit:6 completion:^(NSArray<SpotifyMediaItem *> *items, NSError *error) {
        typeof(self) self = weakSelf;
        if (!self || !items.count) return;
        self.recommendations = items;
        self.categories[4].coverURL = items.firstObject.coverURL;
        [self.collectionView reloadData];
    }];
    [api fetchNewSongsWithLimit:1 completion:^(NSArray<SpotifyMediaItem *> *items, NSError *error) {
        [weakSelf setCategoryArtwork:items.firstObject.coverURL atIndex:0];
    }];
    [api fetchTopPlaylistsForCategory:@"运动" limit:1 completion:^(NSArray<SpotifyMediaItem *> *items, NSError *error) {
        [weakSelf setCategoryArtwork:items.firstObject.coverURL atIndex:5];
    }];
}

- (void)setCategoryArtwork:(NSString *)url atIndex:(NSUInteger)index {
    if (!url.length) return;
    self.categories[index].coverURL = url;
    NSIndexPath *path = [NSIndexPath indexPathForItem:index inSection:0];
    [self.collectionView reconfigureItemsAtIndexPaths:@[path]];
}

- (UIView *)setupHeader {
    UIView *header = [[UIView alloc] init];
    [self.view addSubview:header];

    UIButton *account = [UIButton buttonWithType:UIButtonTypeSystem];
    account.accessibilityLabel = @"打开账号菜单";
    [account addTarget:self action:@selector(openAccountMenu) forControlEvents:UIControlEventTouchUpInside];
    UIImageView *avatar = [[UIImageView alloc] initWithImage:[UIImage imageNamed:@"cover_mood"]];
    avatar.contentMode = UIViewContentModeScaleAspectFill;
    avatar.clipsToBounds = YES;
    avatar.layer.cornerRadius = 18;
    [account addSubview:avatar];
    UILabel *title = [[UILabel alloc] init];
    title.text = @"搜索";
    title.font = [SpotifyTheme boldTitle:29];
    title.textColor = [SpotifyTheme textPrimary];
    title.accessibilityTraits = UIAccessibilityTraitHeader;
    UIImageView *camera = [[UIImageView alloc] initWithImage:[UIImage systemImageNamed:@"camera" withConfiguration:
        [UIImageSymbolConfiguration configurationWithPointSize:26]]];
    camera.tintColor = [SpotifyTheme textPrimary];
    camera.contentMode = UIViewContentModeScaleAspectFit;

    UIButtonConfiguration *style = [UIButtonConfiguration filledButtonConfiguration];
    style.baseBackgroundColor = UIColor.whiteColor;
    style.baseForegroundColor = UIColor.blackColor;
    style.cornerStyle = UIButtonConfigurationCornerStyleFixed;
    style.background.cornerRadius = 7;
    style.image = [UIImage systemImageNamed:@"magnifyingglass" withConfiguration:
        [UIImageSymbolConfiguration configurationWithPointSize:23]];
    style.imagePadding = 12;
    style.contentInsets = NSDirectionalEdgeInsetsMake(0, 12, 0, 12);
    style.attributedTitle = [[NSAttributedString alloc] initWithString:@"想听什么？" attributes:@{
        NSFontAttributeName: [SpotifyTheme title:18],
        NSForegroundColorAttributeName: [UIColor colorWithWhite:0.29 alpha:1]
    }];
    UIButton *search = [UIButton buttonWithConfiguration:style primaryAction:nil];
    search.contentHorizontalAlignment = UIControlContentHorizontalAlignmentLeading;
    [search addTarget:self action:@selector(openSearch) forControlEvents:UIControlEventTouchUpInside];

    for (UIView *element in @[account, title, camera, search]) [header addSubview:element];
    [header mas_makeConstraints:^(MASConstraintMaker *make) {
        make.top.equalTo(self.view.mas_safeAreaLayoutGuideTop);
        make.left.equalTo(self.view.mas_safeAreaLayoutGuideLeft).offset(17);
        make.right.equalTo(self.view.mas_safeAreaLayoutGuideRight).offset(-17);
        make.bottom.equalTo(search.mas_bottom);
    }];
    [account mas_makeConstraints:^(MASConstraintMaker *make) {
        make.left.equalTo(header).offset(-4);
        make.top.equalTo(header).offset(6);
        make.width.height.mas_equalTo(44);
    }];
    [avatar mas_makeConstraints:^(MASConstraintMaker *make) {
        make.center.equalTo(account);
        make.width.height.mas_equalTo(36);
    }];
    [title mas_makeConstraints:^(MASConstraintMaker *make) {
        make.left.equalTo(account.mas_right).offset(13);
        make.centerY.equalTo(account);
    }];
    [camera mas_makeConstraints:^(MASConstraintMaker *make) {
        make.right.equalTo(header);
        make.centerY.equalTo(account);
        make.width.height.mas_equalTo(29);
    }];
    [search mas_makeConstraints:^(MASConstraintMaker *make) {
        make.left.right.equalTo(header);
        make.top.equalTo(account.mas_bottom).offset(27);
        make.height.mas_equalTo(53);
    }];
    return header;
}

- (void)setupCollectionBelow:(UIView *)header {
    UICollectionViewCompositionalLayout *layout = [[UICollectionViewCompositionalLayout alloc]
        initWithSectionProvider:^NSCollectionLayoutSection *(NSInteger section, id<NSCollectionLayoutEnvironment> environment) {
        BOOL categories = section == 0;
        CGFloat width = environment.container.effectiveContentSize.width;
        CGFloat height = categories ? MAX(74, MIN(100, floor((width - 50) * 0.22))) : MIN(242, floor(width * 0.50));
        NSCollectionLayoutDimension *itemWidth = [NSCollectionLayoutDimension fractionalWidthDimension:categories ? 0.5 : 1];
        NSCollectionLayoutSize *itemSize = [NSCollectionLayoutSize sizeWithWidthDimension:itemWidth
                                                                         heightDimension:[NSCollectionLayoutDimension fractionalHeightDimension:1]];
        NSCollectionLayoutItem *item = [NSCollectionLayoutItem itemWithLayoutSize:itemSize];
        NSCollectionLayoutSize *groupSize = [NSCollectionLayoutSize
            sizeWithWidthDimension:[NSCollectionLayoutDimension fractionalWidthDimension:categories ? 1 : 0.37]
                   heightDimension:[NSCollectionLayoutDimension absoluteDimension:height]];
        NSCollectionLayoutGroup *group = [NSCollectionLayoutGroup horizontalGroupWithLayoutSize:groupSize
                                                  repeatingSubitem:item count:categories ? 2 : 1];
        group.interItemSpacing = [NSCollectionLayoutSpacing fixedSpacing:16];
        NSCollectionLayoutSection *result = [NSCollectionLayoutSection sectionWithGroup:group];
        result.interGroupSpacing = 16;
        result.contentInsets = NSDirectionalEdgeInsetsMake(categories ? 0 : 7, 17, categories ? 12 : 20, 17);
        if (!categories) {
            result.orthogonalScrollingBehavior = UICollectionLayoutSectionOrthogonalScrollingBehaviorContinuous;
            NSCollectionLayoutSize *size = [NSCollectionLayoutSize
                sizeWithWidthDimension:[NSCollectionLayoutDimension fractionalWidthDimension:1]
                       heightDimension:[NSCollectionLayoutDimension absoluteDimension:53]];
            result.boundarySupplementaryItems = @[[NSCollectionLayoutBoundarySupplementaryItem
                boundarySupplementaryItemWithLayoutSize:size elementKind:UICollectionElementKindSectionHeader
                alignment:NSRectAlignmentTop]];
        }
        return result;
    }];
    UICollectionView *collection = [[UICollectionView alloc] initWithFrame:CGRectZero collectionViewLayout:layout];
    collection.backgroundColor = [SpotifyTheme background];
    collection.contentInsetAdjustmentBehavior = UIScrollViewContentInsetAdjustmentNever;
    self.collectionView = collection;
    collection.dataSource = self;
    collection.delegate = self;
    [collection registerClass:SpotifyCategoryCell.class forCellWithReuseIdentifier:@"Category"];
    [collection registerClass:SpotifySearchPlaylistCard.class forCellWithReuseIdentifier:@"Playlist"];
    [collection registerClass:SpotifySectionHeaderView.class
        forSupplementaryViewOfKind:UICollectionElementKindSectionHeader withReuseIdentifier:@"Heading"];
    [self.view addSubview:collection];
    [collection mas_makeConstraints:^(MASConstraintMaker *make) {
        make.top.equalTo(header.mas_bottom).offset(33);
        make.left.equalTo(self.view.mas_safeAreaLayoutGuideLeft);
        make.right.equalTo(self.view.mas_safeAreaLayoutGuideRight);
        make.bottom.equalTo(self.view.mas_safeAreaLayoutGuideBottom);
    }];
}

- (NSInteger)numberOfSectionsInCollectionView:(UICollectionView *)collectionView {
    return self.recommendations.count ? 2 : 1;
}

- (NSInteger)collectionView:(UICollectionView *)collectionView numberOfItemsInSection:(NSInteger)section {
    return section == 0 ? self.categories.count : self.recommendations.count;
}

- (UICollectionViewCell *)collectionView:(UICollectionView *)collectionView cellForItemAtIndexPath:(NSIndexPath *)indexPath {
    if (indexPath.section == 0) {
        SpotifyCategoryCell *cell = [collectionView dequeueReusableCellWithReuseIdentifier:@"Category" forIndexPath:indexPath];
        [cell configureWithItem:self.categories[indexPath.item]];
        return cell;
    }
    SpotifySearchPlaylistCard *card = [collectionView dequeueReusableCellWithReuseIdentifier:@"Playlist" forIndexPath:indexPath];
    NSArray *accents = @[BrowseColor(0xd42597), BrowseColor(0x913cd3),
                         BrowseColor(0x168d7b), BrowseColor(0xcf643c)];
    [card configureWithItem:self.recommendations[indexPath.item] accent:accents[indexPath.item % accents.count]];
    return card;
}

- (UICollectionReusableView *)collectionView:(UICollectionView *)collectionView
            viewForSupplementaryElementOfKind:(NSString *)kind atIndexPath:(NSIndexPath *)indexPath {
    SpotifySectionHeaderView *header = [collectionView dequeueReusableSupplementaryViewOfKind:kind
                                                                          withReuseIdentifier:@"Heading" forIndexPath:indexPath];
    [header configureWithTitle:@"推荐歌单" prominent:YES];
    return header;
}

- (void)collectionView:(UICollectionView *)collectionView didSelectItemAtIndexPath:(NSIndexPath *)indexPath {
    [collectionView deselectItemAtIndexPath:indexPath animated:NO];
    if (indexPath.section == 1 || (indexPath.item == 4 && self.recommendations.count > 0)) {
        SpotifyMediaItem *playlist = self.recommendations[indexPath.section == 1 ? indexPath.item : 0];
        [[NSNotificationCenter defaultCenter] postNotificationName:SpotifyDidSelectMediaItemNotification
                                                            object:nil userInfo:@{@"item": playlist}];
    } else if (indexPath.item == 0 || indexPath.item == 5) {
        [self openSearchWithQuery:indexPath.item == 0 ? nil : @"健身"];
    } else {
        NSString *title = self.categories[indexPath.item].title;
        UIAlertController *notice = [UIAlertController alertControllerWithTitle:title
            message:@"当前版本暂未提供此类内容。" preferredStyle:UIAlertControllerStyleAlert];
        [notice addAction:[UIAlertAction actionWithTitle:@"好" style:UIAlertActionStyleDefault handler:nil]];
        [self presentViewController:notice animated:YES completion:nil];
    }
}

- (void)openAccountMenu {
    if (self.accountMenuHandler) self.accountMenuHandler();
}

- (void)openSearch {
    [self openSearchWithQuery:nil];
}

- (void)openSearchWithQuery:(NSString *)query {
    if (self.navigationController.topViewController != self) return;
    SpotifySearchViewController *search = [[SpotifySearchViewController alloc]
        initWithAccountIdentifier:self.accountIdentifier initialQuery:query];
    [self.navigationController pushViewController:search animated:YES];
}

@end
