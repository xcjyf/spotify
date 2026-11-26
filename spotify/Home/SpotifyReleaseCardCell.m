#import "SpotifyReleaseCardCell.h"
#import "SpotifyCoverView.h"
#import "SpotifyTheme.h"
#import "Masonry.h"

@interface SpotifyReleaseCardCell ()
@property (nonatomic, strong) SpotifyCoverView *artwork;
@property (nonatomic, strong) UILabel *artistLabel;
@property (nonatomic, strong) UILabel *albumLabel;
@property (nonatomic, strong) UILabel *tracksLabel;
@end

@implementation SpotifyReleaseCardCell

- (instancetype)initWithFrame:(CGRect)frame {
    self = [super initWithFrame:frame];
    if (self) {
        self.contentView.layer.cornerRadius = 10;
        self.contentView.clipsToBounds = YES;
        [self setupAlbum];
        [self setupSummary];
        [self setupActions];
    }
    return self;
}

- (UIColor *)secondaryTextColor {
    return [UIColor colorWithWhite:1 alpha:0.75];
}

- (UIImageView *)iconNamed:(NSString *)name size:(CGFloat)size {
    UIImageSymbolConfiguration *configuration = [UIImageSymbolConfiguration configurationWithPointSize:size
                                                                                               weight:UIImageSymbolWeightMedium];
    UIImageView *icon = [[UIImageView alloc] initWithImage:[UIImage systemImageNamed:name withConfiguration:configuration]];
    icon.tintColor = [SpotifyTheme textPrimary];
    icon.contentMode = UIViewContentModeScaleAspectFit;
    return icon;
}

- (void)setupAlbum {
    self.artwork = [[SpotifyCoverView alloc] init];
    self.artwork.layer.cornerRadius = 5;
    [self.contentView addSubview:self.artwork];

    self.artistLabel = [[UILabel alloc] init];
    self.artistLabel.font = [SpotifyTheme title:17];
    self.artistLabel.textColor = [SpotifyTheme textPrimary];
    [self.contentView addSubview:self.artistLabel];

    self.albumLabel = [[UILabel alloc] init];
    self.albumLabel.font = [SpotifyTheme body:15];
    self.albumLabel.textColor = [self secondaryTextColor];
    self.albumLabel.numberOfLines = 2;
    self.albumLabel.lineBreakMode = NSLineBreakByTruncatingTail;
    [self.contentView addSubview:self.albumLabel];

    UIImageView *more = [self iconNamed:@"ellipsis" size:20];
    more.transform = CGAffineTransformMakeRotation(M_PI_2);
    more.tintColor = [self secondaryTextColor];
    [self.contentView addSubview:more];

    [self.artwork mas_makeConstraints:^(MASConstraintMaker *make) {
        make.top.left.equalTo(self.contentView).offset(18);
        make.width.height.mas_equalTo(100);
    }];
    [more mas_makeConstraints:^(MASConstraintMaker *make) {
        make.right.equalTo(self.contentView).offset(-18);
        make.top.equalTo(self.artwork).offset(2);
        make.width.height.mas_equalTo(26);
    }];
    [self.artistLabel mas_makeConstraints:^(MASConstraintMaker *make) {
        make.left.equalTo(self.artwork.mas_right).offset(18);
        make.right.equalTo(more.mas_left).offset(-8);
        make.top.equalTo(self.artwork).offset(2);
    }];
    [self.albumLabel mas_makeConstraints:^(MASConstraintMaker *make) {
        make.left.right.equalTo(self.artistLabel);
        make.top.equalTo(self.artistLabel.mas_bottom).offset(4);
        make.bottom.lessThanOrEqualTo(self.artwork);
    }];
}

- (void)setupSummary {
    self.tracksLabel = [[UILabel alloc] init];
    self.tracksLabel.font = [SpotifyTheme body:15];
    self.tracksLabel.textColor = [self secondaryTextColor];
    self.tracksLabel.numberOfLines = 2;
    self.tracksLabel.lineBreakMode = NSLineBreakByTruncatingTail;
    [self.contentView addSubview:self.tracksLabel];

    [self.tracksLabel mas_makeConstraints:^(MASConstraintMaker *make) {
        make.left.equalTo(self.artwork);
        make.right.equalTo(self.contentView).offset(-18);
        make.top.equalTo(self.artwork.mas_bottom).offset(18);
        make.height.mas_equalTo(ceil(self.tracksLabel.font.lineHeight * 2) + 4);
    }];
}

- (void)setupActions {
    UIView *preview = [[UIView alloc] init];
    preview.backgroundColor = [UIColor colorWithWhite:0 alpha:0.44];
    preview.layer.cornerRadius = 18.5;
    [self.contentView addSubview:preview];

    UIImageView *speaker = [self iconNamed:@"speaker.slash" size:21];
    [preview addSubview:speaker];

    UILabel *previewLabel = [[UILabel alloc] init];
    previewLabel.text = @"试听专辑";
    previewLabel.font = [SpotifyTheme body:15];
    previewLabel.textColor = [self secondaryTextColor];
    [preview addSubview:previewLabel];

    UIImageView *add = [self iconNamed:@"plus.circle" size:27];
    [self.contentView addSubview:add];

    UIView *play = [[UIView alloc] init];
    play.backgroundColor = [SpotifyTheme textPrimary];
    play.layer.cornerRadius = 18.5;
    [self.contentView addSubview:play];
    UIImageView *triangle = [self iconNamed:@"play.fill" size:16];
    triangle.tintColor = UIColor.blackColor;
    [play addSubview:triangle];
    [triangle mas_makeConstraints:^(MASConstraintMaker *make) {
        make.centerY.equalTo(play);
        make.centerX.equalTo(play).offset(1);
        make.width.height.mas_equalTo(16);
    }];

    [preview mas_makeConstraints:^(MASConstraintMaker *make) {
        make.left.equalTo(self.artwork);
        make.top.equalTo(self.tracksLabel.mas_bottom).offset(17);
        make.bottom.equalTo(self.contentView).offset(-18).priority(999);
        make.height.mas_equalTo(37);
    }];
    [speaker mas_makeConstraints:^(MASConstraintMaker *make) {
        make.left.equalTo(preview).offset(12);
        make.centerY.equalTo(preview);
        make.width.height.mas_equalTo(23);
    }];
    [previewLabel mas_makeConstraints:^(MASConstraintMaker *make) {
        make.left.equalTo(speaker.mas_right).offset(7);
        make.right.equalTo(preview).offset(-12);
        make.centerY.equalTo(preview);
    }];
    [play mas_makeConstraints:^(MASConstraintMaker *make) {
        make.right.equalTo(self.contentView).offset(-18);
        make.centerY.equalTo(preview);
        make.width.height.mas_equalTo(37);
    }];
    [add mas_makeConstraints:^(MASConstraintMaker *make) {
        make.right.equalTo(play.mas_left).offset(-22);
        make.centerY.equalTo(play);
        make.width.height.mas_equalTo(27);
    }];
}

- (void)configureWithArtist:(NSString *)artist
               albumDetails:(NSString *)albumDetails
                 trackCount:(NSInteger)trackCount
                trackTitles:(NSArray<NSString *> *)trackTitles
                artworkName:(NSString *)artworkName
                      color:(UIColor *)color {
    self.contentView.backgroundColor = color;
    [self.artwork configureWithArtworkName:artworkName colors:@[color, [SpotifyTheme background]] symbol:@"music.note"];
    self.artistLabel.text = artist;
    self.albumLabel.text = albumDetails;

    NSString *count = [NSString stringWithFormat:@"%ld 首歌曲", (long)trackCount];
    NSString *summary = [trackTitles componentsJoinedByString:@" · "];
    NSString *text = [NSString stringWithFormat:@"%@ · %@", count, summary];
    NSMutableAttributedString *tracks = [[NSMutableAttributedString alloc] initWithString:text
                                                                              attributes:@{NSForegroundColorAttributeName: [self secondaryTextColor]}];
    [tracks addAttribute:NSForegroundColorAttributeName value:[SpotifyTheme textPrimary] range:NSMakeRange(0, count.length)];
    self.tracksLabel.attributedText = tracks;
}

@end
