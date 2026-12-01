#import "SpotifyRadioCell.h"
#import "SpotifyCoverView.h"
#import "SpotifyTheme.h"
#import "Masonry.h"

@interface SpotifyRadioDiscView : SpotifyCoverView
@end

@implementation SpotifyRadioDiscView
- (void)layoutSubviews {
    [super layoutSubviews];
    self.layer.cornerRadius = CGRectGetWidth(self.bounds) / 2;
}
@end

@interface SpotifyRadioCell ()
@property (nonatomic, strong) UIView *poster;
@property (nonatomic, strong) NSArray<SpotifyCoverView *> *discs;
@property (nonatomic, strong) UILabel *station;
@property (nonatomic, strong) UILabel *artists;
@end

@implementation SpotifyRadioCell

- (instancetype)initWithFrame:(CGRect)frame {
    self = [super initWithFrame:frame];
    if (self) {
        _poster = [[UIView alloc] init];
        _poster.layer.cornerRadius = 5;
        _poster.clipsToBounds = YES;
        [self.contentView addSubview:_poster];
        [_poster mas_makeConstraints:^(MASConstraintMaker *make) {
            make.top.left.right.equalTo(self.contentView);
            make.height.equalTo(self.poster.mas_width);
        }];
        NSMutableArray *images = [NSMutableArray array];
        for (NSUInteger i = 0; i < 3; i++) {
            SpotifyCoverView *image = [[SpotifyRadioDiscView alloc] init];
            [_poster addSubview:image];
            [image mas_makeConstraints:^(MASConstraintMaker *make) {
                make.centerY.equalTo(self.poster.mas_bottom).multipliedBy(0.48);
                CGFloat centers[] = {0.02, 0.98, 0.5};
                make.centerX.equalTo(self.poster.mas_right).multipliedBy(centers[i]);
                make.width.equalTo(self.poster).multipliedBy(i == 2 ? 0.57 : 0.38);
                make.height.equalTo(image.mas_width);
            }];
            [images addObject:image];
        }
        _discs = images;
        UIImageView *mark = [[UIImageView alloc] initWithImage:[UIImage imageNamed:@"SpotifyLogo"]];
        [_poster addSubview:mark];
        [mark mas_makeConstraints:^(MASConstraintMaker *make) {
            make.top.left.equalTo(self.poster).offset(7);
            make.width.height.mas_equalTo(13);
        }];
        UILabel *badge = [[UILabel alloc] init];
        badge.text = @"电台";
        badge.textColor = UIColor.blackColor;
        badge.font = [SpotifyTheme title:10];
        [_poster addSubview:badge];
        [badge mas_makeConstraints:^(MASConstraintMaker *make) {
            make.right.equalTo(self.poster).offset(-8);
            make.centerY.equalTo(mark);
        }];
        _station = [[UILabel alloc] init];
        _station.font = [SpotifyTheme boldTitle:19];
        _station.adjustsFontSizeToFitWidth = YES;
        _station.minimumScaleFactor = 0.72;
        _station.textColor = UIColor.blackColor;
        [_poster addSubview:_station];
        [_station mas_makeConstraints:^(MASConstraintMaker *make) {
            make.left.equalTo(self.poster).offset(8);
            make.right.bottom.equalTo(self.poster).offset(-8);
        }];
        _artists = [[UILabel alloc] init];
        _artists.font = [SpotifyTheme body:14];
        _artists.textColor = [SpotifyTheme textSecondary];
        _artists.numberOfLines = 2;
        [self.contentView addSubview:_artists];
        [_artists mas_makeConstraints:^(MASConstraintMaker *make) {
            make.top.equalTo(self.poster.mas_bottom).offset(8);
            make.left.right.equalTo(self.poster);
        }];
    }
    return self;
}

- (void)configureWithItem:(SpotifyMediaItem *)item {
    self.poster.backgroundColor = item.colors.firstObject;
    self.station.text = item.title;
    self.artists.text = item.subtitle;
    [self.discs[0] configureWithColors:@[[SpotifyTheme surfaceHighlight], [SpotifyTheme background]] symbol:@"waveform"];
    [self.discs[1] configureWithColors:@[[SpotifyTheme surfaceHighlight], [SpotifyTheme background]] symbol:@"waveform"];
    [self.discs[2] configureWithItem:item thumbnailPixelSize:320];
    self.isAccessibilityElement = YES;
    self.accessibilityTraits = UIAccessibilityTraitButton;
    self.accessibilityLabel = item.title;
    self.accessibilityValue = item.subtitle;
}

@end
