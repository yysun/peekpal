// Native playback while Godot's rendering and Core Audio driver are stopped.
// The foreground prepares one session. Its worker sends live PCM and headline changes.
// A system interruption holds the player, but old voice must stay blocked until
// the worker discards its transport. Stop and route loss always win over resume.
#import <AVFoundation/AVFoundation.h>
#import <MediaPlayer/MediaPlayer.h>

static BOOL otherAudioPlaying(void) {
    AVAudioSession *audio = AVAudioSession.sharedInstance;
    return audio.secondaryAudioShouldBeSilencedHint || audio.otherAudioPlaying;
}

// Keep the session unchanged across normal lock/unlock cycles. Voice alone
// always mixes and never takes over the other app's media controls.
static BOOL setMixing(BOOL mix) {
    AVAudioSession *audio = AVAudioSession.sharedInstance;
    AVAudioSessionCategoryOptions options = mix ? AVAudioSessionCategoryOptionMixWithOthers : 0;
    if ([audio.category isEqual:AVAudioSessionCategoryPlayback] && audio.categoryOptions == options) return YES;
    return [audio setCategory:AVAudioSessionCategoryPlayback withOptions:options error:nil];
}

// Only audible loops need decoders. The foreground and background have
// disjoint ownership: take the current player on lock, return it on unlock.
@interface PPMusic : NSObject
@end

@implementation PPMusic {
    NSMutableDictionary<NSNumber *, AVAudioPlayer *> *_players;
    NSTimeInterval _origin;
}

- (instancetype)init {
    if ((self = [super init])) {
        _players = [NSMutableDictionary dictionary];
        [NSNotificationCenter.defaultCenter addObserver:self selector:@selector(interruption:)
            name:AVAudioSessionInterruptionNotification object:AVAudioSession.sharedInstance];
    }
    return self;
}

- (void)interruption:(NSNotification *)note {
    @synchronized(self) {
        if ([note.userInfo[AVAudioSessionInterruptionTypeKey] integerValue] == AVAudioSessionInterruptionTypeBegan) {
            for (AVAudioPlayer *player in _players.allValues) [player pause];
        } else if ([note.userInfo[AVAudioSessionInterruptionOptionKey] integerValue] & AVAudioSessionInterruptionOptionShouldResume) {
            for (AVAudioPlayer *player in _players.allValues) [player play];
        }
    }
}

- (NSString *)mix:(NSNumber *)index gain:(float)gain data:(NSData *)data {
    @synchronized(self) {
        AVAudioPlayer *player = _players[index];
        if (gain <= 0) {
            [player stop];
            [_players removeObjectForKey:index];
            return @"ok";
        }
        if (!player) {
            if (!data) return @"load";
            player = [[AVAudioPlayer alloc] initWithData:data error:nil];
            if (!player || player.duration <= 0) return @"";
            player.numberOfLoops = -1;
            player.volume = gain;
            if (!_players.count) _origin = player.deviceCurrentTime;
            else player.currentTime = fmod(MAX(0, player.deviceCurrentTime - _origin), player.duration);
            if (![player play]) return @"";
            _players[index] = player;
        } else {
            player.volume = gain;
        }
        return @"ok";
    }
}

- (AVAudioPlayer *)take:(NSNumber *)index {
    @synchronized(self) {
        AVAudioPlayer *selected = index ? _players[index] : nil;
        for (AVAudioPlayer *player in _players.allValues)
            if (player != selected) [player stop];
        [_players removeAllObjects];
        return selected;
    }
}

- (void)restore:(AVAudioPlayer *)player index:(NSNumber *)index {
    @synchronized(self) {
        _origin = player.deviceCurrentTime - player.currentTime;
        _players[index] = player;
    }
}
@end

static PPMusic *foreground;

@interface PPListening : NSObject
@end

@implementation PPListening {
    AVAudioPlayer *_music, *_message, *_commit;
    NSMutableArray<NSData *> *_playlist;
    NSInteger _track;
    BOOL _skipped;
    NSMutableArray<NSNumber *> *_indices;
    AVAudioEngine *_engine;
    AVAudioPlayerNode *_voice;
    AVAudioFormat *_format;
    BOOL _ended, _exclusive, _published, _voiceOnly, _interrupted, _rejoin;
    NSTimeInterval _silentSince, _nextAudioCheck;
    MPMediaItemArtwork *_artwork;
    NSString *_headline;
}

- (instancetype)init {
    if ((self = [super init])) {
        _playlist = [NSMutableArray array];
        _indices = [NSMutableArray array];
        NSNotificationCenter *center = NSNotificationCenter.defaultCenter;
#if __IPHONE_OS_VERSION_MAX_ALLOWED >= 270000
        if (@available(iOS 27.0, *)) {
            [center addObserver:self selector:@selector(inactive:) name:AVAudioSessionDidBecomeInactiveNotification object:nil];
            [center addObserver:self selector:@selector(recommendation:) name:AVAudioSessionResumptionRecommendationNotification object:nil];
        } else
#endif
        {
            [center addObserver:self selector:@selector(interrupted:) name:AVAudioSessionInterruptionNotification object:nil];
        }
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

- (NSString *)finish:(BOOL)resuming {
    @synchronized(self) {
        if (resuming && !_ended && !_interrupted && _published && _music.playing) {
            [foreground restore:_music index:_indices[_track]];
            _exclusive = NO; // The foreground keeps the music session.
            _music = nil; // The listener may still receive late Stop callbacks.
        }
        [self end];
        // A skip can land between the last worker poll and unlocking.
        NSString *offset = @(_track).stringValue;
        return resuming && _skipped ? [@"skip:" stringByAppendingString:offset] : offset;
    }
}

- (MPRemoteCommandHandlerStatus)changeTrack:(NSInteger)step {
    @synchronized(self) {
        NSInteger count = _playlist.count;
        if (_ended || !_published || _interrupted || !_music.playing || count < 2)
            return MPRemoteCommandHandlerStatusNoActionableNowPlayingItem;
        NSInteger index = (_track + step + count) % count;
        AVAudioPlayer *next = [[AVAudioPlayer alloc] initWithData:_playlist[index] error:nil];
        next.numberOfLoops = -1;
        next.volume = _music.volume;
        // Keep the old loop on failure. Voice and the transport stay live.
        if (![next play]) return MPRemoteCommandHandlerStatusCommandFailed;
        [_music stop];
        _music = next;
        _track = index;
        _skipped = YES;
        return MPRemoteCommandHandlerStatusSuccess;
    }
}

- (MPRemoteCommandHandlerStatus)previousTrack:(MPRemoteCommandEvent *)event {
    return [self changeTrack:-1];
}

- (MPRemoteCommandHandlerStatus)nextTrack:(MPRemoteCommandEvent *)event {
    return [self changeTrack:1];
}

- (void)publish {
    MPRemoteCommandCenter *remote = MPRemoteCommandCenter.sharedCommandCenter;
    for (MPRemoteCommand *command in @[remote.pauseCommand, remote.stopCommand, remote.togglePlayPauseCommand])
        [command addTarget:self action:@selector(stopFromControl:)];
    if (_playlist.count > 1) {
        [remote.previousTrackCommand addTarget:self action:@selector(previousTrack:)];
        [remote.nextTrackCommand addTarget:self action:@selector(nextTrack:)];
    }
    _published = YES;
    [self updateCard];
}

// Refresh the text without restarting playback or adding more remote targets.
- (BOOL)updateHeadline:(NSString *)line {
    @synchronized(self) {
        if (_ended) return NO;
        if (_interrupted || _rejoin) return YES;
        _headline = line.length ? [line copy] : nil;
        if (_published) [self updateCard];
        return YES;
    }
}

- (void)updateCard {
    if (!_published) return;
    MPNowPlayingInfoCenter.defaultCenter.nowPlayingInfo = @{
        MPMediaItemPropertyTitle: @"PeekPal",
        MPMediaItemPropertyArtist: _headline ?: @"Live agent updates",
        MPMediaItemPropertyArtwork: _artwork,
        MPNowPlayingInfoPropertyIsLiveStream: @YES,
        MPNowPlayingInfoPropertyPlaybackRate: _interrupted ? @0.0 : @1.0
    };
}

- (void)unpublish {
    if (!_published) return;
    _published = NO;
    MPRemoteCommandCenter *remote = MPRemoteCommandCenter.sharedCommandCenter;
    for (MPRemoteCommand *command in @[remote.pauseCommand, remote.stopCommand, remote.togglePlayPauseCommand,
                                       remote.previousTrackCommand, remote.nextTrackCommand])
        [command removeTarget:self];
    MPNowPlayingInfoCenter.defaultCenter.nowPlayingInfo = nil;
}

- (void)end {
    @synchronized(self) {
        if (_ended) return;
        _ended = YES;
        _headline = nil;
        [self unpublish];
        [self stopVoice];
        [_music stop];
        [_message stop];
        [_commit stop];
        _playlist = nil;
        _indices = nil;
        _music = _message = _commit = nil;
        if (_exclusive) {
            // Godot may already be playing again. Do not deactivate its session.
            setMixing(YES);
        }
    }
}

- (void)pauseForSystem {
    @synchronized(self) {
        if (_ended || (!_published && !_voiceOnly) || _interrupted) return;
        _interrupted = YES;
        _rejoin = YES;
        [_music pause];
        [self stopVoice];
        [_message stop];
        [_commit stop];
        _headline = @"Paused";
        [self updateCard];
    }
}

- (BOOL)otherAudio {
    return otherAudioPlaying();
}

// A paused player retains its position and the user's gain. A missing player
// means Music was explicitly muted and must never be started by a poll.
- (BOOL)switchToVoiceOnly:(BOOL)voiceOnly {
    if (voiceOnly) {
        [_music pause];
        [_message stop];
        [_commit stop];
        [self unpublish];
    }
    if (!setMixing(voiceOnly)) return NO;
    _exclusive = !voiceOnly;
    _voiceOnly = voiceOnly;
    if (![AVAudioSession.sharedInstance setActive:YES error:nil]) return NO;
    if (voiceOnly) return _engine.running || [self startVoice:24000];
    if (!_music.playing && ![_music play]) return NO;
    if (!_published) [self publish];
    return YES;
}

- (void)resumeIfAllowed:(BOOL)allowed {
    @synchronized(self) {
        if (_ended || !_interrupted) return;
        if (!allowed || ![self switchToVoiceOnly:!_music || [self otherAudio]]) {
            [self end];
            return;
        }
        _silentSince = 0;
        _interrupted = NO;
        _headline = @"Reconnecting…";
        [self updateCard];
    }
}

#if __IPHONE_OS_VERSION_MAX_ALLOWED >= 270000
- (void)inactive:(NSNotification *)note API_AVAILABLE(ios(27.0)) {
    AVAudioSessionDeactivationContext *context = note.userInfo[AVAudioSessionDeactivationContextKey];
    if (context.source != AVAudioSessionDeactivationSourceSystem) return;
    if (context.interruptionContext.reason == AVAudioSessionInterruptionReasonRouteDisconnected) [self end];
    else [self pauseForSystem];
}

- (void)recommendation:(NSNotification *)note API_AVAILABLE(ios(27.0)) {
    AVAudioSessionResumptionContext *context = note.userInfo[AVAudioSessionResumptionContextKey];
    [self resumeIfAllowed:context.recommendation == AVAudioSessionResumptionRecommendationShouldResume];
}
#endif

- (void)interrupted:(NSNotification *)note {
    if (![note.name isEqual:AVAudioSessionInterruptionNotification]) {
        [self end]; // Media services lost.
        return;
    }
    NSNumber *type = note.userInfo[AVAudioSessionInterruptionTypeKey];
    if (!type) return;
    if (type.integerValue == AVAudioSessionInterruptionTypeBegan) {
        if (@available(iOS 17.0, *)) {
            if ([note.userInfo[AVAudioSessionInterruptionReasonKey] integerValue] == AVAudioSessionInterruptionReasonRouteDisconnected) {
                [self end];
                return;
            }
        }
        [self pauseForSystem];
    } else if (type.integerValue == AVAudioSessionInterruptionTypeEnded) {
        NSUInteger options = [note.userInfo[AVAudioSessionInterruptionOptionKey] unsignedIntegerValue];
        [self resumeIfAllowed:(options & AVAudioSessionInterruptionOptionShouldResume) != 0];
    }
}

// Only a worker that has closed the old connection can acknowledge the handoff.
// Even a whole call between two polls therefore forces a fresh subscription.
- (NSString *)workerState:(BOOL)acknowledge {
    @synchronized(self) {
        if (_ended || (!_published && !_voiceOnly)) return @"";
        if (_interrupted) return @"paused";
        NSTimeInterval now = NSProcessInfo.processInfo.systemUptime;
        if (_music && now >= _nextAudioCheck) {
            BOOL other = [self otherAudio];
            _nextAudioCheck = now + 0.25;
            if (other != _voiceOnly && ![self switchToVoiceOnly:other]) {
                [self end];
                return @"";
            }
        }
        if (_voiceOnly ? !_engine.running : !_music.playing) {
            // AVAudioPlayer can go quiet just before the main queue delivers the notification.
            if (!_silentSince) _silentSince = now;
            return now - _silentSince < 2 ? @"paused" : @"";
        }
        _silentSince = 0;
        if (_rejoin && !acknowledge) return @"paused";
        _rejoin = NO;
        if (!acknowledge && _skipped) {
            _skipped = NO;
            return @"skip";
        }
        return @"ok";
    }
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
            if (_published || _voiceOnly) return NO;
            if ([key isEqual:@"load.music"]) {
                if (!_playlist.count) {
                    UIImage *icon = [UIImage imageNamed:@"NowPlaying"];
                    if (!icon) return NO;
                    _artwork = [[MPMediaItemArtwork alloc] initWithBoundsSize:icon.size
                        requestHandler:^UIImage *(CGSize size) { return icon; }];
                }
                [_playlist addObject:data];
                [_indices addObject:@((NSInteger)value)];
                return YES;
            }
            AVAudioPlayer *player = [[AVAudioPlayer alloc] initWithData:data error:nil];
            if (![player prepareToPlay]) return NO;
            if ([key isEqual:@"load.message"]) _message = player;
            else if ([key isEqual:@"load.commit"]) _commit = player;
            else return NO;
            return YES;
        }
        if ([key isEqual:@"voice.only"]) {
            if (_voiceOnly || _published || _playlist.count) return NO;
            [foreground take:nil];
            return [self switchToVoiceOnly:YES];
        }
        if ([key isEqual:@"play"]) {
            if (value <= 0 || !_artwork || _exclusive || _voiceOnly) return NO;
            _music = [foreground take:_indices.firstObject];
            if (!_music) {
                _music = [[AVAudioPlayer alloc] initWithData:_playlist.firstObject error:nil];
                _music.numberOfLoops = -1;
            }
            _music.volume = value;
            return _music && [self switchToVoiceOnly:[self otherAudio]];
        }
        if ([key isEqual:@"playing"]) return !_interrupted && (_voiceOnly ? _engine.running : _music.playing);
        // Commands racing deactivation belong to the abandoned feed.
        if (_interrupted || _rejoin || (_published && !_music.playing)) return YES;
        if (!_voiceOnly && !_music.playing) return NO;
        if ([key isEqual:@"music.gain"]) {
            if (!_music || !(value > 0 && value <= 1)) return NO;
            _music.volume = value;
            return YES;
        }
        if ([key isEqual:@"voice.stop"]) {
            if (_voiceOnly) [_voice stop];
            else [self stopVoice];
            return YES;
        }
        if ([key isEqual:@"voice.start"]) {
            if (_voiceOnly && _engine.running && _format.sampleRate == (int)value) {
                [_voice stop];
                return YES;
            }
            return [self startVoice:(int)value];
        }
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
        if (_voiceOnly) return YES;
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
        NSString *state = nil;
        if ([key hasPrefix:@"mix."]) {
            if (!foreground) foreground = [PPMusic new];
            state = [foreground mix:@([key substringFromIndex:4].integerValue)
                                gain:argument(args[1]).floatValue data:count > 2 ? audioBytes(args[2]) : nil];
        } else if ([key isEqual:@"other.audio"]) {
            state = otherAudioPlaying() ? @"yes" : @"no";
        } else if ([key isEqual:@"music.primary"]) {
            BOOL primary = count == 2 && argument(args[1]).boolValue;
            ok = setMixing(!primary || otherAudioPlaying());
        } else if ([key isEqual:@"music.off"]) {
            [foreground take:nil];
            setMixing(YES);
        } else if ([key isEqual:@"playing"] || [key isEqual:@"rejoin"]) {
            state = [session workerState:[key isEqual:@"rejoin"]] ?: @"";
        } else if ([key isEqual:@"arm"]) {
            [session end];
            session = [PPListening new];
        } else if ([key isEqual:@"end"]) {
            BOOL resuming = count == 2 && [argument(args[1]) isEqual:@"foreground"];
            state = [session finish:resuming] ?: @"0";
            session = nil;
        } else if ([key isEqual:@"headline"]) {
            ok = [session updateHeadline:count == 2 ? argument(args[1]) : @""];
        } else {
            ok = [session command:key value:count > 1 ? argument(args[1]).floatValue : 0
                             data:count > 2 ? audioBytes(args[2]) : nil];
        }
        FN(VariantDestroy, variant_destroy)(out);
        string_variant(out, state ? state.UTF8String : (ok ? "ok" : ""));
        error->error = GDEXTENSION_CALL_OK;
    }
}
