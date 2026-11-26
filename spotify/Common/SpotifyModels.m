#import "SpotifyModels.h"

@implementation SpotifyMediaItem

+ (instancetype)itemWithTitle:(NSString *)title
                     subtitle:(NSString *)subtitle
                       symbol:(NSString *)symbol
                       colors:(NSArray<UIColor *> *)colors {
    SpotifyMediaItem *item = [[SpotifyMediaItem alloc] init];
    item.title = title;
    item.subtitle = subtitle;
    item.symbolName = symbol;
    item.colors = colors;
    return item;
}

@end
