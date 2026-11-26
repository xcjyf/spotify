#import "SpotifyLoginViewController.h"
#import "SpotifyTheme.h"
#import "SpotifyMainTabBarController.h"
#import "Masonry.h"

static NSString * const DemoEmail = @"demo@example.com";
static NSString * const DemoUsername = @"demo";
static NSString * const DemoPassword = @"demo-test";

@interface SpotifyLoginViewController () <UITextFieldDelegate>
@property (nonatomic, strong) UITextField *emailField;
@property (nonatomic, strong) UITextField *passwordField;
@property (nonatomic, strong) UILabel *accountError;
@property (nonatomic, strong) UILabel *passwordError;
@property (nonatomic, assign) BOOL showsForm;
@end

@implementation SpotifyLoginViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = [UIColor colorWithWhite:0.045 alpha:1];
    if (self.showsForm) {
        [self setupForm];
    } else {
        [self setupWelcome];
    }
}

- (UIStackView *)setupScrollContent {
    UIScrollView *scroll = [[UIScrollView alloc] init];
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
    configuration.baseBackgroundColor = primary ? [SpotifyTheme accent] : UIColor.blackColor;
    configuration.baseForegroundColor = primary ? UIColor.blackColor : UIColor.whiteColor;
    configuration.background.strokeColor = [SpotifyTheme textSecondary];
    configuration.background.strokeWidth = primary ? 0 : 1;
    configuration.attributedTitle = [[NSAttributedString alloc] initWithString:title attributes:@{
        NSFontAttributeName: [SpotifyTheme title:16]
    }];
    UIButton *button = [UIButton buttonWithConfiguration:configuration primaryAction:nil];
    [button addTarget:self action:action forControlEvents:UIControlEventTouchUpInside];
    [button.heightAnchor constraintGreaterThanOrEqualToConstant:52].active = YES;
    return button;
}

- (void)setupWelcome {
    UIImageView *logo = [[UIImageView alloc] initWithImage:[UIImage imageNamed:@"SpotifyLogo"]];
    logo.contentMode = UIViewContentModeScaleAspectFit;
    logo.accessibilityLabel = @"Spotify";
    logo.isAccessibilityElement = YES;
    [logo mas_makeConstraints:^(MASConstraintMaker *make) {
        make.width.height.mas_equalTo(68);
    }];

    UILabel *headline = [self labelWithText:@"数百万首歌曲，\n免费畅听。" size:38 color:UIColor.whiteColor];
    headline.textAlignment = NSTextAlignmentCenter;
    UIStackView *brand = [[UIStackView alloc] initWithArrangedSubviews:@[logo, headline]];
    brand.axis = UILayoutConstraintAxisVertical;
    brand.alignment = UIStackViewAlignmentCenter;
    brand.spacing = 24;
    [self.view addSubview:brand];

    UIButton *login = [self buttonWithTitle:@"登录" primary:YES action:@selector(openForm)];
    UIButton *guest = [self buttonWithTitle:@"游客体验" primary:NO action:@selector(enterAsGuest)];
    UIStackView *actions = [[UIStackView alloc] initWithArrangedSubviews:@[login, guest]];
    actions.axis = UILayoutConstraintAxisVertical;
    actions.distribution = UIStackViewDistributionFillEqually;
    actions.spacing = 12;
    [self.view addSubview:actions];
    [actions mas_makeConstraints:^(MASConstraintMaker *make) {
        make.centerX.equalTo(self.view);
        make.width.equalTo(self.view).offset(-48).priorityHigh();
        make.width.lessThanOrEqualTo(@420);
        make.bottom.equalTo(self.view.mas_safeAreaLayoutGuideBottom).offset(-24);
    }];
    [brand mas_makeConstraints:^(MASConstraintMaker *make) {
        make.left.right.equalTo(actions);
        make.centerY.equalTo(self.view).offset(-32).priorityHigh();
        make.top.greaterThanOrEqualTo(self.view.mas_safeAreaLayoutGuideTop);
        make.bottom.lessThanOrEqualTo(actions.mas_top).offset(-20);
    }];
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

- (void)setupForm {
    UIStackView *content = [self setupScrollContent];
    UIButton *back = [UIButton buttonWithType:UIButtonTypeSystem];
    [back setImage:[UIImage systemImageNamed:@"chevron.left"] forState:UIControlStateNormal];
    back.tintColor = UIColor.whiteColor;
    back.accessibilityLabel = @"返回";
    back.contentHorizontalAlignment = UIControlContentHorizontalAlignmentLeading;
    [back.heightAnchor constraintEqualToConstant:44].active = YES;
    [back addTarget:self action:@selector(closeForm) forControlEvents:UIControlEventTouchUpInside];
    [content addArrangedSubview:back];

    UILabel *title = [self labelWithText:@"登录 Spotify" size:36 color:UIColor.whiteColor];
    [content addArrangedSubview:title];
    [content setCustomSpacing:6 afterView:title];
    NSString *hint = [NSString stringWithFormat:@"演示账号：%@ 或 %@\n演示密码：%@", DemoEmail, DemoUsername, DemoPassword];
    [content addArrangedSubview:[self labelWithText:hint size:14 color:[SpotifyTheme textSecondary]]];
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
    [content addArrangedSubview:[self buttonWithTitle:@"登录" primary:YES action:@selector(loginTapped)]];
}

- (UITextField *)addFieldWithLabel:(NSString *)title secure:(BOOL)secure toStack:(UIStackView *)stack {
    UILabel *label = [self labelWithText:title size:15 color:UIColor.whiteColor];
    label.font = [SpotifyTheme title:15];
    [stack addArrangedSubview:label];
    [stack setCustomSpacing:6 afterView:label];

    UITextField *field = [[UITextField alloc] init];
    field.accessibilityLabel = title;
    field.backgroundColor = [SpotifyTheme surfaceHighlight];
    field.layer.cornerRadius = 4;
    field.textColor = UIColor.whiteColor;
    field.font = [SpotifyTheme body:17];
    field.leftView = [[UIView alloc] initWithFrame:CGRectMake(0, 0, 14, 1)];
    field.leftViewMode = UITextFieldViewModeAlways;
    field.secureTextEntry = secure;
    field.returnKeyType = secure ? UIReturnKeyGo : UIReturnKeyNext;
    field.keyboardType = secure ? UIKeyboardTypeDefault : UIKeyboardTypeEmailAddress;
    field.autocapitalizationType = UITextAutocapitalizationTypeNone;
    field.autocorrectionType = UITextAutocorrectionTypeNo;
    field.delegate = self;
    [field addTarget:self action:@selector(fieldEdited:) forControlEvents:UIControlEventEditingChanged];
    [field.heightAnchor constraintEqualToConstant:52].active = YES;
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
    field.layer.borderColor = label.textColor.CGColor;
    field.layer.borderWidth = message ? 2 : 0;
    field.accessibilityHint = message;
    return message == nil;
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
    if (textField == self.emailField) {
        [self.passwordField becomeFirstResponder];
    } else {
        [self loginTapped];
    }
    return YES;
}

- (void)closeForm {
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
