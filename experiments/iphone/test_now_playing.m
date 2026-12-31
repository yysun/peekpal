// Exercise the real audio session and media center on a disposable iOS simulator.
// The simulator cannot establish how the physical Lock Screen renders the card.
#import "relay_keychain.m"

static BOOL mixes(void) {
    return (AVAudioSession.sharedInstance.categoryOptions & AVAudioSessionCategoryOptionMixWithOthers) != 0;
}

// Real notifications on legacy runtimes. The modern contexts are system-only,
// so exercise the shared handlers directly when running on a newer simulator.
static void interrupt(PPListening *p) {
    if (@available(iOS 27.0, *)) { [p pauseForSystem]; return; }
    [NSNotificationCenter.defaultCenter postNotificationName:AVAudioSessionInterruptionNotification
        object:AVAudioSession.sharedInstance userInfo:@{AVAudioSessionInterruptionTypeKey:@(AVAudioSessionInterruptionTypeBegan)}];
}

static void finish(PPListening *p, BOOL allowed) {
    if (@available(iOS 27.0, *)) { [p resumeIfAllowed:allowed]; return; }
    [NSNotificationCenter.defaultCenter postNotificationName:AVAudioSessionInterruptionNotification
        object:AVAudioSession.sharedInstance userInfo:@{AVAudioSessionInterruptionTypeKey:@(AVAudioSessionInterruptionTypeEnded),
        AVAudioSessionInterruptionOptionKey:@(allowed ? AVAudioSessionInterruptionOptionShouldResume : 0)}];
}

static void unplug(void) {
    [NSNotificationCenter.defaultCenter postNotificationName:AVAudioSessionRouteChangeNotification
        object:nil userInfo:@{AVAudioSessionRouteChangeReasonKey:@(AVAudioSessionRouteChangeReasonOldDeviceUnavailable)}];
}

static void verifyCalls(NSData *music) {
    MPNowPlayingInfoCenter *center = MPNowPlayingInfoCenter.defaultCenter;
    for (int path = 0; path < 6; path++) {
        PPListening *p = [PPListening new];
        assert([p command:@"load.music" value:0 data:music]);
        assert([p command:@"play" value:0.000000001 data:nil]);
        AVAudioPlayer *player = [p valueForKey:@"music"];
        player.currentTime = 2;
        float gain = player.volume;
        assert([p command:@"music.gain" value:gain * 0.05f data:nil]);
        assert(player.playing && player.volume < gain && player.volume > 0);
        gain = player.volume;
        for (int cycle = 0; cycle < 2; ++cycle) {
            assert([p updateHeadline:cycle ? @"Reconnecting…" : @"Private headline"]);
            assert([p command:@"voice.start" value:24000 data:nil]);
            assert([p command:@"pcm" value:0.4 data:[NSMutableData dataWithLength:48000]]);
            AVAudioPlayerNode *voice = [p valueForKey:@"voice"];
            assert([p command:@"music.gain" value:gain data:nil]);
            assert(voice.playing && voice.volume == 0.4f && player.currentTime >= 1.9);
            interrupt(p);
            assert([p command:@"music.gain" value:0.4 data:nil] && player.volume == gain);
            double position = player.currentTime;
            assert(!player.playing && ![p valueForKey:@"engine"] && position > 1.9);
            assert([center.nowPlayingInfo[MPNowPlayingInfoPropertyPlaybackRate] intValue] == 0);
            assert([center.nowPlayingInfo[MPMediaItemPropertyArtist] isEqual:@"Paused"]);
            assert([p updateHeadline:@"Late update"]);
            assert([p command:@"voice.start" value:24000 data:nil] && ![p valueForKey:@"engine"]);
            if (!cycle) assert([[p workerState:YES] isEqual:@"paused"]);
            finish(p, YES);
            finish(p, YES);
            assert(player.playing && player.volume == gain && player.currentTime >= position - 0.1);
            assert([[p workerState:NO] isEqual:@"paused"]);
            assert([p command:@"pcm" value:0.4 data:[NSMutableData dataWithLength:24000]]);
            assert(![p valueForKey:@"engine"]);
            assert([[p workerState:YES] isEqual:@"ok"]);
            assert([center.nowPlayingInfo[MPMediaItemPropertyArtist] isEqual:@"Reconnecting…"]);
        }
        interrupt(p);
        switch (path) {
            case 0: finish(p, NO); break;
            case 1: [p stopFromControl:nil]; break;
            case 2: unplug(); break;
            case 3: [p end]; break;
            case 4: [NSNotificationCenter.defaultCenter postNotificationName:AVAudioSessionMediaServicesWereLostNotification object:nil]; break;
            case 5: [p resumeIfAllowed:NO]; break;
        }
        finish(p, YES);
        assert(![p command:@"music.gain" value:0.4 data:nil]);
        assert(!player.playing && [[p workerState:YES] isEqual:@""]);
        assert(!center.nowPlayingInfo.count && mixes());
    }
    puts("Repeated calls, position, late audio, denied resume, Stop, unplug, foreground and media loss passed");
}

static void verifyContinuous(NSData *music, NSData *second) {
    foreground = [PPMusic new];
    float level = 0.000000001f;
    assert([[foreground mix:@3 gain:level data:nil] isEqual:@"load"]);
    assert([[foreground mix:@3 gain:level data:music] isEqual:@"ok"]);
    AVAudioPlayer *player = [foreground valueForKey:@"players"][@3];
    player.currentTime = 12.5;
    assert(setMixing(NO));
    for (int i = 0; i < 10; i++) {
        assert(player.playing && !mixes());
        double before = player.currentTime;
        PPListening *p = [PPListening new];
        assert([p command:@"load.music" value:3 data:music]);
        assert([p command:@"load.music" value:4 data:second]);
        assert([p command:@"play" value:level data:nil]);
        assert([p valueForKey:@"music"] == player && player.playing && !mixes());
        [NSThread sleepForTimeInterval:0.08];
        assert(player.currentTime > before);
        if (i == 9) {
            assert([p nextTrack:nil] == MPRemoteCommandHandlerStatusSuccess);
            player = [p valueForKey:@"music"];
        }
        NSNumber *index = i == 9 ? @4 : @3;
        before = player.currentTime;
        assert([[p finish:YES] isEqual:(i == 9 ? @"skip:1" : @"0")]);
        [p stopFromControl:nil];
        assert(!MPNowPlayingInfoCenter.defaultCenter.nowPlayingInfo.count && !mixes());
        assert([[foreground mix:index gain:level data:nil] isEqual:@"ok"]);
        assert([foreground valueForKey:@"players"][index] == player && player.playing);
        [NSThread sleepForTimeInterval:0.08];
        assert(player.currentTime > before);
    }
    assert([[foreground mix:@3 gain:level data:music] isEqual:@"ok"]);
    assert([[foreground mix:@4 gain:0 data:nil] isEqual:@"ok"] && !player.playing);
    AVAudioPlayer *next = [foreground valueForKey:@"players"][@3];
    assert(next.playing);
    [foreground take:nil];
    assert(!next.playing && setMixing(YES));
    puts("Ten native round trips, remote skip, stale Stop, fade retirement and opt-out passed");
}

// Inject only the other app's presence. Players, voice graph and commands are real.
@interface PriorityTrial : PPListening
@property BOOL external;
@end
@implementation PriorityTrial
- (BOOL)otherAudio { return self.external; }
@end

static void verifyPriority(NSData *music) {
    PriorityTrial *p = [PriorityTrial new];
    MPNowPlayingInfoCenter *center = MPNowPlayingInfoCenter.defaultCenter;
    p.external = YES;
    assert([p command:@"load.music" value:0 data:music]);
    assert([p command:@"play" value:1e-9 data:nil]);
    AVAudioPlayer *player = [p valueForKey:@"music"];
    assert(!player.playing && mixes() && !center.nowPlayingInfo.count);
    assert([p command:@"message" value:1 data:nil]);
    assert([p command:@"music.gain" value:1e-10 data:nil]);
    assert([p command:@"voice.start" value:24000 data:nil]);
    assert([p command:@"pcm" value:0.4 data:[NSMutableData dataWithLength:48000]]);
    assert([[p valueForKey:@"voice"] isPlaying]);
    for (int i = 0; i < 3; ++i) {
        p.external = !p.external;
        [NSThread sleepForTimeInterval:0.3];
        assert([[p workerState:NO] isEqual:@"ok"]);
        assert(mixes() == p.external && player.playing != p.external);
        assert((center.nowPlayingInfo.count == 0) == p.external);
        if (!i) player.currentTime = 5;
        else assert(player.currentTime > 4.9);
    }
    interrupt(p);
    p.external = YES;
    finish(p, YES);
    assert([[p workerState:YES] isEqual:@"ok"] && mixes() && !player.playing);
    [p finish:YES];
    assert(!center.nowPlayingInfo.count && mixes());
    puts("External audio at lock, during playback and after interruption passed");
}

static void verifyVoiceOnly(void) {
    PPListening *p = [PPListening new];
    MPNowPlayingInfoCenter *center = MPNowPlayingInfoCenter.defaultCenter;
    assert([p command:@"voice.only" value:0 data:nil]);
    assert([p updateHeadline:@"Private"] && mixes() && !center.nowPlayingInfo.count);
    assert(![p valueForKey:@"music"] && ![[p valueForKey:@"published"] boolValue]);
    assert([p nextTrack:nil] != MPRemoteCommandHandlerStatusSuccess);
    AVAudioEngine *engine = [p valueForKey:@"engine"];
    for (int line = 0; line < 2; line++) {
        [NSThread sleepForTimeInterval:line ? 5 : 0.1];
        assert([[p workerState:NO] isEqual:@"ok"]);
        assert([p command:@"voice.stop" value:0 data:nil]);
        assert([p command:@"voice.start" value:24000 data:nil]);
        assert([p command:@"pcm" value:0.4 data:[NSMutableData dataWithLength:24000]]);
        assert(engine.running && engine == [p valueForKey:@"engine"]);
        assert([[p valueForKey:@"voice"] isPlaying] && mixes() && !center.nowPlayingInfo.count);
    }
    interrupt(p);
    assert([[p workerState:NO] isEqual:@"paused"] && !engine.running && !center.nowPlayingInfo.count);
    finish(p, YES);
    assert([[p workerState:YES] isEqual:@"ok"] && mixes() && !center.nowPlayingInfo.count);
    unplug();
    assert([[p workerState:NO] isEqual:@""] && ![p valueForKey:@"engine"]);
    assert(![p command:@"voice.start" value:24000 data:nil]);
    [p finish:YES];
    assert(mixes() && !center.nowPlayingInfo.count);
    puts("Voice-only mixing, quiet gap, interruption, unplug and no media card passed");
}

int main(int argc, char **argv) {
    @autoreleasepool {
        assert(argc == 4);
        NSData *music = [NSData dataWithContentsOfFile:@(argv[1])];
        NSData *second = [NSData dataWithContentsOfFile:@(argv[2])];
        NSData *third = [NSData dataWithContentsOfFile:@(argv[3])];
        assert(music.length && second.length && third.length);
        AVAudioSession *audio = AVAudioSession.sharedInstance;
        assert([audio setCategory:AVAudioSessionCategoryPlayback withOptions:AVAudioSessionCategoryOptionMixWithOthers error:nil]);
        MPNowPlayingInfoCenter *center = MPNowPlayingInfoCenter.defaultCenter;
        verifyContinuous(music, second);
        verifyPriority(music);
        verifyVoiceOnly();
        PPListening *previous = nil;
        for (int pass = 0; pass < 7; ++pass) {
            PPListening *current = [PPListening new];
            assert([current command:@"load.music" value:0 data:music]);
            assert([current command:@"load.music" value:1 data:second]);
            assert([current command:@"load.music" value:2 data:third]);
            assert(mixes() && !center.nowPlayingInfo.count);
            if (pass == 0) { [current end]; continue; }
            if (pass == 1) assert([current updateHeadline:@"Already on screen"]);
            assert(!center.nowPlayingInfo.count);
            assert([current command:@"play" value:0.000000001 data:nil]);

            [previous stopFromControl:nil];
            assert(!mixes());
            NSDictionary *card = center.nowPlayingInfo;
            assert(card.count == 5 && [card[MPMediaItemPropertyTitle] isEqual:@"PeekPal"]);
            assert([card[MPMediaItemPropertyArtist] isEqual:(pass == 1 ? @"Already on screen" : @"Live agent updates")]);
            assert([current updateHeadline:@"测试完成 ✅"]);
            assert([center.nowPlayingInfo[MPMediaItemPropertyArtist] isEqual:@"测试完成 ✅"]);
            assert([center.nowPlayingInfo[MPMediaItemPropertyTitle] isEqual:@"PeekPal"]);
            assert(center.nowPlayingInfo.count == 5);
            assert([current updateHeadline:@""]);
            assert([center.nowPlayingInfo[MPMediaItemPropertyArtist] isEqual:@"Live agent updates"]);
            assert([current updateHeadline:@"Another line"]);
            assert([card[MPNowPlayingInfoPropertyIsLiveStream] boolValue]);
            assert([card[MPNowPlayingInfoPropertyPlaybackRate] floatValue] == 1);
            assert([card[MPMediaItemPropertyArtwork] imageWithSize:CGSizeMake(128,128)]);
            assert([current command:@"voice.start" value:24000 data:nil]);
            assert([current command:@"pcm" value:0.4 data:[NSMutableData dataWithLength:48000]]);
            if (pass >= 4) {
                assert([current command:@"voice.stop" value:0 data:nil]);
                assert([current updateHeadline:@"Reconnecting…"]);
                assert([center.nowPlayingInfo[MPMediaItemPropertyArtist] isEqual:@"Reconnecting…"]);
                assert([current command:@"playing" value:0 data:nil]);
            }
            AVAudioPlayer *first = [current valueForKey:@"music"];
            AVAudioPlayerNode *voice = [current valueForKey:@"voice"];
            NSString *line = center.nowPlayingInfo[MPMediaItemPropertyArtist];
            assert([current previousTrack:nil] == MPRemoteCommandHandlerStatusSuccess);
            assert([[current workerState:NO] isEqual:@"skip"]);
            assert([[current workerState:NO] isEqual:@"ok"]);
            AVAudioPlayer *last = [current valueForKey:@"music"];
            assert(!first.playing && last.playing && last.currentTime < 1 && [last.data isEqual:third]);
            assert(last.numberOfLoops == -1 && last.volume == first.volume);
            assert([current nextTrack:nil] == MPRemoteCommandHandlerStatusSuccess && [[current valueForKey:@"track"] integerValue] == 0);
            assert([[current workerState:NO] isEqual:@"skip"]);
            assert([current nextTrack:nil] == MPRemoteCommandHandlerStatusSuccess && [[current valueForKey:@"track"] integerValue] == 1);
            assert([[current workerState:NO] isEqual:@"skip"]);
            assert([[[current valueForKey:@"music"] data] isEqual:second]);
            assert([center.nowPlayingInfo[MPMediaItemPropertyArtist] isEqual:line]);
            if (pass < 4) assert(voice.playing && voice == [current valueForKey:@"voice"]);
            AVAudioPlayer *selected = [current valueForKey:@"music"];
            selected.currentTime = 9.25;
            if (pass == 1 || pass == 5) assert([current stopFromControl:nil] == MPRemoteCommandHandlerStatusSuccess);
            if (pass == 2 || pass == 6) {
                interrupt(current);
                assert([current nextTrack:nil] != MPRemoteCommandHandlerStatusSuccess);
                finish(current, NO);
            }
            if (pass == 3) [current end]; // Recovery expired or foreground resumed.
            if (pass == 4) unplug();
            assert([current previousTrack:nil] != MPRemoteCommandHandlerStatusSuccess && [[current valueForKey:@"track"] integerValue] == 1);
            [current end];
            assert([[current finish:YES] isEqual:@"1"] && ![foreground take:@1]);
            assert(![current updateHeadline:@"Late message"]);
            assert(![current command:@"playing" value:0 data:nil]);
            assert(![current command:@"play" value:0.4 data:nil]);
            assert(mixes() && !center.nowPlayingInfo.count);
            previous = current;
        }
        verifyCalls(music);
        puts("Now Playing tests passed");
    }
}
