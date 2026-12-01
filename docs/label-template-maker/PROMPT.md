# Codex prompt: redesign the Label template maker modal and deploy it straight to the live site (web only)

Unzip this folder into the repo at `docs/label-template-maker/`. Then paste everything below the line into Codex from the repo root.

---

**REPLACE THE LABEL TEMPLATE MAKER MODAL DIRECTLY ON THE LIVE SELF-HOSTED SITE AND DEPLOY IT. DO NOT MAKE A VERCEL COPY.**

- No Vercel deployment, no Vercel preview, no Render, no local copy and no staging copy.
- The only deploy target is the self-hosted production server for findez.ai.
- If the repo's deploy scripts or config point at Vercel, don't use them. Find the self-hosted deploy path instead. If you can't find it, stop and tell me, and don't deploy anywhere else.

WEB (NEXT.JS) ONLY, AND ONLY THE LABEL TEMPLATE MAKER MODAL. This is the modal that opens from **Print labels → Label template maker** in the web app. Restyle it to match the design in `docs/label-template-maker/`, then deploy it straight to production.

## THIS IS A UI FIX ONLY. NO FEATURE IS REMOVED AND NOTHING NEW IS ADDED.

Every control in the current modal stays, does exactly what it does today, and keeps the same handlers, state, data and API calls. Only the layout and styling change.

Here is the full list. Each item must exist after your change and work as it does now:

1. **Title** "Label template maker" and **Close**. Close is now a round icon button, but its accessible name stays "Close".
2. **Template library** dropdown. Its options come from the same data as today.
3. **New** and **Duplicate** buttons.
4. **Preview** area, containing:
   - **Shape** dropdown (Landscape and the rest of today's options);
   - **Undo** and **Redo**, with Redo disabled when there is nothing to redo, as today;
   - zoom **−**, the **percentage**, and **+**;
   - the live label canvas with today's drag, select, resize and handles;
   - the item pager: **‹**, "1 / 380", the item name, and **›**.
5. **Template name** input.
6. **Selected field** dropdown and **Select multiple**.
7. **Duplicate field**, **Lock** and **Delete**. The prototype labels the first button "Duplicate" to fit the space, but its accessible name stays "Duplicate field".
8. **Center horizontally** and **Center vertically**.
9. **Precise position and size**, still collapsible, with **Size**, **X (%)** and **Y (%)** number inputs and their steppers.
10. **Add field** type dropdown and the **Add field** button.
11. **Use for** dropdown, with the helper line under it (for example "This Space uses the standard layout."), which stays dynamic exactly as it is today.
12. **Save to library only** and **Save and use for printing**.

If you find any control in the live modal that is not on this list, **keep it**. Place it in the closest section and tell me where you put it.

Don't change labels, field names, template data, the print pipeline or how labels render when printed. The white label inside the preview must render exactly as the printed label does today: the same fields, fonts and positions. Only the frame around it changes.

## HOW TO WORK: REPLACE IN PLACE. NO COPY.

- Edit the real modal component (and its subcomponents) in place.
- **Do not make** a copy, a "v2" component, a preview route, a feature flag or a separate test version.
- **Do not set up a local preview** to check the design before deploying.
- Only run what the deploy itself needs (install, lint, build, if the deploy runs them). If the build fails, fix it and continue. Never deploy a broken build.
- **Credentials:** never create, print, log, commit or ask for passwords, tokens, keys or secrets. If deploy access or anything else is missing, stop and tell me exactly what is missing.

## SCOPE

- **Do not touch:**
  - any other page or modal, or the Print labels page itself;
  - the backend (FastAPI or any Python), Supabase (tables, RLS, SQL, auth), env and config files;
  - the mobile app.
- **No new packages.** Use the app's existing components (Button, Select, Input and so on) where it has them, restyled to match. Use the icon set the app already uses. Use inline SVG only for an icon it lacks.
- **No em or en dashes** in any copy. No numbered step labels. No glowing or status dots.

## Reference files

- **`screens/current/label-template-maker-now.png`:** the modal as it is today (the source of truth for which features exist).
- **`screens/target/01-modal-over-page.png`:** the target, shown over the dimmed Print labels page.
- **`screens/target/02-modal-only.png`:** the target modal by itself.
- **`prototype/label-template-maker.html`:** the static prototype. Open it in a browser.
  - **Port only the `<section role="dialog">`.** Everything around it (the sidebar, top bar, item list and dim overlay) is a picture of the live app, there for context only. Don't port or rebuild any of it.
  - Use the app's existing modal overlay and open/close behaviour.

## The design

**Layout.** The modal is about 1120 × 820 at desktop, centred, with a 20px radius and a 1px border. It has four parts, top to bottom:

1. **Header:** a tag icon in a small tile, the title, and the round Close button on the right.
2. **Template bar:** a slightly darker strip. The "TEMPLATE LIBRARY" label sits above a full-width dropdown, with New and Duplicate to its right.
3. **Body:** two columns.
   - **Left:** the preview. A toolbar runs along the top: Undo and Redo joined in one group, the zoom group, and Shape on the right. Below it is a dotted canvas well with a small "PREVIEW" label, and the white label is centred in it. The **selected field** gets a 2px orange outline, four square handles and a small orange tag above it naming the field and its size (for example "QR CODE · 126"). The item pager is a bar under the well; long item names cut off with an ellipsis on one line.
   - **Right:** a 380px settings panel on a slightly darker background, split by hairlines into four sections, each with a small uppercase mono label: TEMPLATE NAME, SELECTED FIELD, PRECISE POSITION AND SIZE (collapsible, chevron on the right), and ADD FIELD. Duplicate field, Lock and Delete sit in a three-column row. The two center buttons sit in a two-column row. Size, X (%) and Y (%) sit in a three-column row, each with stacked up and down steppers.
4. **Footer:** "USE FOR" and its dropdown with the helper line on the left. Save to library only (outlined) and Save and use for printing (filled, with a printer icon) on the right.

**Colours** (dark theme, from the FindEZ design system). If the app already has theme tokens for these roles, use the tokens. If the app has a light theme, map each role to its light-theme token as well.

| Role | Dark value |
|---|---|
| Modal surface | `#18181A` |
| Template bar, settings panel, pager | `#141416` |
| Inputs, small buttons, wells | `#222225` |
| Preview canvas well | `#111113` with a `#2A2A2D` 1px dot grid every 16px |
| Hairlines and quiet borders | `#2A2A2D` |
| Input and outlined-button borders | `#6E6E75` |
| Text | `#F7F5F1` |
| Secondary text and section labels | `#A8A8AE` |
| Tertiary text (helper line) | `#8C8C93` |
| Primary button | `#F7F5F1` fill with `#111112` text |
| Delete | `#FF6B6B` text |
| Selected field outline, handles and tag | brand orange `#E8590C`, with `#111112` text on the tag |

Orange appears **only** on the selected field in the preview. Buttons stay black and white.

**Type.** Use the app's existing fonts.
- Title: 20px, semibold.
- Body and inputs: 14px.
- Button labels: 13 to 14px, medium.
- Section labels: 11px uppercase mono, 0.12em tracking (Geist Mono, if the app has it).
- Numbers (100%, 1 / 380, the size and position values): mono.

**Shape.**
- Radii: inputs and buttons 12px, cards and wells 20px, the Close button round.
- Heights: inputs 40px, footer buttons 44px.
- Spacing: 24px side padding throughout.
- Keep visible focus rings on every control.

**Smaller windows.** Under about 1100px wide, stack the settings panel under the preview and let the modal body scroll. The footer stays pinned at the bottom.

## After deploying

1. Open findez.ai, go to Print labels and open the Label template maker. Compare it with `screens/target/` at 1440×900.
2. Click through every item on the list above and confirm each one still works:
   - select, drag and resize a field;
   - lock and delete a field;
   - add a field;
   - undo and redo;
   - zoom;
   - page through items;
   - collapse and expand Precise position and size;
   - change Use for.
3. **Don't click Save and use for printing or Save to library only** if that would overwrite a real template. Stop there and tell me, so I can do the final save myself.

## Report back

- The files you changed.
- How you deployed, and confirmation that nothing went to Vercel or Render.
- Any control you found that wasn't on the list, and where you placed it.
- The live URL, with one screenshot of the new modal.
- Anything you couldn't match exactly, and why.
