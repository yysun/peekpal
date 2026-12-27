# Installable browser viewers

Base 4264fe4aa544b3d3e18faff60fcf30ecc3a4c10e, clean entry. Both viewers already ship a complete HTML document. Preserve origin isolation. Only public Pages needs a worker for offline fallback. Keep its cache keyed by project and limit it to the canonical sample document. The private root already serves private, no-store HTML. Preserve that on Node and Sites and use credentialed manifest discovery. The separate public and private release authorities prevent public code from reading private data.

No schema change or migration. Roll back with a prior compatible deployment. An installed public worker can persist, so retain network-first navigation and document clearing site data as a last resort.

## Phased Tasks

### 1. Check authenticated installation first
- [x] In a disposable Chromium profile and loopback fixture, simulate the existing paired cookie protecting a minimal live root, credentialed manifest and icon responses without a service worker. Limit the probe to five minutes. Require a parsed standalone manifest, matching start URL, usable icon and zero installability errors. If it fails stop dependent work and return to AR. Remove the fixture.

### 2. Install and update the sample
- [x] Add relative manifest metadata and branded PNGs to the Pages build. Preserve offline HTML and sample-only CSP. Add a scoped service worker with fresh navigation, a foreground check, and fallback only for the known demo. Test the build, storage failures, scope and bad responses.
- [x] Extend .github/workflows/pages.yml for published stable releases using the event tag, retaining manual dispatch and testing the allowlisted output before upload.

### 3. Launch the private viewer directly
- [x] Add live manifest metadata and reuse the icons. Package a fixed set of install assets in Node, Docker and the Sites Worker. Rebuild the live artifact. Test authorization, packaging, MIME types, no-store and absence of private app caching.
- [x] Update living guides and Unreleased notes for both deployments. No remote code loader or relay credentials on Pages.

### 4. Verify delivery
- [ ] TT runs npm run test:web and npm test. Check the packaged relay and the built Worker on disposable data.
- [ ] ET runs .docs/tests/test-viewer-pwa.md against local builds. Browser inspection needs isolated cache, offline control and Chromium install diagnostics. Record device and deployment limits.

## Evidence
AR risk: non-low — release automation, persistent browser storage and authenticated viewer access.
AR review round: 1; reviewer: new
AR blocked: private install feasibility and foreground update verification need explicit gates.
AR review round: 2; reviewer: reused
AR fixed: added private installation and foreground update verification gates; rerun result passed

Chrome 159.0.8154.113 loopback probe passed. A Lax HTTP-only cookie reached the manifest and icon, the root loaded in standalone display mode in the parsed manifest and Chromium returned a primary icon and zero installability errors. The initial assertion used the web manifest string instead of the protocol's kStandalone enum, corrected and rerun successfully.

Milestone 6858df3. The public build and five focused Pages tests passed. The owner confirmed each viewer should pick up changes from its own source.

Milestone 802d6fb. Built the live HTML with the installed Godot and FFmpeg. Both the packaged Worker test and authenticated Node integration test passed on loopback. The sandbox initially denied the runtime cache and listener. Used the installed binary and authorized loopback execution for verification.
