# iPhone live Plane
## Summary
A native Plane viewer now follows Codex activity from one Mac over Wi-Fi. The development build replaces the offline demo on the test phone. The packaged desktop app stays unchanged.

## Verification
AR risk: non-low — network access and private session data  
AR review round: 1; reviewer: new  
AR passed: no blocking architecture flaws

CR risk: non-low — network access and cross-device privacy. CR review round: 1; reviewer: reused. CR passed: no major findings.

VR risk: non-low — private activity crosses a Wi-Fi connection to a physical device.  
VR review round: 1; reviewer: reused  
VR passed: all acceptance criteria complete

- Verified isolated Godot host, paired iPhone, local network permission, pinned TLS and allowlisted metadata. Device screenshots show live activity, failure, commit balloon and disconnected state.
- Real Codex acknowledgements peaked at 201 ms across 24 events reviewed. The controlled device fixture covered turn start, model, failed and successful commands, completion and Git in 70–133 ms.
- Live performance reached 29.95 FPS over 60.03 seconds at terrain N = 82. Desktop tests passed 36 with one Windows-only skip, and all four E2E views passed. Trial guide, docs index and rollback build are present.

## Notes
Tested with Godot 4.8 and Xcode 27.3 on an iPhone 13 Pro Max. Timings start when the Mac reader dispatches the event and include the return acknowledgement. Discovery and reconnect remain outside this trial. See the [trial guide](../../../../iphone-live-plane.md).
