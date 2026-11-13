# Sidebar plan dialog, November 13, 2026

The signed-in Founders Access control uses the existing FoundingAccessProvider
to open Your plan directly. It remains styled as before and retains the drawer
close callback. Public marketing links and the plan dialog content are unchanged.

Runtime files: components/site/sidebar-upgrade.tsx and
components/founding-access/founding-access.tsx under frontend/src.
Existing founding-access.test.tsx now covers the sidebar trigger, drawer callback,
dialog dismissal and focus restoration.

Validation: all 91 Jest suites and 691 tests passed; all 18 focused plan tests
passed; changed-file ESLint passed. Production webpack build and TypeScript passed.
Signed-in live Safari verified the button opens Your plan, shows the existing
feature table, and Got it returns to the same personal workspace route.

Deployed through SSH to the existing self-hosted findez-web service. Hash guards
verified only the two runtime files changed and preserved other source/config.
Release: /home/ubuntu/findez-sidebar-plan-20261113/frontend.
Build ID: AXkcBaSaGR9YqNOA2obrv.
Previous release: /home/ubuntu/findez-web-audit-final-20261112/frontend.
Post-activation service and route health checks passed. No Vercel or Render
deployment, backend/database changes or mobile binary changes. Local commit only
because repository pushes have triggered Vercel previews.
