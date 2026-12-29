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

int main(int argc, char **argv) {
    @autoreleasepool {
        assert(argc == 2);
        NSData *music = [NSData dataWithContentsOfFile:@(argv[1])];
        assert(music.length);
        AVAudioSession *audio = AVAudioSession.sharedInstance;
        assert([audio setCategory:AVAudioSessionCategoryPlayback withOptions:AVAudioSessionCategoryOptionMixWithOthers error:nil]);
        MPNowPlayingInfoCenter *center = MPNowPlayingInfoCenter.defaultCenter;
        PPListening *previous = nil;
        for (int pass = 0; pass < 7; ++pass) {
            PPListening *current = [PPListening new];
            assert([current command:@"load.music" value:0 data:music]);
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
            if (pass == 1 || pass == 5) assert([current stopFromControl:nil] == MPRemoteCommandHandlerStatusSuccess);
            if (pass == 2 || pass == 6) {
                interrupt(current);
                finish(current, NO);
            }
            if (pass == 3) [current end]; // Recovery expired or foreground resumed.
            if (pass == 4) unplug();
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
