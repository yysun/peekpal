# iPhone flight momentum

The old controller drove speed directly from pitch. A dive gave the pilot little advantage on the next climb. Tilt and drag now use the same assisted flight model in `app/plane/phone_controls.gd`. Speed is relative to the current activity. Height changes trade against squared speed, with power and drag keeping the range between half and twice cruise. The roll builds before the heading changes. Releasing steering holds the heading. The plane levels its nose at low speed and still clears terrain.

A two-second dive and a second at neutral left 1.53 times cruise speed in a headless phone replay. The pull-up gained about 12.8 route units versus 4.6 from cruise. Tests at 30 and 60 FPS compare the turns and check full recovery. The gesture test now waits for both speed and height to recover before measuring a new climb. A test that reset the height by hand while the aircraft was descending gave inconsistent results.

The phone scene returned to cruise after dives, banks and climbs with both Codex and Claude Code fixtures. The final npm test run passed 55 checks and skipped the Windows deployment check. The signed build installed on the paired iPhone 13 Pro Max. Physical handling remains unverified. No changes to desktop or browser flight, pairing or agent events.
