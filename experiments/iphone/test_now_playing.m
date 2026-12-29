// Exercise the real audio session and media center on a disposable iOS simulator.
// The simulator cannot establish how the physical Lock Screen renders the card.
#import "relay_keychain.m"

static BOOL mixes(void) {
    return (AVAudioSession.sharedInstance.categoryOptions & AVAudioSessionCategoryOptionMixWithOthers) != 0;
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
            if (pass == 2 || pass == 6) [NSNotificationCenter.defaultCenter postNotificationName:AVAudioSessionInterruptionNotification
                object:nil userInfo:@{AVAudioSessionInterruptionTypeKey:@(AVAudioSessionInterruptionTypeBegan)}];
            if (pass == 3) [current end]; // Recovery expired or foreground resumed.
            if (pass == 4) [NSNotificationCenter.defaultCenter postNotificationName:AVAudioSessionRouteChangeNotification
                object:nil userInfo:@{AVAudioSessionRouteChangeReasonKey:@(AVAudioSessionRouteChangeReasonOldDeviceUnavailable)}];
            assert(![current updateHeadline:@"Late message"]);
            assert(![current command:@"playing" value:0 data:nil]);
            assert(![current command:@"play" value:0.4 data:nil]);
            assert(mixes() && !center.nowPlayingInfo.count);
            previous = current;
        }
        puts("Now Playing tests passed");
    }
}
