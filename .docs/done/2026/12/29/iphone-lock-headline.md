# Current Lock Screen headline

## Summary

The existing PeekPal player shows the live headline in place of Open Sky. When the headline clears the subtitle returns to Live agent updates.

## Verification

VR risk: non-low — private headlines on system displays and same-build replacement.
VR review round: 2; reviewer: reused

The owner confirmed headline replacement, live updates and card removal with Stop on the original iPhone. Direct and simulated relay tests covered both agents, muted updates and privacy filtering. Native checks verified fallback and teardown. Both failed fixture imports passed unchanged on retry. The signed in-place update retained version 1.0.0 and build 1.0.3.

VR passed: all acceptance criteria complete

## Notes

Private headline text may appear on system media displays even with Voice muted. Disable background playback to prevent display.
