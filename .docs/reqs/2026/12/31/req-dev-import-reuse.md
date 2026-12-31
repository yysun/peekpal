# Faster development restarts

Developers wait for the same textures, models and audio to import after editing code or restarting the watcher.

- [x] On macOS and Windows, unchanged launches and ordinary GDScript saves reuse imported assets and run current code.
- [x] Changes to asset contents, names, project settings or engine invalidate incompatible imports. Missing cache or failed import must allow recovery.
- [x] Keep concurrent viewers isolated, the checkout clean and existing launcher arguments, project selection and Windows helper intact.
- [x] Measure Mac headless time to viewer readiness before and after, separating cold and warm runs. Warm median must improve.

Only PeekPal development is in scope. No installed launcher, dependency, GodotPal or GitPal changes. Update the development paragraph in docs/guide.md. No superseded documents or open decisions.
