# Solutions entrance release

Live: https://www.findez.ai/solutions

Only runtime change: `frontend/src/components/marketing-dark/solutions.css`.
The heading, actions and inventory map use the CAD hero's 420ms ease-out, 8px entrance with delays of 0ms, 70ms and 140ms. The page wrapper, header and background do not fade. Reduced-motion preferences disable this entrance. No text, layout, links or application logic changed.

Built on the self-hosted server with `npm run build -- --webpack`, using the existing dependency tree and font cache. Production build ID: `y0Mgp6Y_atcwBp06tkgh4`. All source and configuration hashes were verified before switching `findez-web` to `/home/ubuntu/findez-solutions-entrance-20261112/frontend`. Previous release remains intact. Local and public Solutions responses passed, sign-in health passed, and the published CSS contains the scoped animation and media guard. Safari reload showed the hero and functioning inventory-map animation.

No Vercel, Render or preview deployment. No local preview build. No extra packages. Local commit only to avoid the repository's automatic Vercel deployment on push. Rollback service override backup: `/tmp/findez-solutions-entrance-service-backup.conf`.
