# GuildBeacon — Architecture modules

Découpage `ModuleManager`, GuildStore, intégration dashboard et membres.

**Version doc :** 2.0 · **Référence lots :** [lots-et-modules.md](lots-et-modules.md)

---

## 1. Principes

| Règle | Détail |
|---|---|
| Module | Cycle de vie `OnInitialize` / `OnEnable` / `OnDisable` / `OnProfileChanged` |
| Dashboard | UI officiers (`UI/Dashboard.lua`), **pas** un module |
| MemberPortal | Module + `UI/MemberPortal.lua` pour `/gb membre` |
| GuildStore | `Core/GuildStore.lua`, données guilde partagées (Lot 4) |
| Candidates.Store | Entrée recrutement ; Inbox écrit, les autres lisent |
| Dépendances | Uniquement via **API publique** + **EventBus**, pas de require circulaire |

---

## 2. État actuel (0.3.0)

```
Modules/Inbox · Modules/Candidates · Modules/Beacon (→ Campaigns)
```

---

## 3. Carte cible (1.0)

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

Docs détaillées : [roster-et-membres.md](roster-et-membres.md), [play-together-sessions.md](play-together-sessions.md).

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

### Officier

| Onglet | Modules |
|---|---|
| À traiter | Inbox, Candidates, Replies |
| Pipeline | Candidates, Trial, Replies |
| Roster | Roster, Trial, Candidates |
| Campagnes | Campaigns, Roster |
| Réglages | tous |
| Synthèse (Lot 8) | agrégation |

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
UI/*
Init.lua
```

---

## 9. Phasage ↔ lots

| Version | Modules ajoutés |
|---|---|
| 0.4 | Campaigns, Replies (partiel) |
| 0.5 | Replies, Ambassador, Gardien, GuildStore |
| 0.6 | Roster, Trial |
| 0.7 | MemberPortal, Brief, Community MVP |
| 0.8 | Sessions, Community complet |
| 0.9–1.0 | Synthèse, Sync export v2 |

Détail : [lots-et-modules.md](lots-et-modules.md).

---

## 10. Hors modules

- Loot, DPS, invite mass
- HTTP in-game
- Un module par onglet UI

---

## 11. Changelog document

| Version | Date | Changements |
|---|---|---|
| 1.0 | 2026-06-29 | Architecture initiale |
| 1.1 | 2026-06-29 | Roster, MemberPortal |
| 2.0 | 2026-06-29 | 10 modules, GuildStore, Community, Sessions, lots 0–10 |
