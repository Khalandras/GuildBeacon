# Changelog

Format based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/).

## [1.2.0] - 2026-07-30

### Added

- **GuildBeacon Recruit** — onglet **Candidatures** unifié (fusion Messages + Pipeline).
- Ownership manuel (`owner`, assignation, rappels `nextActionAt`).
- Champs CRM structurés (spec/rôle obligatoire avant essai).
- Création manuelle candidat (Discord, manuel, parrainage).
- Bandeau KPI, filtres À traiter / En cours / Clôturés / Mes dossiers.
- Checklist pré-export multi-officier + handoff enrichi.
- Export schéma **v4**.
- Toast rappels follow-up du jour.

### Changed

- Dashboard **3 onglets** : Candidatures · Campagnes · Réglages.
- Modules Community, Sessions, Brief, MemberPortal désactivés par défaut (mode Recruit).
- Rappel export : **3 jours** par défaut.
- Template campagne guilde générique pour nouvelles installations.
- Migrations DB **v32–v35**.

## [1.1.0] - 2026-06-24

### Added

- **Lot 3** — `docs/PRIVACY.md`, `docs/curseforge-listing.md` (Porte A CurseForge).
- **Lot 13** — Responsable balise (`beaconLeader`), mode shadow officier, doc `docs/multi-officier.md`.
- **Lot 14** — Intent loot roster (BiS / tier / OS), roulette bench anonyme.
- **Lot 12** — Fenêtre redimensionnable (520×400 – 720×600), parcours tests guidé (Réglages).
- **Lot 9c** — Lien import khalandras.eu dans Sync et `web/import.html`.

### Changed

- Scheduler : seul le responsable balise exécute les posts automatiques.
- Templates shadow : `{player}` = contact gardien quand mode shadow actif.
- Migration DB **v29**.

## [1.0.2] - 2026-06-24

### Added

- Bandeau Simulation / LIVE persistant sur l'onglet Campagnes.
- Wizard première campagne (message, canaux, simulation).
- Filtres Messages : tous, non lus, 7 jours, avec tags.
- Onboarding avec checklist 4 étapes.
- États profil jeu explicites (RIO, inspect, hors ligne).
- Bouton tests diagnostics dans Réglages.

### Changed

- Confirmation après post avec nom du canal (`Posté dans /2 Commerce`…).
- Terminologie Messages / contacts affinée (locales).
- Migration DB **v28** (`campaignWizardDone`, `triageFilter`, `onboardingChecks`).

## [1.0.1] - 2026-06-24

### Added

- Profil jeu candidat (`PlayerInsight`) : RIO, ilvl, spé optimale sur fiche pipeline.
- Locales `POST_ERR_*`, `CHANNELS_*`, historique posts live uniquement.

### Changed

- UI campagnes : scroll préservé, canaux `/1–/5` (triplets API), post manuel / démarrer avec feedback.
- Balise `{guild}` : nom de guilde strict (plus de fallback contact).
- Dashboard par défaut : `DashboardLite` (6 onglets).
- Migrations DB **v26–v27** (template guilde, nettoyage `guildDisplayName`).

### Fixed

- Preset solo : ne plus verrouiller les canaux guilde après reconnexion en guilde.
- Rotation templates : `rotateTemplates` alterne bien entre les modèles éligibles.
- `GB.DB_VERSION` aligné sur les migrations (**v27**).
- `GuildStore` : ne désactive plus `useGuildStore` à chaque login hors guilde.
- Nettoyage listeners `Channels` / `Inspect` à la désactivation des modules.
- Import merge campagnes : conserve l'état local (anti-spam, historique).
- Résumé raid Raider.IO : comptage kills sans double-compte.
- Portail membre : ouverture depuis l'onboarding (drag sur bande titre, pas FontString).
- Profil jeu : récupération auto Raider.IO + inspect à l'ouverture de la fiche.

## [1.0.0] - 2026-06-24

### Added

- **Lot 4** — GuildStore multi-officier : candidats, roster, campagnes, communaute partages ; panneau Reglages.
- **Lot 7** — Sondages guilde, duo surprise (faible co-play), stats co-equipiers (Sessions).
- **Lot 10** — BRB raid ce soir (portail membre + brief), roulette bench transparente.
- **Lot 9b** — App web statique `web/import.html` + `web/app.html` (coller export JSON, dashboard candidats/roster).
- Import merge : campagnes guilde + sondages communaute.

### Changed

- Export schema v3 inclut campagnes depuis GuildStore.
- Version **1.0.0** · DB **v25**.

## [0.10.1] - 2026-06-24

### Added

- **Lot 0** — Theme `default` (bordeaux) vs `nox` (phosphor) in Réglages.
- **Lot 3** — Minimap unread badge; footer URL configurable; minimap hide toggle.
- **Lot 5** — Long absence + note on roster member detail.
- **Lot 6** — Member portal tabs **Mon essai** and **Événements** (RSVP).
- **Lot 8** — Quiet guild mode; whisper sound opt-in; **Handoff pack** + **Capsule** export buttons.
- **Nox parity** — Replies template editor in Dashboard Réglages.

### Changed

- Campaign scheduler respects `quietMode`.
- Brief popup shows absence notes.
- Roster list pool increased to 40 members.
- Version **0.10.1** · DB **v24**.

## [0.10.0] - 2026-06-24

### Added

- **Campaigns UX** — Overview sidebar, fixed toolbar, sectioned editor (preview, schedule, message, channels).

## [0.9.1] - 2026-06-24

### Added

- **Recruitment memory** (Lot A): `contactedAt`, `trialStartedAt`, `acceptedAt`, `handledBy`, `rosterKey`.
- **Pipeline preset filters**: Active, Accepted 30d, Stale, On trial, Archived.
- **Close candidate** (Lot B): reject, ghost, archive + reasons in timeline.
- **Auto-archive** accepted after 14 days (configurable).
- **Synthèse recrutement** (Lot C): accepted/month, stale, median days, conversion %.
- **Stale reminder** for officers (1×/day).
- **Trial rich** (Lot D): sponsor, Accept/Extend/Reject decisions.

### Changed

- Import merge picks most advanced status + milestone fields.
- Roster members link back via `candidateKey` / `acceptedAt`.
- Version **0.9.1** · DB **v22**.

## [0.9.0] - 2026-06-24

### Added

- **Sync module complete** : `Schema`, `KhalandrasMeta`, `Capsule`, `Reminder`.
- Export **schema v3** — snapshot `data.*` (candidates, roster, trial, stats, capsule).
- Import merge **v1–v3** with trial + availability roster.
- **Rappel export 7j** (officiers, chat discret).
- **UI Sync** dans Réglages + `/gb sync` + bouton Synthèse.
- Opt-in khalandras.eu + promo addon (désactivés par défaut).

### Changed

- Module Sync `defaultEnabled = true`.
- `/gb export` enregistre `lastExportAt` et annonce le schéma.
- Version **0.9.0** · DB **v21** · widgets **20260630D**.

## [0.7.0] - 2026-06-24

### Added

- **MemberPortal** (`/gb membre`) — dispo raid, annuaire, focus semaine, sessions M+.
- **Brief** pré-raid auto (jour raid) + `/gb brief` manuel.
- **Community** — focus (3), annuaire, merci (`/gb merci`), événements MVP.
- **Sessions** — proposer M+, manifester intérêt.
- **Roster.Availability** — dispo ce soir par membre.
- **Overview / Synthèse** — 6ᵉ onglet dashboard (KPI + liens).
- **Member onboarding** pour non-officiers.
- Export sync enrichi : `community`, `sessions`.

### Changed

- Version **0.7.0** · DB **v20** · widgets **20260630C**.

## [0.5.0] - 2026-06-24

### Added

- **Campaign windows** (`Windows.lua`): always, daily hours, raid calendar; scheduler respects active window.
- **Raid calendar** config + UI in Campagnes (raid day, pre-raid window).
- **Spotlight** campaign (disabled by default); suspended when raid-night lineup is active.
- **GuildStore** (`Core/GuildStore.lua`): guild-scoped candidate data for multi-officer (migration v19).
- **Trial** module: raid checklist on trial candidates in detail panel.
- **Roster** module: member store; auto-promote on `accepted` status.
- **Sync** module: export schema v1 (`Serializer`), import `Merger`.
- **Onboarding** popup for first-time officers.
- `/gb help` with command summary.
- **Minimap button** (draggable, opens dashboard).
- **Roster tab** (5th): filters core/bench/trial, guild import, 7-day attendance heatmap.
- **Trial panel** in Nox detail view (was Lite-only).

### Changed

- Export uses full v1 snapshot (candidates + campaigns + guildKey).
- Footer URL empty by default (configurable via `ui.footerUrl`).
- Version targets Lot 2–4 roadmap (Porte A prep).

## [0.4.2] - 2026-06-24

### Added

- **Tag pills** in detail panel: click to remove, `+ tag` popup to add (Lite + Nox).
- **Guardian UI** in Campagnes tab: rotate `{contact}` across officers.
- **Ambassador** referrals (`/gb refer <name>`) with badge in list and detail.
- **Import JSON** merge dialog (`/gb import`) for multi-officer backup restore.
- Pipeline shortcut button in detail action bar.

### Changed

- Campaigns detail includes guardian config before dry-run controls.

## [0.4.1] - 2026-06-24

### Added

- **Replies** module: whisper templates per candidate status (`new`, `contacted`, `trial`, etc.).
- **Répondre** button in Lite and Nox dashboards — prefills `/w` with status template.
- Candidate **tags** in store (`AddTag`, `RemoveTag`, display in detail panel).
- **Guardian** rotation for `{contact}` placeholder in campaign posts.

### Changed

- `OpenWhisper` accepts optional message body for prefilled replies.

## [0.4.0] - 2026-06-24

### Added

- **Campagnes** tab UI with sidebar (32%) + detail panel (68%) — shared `CampaignsView` for Lite and Nox dashboards.
- Campaign editor: enable/disable, interval, preview, raid-night lineup needs, templates, dry-run / live controls, post history.
- Triage right-click context menu (mark read, archive, open pipeline, copy name) in Lite and Nox dashboards.
- Locales for context menu actions (FR/EN).
- DB migration: `lastTab` `beacon` → `campaigns`.

### Changed

- Tab id renamed from `beacon` to `campaigns` (legacy `beacon` / `campagnes` still accepted).
- Dashboard Lite campaigns tab: full interactive UI instead of text-only hint.
- Live-post confirmation popup registered for Lite-only users.

## [0.2.0] - 2026-06-29

### Added

- Officer dashboard (`/gb dashboard`) with Candidates, Inbox and Beacon tabs.
- Settings panel: interval, channels, officer-only, capture options, Raider.IO toggle.
- Beacon: template rotation, channel rotation, jitter, anti-spam cooldown, post now.
- Inbox: guild chat keyword capture.
- Candidates: status workflow, notes field in store, Raider.IO enrichment, export JSON.
- Locales FR/EN complete for UI and statuses.

### Changed

- Version bump 0.1.0 → 0.2.0 (first playable release).

## [0.1.0] - 2026-06-29

### Added

- Initial skeleton: Core, modules, slash commands, Discord workflow.

[0.9.1]: https://github.com/Khalandras/GuildBeacon/releases/tag/v0.9.1
[0.9.0]: https://github.com/Khalandras/GuildBeacon/releases/tag/v0.9.0
[0.7.0]: https://github.com/Khalandras/GuildBeacon/releases/tag/v0.7.0
[0.5.0]: https://github.com/Khalandras/GuildBeacon/releases/tag/v0.5.0
[0.4.2]: https://github.com/Khalandras/GuildBeacon/releases/tag/v0.4.2
[0.4.1]: https://github.com/Khalandras/GuildBeacon/releases/tag/v0.4.1
[0.4.0]: https://github.com/Khalandras/GuildBeacon/releases/tag/v0.4.0
[0.2.0]: https://github.com/Khalandras/GuildBeacon/releases/tag/v0.2.0
[0.1.0]: https://github.com/Khalandras/GuildBeacon/releases/tag/v0.1.0
