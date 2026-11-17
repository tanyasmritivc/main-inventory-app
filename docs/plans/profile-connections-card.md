# Profile Connections card spacing

Deployed November 16, 2026 (Pacific) on the existing self-hosted server.
The Profile card used an undefined settings-row class, leaving its title,
description and action without layout or padding. A scoped CSS module now gives
it 20px desktop / 16px phone padding, a separate 14px title and 13px description,
and a wrapping action. Existing Inter and management destination are preserved.

Two-file patch against fresh production source, not the repository's older HEAD.
Source: /home/ubuntu/findez-cad-native-planning-20261116/frontend.
Active: /home/ubuntu/findez-profile-card-20261117/frontend.
Build: 2X1zJ06ca_aZtMlYEDMNe. 550 unrelated files verified unchanged.

TypeScript, changed-file lint and production build passed. 18 relevant tests
passed; one organization navigation test also failed on untouched production
source. Desktop/narrow light/dark card previews inspected. Updated public JS/CSS
matched built bytes, Profile route responded and services remained active.
Authenticated live browser visual check timed out; no profile data was changed.

Receipt includes hashes and exact rollback override. Previous release and fresh
source archive are retained in /home/ubuntu/findez-profile-card-20261117.
Rollback: if still this active release, remove only its receipt-named override,
run systemctl daemon-reload and restart findez-web. Do not remove later releases.
No backend, database, native, Git push or public App Store changes.
