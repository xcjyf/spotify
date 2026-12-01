#import "SpotifyMockData.h"

static UIColor *RGB(CGFloat r, CGFloat g, CGFloat b) {
    return [UIColor colorWithRed:r / 255.0 green:g / 255.0 blue:b / 255.0 alpha:1];
}

@implementation SpotifyMockData

+ (NSArray<SpotifyMediaItem *> *)popularItems {
    return @[
        [SpotifyMediaItem itemWithTitle:@"Taylor Swift" subtitle:@"艺人" symbol:@"mic.fill" colors:@[RGB(180,120,220), RGB(80,40,120)]],
        [SpotifyMediaItem itemWithTitle:@"周杰伦" subtitle:@"艺人" symbol:@"pianokeys" colors:@[RGB(60,120,200), RGB(20,40,90)]],
        [SpotifyMediaItem itemWithTitle:@"The Weeknd" subtitle:@"艺人" symbol:@"waveform.path" colors:@[RGB(230,50,90), RGB(100,10,40)]],
        [SpotifyMediaItem itemWithTitle:@"Billie Eilish" subtitle:@"艺人" symbol:@"moon.fill" colors:@[RGB(40,160,140), RGB(10,60,60)]]
    ];
}

+ (NSArray<SpotifyMediaItem *> *)newSongItems {
    NSArray<SpotifyMediaItem *> *items = @[
        [SpotifyMediaItem itemWithTitle:@"海岸线" subtitle:@"林间" symbol:@"water.waves" colors:@[RGB(32,112,148), RGB(12,45,80)]],
        [SpotifyMediaItem itemWithTitle:@"晚风经过" subtitle:@"南岛" symbol:@"wind" colors:@[RGB(157,77,122), RGB(61,29,87)]],
        [SpotifyMediaItem itemWithTitle:@"凌晨四点" subtitle:@"周末电台" symbol:@"moon.stars.fill" colors:@[RGB(75,85,174), RGB(24,26,68)]]
    ];
    for (SpotifyMediaItem *item in items) item.itemType = SpotifyMediaItemTypeSong;
    items[0].duration = 218000;
    items[1].duration = 192000;
    items[2].duration = 241000;
    return items;
}

+ (NSArray<SpotifyMediaItem *> *)libraryItems {
    NSArray<SpotifyMediaItem *> *items = @[
        [SpotifyMediaItem itemWithTitle:@"我喜欢的音乐" subtitle:@"播放列表 · 128 首" symbol:@"heart.fill" colors:@[RGB(120,80,220), RGB(50,20,110)]],
        [SpotifyMediaItem itemWithTitle:@"每日精选" subtitle:@"播放列表 · 50 首" symbol:@"music.note" colors:@[RGB(29,185,84), RGB(10,80,50)]],
        [SpotifyMediaItem itemWithTitle:@"华语流行" subtitle:@"播放列表 · 80 首" symbol:@"waveform" colors:@[RGB(233,20,41), RGB(90,10,20)]],
        [SpotifyMediaItem itemWithTitle:@"Lo-Fi 学习" subtitle:@"播放列表 · 200 首" symbol:@"headphones" colors:@[RGB(80,100,240), RGB(30,30,90)]],
        [SpotifyMediaItem itemWithTitle:@"深夜电台" subtitle:@"播放列表 · 32 首" symbol:@"moon.stars.fill" colors:@[RGB(40,45,80), RGB(10,10,25)]],
        [SpotifyMediaItem itemWithTitle:@"通勤路上" subtitle:@"播放列表 · 60 首" symbol:@"car.fill" colors:@[RGB(240,140,40), RGB(110,50,10)]]
    ];
    for (SpotifyMediaItem *item in items) item.itemType = SpotifyMediaItemTypePlaylist;
    return items;
}


@end
