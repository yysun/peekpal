// Native playback while Godot's rendering and Core Audio driver are stopped.
// The foreground prepares one session. Its worker sends live PCM and headline changes.
// Notifications may arrive on other threads, so invalidate the whole mix together.
#import <AVFoundation/AVFoundation.h>
#import <MediaPlayer/MediaPlayer.h>

@interface PPListening : NSObject
@end

@implementation PPListening {
    AVAudioPlayer *_music, *_message, *_commit;
    AVAudioEngine *_engine;
    AVAudioPlayerNode *_voice;
    AVAudioFormat *_format;
    BOOL _ended, _exclusive, _published;
    MPMediaItemArtwork *_artwork;
    NSString *_headline;
}

- (instancetype)init {
    if ((self = [super init])) {
        NSNotificationCenter *center = NSNotificationCenter.defaultCenter;
        [center addObserver:self selector:@selector(interrupted:) name:AVAudioSessionInterruptionNotification object:nil];
        [center addObserver:self selector:@selector(route:) name:AVAudioSessionRouteChangeNotification object:nil];
        [center addObserver:self selector:@selector(interrupted:) name:AVAudioSessionMediaServicesWereLostNotification object:nil];
    }
    return self;
}

- (void)stopVoice {
    [_voice stop];
    [_engine stop];
    _voice = nil;
    _engine = nil;
    _format = nil;
}

// The remote cannot start private speech. Pause ends this single-use session.
// An old callback must never stop a newer listener or clear its card.
- (MPRemoteCommandHandlerStatus)stopFromControl:(MPRemoteCommandEvent *)event {
    [self end];
    return MPRemoteCommandHandlerStatusSuccess;
}

- (void)publish {
    MPRemoteCommandCenter *remote = MPRemoteCommandCenter.sharedCommandCenter;
    for (MPRemoteCommand *command in @[remote.pauseCommand, remote.stopCommand, remote.togglePlayPauseCommand])
        [command addTarget:self action:@selector(stopFromControl:)];
    _published = YES;
    [self updateCard];
}

// Refresh the text without restarting playback or adding more remote targets.
- (BOOL)updateHeadline:(NSString *)line {
    @synchronized(self) {
        if (_ended) return NO;
        _headline = line.length ? [line copy] : nil;
        if (_published) [self updateCard];
        return YES;
    }
}

- (void)updateCard {
    MPNowPlayingInfoCenter.defaultCenter.nowPlayingInfo = @{
        MPMediaItemPropertyTitle: @"PeekPal",
        MPMediaItemPropertyArtist: _headline ?: @"Live agent updates",
        MPMediaItemPropertyArtwork: _artwork,
        MPNowPlayingInfoPropertyIsLiveStream: @YES,
        MPNowPlayingInfoPropertyPlaybackRate: @1.0
    };
}

- (void)end {
    @synchronized(self) {
        if (_ended) return;
        _ended = YES;
        _headline = nil;
        if (_published) {
            MPRemoteCommandCenter *remote = MPRemoteCommandCenter.sharedCommandCenter;
            for (MPRemoteCommand *command in @[remote.pauseCommand, remote.stopCommand, remote.togglePlayPauseCommand])
                [command removeTarget:self];
            MPNowPlayingInfoCenter.defaultCenter.nowPlayingInfo = nil;
        }
        [self stopVoice];
        [_music stop];
        [_message stop];
        [_commit stop];
        _music = _message = _commit = nil;
        if (_exclusive) {
            // Godot may already be playing again. Do not deactivate its session.
            [AVAudioSession.sharedInstance setCategory:AVAudioSessionCategoryPlayback
                withOptions:AVAudioSessionCategoryOptionMixWithOthers error:nil];
        }
    }
}

- (void)interrupted:(NSNotification *)note {
    if (![note.name isEqual:AVAudioSessionInterruptionNotification] ||
        [note.userInfo[AVAudioSessionInterruptionTypeKey] integerValue] == AVAudioSessionInterruptionTypeBegan) [self end];
}

- (void)route:(NSNotification *)note {
    if ([note.userInfo[AVAudioSessionRouteChangeReasonKey] integerValue] == AVAudioSessionRouteChangeReasonOldDeviceUnavailable)
        [self end];
}

- (BOOL)startVoice:(int)rate {
    [self stopVoice];
    if (rate < 8000 || rate > 48000) return NO;
    _format = [[AVAudioFormat alloc] initStandardFormatWithSampleRate:rate channels:1];
    _engine = [AVAudioEngine new];
    _voice = [AVAudioPlayerNode new];
    [_engine attachNode:_voice];
    [_engine connect:_voice to:_engine.mainMixerNode format:_format];
    return [_engine startAndReturnError:nil];
}

- (BOOL)command:(NSString *)key value:(float)value data:(NSData *)data {
    @synchronized(self) {
        if (_ended) return NO;
        if ([key isEqual:@"armed"]) return YES;
        if (data.length && [key hasPrefix:@"load."]) {
            AVAudioPlayer *player = [[AVAudioPlayer alloc] initWithData:data error:nil];
            if (![player prepareToPlay]) return NO;
            if ([key isEqual:@"load.music"]) {
                UIImage *icon = [UIImage imageNamed:@"NowPlaying"];
                if (!icon) return NO;
                _artwork = [[MPMediaItemArtwork alloc] initWithBoundsSize:icon.size
                    requestHandler:^UIImage *(CGSize size) { return icon; }];
                _music = player;
            }
            else if ([key isEqual:@"load.message"]) _message = player;
            else if ([key isEqual:@"load.commit"]) _commit = player;
            else return NO;
            return YES;
        }
        if ([key isEqual:@"play"]) {
            AVAudioSession *audio = AVAudioSession.sharedInstance;
            if (value <= 0 || !_artwork || _exclusive) return NO;
            if (![audio setCategory:AVAudioSessionCategoryPlayback withOptions:0 error:nil]) return NO;
            _exclusive = YES;
            _music.numberOfLoops = -1;
            _music.volume = value;
            if (![audio setActive:YES error:nil] || ![_music play]) {
                [self end];
                return NO;
            }
            [self publish];
            return YES;
        }
        if (!_music.playing) return NO;
        if ([key isEqual:@"playing"]) return YES;
        if ([key isEqual:@"voice.stop"]) {
            [self stopVoice];
            return YES;
        }
        if ([key isEqual:@"voice.start"]) return [self startVoice:(int)value];
        if ([key isEqual:@"pcm"]) {
            if (!_engine.running || !data.length || data.length % 2) return NO;
            AVAudioFrameCount n = (AVAudioFrameCount)(data.length / 2);
            AVAudioPCMBuffer *buffer = [[AVAudioPCMBuffer alloc] initWithPCMFormat:_format frameCapacity:n];
            if (!buffer) return NO;
            buffer.frameLength = n;
            const int16_t *samples = data.bytes;
            for (int i = 0; i < n; ++i) buffer.floatChannelData[0][i] = samples[i] / 32768.0f;
            _voice.volume = value;
            [_voice scheduleBuffer:buffer completionHandler:nil];
            if (!_voice.playing) [_voice play];
            return YES;
        }
        AVAudioPlayer *cue = [key isEqual:@"message"] ? _message : _commit;
        cue.volume = value;
        cue.currentTime = 0;
        return [cue play];
    }
}
@end

// Copy the exact byte span before Godot releases the argument.
static NSData *audioBytes(const void *variant) {
    if (FN(VariantGetType, variant_get_type)(variant) != TYPE(PACKED_BYTE_ARRAY)) return nil;
    Slot method, result, array;
    GDExtensionCallError error;
    FN(StringNameNewWithUtf8Chars, string_name_new_with_utf8_chars)(&method, "size");
    FN(VariantCall, variant_call)((void *)variant, &method, NULL, 0, &result, &error);
    DROP(STRING_NAME)(&method);
    int64_t n = 0;
    if (error.error == GDEXTENSION_CALL_OK)
        FN(GetVariantToTypeConstructor, get_variant_to_type_constructor)(TYPE(INT))(&n, &result);
    FN(VariantDestroy, variant_destroy)(&result);
    if (n <= 0 || n > 8 * 1024 * 1024) return nil;
    FN(GetVariantToTypeConstructor, get_variant_to_type_constructor)(TYPE(PACKED_BYTE_ARRAY))(&array, (void *)variant);
    const uint8_t *ptr = FN(PackedByteArrayOperatorIndexConst, packed_byte_array_operator_index_const)(&array, 0);
    NSData *data = [NSData dataWithBytes:ptr length:n];
    DROP(PACKED_BYTE_ARRAY)(&array);
    return data;
}

static PPListening *session;

static void listenAudio(void *unused, const void *const *args, GDExtensionInt count, void *out, GDExtensionCallError *error) {
    @autoreleasepool {
        NSString *key = count > 0 ? argument(args[0]) : @"";
        BOOL ok = YES;
        if ([key isEqual:@"arm"] || [key isEqual:@"end"]) {
            [session end];
            session = [key isEqual:@"arm"] ? [PPListening new] : nil;
        } else if ([key isEqual:@"headline"]) {
            ok = [session updateHeadline:count == 2 ? argument(args[1]) : @""];
        } else {
            ok = [session command:key value:count > 1 ? argument(args[1]).floatValue : 0
                             data:count > 2 ? audioBytes(args[2]) : nil];
        }
        FN(VariantDestroy, variant_destroy)(out);
        string_variant(out, ok ? "ok" : "");
        error->error = GDEXTENSION_CALL_OK;
    }
}
