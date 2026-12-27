# Install Plane once and get viewer updates

People reopening a flight on a desktop or phone currently need the right browser tab. Give the sample and their own live viewer distinct launch icons. The risk is granting public releases access to private activity or showing stale work as live.

## Acceptance

- [ ] Supported desktop and mobile browsers can discover standalone apps with recognizable icons and stable launch addresses for the public demo under a project path and the live viewer at the relay root. Preserve the single downloadable offline HTML.
- [ ] Publishing a stable GitHub release builds and tests the tagged public demo for Pages automatically. Keep manual deployment. A normal branch push or prerelease does not publish.
- [ ] A returning online demo loads a newly served build without reinstallation. Check on return to the foreground without interrupting an open flight. Keep the last usable sample available on failed updates or offline when browser storage permits.
- [ ] Watch live still needs a deliberate handoff. Only the sample can be cached by the app. The private viewer fetches its owner's deployed version on a fresh launch, requires the existing access checks and never imports code from Pages.
- [ ] Explain installation, update timing, recovery and private deployment limits in both READMEs and web guides.

## Boundaries

No Git push, tag, release, actual deployment, remote control of private Sites, browser credentials on Pages, native app changes or changes to pairing or stored activity. Test locally with browser install diagnostics, mobile emulation, an isolated Node relay and a packaged Worker. Real-device OS installation, production gateway behavior and GitHub execution remain rollout checks. Public release deployment and private deployment are separate. A GitHub release alone cannot change an owner's deployed relay.

Changes the manual-only publishing and single-file Pages instructions in web/README.md. Update README.md, README.zh-CN.md, web/relay/README.md, web/relay/SITES.md, CHANGELOG.md and .docs/README.md. The earlier relay and public Pages story remains historical. No superseded documents or blocking questions for this scope.
