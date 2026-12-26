# Phone flight
Run node --test tests/phone-voice.test.mjs with isolated Godot phone and Mac instances.

1. Start offline with no cache. Tap. Expect music gain, unavailable home guidance and speed controls. Change speed to both limits and back. Check actual motion.
2. Sync a city and levels, disconnect, tap Fly home. Retry during departure. Expect continued flight, local sound, no LIVE or speech. Cancel and reconnect. Check speed works live and new settings take effect.
3. Restore a paired viewer offline. Verify city and muted mix, reject invalid cache, forget and check defaults.
