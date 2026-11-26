#import "SpotifySearchViewController.h"
#import "SpotifySearchHistory.h"
#import "SpotifyTheme.h"
#import "SpotifyAPIClient.h"
#import "SpotifyLibraryCell.h"
#import "SpotifyNowPlayingViewController.h"
#import "Masonry.h"

typedef NS_ENUM(NSInteger, SpotifySearchState) {
    SpotifySearchStateHistory,
    SpotifySearchStateLoading,
    SpotifySearchStateResults,
    SpotifySearchStateEmpty,
    SpotifySearchStateFailed
};

@interface SpotifySearchViewController () <UITextFieldDelegate, UITableViewDataSource, UITableViewDelegate, UIGestureRecognizerDelegate>
@property (nonatomic, strong) SpotifySearchHistory *history;
@property (nonatomic, copy) NSString *initialQuery;
@property (nonatomic, assign) BOOL shouldFocusInitially;
@property (nonatomic, copy) NSString *requestedQuery;
@property (nonatomic, strong) UITextField *field;
@property (nonatomic, strong) UITableView *table;
@property (nonatomic, strong) UIStackView *historyHeader;
@property (nonatomic, strong) UIStackView *emptyState;
@property (nonatomic, strong) UIStackView *statusStack;
@property (nonatomic, strong) UILabel *statusLabel;
@property (nonatomic, strong) UIButton *retryButton;
@property (nonatomic, strong) UIActivityIndicatorView *spinner;
@property (nonatomic, copy) NSArray<SpotifyMediaItem *> *items;
@property (nonatomic, assign) SpotifySearchState state;
@property (nonatomic, assign) NSUInteger generation;
@end

@implementation SpotifySearchViewController

- (instancetype)initWithAccountIdentifier:(NSString *)identifier initialQuery:(NSString *)query {
    self = [super init];
    if (self) {
        _history = [[SpotifySearchHistory alloc] initWithAccountIdentifier:identifier];
        _initialQuery = [query copy];
        _shouldFocusInitially = !query.length;
    }
    return self;
}

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = [SpotifyTheme background];
    UIView *body = [self setupSearchBar];
    [self setupListInView:body];
    [self setupMessagesInView:body];
    [self setupKeyboardDismissal];
    if (self.initialQuery.length) {
        self.field.text = self.initialQuery;
        [self submitSearch];
    } else {
        [self showHistory];
    }
}

- (void)viewDidAppear:(BOOL)animated {
    [super viewDidAppear:animated];
    if (self.state == SpotifySearchStateHistory) [self showHistory];
    if (self.shouldFocusInitially) {
        self.shouldFocusInitially = NO;
        [self.field becomeFirstResponder];
    }
}

- (UIView *)setupSearchBar {
    UIButton *back = [UIButton buttonWithType:UIButtonTypeSystem];
    back.accessibilityLabel = @"返回搜索浏览";
    back.tintColor = [SpotifyTheme textPrimary];
    [back setImage:[UIImage systemImageNamed:@"arrow.left" withConfiguration:
                    [UIImageSymbolConfiguration configurationWithPointSize:21]] forState:UIControlStateNormal];
    [back addTarget:self action:@selector(goBack) forControlEvents:UIControlEventTouchUpInside];
    [self.view addSubview:back];

    self.field = [[UITextField alloc] init];
    self.field.accessibilityLabel = @"想听什么？";
    self.field.accessibilityIdentifier = @"spotify.search.query";
    self.field.attributedPlaceholder = [[NSAttributedString alloc] initWithString:@"想听什么？" attributes:@{
        NSForegroundColorAttributeName: [SpotifyTheme textSecondary]
    }];
    self.field.backgroundColor = [SpotifyTheme surfaceHighlight];
    self.field.textColor = [SpotifyTheme textPrimary];
    self.field.font = [SpotifyTheme body:17];
    self.field.tintColor = [SpotifyTheme accent];
    self.field.layer.cornerRadius = 20;
    self.field.leftView = [[UIView alloc] initWithFrame:CGRectMake(0, 0, 16, 1)];
    self.field.leftViewMode = UITextFieldViewModeAlways;
    self.field.clearButtonMode = UITextFieldViewModeWhileEditing;
    self.field.returnKeyType = UIReturnKeySearch;
    self.field.autocorrectionType = UITextAutocorrectionTypeNo;
    self.field.delegate = self;
    [self.field addTarget:self action:@selector(queryEdited) forControlEvents:UIControlEventEditingChanged];
    [self.view addSubview:self.field];
    [back mas_makeConstraints:^(MASConstraintMaker *make) {
        make.left.equalTo(self.view.mas_safeAreaLayoutGuideLeft).offset(6);
        make.top.equalTo(self.view.mas_safeAreaLayoutGuideTop).offset(6);
        make.width.height.mas_equalTo(44);
    }];
    [self.field mas_makeConstraints:^(MASConstraintMaker *make) {
        make.left.equalTo(back.mas_right).offset(5);
        make.right.equalTo(self.view.mas_safeAreaLayoutGuideRight).offset(-17);
        make.centerY.equalTo(back);
        make.height.mas_equalTo(40);
    }];
    UIView *body = [[UIView alloc] init];
    [self.view addSubview:body];
    [body mas_makeConstraints:^(MASConstraintMaker *make) {
        make.top.equalTo(back.mas_bottom).offset(8);
        make.left.equalTo(self.view.mas_safeAreaLayoutGuideLeft);
        make.right.equalTo(self.view.mas_safeAreaLayoutGuideRight);
        make.bottom.lessThanOrEqualTo(self.view.mas_safeAreaLayoutGuideBottom);
        make.bottom.equalTo(self.view.mas_safeAreaLayoutGuideBottom).priorityHigh();
    }];
    [body.bottomAnchor constraintLessThanOrEqualToAnchor:self.view.keyboardLayoutGuide.topAnchor].active = YES;
    return body;
}

- (UILabel *)labelWithText:(NSString *)text font:(UIFont *)font color:(UIColor *)color {
    UILabel *label = [[UILabel alloc] init];
    label.text = text;
    label.font = font;
    label.textColor = color;
    label.numberOfLines = 0;
    label.textAlignment = NSTextAlignmentCenter;
    return label;
}

- (void)setupListInView:(UIView *)body {
    UILabel *heading = [self labelWithText:@"最近搜索" font:[SpotifyTheme title:22] color:[SpotifyTheme textPrimary]];
    heading.accessibilityTraits |= UIAccessibilityTraitHeader;
    UIButton *clear = [UIButton buttonWithType:UIButtonTypeSystem];
    clear.tintColor = [SpotifyTheme textSecondary];
    [clear setTitle:@"清除全部" forState:UIControlStateNormal];
    [clear addTarget:self action:@selector(clearHistory) forControlEvents:UIControlEventTouchUpInside];
    self.historyHeader = [[UIStackView alloc] initWithArrangedSubviews:@[heading, clear]];
    self.historyHeader.distribution = UIStackViewDistributionEqualSpacing;
    self.historyHeader.alignment = UIStackViewAlignmentCenter;

    self.table = [[UITableView alloc] initWithFrame:CGRectZero style:UITableViewStylePlain];
    self.table.backgroundColor = [SpotifyTheme background];
    self.table.separatorStyle = UITableViewCellSeparatorStyleNone;
    self.table.rowHeight = 66;
    self.table.keyboardDismissMode = UIScrollViewKeyboardDismissModeOnDrag;
    self.table.contentInsetAdjustmentBehavior = UIScrollViewContentInsetAdjustmentNever;
    self.table.dataSource = self;
    self.table.delegate = self;
    [self.table registerClass:[SpotifyLibraryCell class] forCellReuseIdentifier:@"SearchSong"];

    UIStackView *stack = [[UIStackView alloc] initWithArrangedSubviews:@[self.historyHeader, self.table]];
    stack.axis = UILayoutConstraintAxisVertical;
    [body addSubview:stack];
    self.historyHeader.layoutMargins = UIEdgeInsetsMake(0, 17, 0, 17);
    self.historyHeader.layoutMarginsRelativeArrangement = YES;
    [clear.heightAnchor constraintGreaterThanOrEqualToConstant:44].active = YES;
    [stack mas_makeConstraints:^(MASConstraintMaker *make) { make.edges.equalTo(body); }];
}

- (void)setupMessagesInView:(UIView *)body {
    UILabel *headline = [self labelWithText:@"播放你喜爱的内容" font:[SpotifyTheme boldTitle:23] color:[SpotifyTheme textPrimary]];
    UILabel *description = [self labelWithText:@"搜索歌曲或艺人。" font:[SpotifyTheme body:15] color:[SpotifyTheme textSecondary]];
    self.emptyState = [[UIStackView alloc] initWithArrangedSubviews:@[headline, description]];
    self.emptyState.axis = UILayoutConstraintAxisVertical;
    self.emptyState.spacing = 10;
    [body addSubview:self.emptyState];
    [self.emptyState mas_makeConstraints:^(MASConstraintMaker *make) {
        make.centerY.equalTo(body);
        make.left.equalTo(body).offset(24);
        make.right.equalTo(body).offset(-24);
    }];

    self.spinner = [[UIActivityIndicatorView alloc] initWithActivityIndicatorStyle:UIActivityIndicatorViewStyleMedium];
    self.statusLabel = [self labelWithText:@"" font:[SpotifyTheme body:15] color:[SpotifyTheme textSecondary]];
    self.retryButton = [UIButton buttonWithType:UIButtonTypeSystem];
    self.retryButton.tintColor = [SpotifyTheme accent];
    [self.retryButton setTitle:@"重试" forState:UIControlStateNormal];
    [self.retryButton addTarget:self action:@selector(submitSearch) forControlEvents:UIControlEventTouchUpInside];
    self.statusStack = [[UIStackView alloc] initWithArrangedSubviews:@[self.spinner, self.statusLabel, self.retryButton]];
    self.statusStack.axis = UILayoutConstraintAxisVertical;
    self.statusStack.spacing = 10;
    [body addSubview:self.statusStack];
    [self.statusStack mas_makeConstraints:^(MASConstraintMaker *make) {
        make.left.equalTo(body).offset(24);
        make.right.equalTo(body).offset(-24);
        make.top.equalTo(body).offset(32);
    }];
}

- (void)setupKeyboardDismissal {
    UITapGestureRecognizer *tap = [[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(dismissKeyboard)];
    tap.delegate = self;
    tap.cancelsTouchesInView = NO;
    [self.view addGestureRecognizer:tap];
}

- (BOOL)gestureRecognizer:(UIGestureRecognizer *)gestureRecognizer shouldReceiveTouch:(UITouch *)touch {
    return self.field.isFirstResponder && ![touch.view isDescendantOfView:self.field];
}

- (BOOL)gestureRecognizer:(UIGestureRecognizer *)gestureRecognizer
        shouldRecognizeSimultaneouslyWithGestureRecognizer:(UIGestureRecognizer *)otherGestureRecognizer {
    return YES;
}

- (void)dismissKeyboard {
    [self.field resignFirstResponder];
}

- (void)viewWillDisappear:(BOOL)animated {
    [super viewWillDisappear:animated];
    [self dismissKeyboard];
}

- (void)goBack {
    [self dismissKeyboard];
    [self.navigationController popViewControllerAnimated:YES];
}

- (void)showState:(SpotifySearchState)state {
    self.state = state;
    BOOL history = state == SpotifySearchStateHistory;
    self.historyHeader.hidden = !(history && self.items.count);
    self.emptyState.hidden = !history || self.items.count > 0;
    self.table.hidden = !((history || state == SpotifySearchStateResults) && self.items.count);
    self.statusStack.hidden = history || state == SpotifySearchStateResults;
    self.retryButton.hidden = state != SpotifySearchStateFailed;
    if (state == SpotifySearchStateLoading) {
        self.statusLabel.text = @"正在搜索…";
        [self.spinner startAnimating];
    } else {
        [self.spinner stopAnimating];
        self.statusLabel.text = state == SpotifySearchStateFailed ? @"暂时无法搜索，请稍后重试。" : @"没有找到匹配的歌曲。";
    }
    [self.table reloadData];
}

- (void)showHistory {
    self.items = [self.history songs];
    [self showState:SpotifySearchStateHistory];
}

- (void)clearHistory {
    [self dismissKeyboard];
    [self.history clear];
    [self showHistory];
}

- (NSString *)query {
    return [self.field.text stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceAndNewlineCharacterSet];
}

- (void)queryEdited {
    NSString *query = [self query];
    NSUInteger generation = ++self.generation;
    self.requestedQuery = nil;
    if (!query.length) {
        [self showHistory];
        return;
    }
    [self showState:SpotifySearchStateLoading];
    if (self.field.markedTextRange) return;

    __weak typeof(self) weakSelf = self;
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, 300 * NSEC_PER_MSEC), dispatch_get_main_queue(), ^{
        __strong typeof(weakSelf) self = weakSelf;
        if (self && self.generation == generation) [self fetchQuery:query generation:generation];
    });
}

- (void)submitSearch {
    [self dismissKeyboard];
    NSString *query = [self query];
    if (!query.length) {
        ++self.generation;
        self.requestedQuery = nil;
        [self showHistory];
        return;
    }
    if ([query isEqualToString:self.requestedQuery] && self.state != SpotifySearchStateFailed) return;
    [self fetchQuery:query generation:++self.generation];
}

- (void)fetchQuery:(NSString *)query generation:(NSUInteger)generation {
    self.requestedQuery = query;
    [self showState:SpotifySearchStateLoading];
    __weak typeof(self) weakSelf = self;
    [[SpotifyAPIClient shared] searchSongsWithKeyword:query limit:30 completion:^(NSArray<SpotifyMediaItem *> *items, NSError *error) {
        __strong typeof(weakSelf) self = weakSelf;
        if (!self || self.generation != generation) return;
        self.items = items;
        [self showState:error ? SpotifySearchStateFailed : (items.count ? SpotifySearchStateResults : SpotifySearchStateEmpty)];
        [self.table setContentOffset:CGPointZero animated:NO];
    }];
}

- (BOOL)textFieldShouldReturn:(UITextField *)textField {
    [self submitSearch];
    return YES;
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
    return self.items.count;
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    SpotifyLibraryCell *cell = [tableView dequeueReusableCellWithIdentifier:@"SearchSong" forIndexPath:indexPath];
    SpotifyMediaItem *song = self.items[indexPath.row];
    [cell configureWithItem:song];
    cell.accessoryView = nil;
    if (self.state == SpotifySearchStateHistory) {
        UIButton *remove = [UIButton buttonWithType:UIButtonTypeSystem];
        remove.frame = CGRectMake(0, 0, 44, 44);
        remove.tintColor = [SpotifyTheme textSecondary];
        remove.accessibilityLabel = [NSString stringWithFormat:@"删除 %@", song.title];
        [remove setImage:[UIImage systemImageNamed:@"xmark"] forState:UIControlStateNormal];
        __weak typeof(self) weakSelf = self;
        [remove addAction:[UIAction actionWithHandler:^(__kindof UIAction *action) {
            [weakSelf.history removeSong:song];
            [weakSelf showHistory];
        }] forControlEvents:UIControlEventTouchUpInside];
        cell.accessoryView = remove;
    }
    return cell;
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    SpotifyMediaItem *song = self.items[indexPath.row];
    [tableView deselectRowAtIndexPath:indexPath animated:NO];
    [self dismissKeyboard];
    [self.history recordSong:song];
    if (self.state == SpotifySearchStateHistory) [self showHistory];
    [[NSNotificationCenter defaultCenter] postNotificationName:SpotifyDidSelectMediaItemNotification object:nil userInfo:@{@"item": song, @"origin": @"来自搜索"}];
}

@end
