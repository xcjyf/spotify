#import "SpotifySettingsViewController.h"
#import "SpotifyTheme.h"
#import "Masonry.h"

static UILabel *SettingsLabel(NSString *text, UIFont *font, UIColor *color) {
    UILabel *label = [[UILabel alloc] init];
    label.text = text;
    label.font = font;
    label.textColor = color;
    label.numberOfLines = 0;
    return label;
}

static UIImageView *SettingsIcon(CGFloat size) {
    UIImageView *icon = [[UIImageView alloc] init];
    icon.preferredSymbolConfiguration = [UIImageSymbolConfiguration configurationWithPointSize:size weight:UIImageSymbolWeightRegular];
    icon.tintColor = [SpotifyTheme textPrimary];
    icon.contentMode = UIViewContentModeScaleAspectFit;
    return icon;
}

@interface SpotifySettingsCategoryCell : UITableViewCell
@property (nonatomic, strong) UIImageView *categoryIcon;
@property (nonatomic, strong) UILabel *categoryTitle;
@property (nonatomic, strong) UILabel *categorySummary;
- (void)configureWithTitle:(NSString *)title summary:(NSString *)summary symbol:(NSString *)symbol;
@end

@implementation SpotifySettingsCategoryCell

- (instancetype)initWithStyle:(UITableViewCellStyle)style reuseIdentifier:(NSString *)identifier {
    self = [super initWithStyle:style reuseIdentifier:identifier];
    if (!self) return nil;
    self.backgroundColor = [SpotifyTheme background];
    self.selectionStyle = UITableViewCellSelectionStyleNone;
    _categoryIcon = SettingsIcon(25);
    _categoryTitle = SettingsLabel(nil, [SpotifyTheme body:19], [SpotifyTheme textPrimary]);
    _categorySummary = SettingsLabel(nil, [SpotifyTheme body:15], [SpotifyTheme textSecondary]);

    UIStackView *labels = [[UIStackView alloc] initWithArrangedSubviews:@[_categoryTitle, _categorySummary]];
    labels.axis = UILayoutConstraintAxisVertical;
    labels.spacing = 5;
    [self.contentView addSubview:_categoryIcon];
    [self.contentView addSubview:labels];
    [_categoryIcon mas_makeConstraints:^(MASConstraintMaker *make) {
        make.left.equalTo(self.contentView).offset(18);
        make.centerY.equalTo(self.contentView);
        make.width.height.mas_equalTo(29);
    }];
    [labels mas_makeConstraints:^(MASConstraintMaker *make) {
        make.left.equalTo(self.categoryIcon.mas_right).offset(14);
        make.right.equalTo(self.contentView).offset(-18);
        make.top.equalTo(self.contentView).offset(12);
        make.bottom.equalTo(self.contentView).offset(-12);
    }];
    return self;
}

- (void)configureWithTitle:(NSString *)title summary:(NSString *)summary symbol:(NSString *)symbol {
    self.categoryTitle.text = title;
    self.categorySummary.text = summary;
    self.categoryIcon.image = [UIImage systemImageNamed:symbol];
}

@end

@interface SpotifySettingsModesCell : UITableViewCell
@end

@implementation SpotifySettingsModesCell

- (instancetype)initWithStyle:(UITableViewCellStyle)style reuseIdentifier:(NSString *)identifier {
    self = [super initWithStyle:style reuseIdentifier:identifier];
    if (!self) return nil;
    self.backgroundColor = [SpotifyTheme background];
    self.selectionStyle = UITableViewCellSelectionStyleNone;
    NSArray<NSArray<NSString *> *> *modes = @[
        @[@"chart.bar.xaxis", @"节省流量模式", @"自动"],
        @[@"wifi.slash", @"离线模式", @"关闭"],
        @[@"eye.slash", @"私人听歌房", @"关闭"]
    ];
    UIStackView *cards = [[UIStackView alloc] init];
    cards.distribution = UIStackViewDistributionFillEqually;
    cards.spacing = 9;
    for (NSArray<NSString *> *mode in modes) {
        [cards addArrangedSubview:[self cardWithSymbol:mode[0] title:mode[1] status:mode[2]]];
    }
    [self.contentView addSubview:cards];
    [cards mas_makeConstraints:^(MASConstraintMaker *make) {
        make.left.equalTo(self.contentView).offset(18);
        make.right.equalTo(self.contentView).offset(-18);
        make.top.equalTo(self.contentView).offset(18);
        make.bottom.equalTo(self.contentView).offset(-10);
    }];
    return self;
}

- (UIView *)cardWithSymbol:(NSString *)symbol title:(NSString *)title status:(NSString *)status {
    UIImageView *icon = SettingsIcon(24);
    icon.image = [UIImage systemImageNamed:symbol];
    [icon.heightAnchor constraintEqualToConstant:25].active = YES;
    UILabel *name = SettingsLabel(title, [SpotifyTheme body:13], [SpotifyTheme textPrimary]);
    name.textAlignment = NSTextAlignmentCenter;
    UILabel *value = SettingsLabel(status, [SpotifyTheme body:13], [SpotifyTheme textSecondary]);
    value.textAlignment = NSTextAlignmentCenter;
    UIStackView *stack = [[UIStackView alloc] initWithArrangedSubviews:@[icon, name, value]];
    stack.axis = UILayoutConstraintAxisVertical;
    stack.spacing = 4;
    stack.layoutMargins = UIEdgeInsetsMake(9, 5, 9, 5);
    stack.layoutMarginsRelativeArrangement = YES;
    stack.backgroundColor = [SpotifyTheme surfaceHighlight];
    stack.layer.cornerRadius = 9;
    return stack;
}

@end

@interface SpotifySettingsViewController () <UITableViewDataSource>
@property (nonatomic, copy) NSArray<NSArray<NSString *> *> *categories;
@end

@implementation SpotifySettingsViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = [SpotifyTheme background];
    self.categories = @[
        @[@"person.crop.circle", @"帐号", @"用户名 · 为朋友赠送免费 Premium 资格"],
        @[@"music.note", @"内容与展示", @"MV · 允许播放儿童不宜内容"],
        @[@"lock", @"隐私设置", @"私人听歌房 · 公开歌单"],
        @[@"speaker.wave.2", @"播放", @"无缝播放 · 自动播放"],
        @[@"bell", @"通知", @"推送 · 电子邮件"],
        @[@"hifispeaker.and.homepod", @"应用和设备", @"Google 地图 · 从其他应用导入"],
        @[@"arrow.down.circle", @"节省流量与离线播放", @"节省流量模式 · 离线模式"],
        @[@"chart.bar.fill", @"媒体品质", @"Wi-Fi 串流播放品质 · 音频下载品质"],
        @[@"info.circle", @"关于和支持", @"版本 · 隐私政策"]
    ];
    [self setupListBelow:[self setupHeader]];
}

- (UIView *)setupHeader {
    UIView *header = [[UIView alloc] init];
    header.backgroundColor = [SpotifyTheme surfaceHighlight];
    [self.view addSubview:header];

    UILabel *title = SettingsLabel(@"设置", [SpotifyTheme title:19], [SpotifyTheme textPrimary]);
    title.accessibilityTraits |= UIAccessibilityTraitHeader;
    UIButton *back = [UIButton buttonWithType:UIButtonTypeSystem];
    back.tintColor = [SpotifyTheme textPrimary];
    [back setImage:[UIImage systemImageNamed:@"arrow.left"] forState:UIControlStateNormal];
    back.accessibilityLabel = @"返回";
    [back addTarget:self action:@selector(goBack) forControlEvents:UIControlEventTouchUpInside];
    UIImageView *search = SettingsIcon(24);
    search.image = [UIImage systemImageNamed:@"magnifyingglass"];
    [header addSubview:title];
    [header addSubview:back];
    [header addSubview:search];

    [header mas_makeConstraints:^(MASConstraintMaker *make) {
        make.top.left.right.equalTo(self.view);
        make.bottom.equalTo(self.view.mas_safeAreaLayoutGuideTop).offset(56);
    }];
    [title mas_makeConstraints:^(MASConstraintMaker *make) {
        make.centerX.equalTo(header);
        make.centerY.equalTo(back);
    }];
    [back mas_makeConstraints:^(MASConstraintMaker *make) {
        make.left.equalTo(self.view.mas_safeAreaLayoutGuideLeft).offset(8);
        make.bottom.equalTo(header).offset(-6);
        make.width.height.mas_equalTo(44);
    }];
    [search mas_makeConstraints:^(MASConstraintMaker *make) {
        make.right.equalTo(self.view.mas_safeAreaLayoutGuideRight).offset(-20);
        make.centerY.equalTo(back);
        make.width.height.mas_equalTo(25);
    }];
    return header;
}

- (void)setupListBelow:(UIView *)header {
    UITableView *list = [[UITableView alloc] initWithFrame:CGRectZero style:UITableViewStylePlain];
    list.backgroundColor = [SpotifyTheme background];
    list.separatorStyle = UITableViewCellSeparatorStyleNone;
    list.rowHeight = UITableViewAutomaticDimension;
    list.estimatedRowHeight = 70;
    list.allowsSelection = NO;
    list.contentInsetAdjustmentBehavior = UIScrollViewContentInsetAdjustmentNever;
    list.dataSource = self;
    [list registerClass:[SpotifySettingsModesCell class] forCellReuseIdentifier:@"Modes"];
    [list registerClass:[SpotifySettingsCategoryCell class] forCellReuseIdentifier:@"Category"];
    list.tableFooterView = [self logoutFooter];
    [self.view addSubview:list];
    [list mas_makeConstraints:^(MASConstraintMaker *make) {
        make.top.equalTo(header.mas_bottom);
        make.left.equalTo(self.view.mas_safeAreaLayoutGuideLeft);
        make.right.equalTo(self.view.mas_safeAreaLayoutGuideRight);
        make.bottom.equalTo(self.view.mas_safeAreaLayoutGuideBottom);
    }];
}

- (UIView *)logoutFooter {
    UIView *footer = [[UIView alloc] initWithFrame:CGRectMake(0, 0, 1, 76)];
    UIButtonConfiguration *style = [UIButtonConfiguration filledButtonConfiguration];
    style.cornerStyle = UIButtonConfigurationCornerStyleCapsule;
    style.baseBackgroundColor = UIColor.whiteColor;
    style.baseForegroundColor = UIColor.blackColor;
    style.attributedTitle = [[NSAttributedString alloc] initWithString:@"退出" attributes:@{NSFontAttributeName: [SpotifyTheme title:16]}];
    UIButton *button = [UIButton buttonWithConfiguration:style primaryAction:nil];
    button.accessibilityLabel = @"退出";
    [button addTarget:self action:@selector(logout) forControlEvents:UIControlEventTouchUpInside];
    [footer addSubview:button];
    [button mas_makeConstraints:^(MASConstraintMaker *make) {
        make.center.equalTo(footer);
        make.width.mas_equalTo(72);
        make.height.mas_equalTo(44);
    }];
    return footer;
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
    return self.categories.count + 1;
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    if (indexPath.row == 0) return [tableView dequeueReusableCellWithIdentifier:@"Modes" forIndexPath:indexPath];
    NSArray<NSString *> *category = self.categories[indexPath.row - 1];
    SpotifySettingsCategoryCell *cell = [tableView dequeueReusableCellWithIdentifier:@"Category" forIndexPath:indexPath];
    [cell configureWithTitle:category[1] summary:category[2] symbol:category[0]];
    return cell;
}

- (void)goBack {
    [self.navigationController popViewControllerAnimated:YES];
}

- (void)logout {
    if (self.logoutHandler) self.logoutHandler();
}

@end
