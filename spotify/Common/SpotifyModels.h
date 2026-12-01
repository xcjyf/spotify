//
//  SpotifyModels.h
//  spotify
//

#import <UIKit/UIKit.h>

NS_ASSUME_NONNULL_BEGIN

typedef NS_ENUM(NSInteger, SpotifyMediaItemType) {
    SpotifyMediaItemTypeUnknown = 0,
    SpotifyMediaItemTypeSong,
    SpotifyMediaItemTypePlaylist,
    SpotifyMediaItemTypeCategory,
    SpotifyMediaItemTypeArtist,
    SpotifyMediaItemTypeRadio
};

@interface SpotifyMediaItem : NSObject

@property (nonatomic, copy) NSString *title;
@property (nonatomic, copy) NSString *subtitle;
@property (nonatomic, copy) NSString *symbolName;
@property (nonatomic, copy) NSArray<UIColor *> *colors;

@property (nonatomic, copy, nullable) NSString *identifier;
@property (nonatomic, copy, nullable) NSString *coverURL;
@property (nonatomic, copy, nullable) NSString *artistName;
@property (nonatomic, copy) NSArray<NSDictionary *> *artists;
@property (nonatomic, assign) NSInteger duration;
@property (nonatomic, assign) SpotifyMediaItemType itemType;

+ (instancetype)itemWithTitle:(NSString *)title
                     subtitle:(NSString *)subtitle
                       symbol:(NSString *)symbol
                       colors:(NSArray<UIColor *> *)colors;

@end

NS_ASSUME_NONNULL_END
