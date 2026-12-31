# Precompute Plane terrain

Opening Plane spends around 300 ms constructing the same land triangles. A Mac trial loaded a saved mesh in 1–2 ms.

- [x] Ship one ready-to-load Godot mesh for Mac and Windows, with no per-user generation or new runtime dependency.
- [x] Preserve geometry, elevations, normals, color treatment, material and label layers. Fix the per-face random lightening at generation time. Keep flight queries, trees, sea and clouds live.
- [x] Provide a repeatable rebuild and catch missing or stale terrain in tests.
- [x] Measure cold and warm Mac production starts against the original checkout. Report observed outcomes including any regression.

No changes to GodotPal, GitPal, launch policy or user data. Update the contributor section of docs/guide.md. No earlier spec superseded. No blocking questions.
