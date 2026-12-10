# 3D objects

All files are 256 by 256, transparent and loop seamlessly. Bins loop every 12 seconds (three featured things take turns floating above the bin); the other objects loop every 6 seconds. Use `_light` in light mode and `_dark` in dark mode. `stills/` has the matching still frame for Reduce Motion and for when the app is in the background.

| File | Where it is used |
|---|---|
| `findez_3d_avatar_{mode}` | FindEZ avatar: chat header pill, Home chat row, splash, "You're all set", Reconnect, What's new, Safari placeholder |
| `findez_3d_camera_{mode}` | Snap a shelf (Home suggestion, Add stuff, welcome chat card), camera access off |
| `findez_3d_sheets_{mode}` | Import a sheet (Home suggestion, Add stuff, welcome chat card), import receipt, resume setup |
| `findez_3d_bubble_{mode}` | Just tell FindEZ (Home suggestion, Add stuff, welcome chat card), verify email, empty notifications, empty chat history |
| `findez_3d_bin_{kit}_{mode}` | Home inventory tile, empty Spaces, empty Space, spaces without photos, save receipt after Auto extract, empty restock planner, invitation preview, World space cards |

Bin kits: `products`, `warehouse`, `tools`, `engineering`, `robotics`, `lab`, `home`, `mixed`, plus the per-space kits `fasteners`, `motion`, `electronics`. Choose with `UserContext` (see `docs/adaptive.md`).

- **Avatar animation:** in the real app, the four tiles move only while FindEZ is thinking or typing. Otherwise show the still.
- **Pausing:** pause any loop that is off screen.
