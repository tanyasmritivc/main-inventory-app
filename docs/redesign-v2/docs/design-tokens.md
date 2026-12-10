# Design tokens

**Typography is not in this file on purpose.** Use the app's existing text styles (rule 5 in PROMPT.md). The prototype sizes are only there to show hierarchy.

## Colours (current scheme: amber + indigo)

| Token | Light | Dark | Used for |
|---|---|---|---|
| bg | #F2F2F4 | #0E0E10 | screen background |
| card | #FFFFFF | #1C1C1F | cards, groups, FindEZ chat bubbles |
| card2 | #ECECEF | #2A2A2E | secondary buttons, segmented control track, inputs |
| card3 | #E2E2E6 | #34343A | pressed and selected fills |
| ink | #0B0B0C | #F5F5F6 | text, primary buttons, your chat bubbles |
| inv | #FFFFFF | #0B0B0C | text on ink |
| g1 | #5E5F64 | #A1A1A6 | secondary text |
| g2 | #8E8E93 | #76767C | tertiary text, captions, times |
| line | rgba(0,0,0,.08) | rgba(255,255,255,.08) | hairlines and card borders |
| blue (accent) | #4257C9 | #8C9CF0 | FindEZ, progress, unread dots, badges, selected tab icon, send button, headline full stops, checked-out chips |
| blue bg | rgba(66,87,201,.10) | rgba(140,156,240,.15) | blue chip fill, banner |
| amber | #9A5B10 | #F0B45C | running low, due soon, uncertain scan boxes |
| amber bg | #FBEBD3 | rgba(227,162,74,.16) | amber chip fill |
| red | #C2362F | #FF8A80 | out of stock, overdue, errors, destructive |
| red bg | #FBE3E1 | rgba(255,138,128,.14) | red chip fill |
| green | #2E7D4F | #7BD8A0 | done, saved |
| green bg | #DFF1E6 | rgba(123,216,160,.13) | green chip fill |
| float | rgba(255,255,255,.78) | rgba(40,40,44,.72) | frosted floating controls (with blur) |
| fade | rgba(242,242,244,.62) | rgba(14,14,16,.60) | edge blur tint |

- **Blue stays an accent.** Never use it for large fills.
- **Amber only means "needs attention".**
- **Dark mode is near black (#0E0E10), not pure black.**

## Shape

| Element | Value |
|---|---|
| Floating round button | 44 pt circle |
| Floating pill (title pill, org, Skip) | 44 pt high, fully rounded |
| Tab pill | 296 pt wide, 6 pt inner padding, centre + is a 54 pt ink circle |
| Composer | fully rounded (28 pt radius), 12 pt from screen sides, floating 26 pt above the home indicator |
| Card | 26 pt radius |
| Grouped list | 22 pt radius; Home "Suggested" group 30 pt |
| Home tiles | 28 pt radius, 196 pt tall, two columns with 12 pt gap |
| Buttons | 50 pt high, fully rounded; small buttons 38 pt |
| Chips | fully rounded, 4 by 11 pt padding |
| Search field | 46 pt high, fully rounded |
| Sheets | 38 pt top radius, grabber, the screen behind scales down slightly |
| Chat bubbles | 22 pt radius; FindEZ bubbles use card, your bubbles use ink |
| Screen side padding | 16 pt; content starts below the floating controls (about 108 pt from the top) and ends about 140 pt above the bottom so the last row clears the tab pill |

## Floating chrome and blur

- **Floating controls:** frosted background (`float` colour plus about 20 pt background blur, a little extra saturation), a hairline border and a soft shadow.
- **Top edge blur:** about 122 pt tall, blur about 16, the `fade` tint, masked from solid at about 40% to clear. It appears only when content has scrolled under it.
- **Bottom edge blur:** about 150 pt tall, masked the opposite way. It appears only while there is more content below.
- **Compact title:** fades and slides in (about 0.2 s) once the large title scrolls away. Not used on Home.
- **Reduce Transparency:** frosted surfaces become solid `card`, and edge blurs become a solid fade.

## Motion

| What | How |
|---|---|
| Push / pop | iOS slide, about 0.46 s, ease cubic-bezier(.32,.72,0,1) |
| Tab switch | cross-fade |
| Sheet | spring up, about 0.48 s, same ease |
| Press | scale to 0.94 to 0.96 with a light haptic |
| Lists and cards first appear | fade up 8 pt, staggered slightly |
| Chat messages | pop in with a small spring; FindEZ typing is three bouncing blue dots |
| Reduce Motion | replace movement with fades; 3D objects show their still frame |
