#import "SpotifyMockData.h"

static UIColor *RGB(CGFloat r, CGFloat g, CGFloat b) {
    return [UIColor colorWithRed:r / 255.0 green:g / 255.0 blue:b / 255.0 alpha:1];
}

@implementation SpotifyMockData

+ (NSArray<SpotifyMediaItem *> *)recentItems {
    NSArray<SpotifyMediaItem *> *items = @[
        [SpotifyMediaItem itemWithTitle:@"每日精选" subtitle:@"为你更新" symbol:@"music.note" colors:@[RGB(29,185,84), RGB(10,80,50)]],
        [SpotifyMediaItem itemWithTitle:@"华语流行" subtitle:@"周杰伦 · 陈奕迅" symbol:@"waveform" colors:@[RGB(233,20,41), RGB(90,10,20)]],
        [SpotifyMediaItem itemWithTitle:@"Lo-Fi 学习" subtitle:@"专注写代码" symbol:@"headphones" colors:@[RGB(80,100,240), RGB(30,30,90)]],
        [SpotifyMediaItem itemWithTitle:@"深夜电台" subtitle:@"睡前放松" symbol:@"moon.stars.fill" colors:@[RGB(40,45,80), RGB(10,10,25)]],
        [SpotifyMediaItem itemWithTitle:@"通勤路上" subtitle:@"早高峰节奏" symbol:@"car.fill" colors:@[RGB(240,140,40), RGB(110,50,10)]],
        [SpotifyMediaItem itemWithTitle:@"周末放松" subtitle:@"慵懒下午" symbol:@"sun.max.fill" colors:@[RGB(250,200,60), RGB(180,90,20)]]
    ];
    for (SpotifyMediaItem *item in items) item.itemType = SpotifyMediaItemTypePlaylist;
    return items;
}

+ (NSArray<SpotifyMediaItem *> *)radioItems {
    SpotifyMediaItem *night = [SpotifyMediaItem itemWithTitle:@"Late Night" subtitle:@"The Weeknd、Billie Eilish、Taylor Swift" symbol:@"radio" colors:@[RGB(255,165,117)]];
    night.artworkNames = @[@"cover_billie", @"cover_taylor", @"cover_weeknd"];
    SpotifyMediaItem *pop = [SpotifyMediaItem itemWithTitle:@"华语金曲" subtitle:@"周杰伦、陈奕迅" symbol:@"radio" colors:@[RGB(251,115,108)]];
    pop.artworkNames = @[@"cover_chinese", @"cover_mood", @"cover_eason"];
    SpotifyMediaItem *focus = [SpotifyMediaItem itemWithTitle:@"Lo-Fi 学习" subtitle:@"林间、南岛、周末电台" symbol:@"radio" colors:@[RGB(247,220,90)]];
    focus.artworkNames = @[@"cover_lofi", @"cover_focus", @"cover_night"];
    NSArray *stations = @[night, pop, focus];
    for (SpotifyMediaItem *station in stations) station.itemType = SpotifyMediaItemTypePlaylist;
    return stations;
}

+ (NSArray<SpotifyMediaItem *> *)madeForYouItems {
    NSArray<SpotifyMediaItem *> *items = @[
        [SpotifyMediaItem itemWithTitle:@"为你推荐" subtitle:@"根据你的口味" symbol:@"sparkles" colors:@[RGB(120,80,220), RGB(50,20,110)]],
        [SpotifyMediaItem itemWithTitle:@"Discover Weekly" subtitle:@"每周一更新" symbol:@"safari.fill" colors:@[RGB(30,160,220), RGB(10,60,110)]],
        [SpotifyMediaItem itemWithTitle:@"Release Radar" subtitle:@"新歌速递" symbol:@"bolt.fill" colors:@[RGB(240,80,120), RGB(120,20,60)]],
        [SpotifyMediaItem itemWithTitle:@"时光机" subtitle:@"回到那年夏天" symbol:@"clock.fill" colors:@[RGB(250,170,60), RGB(140,60,20)]],
        [SpotifyMediaItem itemWithTitle:@"心情歌单" subtitle:@"今天适合听什么" symbol:@"heart.fill" colors:@[RGB(230,70,90), RGB(110,20,40)]],
        [SpotifyMediaItem itemWithTitle:@"专注模式" subtitle:@"不被打断" symbol:@"target" colors:@[RGB(60,180,160), RGB(20,80,90)]]
    ];
    for (SpotifyMediaItem *item in items) item.itemType = SpotifyMediaItemTypePlaylist;
    return items;
}

+ (NSArray<SpotifyMediaItem *> *)popularItems {
    return @[
        [SpotifyMediaItem itemWithTitle:@"全球热门 50" subtitle:@"Taylor Swift · The Weeknd" symbol:@"globe" colors:@[RGB(30,215,96), RGB(10,90,50)]],
        [SpotifyMediaItem itemWithTitle:@"华语热歌" subtitle:@"周杰伦 · 林俊杰" symbol:@"music.note.list" colors:@[RGB(220,60,60), RGB(100,20,30)]],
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

+ (NSArray<SpotifyMediaItem *> *)categoryItems {
    NSArray *items = @[
        [SpotifyMediaItem itemWithTitle:@"流行" subtitle:@"" symbol:@"star.fill" colors:@[RGB(200,40,80), RGB(120,10,50)]],
        [SpotifyMediaItem itemWithTitle:@"嘻哈" subtitle:@"" symbol:@"mic.fill" colors:@[RGB(230,120,30), RGB(130,50,10)]],
        [SpotifyMediaItem itemWithTitle:@"摇滚" subtitle:@"" symbol:@"guitars.fill" colors:@[RGB(180,40,40), RGB(80,10,10)]],
        [SpotifyMediaItem itemWithTitle:@"华语" subtitle:@"" symbol:@"character.book.closed.fill" colors:@[RGB(40,140,90), RGB(10,70,40)]],
        [SpotifyMediaItem itemWithTitle:@"电子" subtitle:@"" symbol:@"bolt.fill" colors:@[RGB(60,80,220), RGB(20,30,110)]],
        [SpotifyMediaItem itemWithTitle:@"播客" subtitle:@"" symbol:@"mic.and.signal.meter.fill" colors:@[RGB(150,70,200), RGB(70,20,110)]],
        [SpotifyMediaItem itemWithTitle:@"R&B" subtitle:@"" symbol:@"heart.fill" colors:@[RGB(200,60,120), RGB(90,20,60)]],
        [SpotifyMediaItem itemWithTitle:@"健身" subtitle:@"" symbol:@"figure.run" colors:@[RGB(30,160,160), RGB(10,70,80)]]
    ];
    for (SpotifyMediaItem *item in items) item.itemType = SpotifyMediaItemTypeCategory;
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
