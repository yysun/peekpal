Superseded by [phone-drag](test-phone-drag.md).

# Phone gestures
Run node --test tests/phone-voice.test.mjs in the isolated Godot phone fixture.

1. Offline, swipe up and down. Expect one step per swipe, limits and working ±. Try a short drag, diagonal, cancellation and button press. No stray flight changes. End a swipe over a speed button and check only the swipe takes effect.
2. Swipe left then repeat, and try right. Check bank, smooth heading and accumulated angle. Start Fly home. Speed keeps it, steering cancels it.
3. Drag two fingers, then pinch. Camera angle and distance change with no speed or course input, including lifting fingers separately.
4. Connect to the loopback Mac. Check flight controls, taps on plane and balloon, double-tap sky for reset and Git, and Photo framing. Exercise desktop regression suite.
