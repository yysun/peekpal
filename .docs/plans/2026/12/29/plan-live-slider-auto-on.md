# Live slider activation

Base 19bd8c51201085dde513d01996ce30e56e990eab. The original input handler returned for every unselected channel. A deliberate positive input can reuse the existing user activation and recovery path. No permission, data migration or new audio path. Roll back with the prior viewer bundle. The risk is accidentally starting private speech during restore or on a different channel. Existing browser controls and isolated fixtures cover this without a feasibility probe.

## Original rollout (independent switch display superseded below)

### 1. Enable the adjusted channel
- [x] In web/viewer/src/playback.js reuse icon activation for changed positive live levels on an off channel. Preserve zero, restore and the gain path for playing channels.
- [x] Cover all channels, muted reload, blocked storage, zero, Voice requests and continued playback in viewer tests. Update the guides, help and changelog. Rebuild with npm run build:live in web/viewer.

### 2. Verify and update the existing Site
- [x] Run npm test against the story base and the slider scenarios. Check the actual live build on a fresh local origin with no private data.
- [x] Compare Site source and deploy only the changed viewer to the original owner-only project. Confirm the version, served viewer, manifest and icons. Leave the live tab on the new page without changing saved audio choices.

AR risk: non-low — explicit activation controls private speech and saved playback preferences
AR review round: 1; reviewer: reused

Reuse activation only for changed positive input on an off channel. Check untouched Voice during restore and unrelated adjustments. Replace the superseded off-channel assertion and remove the redundant Music click.

AR passed: no blocking architecture flaws

SS milestone 5b0f0b8. All 21 focused tests passed. The live build passed with access to the installed Godot runtime, after sandboxed runtime discovery failed. The only generated change was public/plane.html.

CR risk: non-low — private speech opt-in and saved playback preferences
CR review round: 1; reviewer: reused

Only a changed positive live slider enables its channel. Restore, zero, icon mute and active gain adjustments preserve existing behavior. Tests cover all three channels, unrelated Voice opt-in, blocked storage and uninterrupted playback. The 21 focused checks and live rebuild passed. Browser verification and deployment remain pending.

CR passed: no major findings

TT and ET. npm test -- --since 19bd8c5 passed 104/104 across 19 selected files with no skips. On a fresh in-app browser origin, the real live page began with all three channels off at 100%. Keyboard adjustment turned on Voice at 99%. Muting by icon and reloading retained Off and 99%. Pointer adjustments enabled Music and Effects separately at 3% while Voice stayed off. At zero the selected Effects switch stayed on. Raising from zero reached 1%. An unselected Voice slider stayed off at zero and enabled at 1%. The local fixture carried no private speech. Audio graph and socket tests covered gain, fresh speech, cancel, pauses and blocked autoplay.

Deployment. Only public/plane.html changed in the private Site checkout. The owner-only Site moved from version 30 to 31. Authenticated GETs returned 200 for the root, manifest and three icons. The served script matched the built script, the root contained the updated help and manifest link, and all four assets matched byte for byte. The refreshed private browser tab displayed LIVE with all switches still off. No native or public demo deployment.

## Phased Tasks

The screenshot on version 31 exposed two conflicting indicators. Reuse the existing selection and per-channel storage. Show zero when unselected and retain positive volume only as the icon restore level. A stored zero with an old On flag must remain silent. Persist explicit zero as Off, without migrating data. Keep the speaker button as a shortcut. No extra settings.

### 1. Make slider, label and playback agree
- [x] Update playback.js and initial live markup so positive means On and zero means Off, including when playback fails to start. Cover saved mute, old zero, icon restore and adjusted levels in viewer tests. Preserve autoplay recovery and unrelated audio behavior.
- [x] Revise live help, guides and Unreleased notes. Rebuild the hosted viewer with npm run build:live.

### 2. Verify the corrected viewer
- [x] Run npm test -- --since 19bd8c5 and current browser scenarios. Verify the exact contradictory states no longer occur.
- [x] Verify the correction is confined to web viewer behavior and documentation. The owner requested the web viewer and a commit only. The earlier Site deployment applies to version 31. A new deployment remains separate.

AR risk: non-low — saved Voice consent, playback recovery and private deployment
AR review round: 2; reviewer: reused

Deriving displayed volume from selection resolves both contradictory states without changing storage. Legacy On/0% and Off/100% must restore silently. The scenarios cover full-scale activation, icon restore, failed starts and fresh Voice pickup. The prior viewer bundle provides a reversible rollback.

AR passed: no blocking architecture flaws

SS milestone 197d5fd. Focused playback and audio tests passed 23/23. Rebuilt the live viewer with the installed Godot executable. No other assets changed.

CR risk: non-low — saved Voice consent, playback recovery and private deployment
CR review round: 2; reviewer: reused

The revised controls consistently show Off at 0% and On at positive levels. Both conflicting legacy states restore silently. Icon unmute restores the previous positive level, active adjustments preserve playback, and zero stops Voice requests. The generated markup, help and guides agree. All 23 focused checks passed. Browser verification and corrected deployment remain pending.

CR passed: no major findings

Correction TT and ET. All 106 selected tests passed without skips. In a fresh in-app browser on loopback the rebuilt viewer opened all channels gray and Off at 0%. Music and Effects turned on at 10% and Voice at 100%. Actual pointer drags to zero returned each to Off and 0%. An initial mid-drag read showed Music at 24%. The settled screenshot and repeated Music drag confirmed Off at 0%. Voice muted by icon stayed Off at 0% after reload and restored 100% when tapped. The preview carried no private activity. The test server and tab were closed.

The owner requested only the web viewer and a commit, with no phone changes. Implementation 197d5fd includes the live viewer source, regenerated page, tests and guides. Automatic approval review declined the private publication step under the narrowed instruction. No new Site version was published. Site 31 still has the prior switch display.
