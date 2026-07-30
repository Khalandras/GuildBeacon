# GuildBeacon — Architecture modules

Découpage `ModuleManager`, GuildStore, intégration dashboard et membres.

**Version doc :** 2.2 · **Addon :** **1.0.1** (migrations DB **v27**) · **Référence lots :** [lots-et-modules.md](lots-et-modules.md)

---

## 1. Principes

| Règle | Détail |
|---|---|
| Module | Cycle de vie `OnInitialize` / `OnEnable` / `OnDisable` / `OnProfileChanged` |
| Dashboard | `UI/DashboardLite.lua` par défaut ; `UI/Dashboard.lua` si `ui.mode = nox` — **pas** un module |
| MemberPortal | Module + `UI/MemberPortal.lua` pour `/gb membre` |
| GuildStore | `Core/GuildStore.lua`, données guilde partagées (Lot 4) |
| Candidates.Store | Entrée recrutement ; Inbox écrit, les autres lisent |
| Dépendances | Uniquement via **API publique** + **EventBus**, pas de require circulaire |

---

## 2. État actuel (1.0.1)

Les **10 modules** sont présents et enregistrés. UI officiers : **`DashboardLite`** (6 onglets) par défaut.

```
Core/GuildStore · NoxWidgets · Branding
Modules/Inbox · Candidates · Replies · Campaigns · Trial · Roster
         MemberPortal · Sessions · Community · Brief · Sync
UI/DashboardLite · Dashboard (nox) · MemberPortal · CampaignsView · …
```

| Module | `defaultEnabled` | Notes |
|---|---|---|
| Inbox, Candidates, Replies, Trial, Roster, MemberPortal, Sessions, Community, **Sync** | true | Sync actif par défaut depuis 1.0.0 |
| Campaigns, Brief | false | Activation manuelle ou contexte (officier / pré-raid) |

Export schéma **v3** ; migrations DB jusqu’à **v27** (`Config.lua` → `GB.MigrateDB`).

---

## 3. Carte cible (1.0 — livrée)

```
Core/GuildStore
       │
Inbox ──► Candidates ◄── Replies
              │
         Trial (parrain, bienvenue)
              │
Roster ◄──────┴──────► MemberPortal
   │                      │
   └──needs──► Campaigns  ├── Sessions
                gardien    └── Community
Brief ◄── Roster + Trial + Candidates
```

### 3.1 Catalogue

| Module | Dossier | Enabled | Responsabilité |
|---|---|---|---|
| Inbox | `Inbox/` | true | Capture |
| Candidates | `Candidates/` | true | Pipeline, tags, Ambassador, export |
| Replies | `Replies/` | true | Whisper templates |
| Campaigns | `Campaigns/` | false | Posts auto, spotlight, Gardien |
| Trial | `Trial/` | true | Essai, parrain, sessions |
| Roster | `Roster/` | true | Membres, lineup, dispo, absence, présence |
| MemberPortal | `MemberPortal/` | true | Shell membre, routing UI |
| Sessions | `Sessions/` | true | M+, intérêts, raid_fill, need_help |
| Community | `Community/` | true | Events, polls, merci, duo, annuaire, focus |
| Brief | `Brief/` | false | Popup pré-raid |
| Sync | `Sync/` | **true** | Export schéma v3, merge import, meta site |

Docs détaillées : [roster-et-membres.md](roster-et-membres.md), [play-together-sessions.md](play-together-sessions.md), [sync-khalandras.md](sync-khalandras.md), [da-in-game.md](da-in-game.md).

---

## 4. Core/GuildStore

Service interne (pas ModuleManager) :

```lua
function GuildStore:Get(guildKey)
function GuildStore:GetSection(guildKey, "roster" | "sessions" | ...)
function GuildStore:MigrateProfileToGuild(playerKey, guildKey)
```

Sections : `candidateStore`, `campaigns`, `roster`, `sessions`, `community`, `meta`.

---

## 5. Fiches modules

### 5.1 Candidates (+ Ambassador)

```
Candidates/Core/Store.lua
Candidates/Core/Enrichment.lua
Candidates/Core/Ambassador.lua   -- Lot 2
```

`Ambassador:CreateReferral(ambassadorKey, friendName, note)` → candidat tagué.

### 5.2 Campaigns (+ Gardien)

```
Campaigns/Core/Scheduler.lua
Campaigns/Core/Templates.lua
Campaigns/Core/AntiSpam.lua
Campaigns/Core/Calendar.lua
Campaigns/Core/Guardian.lua        -- Lot 2 : rotation {contact}
```

Écoute `GUILDBEACON_ROSTER_NEEDS_CHANGED` pour `raid_night`.

### 5.3 Roster

```
Roster/Core/MemberStore.lua
Roster/Core/LineupTonight.lua
Roster/Core/Availability.lua
Roster/Core/Attendance.lua
Roster/Core/Coverage.lua
```

`LineupTonight:GetNeeds()` → table utilisée par Campaigns.

### 5.4 Trial

```
Trial/Core/TrialStore.lua
Trial/Core/Mentor.lua            -- parrain
Trial/Core/Welcome.lua           -- bienvenue
Trial/Core/Reminders.lua
```

Lien `Candidates` → `Roster` sur acceptation.

### 5.5 Sessions

```
Sessions/Core/SessionStore.lua
Sessions/Core/InterestStore.lua
Sessions/Core/CharacterPicker.lua
Sessions/Core/Expiry.lua
```

Activités : `mplus`, `raid_fill`, `need_help`, `farm`, `social`.

### 5.6 Community

```
Community/Core/Directory.lua     -- qui contacter
Community/Core/FocusWeek.lua
Community/Core/Events.lua
Community/Core/Polls.lua
Community/Core/Thanks.lua        -- merci
Community/Core/Pairing.lua       -- duo surprise
Community/Core/CalmMode.lua      -- Lot 8
```

### 5.7 MemberPortal

```
MemberPortal/Module.lua          -- grade check, enable member UI
UI/MemberPortal.lua              -- frames, onglets
```

Délègue aux modules : pas de logique métier lourde ici.

### 5.8 Brief

```
Brief/Core/Popup.lua
Brief/Core/Aggregator.lua        -- lit Roster, Trial, Sessions, Candidates
```

### 5.9 Replies

```
Replies/Core/Templates.lua
Replies/Core/Actions.lua         -- BuildWhisper, pas d'envoi auto
```

---

## 6. Dashboard ↔ modules

### Officier (`DashboardLite` par défaut)

| Onglet (`tabId`) | Libellé | Modules |
|---|---|---|
| `triage` | Messages | Inbox, Candidates, Replies |
| `pipeline` | Candidats | Candidates, Trial, Replies |
| `campaigns` | Campagnes | Campaigns, Roster (`LineupTonight`) |
| `roster` | Effectif | Roster, Trial, Candidates |
| `overview` | Vue d'ensemble | agrégation (Lot 8) |
| `settings` | Réglages | tous + Sync |

Mode `ui.mode = nox` : `UI/Dashboard.lua` (legacy, 4 onglets + diagnostics).

### Membre (`MemberPortal`)

| Section | Module |
|---|---|
| Raid ce soir | Roster.Availability |
| Jouer ensemble | Sessions |
| Essai | Trial |
| Événements | Community |
| Annuaire | Community.Directory |

---

## 7. EventBus

| Event | Émetteur |
|---|---|
| `GUILDBEACON_INBOX_MESSAGE` | Inbox |
| `GUILDBEACON_CANDIDATE_UPDATED` | Candidates |
| `GUILDBEACON_CAMPAIGN_POSTED` | Campaigns |
| `GUILDBEACON_ROSTER_NEEDS_CHANGED` | Roster |
| `GUILDBEACON_TRIAL_UPDATED` | Trial |
| `GUILDBEACON_SESSION_POSTED` | Sessions |
| `GUILDBEACON_SESSION_INTEREST` | Sessions |
| `GUILDBEACON_GUILDSTORE_MIGRATED` | GuildStore |

Handlers : `UnsubscribeAll(self)` dans `OnDisable`.

---

## 8. TOC (ordre)

```
Core/* (dont GuildStore)
Modules/Inbox/*
Modules/Candidates/*
Modules/Replies/*
Modules/Campaigns/*
Modules/Trial/*
Modules/Roster/*
Modules/Community/*
Modules/Sessions/*
Modules/MemberPortal/*
Modules/Brief/*
Modules/Sync/*
UI/*
Init.lua
```

---

## 9. Phasage ↔ lots

| Version | Modules / jalons |
|---|---|
| 0.4–0.5 | Campaigns, Replies, Ambassador, Gardien, GuildStore |
| 0.6–0.7 | Roster, Trial, MemberPortal, Brief, Community MVP |
| 0.8–0.9 | Sessions, Community complet, synthèse, export v3 |
| **1.0.0** | Sync enabled, web statique `web/`, BRB + bench + CoPlay |
| **1.0.1** | Profil jeu (`PlayerInsight`), UX campagnes/canaux, DB v26–27 |

Détail : [lots-et-modules.md](lots-et-modules.md), [sync-khalandras.md](sync-khalandras.md).

---

## 10. Hors modules

- Loot, DPS, invite mass
- HTTP in-game
- Un module par onglet UI

---

## 11. Changelog document

| Version | Date | Changements |
|---|---|---|
| 2.2 | 2026-06-24 | État **1.0.1** : DashboardLite, Sync enabled, onglets `tabId`, phasage 1.0.x |
| 2.1 | 2026-06-29 | Module Sync, docs DA/sync |
| 2.0 | 2026-06-29 | 10 modules, GuildStore, Community, Sessions, lots 0–10 |
