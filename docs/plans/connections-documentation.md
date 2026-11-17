# Connections documentation — November 16, 2026

Connections navigation opens a public guide at `/docs/connections` using the same CSS module, chrome, searchable topic navigation, and Appearance controls as API/CAD documentation. Manage connections retains the existing authenticated `/settings/connections` workflow and organization scope. The management page links back to the guide.

The user explicitly selected documentation plus a Manage connections button. No backend, database, purchase records, or inventory mutations are part of this change.

## Validation

- 546 web tests passed. Two existing navigation assertions fail identically on the untouched production snapshot: workspace-profile organization navigation and cad-navigation route expectation.
- TypeScript and focused ESLint pass.
- New tests cover every section anchor, topic filtering/empty results/reset, public theme registration, sitemap, encoded organization handoff, and invalid query handling.
- Actual component markup and shared CSS inspected in desktop light/dark and 390px layout previews. Offline fixtures do not validate live hydration; production browser acceptance follows activation.
- Production webpack build passed using the active EnvironmentFile. Final 17 focused checks and TypeScript passed on the combined World/CAD source.
- Live Chrome: topic search/reset, light/dark appearance, authenticated Manage connections, and sidebar navigation back to the guide passed. Customer records were not modified.

## Source and release method

The git worktree does not contain all current production changes. `connections-documentation.patch` is the exact scoped source patch against the fresh self-hosted production snapshot, not a replacement checkout. Before staging, recapture the live release after the concurrent World update, preserve unrelated source/assets, and verify baseline hashes. Build with the active production environment, keep the previous release for rollback, and restart only findez-web after successful build and final hash guards.

No push: repository automation can deploy to prohibited hosting providers. Deployment is only to the existing self-hosted server.

## Deployment and rollback

Deployed to `/home/ubuntu/findez-connections-docs-20261116/frontend`, build `G5VdNDa0lkxFYK9T87Q43`. Only findez-web restarted. All three services remain active. Local and public documentation return 200 with the expected content. Baseline 544 files verified immediately before activation; 538 unrelated files preserved, including concurrent World and CAD updates. Nine runtime files plus a test file were overlaid.

The previous release `/home/ubuntu/findez-world-shared-layout-20261116/frontend` is retained. Source rollback archive: `/home/ubuntu/findez-connections-docs-20261116/source-snapshot.tgz`. Original/deployed hashes and the exact systemd override are in `connections-documentation-deployment.json` and the server `receipt.json`. To roll back while this remains the active release, remove only that recorded override, run systemctl daemon-reload, restart findez-web, and verify the previous WorkingDirectory and public health. No database rollback is needed. If another release supersedes this one, rebase a reverse patch onto that release instead of reverting unrelated work.
