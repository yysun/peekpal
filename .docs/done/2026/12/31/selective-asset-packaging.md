# Selective desktop packaging

## Summary

Mac and Windows launch the same prebuilt Kart scenes and read Voyage JPEGs directly. GodotPal still verifies the engine. PeekPal publishes a private copy per build outside npm so viewers can load resources and helpers later. Close all viewers before clearing those copies.

## Verification

[Package and startup measurements](../../../tests/test-selective-asset-packaging.md) show 0.38% compressed growth. Mac cold time to watching fell 54.6% across five pairs. Across 12 warm pairs the median was 74 ms slower. No warm speedup established.

AR risk: non-low — changes the desktop launch and resource lifecycle.
AR review round: 2; reviewer: reused

AR passed: no blocking architecture flaws

SA risk: non-low — removal after startup can break lazily loaded helpers.
SA review round: 2; reviewer: reused

SA passed: no blocking scenario gaps

The first scenario review identified missing post-removal helper coverage. The revised scenario passed using the actual viewer directory.

CR risk: non-low — concurrent launches, updates and cleanup span cache and scene code.
CR review round: 2; reviewer: reused

CR passed: no major findings

Preserved normal resource loading for imported Voyage projects after review. npm test -- --since fcf2851 passed 25 tests and skipped two native Windows tests on Mac. After the Voyage adjustment, npm test passed all 15 affected checks. The final npm package passed the real Mac cleanup test and 34 timed launches. All test windows and disposable data were cleaned up.

VR risk: non-low — both desktop platforms share this launch path.
VR review round: 1; reviewer: reused

VR passed: all acceptance criteria complete

## Notes

Native Windows execution is pending CI. Old copies use about 38 MB each until cleared. The iPhone exports its own Plane project. No iPhone measurements or changes to GodotPal or GitPal.
