#import "SpotifyLoginViewController.h"
#import "SpotifyTheme.h"
#import "SpotifyMainTabBarController.h"
#import "Masonry.h"

static NSString * const DemoEmail = @"demo@example.com";
static NSString * const DemoUsername = @"demo";
static NSString * const DemoPassword = @"demo-test";//演示账户

static UIColor *LoginAccent(void) {
    return [UIColor colorWithRed:0.12 green:0.84 blue:0.38 alpha:1];
}

@interface SpotifyLoginBackdrop : UIView
- (instancetype)initWithArtwork:(BOOL)showsArtwork;
@end

@implementation SpotifyLoginBackdrop {
    NSArray<UIImageView *> *_covers;
    CAGradientLayer *_fade;
}

- (instancetype)initWithArtwork:(BOOL)showsArtwork {
    self = [super initWithFrame:CGRectZero];
    if (self) {
        self.backgroundColor = [UIColor colorWithRed:0.07 green:0.18 blue:0.12 alpha:1];
        self.clipsToBounds = YES;
        self.userInteractionEnabled = NO;
        self.accessibilityElementsHidden = YES;
        if (showsArtwork) {
            NSArray<NSString *> *assets = @[@"cover_taylor", @"cover_weeknd", @"cover_lofi", @"cover_eason",
                @"cover_discover", @"cover_commute", @"cover_foryou", @"cover_release",
                @"cover_chinese", @"cover_mood", @"cover_night", @"cover_billie"];
            NSMutableArray<UIImageView *> *covers = [NSMutableArray array];
            for (NSString *asset in assets) {
                UIImageView *cover = [[UIImageView alloc] initWithImage:[UIImage imageNamed:asset]];
                cover.contentMode = UIViewContentModeScaleAspectFill;
                cover.clipsToBounds = YES;
                cover.layer.cornerRadius = 10;
                [self addSubview:cover];
                [covers addObject:cover];
            }
            _covers = [covers copy];
        }
        _fade = [CAGradientLayer layer];
        UIColor *bottom = [SpotifyTheme background];
        _fade.colors = @[(id)[bottom colorWithAlphaComponent:showsArtwork ? 0.24 : 0].CGColor,
                         (id)[bottom colorWithAlphaComponent:0.42].CGColor, (id)bottom.CGColor];
        _fade.locations = @[@0, @0.37, @0.96];
        [self.layer addSublayer:_fade];
    }
    return self;
}

- (void)layoutSubviews {
    [super layoutSubviews];
    CGFloat size = (CGRectGetWidth(self.bounds) + 18) / 3.5;
    CGFloat stride = size + 9;
    for (NSUInteger index = 0; index < _covers.count; index++) {
        UIImageView *cover = _covers[index];
        NSUInteger row = index / 4;
        NSUInteger column = index % 4;
        cover.bounds = CGRectMake(0, 0, size, size);
        cover.center = CGPointMake(stride * column + size * 0.02 + (row % 2 ? -24 : 0),
                                   stride * row + size * 0.46 + (column % 2 ? -9 : 11));
        cover.transform = CGAffineTransformMakeRotation(-0.10);
    }
    _fade.frame = self.bounds;
}

@end

@interface SpotifyLoginViewController () <UITextFieldDelegate, NSURLSessionTaskDelegate>
@property (nonatomic, strong) UITextField *emailField;
@property (nonatomic, strong) UITextField *passwordField;
@property (nonatomic, strong) UILabel *accountError;
@property (nonatomic, strong) UILabel *passwordError;
@property (nonatomic, assign) BOOL showsForm;
@property (nonatomic, assign) BOOL showsPhoneForm;
@property (nonatomic, strong) NSURLSessionDataTask *sendCodeTask;
@property (nonatomic, strong) UIButton *sendCodeButton;
@property (nonatomic, assign) NSTimeInterval nextCodeRequestTime;
@property (nonatomic, strong) UITextField *phoneField;
@property (nonatomic, strong) UITextField *codeField;
@property (nonatomic, strong) UILabel *codeStatusLabel;
@end

@implementation SpotifyLoginViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = [SpotifyTheme background];
    SpotifyLoginBackdrop *backdrop = [[SpotifyLoginBackdrop alloc] initWithArtwork:!self.showsForm];
    [self.view addSubview:backdrop];
    [backdrop mas_makeConstraints:^(MASConstraintMaker *make) {
        make.top.left.right.equalTo(self.view);
        make.height.equalTo(self.view.mas_height).multipliedBy(self.showsForm ? 0.37 : 0.66);
    }];
    if (self.showsPhoneForm) {
        [self setupPhoneForm];
    } else if (self.showsForm) {
        [self setupForm];
    } else {
        [self setupWelcome];
    }
}

- (UIStackView *)setupScrollContent {
    UIScrollView *scroll = [[UIScrollView alloc] init];
    scroll.contentInsetAdjustmentBehavior = UIScrollViewContentInsetAdjustmentNever;
    scroll.keyboardDismissMode = UIScrollViewKeyboardDismissModeInteractive;
    [self.view addSubview:scroll];
    UIStackView *content = [[UIStackView alloc] init];
    content.axis = UILayoutConstraintAxisVertical;
    content.spacing = 16;
    content.translatesAutoresizingMaskIntoConstraints = NO;
    UIView *canvas = [[UIView alloc] init];
    canvas.translatesAutoresizingMaskIntoConstraints = NO;
    [scroll addSubview:canvas];
    [canvas addSubview:content];
    [scroll mas_makeConstraints:^(MASConstraintMaker *make) {
        make.left.right.equalTo(self.view);
        make.top.equalTo(self.view.mas_safeAreaLayoutGuideTop);
    }];
    [NSLayoutConstraint activateConstraints:@[
        [canvas.leadingAnchor constraintEqualToAnchor:scroll.contentLayoutGuide.leadingAnchor],
        [canvas.trailingAnchor constraintEqualToAnchor:scroll.contentLayoutGuide.trailingAnchor],
        [canvas.topAnchor constraintEqualToAnchor:scroll.contentLayoutGuide.topAnchor],
        [canvas.bottomAnchor constraintEqualToAnchor:scroll.contentLayoutGuide.bottomAnchor],
        [canvas.widthAnchor constraintEqualToAnchor:scroll.frameLayoutGuide.widthAnchor],
        [scroll.bottomAnchor constraintEqualToAnchor:self.view.keyboardLayoutGuide.topAnchor],
        [content.topAnchor constraintEqualToAnchor:canvas.topAnchor constant:12],
        [content.bottomAnchor constraintEqualToAnchor:canvas.bottomAnchor constant:-24],
        [content.centerXAnchor constraintEqualToAnchor:canvas.centerXAnchor],
        [content.widthAnchor constraintLessThanOrEqualToAnchor:scroll.frameLayoutGuide.widthAnchor constant:-40],
        [content.widthAnchor constraintLessThanOrEqualToConstant:420]
    ]];
    NSLayoutConstraint *width = [content.widthAnchor constraintEqualToAnchor:scroll.frameLayoutGuide.widthAnchor constant:-40];
    width.priority = UILayoutPriorityDefaultHigh;
    width.active = YES;
    return content;
}

- (UILabel *)labelWithText:(NSString *)text size:(CGFloat)size color:(UIColor *)color {
    UILabel *label = [[UILabel alloc] init];
    label.text = text;
    label.font = size >= 24 ? [SpotifyTheme boldTitle:size] : [SpotifyTheme body:size];
    label.textColor = color;
    label.numberOfLines = 0;
    return label;
}

- (UIButton *)buttonWithTitle:(NSString *)title primary:(BOOL)primary action:(SEL)action {
    UIButtonConfiguration *configuration = [UIButtonConfiguration filledButtonConfiguration];
    configuration.cornerStyle = UIButtonConfigurationCornerStyleCapsule;
    configuration.baseBackgroundColor = primary ? LoginAccent() : [SpotifyTheme surfaceHighlight];
    configuration.baseForegroundColor = primary ? UIColor.blackColor : UIColor.whiteColor;
    configuration.background.strokeColor = [UIColor colorWithWhite:1 alpha:0.18];
    configuration.background.strokeWidth = primary ? 0 : 1;
    configuration.contentInsets = NSDirectionalEdgeInsetsMake(12, 18, 12, 18);
    configuration.attributedTitle = [[NSAttributedString alloc] initWithString:title attributes:@{
        NSFontAttributeName: [SpotifyTheme title:16]
    }];
    UIButton *button = [UIButton buttonWithConfiguration:configuration primaryAction:nil];
    [button addTarget:self action:action forControlEvents:UIControlEventTouchUpInside];
    [button.heightAnchor constraintGreaterThanOrEqualToConstant:55].active = YES;
    return button;
}

- (UIImageView *)brandLogoWithSize:(CGFloat)size {
    UIImageView *logo = [[UIImageView alloc] initWithImage:[UIImage imageNamed:@"SpotifyLogo"]];
    logo.contentMode = UIViewContentModeScaleAspectFit;
    [logo mas_makeConstraints:^(MASConstraintMaker *make) { make.size.mas_equalTo(CGSizeMake(size, size)); }];
    return logo;
}

- (void)setupWelcome {
    UILabel *wordmark = [self labelWithText:@"Spotify" size:25 color:[SpotifyTheme textPrimary]];
    UIStackView *signature = [[UIStackView alloc] initWithArrangedSubviews:@[[self brandLogoWithSize:31], wordmark]];
    signature.alignment = UIStackViewAlignmentCenter;
    signature.spacing = 8;

    UILabel *headline = [self labelWithText:@"音乐，随时开听。" size:41 color:[SpotifyTheme textPrimary]];
    headline.textAlignment = NSTextAlignmentCenter;
    headline.adjustsFontSizeToFitWidth = YES;
    headline.minimumScaleFactor = 0.76;
    headline.accessibilityTraits |= UIAccessibilityTraitHeader;
    UIStackView *brand = [[UIStackView alloc] initWithArrangedSubviews:@[signature, headline]];
    brand.axis = UILayoutConstraintAxisVertical;
    brand.alignment = UIStackViewAlignmentCenter;
    brand.spacing = 14;
    [self.view addSubview:brand];

    UIButton *login = [self buttonWithTitle:@"登录" primary:YES action:@selector(openForm)];
    UIButton *guest = [self buttonWithTitle:@"游客体验" primary:NO action:@selector(enterAsGuest)];
    UIStackView *actions = [[UIStackView alloc] initWithArrangedSubviews:@[login, guest]];
    actions.axis = UILayoutConstraintAxisVertical;
    actions.spacing = 12;
    [self.view addSubview:actions];
    [actions mas_makeConstraints:^(MASConstraintMaker *make) {
        make.centerX.equalTo(self.view);
        make.width.equalTo(self.view).offset(-48).priorityHigh();
        make.width.lessThanOrEqualTo(@420);
        make.bottom.equalTo(self.view.mas_safeAreaLayoutGuideBottom).offset(-28);
    }];
    [brand mas_makeConstraints:^(MASConstraintMaker *make) {
        make.left.right.equalTo(actions);
        make.centerY.equalTo(self.view.mas_bottom).multipliedBy(0.62).priorityHigh();
        make.top.greaterThanOrEqualTo(self.view.mas_safeAreaLayoutGuideTop);
        make.bottom.lessThanOrEqualTo(actions.mas_top).offset(-24);
    }];
    [headline.widthAnchor constraintLessThanOrEqualToAnchor:brand.widthAnchor].active = YES;
}

+ (instancetype)accountForm {
    SpotifyLoginViewController *form = [[self alloc] init];
    form.showsForm = YES;
    return form;
}

- (void)openForm {
    SpotifyLoginViewController *form = [SpotifyLoginViewController accountForm];
    form.modalPresentationStyle = UIModalPresentationFullScreen;
    [self presentViewController:form animated:YES completion:nil];
}

- (UIStackView *)formContentWithTitle:(NSString *)formTitle {
    UIStackView *content = [self setupScrollContent];
    UIButton *back = [UIButton buttonWithType:UIButtonTypeSystem];
    [back setImage:[UIImage systemImageNamed:@"chevron.left"] forState:UIControlStateNormal];
    back.tintColor = [SpotifyTheme textPrimary];
    back.backgroundColor = [UIColor colorWithWhite:1 alpha:0.09];
    back.layer.cornerRadius = 22;
    back.accessibilityLabel = @"返回";
    [back.widthAnchor constraintEqualToConstant:44].active = YES;
    [back.heightAnchor constraintEqualToConstant:44].active = YES;
    [back addTarget:self action:@selector(closeForm) forControlEvents:UIControlEventTouchUpInside];
    UIView *spacer = [UIView new];
    UIStackView *navigation = [[UIStackView alloc] initWithArrangedSubviews:@[back, spacer, [self brandLogoWithSize:32]]];
    navigation.alignment = UIStackViewAlignmentCenter;
    [content addArrangedSubview:navigation];
    [content setCustomSpacing:25 afterView:navigation];

    UILabel *title = [self labelWithText:formTitle size:37 color:[SpotifyTheme textPrimary]];
    title.accessibilityTraits |= UIAccessibilityTraitHeader;
    [content addArrangedSubview:title];
    [content setCustomSpacing:24 afterView:title];
    return content;
}

- (void)setupForm {
    UIStackView *content = [self formContentWithTitle:@"登录 Spotify"];
    self.emailField = [self addFieldWithLabel:@"邮箱或用户名" secure:NO toStack:content];
    self.accountError = [self addErrorToStack:content];
    self.passwordField = [self addFieldWithLabel:@"密码" secure:YES toStack:content];

    UIButton *visibility = [UIButton buttonWithType:UIButtonTypeSystem];
    visibility.frame = CGRectMake(0, 0, 44, 44);
    visibility.tintColor = [SpotifyTheme textSecondary];
    visibility.accessibilityLabel = @"显示密码";
    [visibility setImage:[UIImage systemImageNamed:@"eye"] forState:UIControlStateNormal];
    [visibility addTarget:self action:@selector(togglePassword:) forControlEvents:UIControlEventTouchUpInside];
    self.passwordField.rightView = visibility;
    self.passwordField.rightViewMode = UITextFieldViewModeAlways;

    self.passwordError = [self addErrorToStack:content];
    UIButton *submit = [self buttonWithTitle:@"登录" primary:YES action:@selector(loginTapped)];
    [content addArrangedSubview:submit];
    [content setCustomSpacing:22 afterView:submit];

    UILabel *otherMethods = [self labelWithText:@"其他登录方式" size:14 color:[SpotifyTheme textSecondary]];
    otherMethods.accessibilityTraits |= UIAccessibilityTraitHeader;
    [content addArrangedSubview:otherMethods];
    [content setCustomSpacing:10 afterView:otherMethods];

    UIButton *phone = [self buttonWithTitle:@"手机号登录" primary:NO action:@selector(openPhoneForm)];
    phone.accessibilityLabel = @"手机号登录";
    [content addArrangedSubview:phone];
    [content setCustomSpacing:10 afterView:phone];

    UIImage *googleIcon = [[UIImage imageNamed:@"GoogleSignInIcon"] imageWithRenderingMode:UIImageRenderingModeAlwaysOriginal];
    UIButton *google = [self providerButtonWithImage:googleIcon label:@"使用 Google 登录，演示"];
    UIImageSymbolConfiguration *iconSize = [UIImageSymbolConfiguration configurationWithPointSize:22 weight:UIImageSymbolWeightMedium];
    UIImage *appleIcon = [UIImage systemImageNamed:@"apple.logo" withConfiguration:iconSize];
    UIButton *apple = [self providerButtonWithImage:appleIcon label:@"使用 Apple 登录，演示"];
    apple.backgroundColor = [UIColor colorWithWhite:0.075 alpha:1];
    apple.layer.cornerRadius = 22;
    apple.layer.borderWidth = 1;
    apple.layer.borderColor = [UIColor colorWithWhite:0.56 alpha:1].CGColor;

    UIStackView *providers = [[UIStackView alloc] initWithArrangedSubviews:@[google, apple]];
    providers.spacing = 16;
    UIView *providerRow = [UIView new];
    [providerRow addSubview:providers];
    [providers mas_makeConstraints:^(MASConstraintMaker *make) {
        make.centerX.top.bottom.equalTo(providerRow);
    }];
    [content addArrangedSubview:providerRow];
    [content setCustomSpacing:20 afterView:providerRow];

    UILabel *demoTitle = [self labelWithText:@"演示账号" size:14 color:[SpotifyTheme textPrimary]];
    demoTitle.font = [SpotifyTheme title:14];
    UILabel *demoDetails = [self labelWithText:[NSString stringWithFormat:@"%@ 或 %@\n密码  %@", DemoEmail, DemoUsername, DemoPassword]
                                          size:14 color:[SpotifyTheme textSecondary]];
    UIStackView *demo = [[UIStackView alloc] initWithArrangedSubviews:@[demoTitle, demoDetails]];
    demo.axis = UILayoutConstraintAxisVertical;
    demo.spacing = 6;
    demo.layoutMargins = UIEdgeInsetsMake(13, 16, 13, 16);
    demo.layoutMarginsRelativeArrangement = YES;
    demo.backgroundColor = [SpotifyTheme surfaceHighlight];
    demo.layer.cornerRadius = 12;
    demo.layer.cornerCurve = kCACornerCurveContinuous;
    [content addArrangedSubview:demo];
}

- (UIButton *)providerButtonWithImage:(UIImage *)image label:(NSString *)label {
    UIButton *button = [UIButton buttonWithType:UIButtonTypeSystem];
    button.accessibilityLabel = label;
    button.tintColor = [SpotifyTheme textPrimary];
    [button setImage:image forState:UIControlStateNormal];
    [button addTarget:self action:@selector(previewProvider:) forControlEvents:UIControlEventTouchUpInside];
    [button mas_makeConstraints:^(MASConstraintMaker *make) { make.width.height.mas_equalTo(44); }];
    return button;
}

- (void)previewProvider:(UIButton *)sender {
    NSString *provider = sender.accessibilityLabel;
    NSString *title = [provider containsString:@"Google"] ? @"使用 Google 登录" : @"使用 Apple 登录";
    UIAlertController *notice = [UIAlertController alertControllerWithTitle:title
        message:@"当前为入口预览。" preferredStyle:UIAlertControllerStyleAlert];
    [notice addAction:[UIAlertAction actionWithTitle:@"知道了" style:UIAlertActionStyleDefault handler:nil]];
    [self presentViewController:notice animated:YES completion:nil];
}

- (void)openPhoneForm {
    [self.view endEditing:YES];
    SpotifyLoginViewController *form = [SpotifyLoginViewController accountForm];
    form.showsPhoneForm = YES;
    form.modalPresentationStyle = UIModalPresentationFullScreen;
    [self presentViewController:form animated:YES completion:nil];
}

- (void)setupPhoneForm {
    UIStackView *content = [self formContentWithTitle:@"手机号登录"];
    UILabel *help = [self labelWithText:@"网易云音乐短信测试。点击发送后，手机号会提交至第三方接口 msapi.awup.cn。本页目前仅支持发码。"
                                   size:15 color:[SpotifyTheme textSecondary]];
    [content addArrangedSubview:help];

    self.phoneField = [self addFieldWithLabel:@"手机号（+86）" secure:NO toStack:content];
    self.phoneField.placeholder = @"输入 11 位手机号";
    self.phoneField.keyboardType = UIKeyboardTypeNumberPad;
    self.phoneField.textContentType = UITextContentTypeTelephoneNumber;
    [self.phoneField removeTarget:self action:@selector(fieldEdited:) forControlEvents:UIControlEventEditingChanged];
    [self.phoneField addTarget:self action:@selector(phoneEdited) forControlEvents:UIControlEventEditingChanged];

    self.codeField = [self addFieldWithLabel:@"短信验证码" secure:YES toStack:content];
    self.codeField.attributedPlaceholder = [[NSAttributedString alloc] initWithString:@"输入短信验证码"
        attributes:@{NSForegroundColorAttributeName: [SpotifyTheme textSecondary]}];
    self.codeField.keyboardType = UIKeyboardTypeNumberPad;
    self.codeField.textContentType = UITextContentTypeOneTimeCode;
    self.codeField.returnKeyType = UIReturnKeyDone;
    [self.codeField removeTarget:self action:@selector(fieldEdited:) forControlEvents:UIControlEventEditingChanged];

    self.sendCodeButton = [self buttonWithTitle:@"获取验证码" primary:YES action:@selector(requestPhoneCode)];
    [self.sendCodeButton setContentHuggingPriority:UILayoutPriorityRequired forAxis:UILayoutConstraintAxisHorizontal];
    [self.sendCodeButton setContentCompressionResistancePriority:UILayoutPriorityRequired forAxis:UILayoutConstraintAxisHorizontal];
    [self.codeField setContentHuggingPriority:UILayoutPriorityDefaultLow forAxis:UILayoutConstraintAxisHorizontal];
    [self.codeField setContentCompressionResistancePriority:UILayoutPriorityDefaultLow forAxis:UILayoutConstraintAxisHorizontal];

    [content removeArrangedSubview:self.codeField];
    [self.codeField removeFromSuperview];
    UIStackView *codeRow = [[UIStackView alloc] initWithArrangedSubviews:@[self.codeField, self.sendCodeButton]];
    codeRow.axis = UILayoutConstraintAxisHorizontal;
    codeRow.alignment = UIStackViewAlignmentFill;
    codeRow.spacing = 10;
    [content addArrangedSubview:codeRow];

    self.codeStatusLabel = [self labelWithText:@"" size:14 color:[SpotifyTheme textSecondary]];
    self.codeStatusLabel.hidden = YES;
    [content addArrangedSubview:self.codeStatusLabel];

    UILabel *verificationStatus = [self labelWithText:@"验码尚未接通，输入仅保留在当前页面。"
                                                  size:14 color:[SpotifyTheme textSecondary]];
    [content addArrangedSubview:verificationStatus];
}

- (void)phoneEdited {
    self.codeField.text = @"";
    self.codeStatusLabel.hidden = YES;
}

- (void)showCodeStatus:(NSString *)message error:(BOOL)error {
    self.codeStatusLabel.text = message;
    self.codeStatusLabel.textColor = error ? [UIColor colorWithRed:1 green:0.42 blue:0.46 alpha:1] : LoginAccent();
    self.codeStatusLabel.hidden = NO;
    UIAccessibilityPostNotification(UIAccessibilityAnnouncementNotification, message);
}

- (void)requestPhoneCode {
    if (self.sendCodeTask) return;
    NSString *number = self.phoneField.text ?: @"";
    if (number.length != 11 ||
        [number rangeOfString:@"^1[3-9][0-9]{9}$" options:NSRegularExpressionSearch].location == NSNotFound) {
        [self showCodeStatus:@"请输入 11 位中国大陆手机号" error:YES];
        return;
    }
    NSTimeInterval now = NSProcessInfo.processInfo.systemUptime;
    if (now < self.nextCodeRequestTime) {
        [self showCodeStatus:[NSString stringWithFormat:@"请在 %.0f 秒后重新获取", ceil(self.nextCodeRequestTime - now)] error:YES];
        return;
    }
    self.nextCodeRequestTime = now + 60;

    NSURL *url = [NSURL URLWithString:@"https://msapi.awup.cn/captcha/sent"];
    NSMutableURLRequest *request = [NSMutableURLRequest requestWithURL:url
        cachePolicy:NSURLRequestReloadIgnoringLocalCacheData timeoutInterval:15];
    request.HTTPMethod = @"POST";
    request.HTTPShouldHandleCookies = NO;
    [request setValue:@"application/x-www-form-urlencoded; charset=UTF-8" forHTTPHeaderField:@"Content-Type"];
    [request setValue:@"no-store" forHTTPHeaderField:@"Cache-Control"];
    request.HTTPBody = [[NSString stringWithFormat:@"phone=%@&ctcode=86", number] dataUsingEncoding:NSUTF8StringEncoding];

    [self.view endEditing:YES];
    self.phoneField.enabled = NO;
    self.sendCodeButton.enabled = NO;
    [self showCodeStatus:@"正在请求短信验证码…" error:NO];

    NSURLSessionConfiguration *configuration = NSURLSessionConfiguration.ephemeralSessionConfiguration;
    configuration.HTTPShouldSetCookies = NO;
    configuration.URLCache = nil;
    NSURLSession *session = [NSURLSession sessionWithConfiguration:configuration delegate:self delegateQueue:nil];
    __weak typeof(self) weakSelf = self;
    self.sendCodeTask = [session dataTaskWithRequest:request completionHandler:^(NSData *data, NSURLResponse *response, NSError *error) {
        NSInteger status = [response isKindOfClass:NSHTTPURLResponse.class] ? [(NSHTTPURLResponse *)response statusCode] : 0;
        id payload = data.length ? [NSJSONSerialization JSONObjectWithData:data options:0 error:NULL] : nil;
        NSDictionary *json = [payload isKindOfClass:NSDictionary.class] ? payload : nil;
        id code = json[@"code"];
        BOOL sent = !error && status >= 200 && status < 300 &&
            [code respondsToSelector:@selector(integerValue)] && [code integerValue] == 200 &&
            ![json[@"data"] isEqual:@NO];
        dispatch_async(dispatch_get_main_queue(), ^{
            __strong typeof(weakSelf) self = weakSelf;
            if (!self.sendCodeTask || self.isBeingDismissed) return;
            self.sendCodeTask = nil;
            self.phoneField.enabled = YES;
            self.sendCodeButton.enabled = YES;
            [self showCodeStatus:sent ? @"验证码已请求发送，请查看手机短信。"
                                     : @"接口未确认发送，请先查看短信，稍后再试。" error:!sent];
        });
    }];
    [self.sendCodeTask resume];
    [session finishTasksAndInvalidate];
}

- (void)URLSession:(NSURLSession *)session task:(NSURLSessionTask *)task
willPerformHTTPRedirection:(NSHTTPURLResponse *)response newRequest:(NSURLRequest *)request
 completionHandler:(void (^)(NSURLRequest * _Nullable))completionHandler {
    completionHandler(nil);
}

- (UITextField *)addFieldWithLabel:(NSString *)title secure:(BOOL)secure toStack:(UIStackView *)stack {
    UILabel *label = [self labelWithText:title size:15 color:UIColor.whiteColor];
    label.font = [SpotifyTheme title:15];
    [stack addArrangedSubview:label];
    [stack setCustomSpacing:6 afterView:label];

    UITextField *field = [[UITextField alloc] init];
    field.accessibilityLabel = title;
    field.backgroundColor = [SpotifyTheme surface];
    field.layer.cornerRadius = 12;
    field.layer.cornerCurve = kCACornerCurveContinuous;
    field.attributedPlaceholder = [[NSAttributedString alloc] initWithString:secure ? @"输入密码" : @"输入邮箱或用户名"
        attributes:@{NSForegroundColorAttributeName: [SpotifyTheme textSecondary]}];
    [self updateBorderForField:field error:NO];
    field.textColor = UIColor.whiteColor;
    field.font = [SpotifyTheme body:17];
    field.leftView = [[UIView alloc] initWithFrame:CGRectMake(0, 0, 16, 1)];
    field.leftViewMode = UITextFieldViewModeAlways;
    field.secureTextEntry = secure;
    field.returnKeyType = secure ? UIReturnKeyGo : UIReturnKeyNext;
    field.keyboardType = secure ? UIKeyboardTypeDefault : UIKeyboardTypeEmailAddress;
    field.autocapitalizationType = UITextAutocapitalizationTypeNone;
    field.autocorrectionType = UITextAutocorrectionTypeNo;
    field.delegate = self;
    [field addTarget:self action:@selector(fieldEdited:) forControlEvents:UIControlEventEditingChanged];
    [field.heightAnchor constraintEqualToConstant:55].active = YES;
    [stack addArrangedSubview:field];
    return field;
}

- (void)togglePassword:(UIButton *)sender {
    self.passwordField.secureTextEntry = !self.passwordField.secureTextEntry;
    BOOL hidden = self.passwordField.secureTextEntry;
    sender.accessibilityLabel = hidden ? @"显示密码" : @"隐藏密码";
    [sender setImage:[UIImage systemImageNamed:hidden ? @"eye" : @"eye.slash"] forState:UIControlStateNormal];
}

- (UILabel *)addErrorToStack:(UIStackView *)stack {
    UILabel *label = [self labelWithText:@"" size:14 color:[UIColor colorWithRed:1 green:0.42 blue:0.46 alpha:1]];
    label.hidden = YES;
    [stack addArrangedSubview:label];
    return label;
}

- (NSString *)validationMessageForField:(UITextField *)field {
    if (field == self.emailField) {
        NSString *name = [field.text stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceAndNewlineCharacterSet];
        if (!name.length) return @"请输入邮箱或用户名";
        if ([name caseInsensitiveCompare:DemoEmail] == NSOrderedSame ||
            [name caseInsensitiveCompare:DemoUsername] == NSOrderedSame) return nil;
        return @"演示账号不正确";
    }
    if (!field.text.length) return @"请输入密码";
    return [field.text isEqualToString:DemoPassword] ? nil : @"演示密码不正确";
}

- (BOOL)validateField:(UITextField *)field {
    UILabel *label = field == self.emailField ? self.accountError : self.passwordError;
    NSString *message = [self validationMessageForField:field];
    label.text = message;
    label.hidden = message == nil;
    [self updateBorderForField:field error:message != nil];
    field.accessibilityHint = message;
    return message == nil;
}

- (void)updateBorderForField:(UITextField *)field error:(BOOL)error {
    UIColor *color = error ? [UIColor colorWithRed:1 green:0.42 blue:0.46 alpha:1] :
        field.isFirstResponder ? LoginAccent() : [UIColor colorWithWhite:1 alpha:0.20];
    field.layer.borderColor = color.CGColor;
    field.layer.borderWidth = error || field.isFirstResponder ? 2 : 1;
}

- (void)textFieldDidBeginEditing:(UITextField *)field {
    UILabel *error = field == self.emailField ? self.accountError : self.passwordError;
    [self updateBorderForField:field error:error && !error.hidden];
}

- (void)textFieldDidEndEditing:(UITextField *)field {
    UILabel *error = field == self.emailField ? self.accountError : self.passwordError;
    [self updateBorderForField:field error:error && !error.hidden];
}

- (void)fieldEdited:(UITextField *)field {
    UILabel *label = field == self.emailField ? self.accountError : self.passwordError;
    if (!label.hidden) [self validateField:field];
}

- (void)loginTapped {
    BOOL accountValid = [self validateField:self.emailField];
    BOOL passwordValid = [self validateField:self.passwordField];
    if (!accountValid || !passwordValid) {
        NSString *error = accountValid ? self.passwordError.text : self.accountError.text;
        UIAccessibilityPostNotification(UIAccessibilityAnnouncementNotification, error);
        return;
    }
    NSString *name = [self.emailField.text stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceAndNewlineCharacterSet];
    self.passwordField.text = @"";
    [self enterWithDisplayName:name accountIdentifier:DemoEmail];
}

- (BOOL)textFieldShouldReturn:(UITextField *)textField {
    if (self.showsPhoneForm) {
        if (textField == self.phoneField) {
            [self requestPhoneCode];
        } else {
            [textField resignFirstResponder];
        }
        return YES;
    }
    if (textField == self.emailField) {
        [self.passwordField becomeFirstResponder];
    } else {
        [self loginTapped];
    }
    return YES;
}

- (void)closeForm {
    self.codeField.text = @"";
    [self.sendCodeTask cancel];
    self.sendCodeTask = nil;
    [self dismissViewControllerAnimated:YES completion:nil];
}

- (void)enterAsGuest {
    [self enterWithDisplayName:@"游客" accountIdentifier:nil];
}

- (void)enterWithDisplayName:(NSString *)displayName accountIdentifier:(NSString *)accountIdentifier {
    UIWindow *window = self.view.window;
    [self.view endEditing:YES];
    [UIView transitionWithView:window duration:0.25 options:UIViewAnimationOptionTransitionCrossDissolve animations:^{
        window.rootViewController = [[SpotifyMainTabBarController alloc] initWithDisplayName:displayName accountIdentifier:accountIdentifier];
    } completion:nil];
}

@end
