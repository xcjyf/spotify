#import "SpotifyPlayerTransition.h"
#import "SpotifyMiniPlayerView.h"
#import <QuartzCore/QuartzCore.h>

static CGFloat ClampProgress(CGFloat progress) {
    return MIN(1, MAX(0, progress));
}

static CGFloat Interpolate(CGFloat start, CGFloat end, CGFloat progress) {
    return start + (end - start) * progress;
}

static UIImage *ArtworkImage(UIView *view, CGFloat targetWidth) {
    UIGraphicsImageRendererFormat *format = [UIGraphicsImageRendererFormat defaultFormat];
    format.scale *= MAX(1, targetWidth / CGRectGetWidth(view.bounds));
    format.opaque = YES;
    UIGraphicsImageRenderer *renderer = [[UIGraphicsImageRenderer alloc] initWithSize:view.bounds.size format:format];
    return [renderer imageWithActions:^(UIGraphicsImageRendererContext *context) {
        [CATransaction begin];
        [CATransaction setDisableActions:YES];
        CGFloat radius = view.layer.cornerRadius;
        view.layer.cornerRadius = 0;
        [view.layer renderInContext:context.CGContext];
        view.layer.cornerRadius = radius;
        [CATransaction commit];
    }];
}

@interface SpotifyPlayerPresentationController : UIPresentationController
@end

@implementation SpotifyPlayerPresentationController

- (BOOL)shouldRemovePresentersView { return NO; }

- (CGRect)frameOfPresentedViewInContainerView {
    return self.containerView.bounds;
}

- (void)containerViewWillLayoutSubviews {
    [super containerViewWillLayoutSubviews];
    self.presentedView.frame = self.frameOfPresentedViewInContainerView;
}

@end

@interface SpotifyPlayerAnimator : NSObject <UIViewControllerAnimatedTransitioning, UIViewControllerInteractiveTransitioning>
@property (nonatomic, weak) SpotifyMiniPlayerView *miniPlayer;
@property (nonatomic, weak) UIView *fullArtwork;
@property (nonatomic, copy) NSArray<UIView *> *foreground;
@property (nonatomic) BOOL presenting;
@property (nonatomic) BOOL reduceMotion;
@property (nonatomic, copy) void (^onCompletion)(void);

@property (nonatomic, strong) id<UIViewControllerContextTransitioning> context;
@property (nonatomic, strong) UIView *fullscreen;
@property (nonatomic, strong) UIView *tint;
@property (nonatomic, strong) UIImageView *proxy;
@property (nonatomic) CGRect miniFrame;
@property (nonatomic) CGRect fullFrame;
@property (nonatomic) CGFloat miniRadius;
@property (nonatomic) CGFloat fullRadius;
@property (nonatomic) CGFloat progress;
@property (nonatomic, strong) NSNumber *finishDecision;
@property (nonatomic, strong) CADisplayLink *displayLink;
@property (nonatomic) CGFloat settleStart;
@property (nonatomic) CGFloat settleEnd;
@property (nonatomic) CFTimeInterval settleTime;
@property (nonatomic) NSTimeInterval settleDuration;

- (void)updateProgress:(CGFloat)progress;
- (void)endInteractionFinishing:(BOOL)finish;
@end

@implementation SpotifyPlayerAnimator

- (NSTimeInterval)transitionDuration:(id<UIViewControllerContextTransitioning>)context {
    return self.reduceMotion ? 0.16 : 0.32;
}

- (void)animateTransition:(id<UIViewControllerContextTransitioning>)context {
    [self prepare:context];
    [self animateToProgress:1 duration:context.isAnimated ? [self transitionDuration:context] : 0];
}

- (void)startInteractiveTransition:(id<UIViewControllerContextTransitioning>)context {
    [self prepare:context];
    [self updateProgress:self.progress];
    if (self.finishDecision) [self endInteractionFinishing:self.finishDecision.boolValue];
}

- (void)prepare:(id<UIViewControllerContextTransitioning>)context {
    self.context = context;
    UIView *container = context.containerView;
    self.fullscreen = [context viewForKey:self.presenting ? UITransitionContextToViewKey : UITransitionContextFromViewKey];
    if (self.presenting) {
        UIViewController *player = [context viewControllerForKey:UITransitionContextToViewControllerKey];
        CGRect frame = [context finalFrameForViewController:player];
        self.fullscreen.frame = CGRectIsEmpty(frame) ? container.bounds : frame;
        [container addSubview:self.fullscreen];
    }
    [container layoutIfNeeded];
    [self.fullscreen layoutIfNeeded];
    [self.miniPlayer layoutIfNeeded];
    [self.miniPlayer.transitionArtworkView layoutIfNeeded];
    [self.fullArtwork layoutIfNeeded];

    UIView *miniArtwork = self.miniPlayer.transitionArtworkView;
    if (!self.reduceMotion && miniArtwork.window && self.fullArtwork.window &&
        !CGRectIsEmpty(miniArtwork.bounds) && !CGRectIsEmpty(self.fullArtwork.bounds)) {
        self.miniFrame = [miniArtwork convertRect:miniArtwork.bounds toView:container];
        self.fullFrame = [self.fullArtwork convertRect:self.fullArtwork.bounds toView:container];
        self.miniRadius = miniArtwork.layer.cornerRadius;
        self.fullRadius = self.fullArtwork.layer.cornerRadius;

        UIView *source = self.presenting ? miniArtwork : self.fullArtwork;
        UIImage *image = ArtworkImage(source, CGRectGetWidth(self.fullFrame));
        self.proxy = [[UIImageView alloc] initWithImage:image];
        self.proxy.userInteractionEnabled = NO;
        self.proxy.clipsToBounds = YES;
        [container addSubview:self.proxy];

        self.tint = [[UIView alloc] initWithFrame:self.fullscreen.frame];
        self.tint.backgroundColor = self.miniPlayer.backgroundColor;
        self.tint.userInteractionEnabled = NO;
        [container insertSubview:self.tint belowSubview:self.fullscreen];
        // Use alpha to keep the artwork's arranged stack view at its laid-out size.
        self.fullArtwork.superview.alpha = 0;
        miniArtwork.alpha = 0;
    }
    [self renderProgress:self.progress];
}

- (void)renderProgress:(CGFloat)progress {
    self.progress = progress;
    CGFloat expansion = self.presenting ? progress : 1 - progress;
    self.fullscreen.alpha = expansion;
    if (!self.proxy) return;

    CGFloat x = Interpolate(CGRectGetMidX(self.miniFrame), CGRectGetMidX(self.fullFrame), expansion);
    CGFloat y = Interpolate(CGRectGetMidY(self.miniFrame), CGRectGetMidY(self.fullFrame), expansion);
    CGFloat width = Interpolate(CGRectGetWidth(self.miniFrame), CGRectGetWidth(self.fullFrame), expansion);
    CGFloat height = Interpolate(CGRectGetHeight(self.miniFrame), CGRectGetHeight(self.fullFrame), expansion);
    CGFloat arc = -12 * sin(M_PI * expansion);
    CGFloat controls = ClampProgress((expansion - 0.43) / 0.57);
    for (UIView *view in self.foreground) view.alpha = controls;
    self.tint.alpha = 0.46 * sin(M_PI * expansion);

    [CATransaction begin];
    [CATransaction setDisableActions:YES];
    self.proxy.center = CGPointMake(x + arc, y);
    self.proxy.bounds = CGRectMake(0, 0, width, height);
    self.proxy.layer.cornerRadius = Interpolate(self.miniRadius, self.fullRadius, expansion);
    [CATransaction commit];
}

- (void)updateProgress:(CGFloat)progress {
    progress = ClampProgress(progress);
    if (!self.context) {
        self.progress = progress;
        return;
    }
    [self.context updateInteractiveTransition:progress];
    [self renderProgress:progress];
}

- (void)endInteractionFinishing:(BOOL)finish {
    if (!self.context) {
        self.finishDecision = @(finish);
        return;
    }
    self.finishDecision = nil;
    if (finish) [self.context finishInteractiveTransition];
    else [self.context cancelInteractiveTransition];

    CGFloat end = finish ? 1 : 0;
    CGFloat remaining = fabs(end - self.progress);
    NSTimeInterval duration = remaining > 0 ? MAX(0.09, [self transitionDuration:self.context] * remaining) : 0;
    [self animateToProgress:end duration:duration];
}

- (void)animateToProgress:(CGFloat)end duration:(NSTimeInterval)duration {
    if (duration <= 0) {
        [self renderProgress:end];
        [self complete];
        return;
    }
    self.settleStart = self.progress;
    self.settleEnd = end;
    self.settleTime = CACurrentMediaTime();
    self.settleDuration = duration;
    self.displayLink = [CADisplayLink displayLinkWithTarget:self selector:@selector(tick:)];
    [self.displayLink addToRunLoop:NSRunLoop.mainRunLoop forMode:NSRunLoopCommonModes];
}

- (void)tick:(CADisplayLink *)link {
    CGFloat fraction = ClampProgress((link.targetTimestamp - self.settleTime) / self.settleDuration);
    CGFloat tail = 1 - fraction;
    [self renderProgress:Interpolate(self.settleStart, self.settleEnd, 1 - tail * tail * tail)];
    if (fraction >= 1) [self complete];
}

- (void)complete {
    [self.displayLink invalidate];
    self.displayLink = nil;

    id<UIViewControllerContextTransitioning> context = self.context;
    BOOL completed = !context.transitionWasCancelled;
    if (self.presenting != completed) [self.fullscreen removeFromSuperview];
    self.fullArtwork.superview.alpha = 1;
    self.miniPlayer.transitionArtworkView.alpha = 1;
    for (UIView *view in self.foreground) view.alpha = 1;
    self.fullscreen.alpha = 1;
    [self.proxy removeFromSuperview];
    [self.tint removeFromSuperview];
    self.context = nil;
    [context completeTransition:completed];
    if (self.onCompletion) self.onCompletion();
}

@end

@interface SpotifyPlayerTransition () <UIGestureRecognizerDelegate>
@property (nonatomic, weak) SpotifyMiniPlayerView *miniPlayer;
@property (nonatomic, weak) UIViewController *player;
@property (nonatomic, weak) UIView *artwork;
@property (nonatomic, weak) UIView *header;
@property (nonatomic, weak) UIScrollView *content;
@property (nonatomic, strong, nullable) SpotifyPlayerAnimator *interactiveDismissal;
@property (nonatomic) CGFloat travel;
@end

@implementation SpotifyPlayerTransition

- (instancetype)initWithMiniPlayer:(SpotifyMiniPlayerView *)miniPlayer {
    self = [super init];
    if (self) _miniPlayer = miniPlayer;
    return self;
}

- (void)attachToPlayer:(UIViewController *)player artwork:(UIView *)artwork header:(UIView *)header content:(UIScrollView *)content {
    self.player = player;
    self.artwork = artwork;
    self.header = header;
    self.content = content;
    UIPanGestureRecognizer *pan = [[UIPanGestureRecognizer alloc] initWithTarget:self action:@selector(handlePan:)];
    pan.delegate = self;
    [player.view addGestureRecognizer:pan];
    [content.panGestureRecognizer requireGestureRecognizerToFail:pan];
}

- (UIPresentationController *)presentationControllerForPresentedViewController:(UIViewController *)presented
                                                       presentingViewController:(UIViewController *)presenting
                                                           sourceViewController:(UIViewController *)source {
    return [[SpotifyPlayerPresentationController alloc] initWithPresentedViewController:presented presentingViewController:presenting];
}

- (SpotifyPlayerAnimator *)animatorPresenting:(BOOL)presenting {
    SpotifyPlayerAnimator *animator = [[SpotifyPlayerAnimator alloc] init];
    animator.presenting = presenting;
    animator.reduceMotion = UIAccessibilityIsReduceMotionEnabled();
    animator.miniPlayer = self.miniPlayer;
    return animator;
}

- (void)configureAnimator:(SpotifyPlayerAnimator *)animator {
    animator.fullArtwork = self.artwork;
    if (self.header && self.content) animator.foreground = @[self.header, self.content];
}

- (id<UIViewControllerAnimatedTransitioning>)animationControllerForPresentedController:(UIViewController *)presented
                                                                 presentingController:(UIViewController *)presenting
                                                                     sourceController:(UIViewController *)source {
    [presented loadViewIfNeeded];
    SpotifyPlayerAnimator *animator = [self animatorPresenting:YES];
    [self configureAnimator:animator];
    return animator;
}

- (id<UIViewControllerAnimatedTransitioning>)animationControllerForDismissedController:(UIViewController *)dismissed {
    SpotifyPlayerAnimator *animator = self.interactiveDismissal ?: [self animatorPresenting:NO];
    [self configureAnimator:animator];
    return animator;
}

- (id<UIViewControllerInteractiveTransitioning>)interactionControllerForDismissal:(id<UIViewControllerAnimatedTransitioning>)animator {
    return animator == self.interactiveDismissal ? self.interactiveDismissal : nil;
}

- (BOOL)gestureRecognizer:(UIGestureRecognizer *)gesture shouldReceiveTouch:(UITouch *)touch {
    if (self.interactiveDismissal || self.player.isBeingPresented || self.player.isBeingDismissed ||
        self.player.presentedViewController) return NO;
    for (UIView *view = touch.view; view && view != self.player.view; view = view.superview) {
        if ([view isKindOfClass:UIControl.class]) return NO;
    }
    if (self.content.contentOffset.y > -self.content.adjustedContentInset.top + 1) return NO;
    if (CGRectContainsPoint(self.header.bounds, [touch locationInView:self.header])) return YES;
    CGFloat top = -self.content.adjustedContentInset.top;
    return self.content.contentOffset.y <= top + 1 &&
           CGRectContainsPoint(self.artwork.bounds, [touch locationInView:self.artwork]);
}

- (BOOL)gestureRecognizerShouldBegin:(UIPanGestureRecognizer *)pan {
    CGPoint velocity = [pan velocityInView:pan.view];
    return velocity.y > 0 && velocity.y > fabs(velocity.x);
}

- (void)handlePan:(UIPanGestureRecognizer *)pan {
    if (pan.state == UIGestureRecognizerStateBegan) {
        UIView *window = pan.view.window;
        CGRect mini = [self.miniPlayer.transitionArtworkView convertRect:self.miniPlayer.transitionArtworkView.bounds toView:window];
        CGRect full = [self.artwork convertRect:self.artwork.bounds toView:window];
        self.travel = MAX(180, CGRectGetMidY(mini) - CGRectGetMidY(full));

        SpotifyPlayerAnimator *animator = [self animatorPresenting:NO];
        __weak typeof(self) weakSelf = self;
        animator.onCompletion = ^{ weakSelf.interactiveDismissal = nil; };
        self.interactiveDismissal = animator;
        [self.player dismissViewControllerAnimated:YES completion:nil];
    }
    if (!self.interactiveDismissal) return;

    CGFloat progress = ClampProgress([pan translationInView:pan.view].y / self.travel);
    if (pan.state == UIGestureRecognizerStateChanged || pan.state == UIGestureRecognizerStateEnded) {
        [self.interactiveDismissal updateProgress:progress];
    }
    if (pan.state == UIGestureRecognizerStateEnded) {
        CGFloat velocity = [pan velocityInView:pan.view].y;
        BOOL finish = progress >= 0.33 || (progress > 0.04 && velocity > 800);
        [self.interactiveDismissal endInteractionFinishing:finish];
    } else if (pan.state == UIGestureRecognizerStateCancelled || pan.state == UIGestureRecognizerStateFailed) {
        [self.interactiveDismissal endInteractionFinishing:NO];
    }
}

@end
