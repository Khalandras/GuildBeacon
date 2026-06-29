# GuildBeacon — Lots de travail et intégration modules

Roadmap exécutable : lots, versions, modules `ModuleManager`, features retenues, dépendances.

**Version doc :** 2.0 · **Addon :** 0.3.0 → 1.0  
**Voir aussi :** `vision-et-roadmap.md`, `modules-architecture.md`

---

## 1. Carte modules (cible 1.0)

```
                         Core/
                    Bootstrap · EventBus
                    ModuleManager · ProfileManager
                    GuildStore · Branding · Widgets
                              │
    ┌─────────────────────────┼─────────────────────────┐
    │                         │                         │
    ▼                         ▼                         ▼
 INBOX ──messages──► CANDIDATES ◄──statut── REPLIES
    │                    │  ▲
    │                    │  │ ambassador, trial link
    │                    ▼  │
    │              ┌─── TRIAL ───┐
    │              └──────┬──────┘
    │                     │
    ▼                     ▼
 CAMPAIGNS ◄──needs── ROSTER ──dispo──► MEMBERPORTAL
    │    gardien            │              │
    │                       │              ├── Availability
    └──── spotlight ────────┼──────────────├── Sessions
                            │              └── Community (lecture)
                            ▼
                         BRIEF
                            │
         COMMUNITY ◄─────────┴──────────► SESSIONS
      (events, polls, merci, duo,        (M+, raid_fill,
       focus, directory)                  need_help)
                            │
                         SYNC (export v2, capsule)
```

### 1.1 Catalogue modules

| Module | Dossier | `defaultEnabled` | Rôle |
|---|---|---|---|
| **Inbox** | `Modules/Inbox/` | true | Capture MP / guilde / BNet |
| **Candidates** | `Modules/Candidates/` | true | Pipeline, store, tags, export, **Ambassador** |
| **Replies** | `Modules/Replies/` | true | Templates MP par statut |
| **Campaigns** | `Modules/Campaigns/` | false | Posts auto multi-campagnes, **Gardien** |
| **Trial** | `Modules/Trial/` | true | Essai, parrain, bienvenue |
| **Roster** | `Modules/Roster/` | true | Membres, lineup, présence, absences longues |
| **MemberPortal** | `Modules/MemberPortal/` | true | Shell `/gb membre`, permissions membre |
| **Sessions** | `Modules/Sessions/` | true | Jouer ensemble (M+, fill, besoins) |
| **Community** | `Modules/Community/` | true | Événements, sondages, merci, duo, annuaire |
| **Brief** | `Modules/Brief/` | false | Popup pré-raid officier |

**Pas un module :** `UI/Dashboard` (officiers), `Core/GuildStore` (données guilde), export Sync (extension Candidates + GuildStore).

### 1.2 Core : GuildStore

Tous les modules guilde partagés passent par `Core/GuildStore.lua` (Lot 4) :

```lua
guildStores[guildKey] = {
    candidateStore = { ... },
    campaigns = { ... },
    roster = { members = {}, lineups = {} },
    sessions = { active = {}, interests = {} },
    community = { events = {}, polls = {}, thanks = {}, focus = {} },
    meta = { updatedBy, schemaVersion },
}
```

`ProfileManager` garde `ui`, `theme`, préférences perso. Le reste vit dans **GuildStore** si multi-officier activé.

---

## 2. Lots (détail)

Chaque lot : **version**, **modules touchés**, **features**, **sortie**, **porte**.

---

### Lot 0 — Fondations publiques

| | |
|---|---|
| **Version** | 0.3.1 |
| **Modules** | `Core/Branding`, `Core/Widgets` |
| **Features** | Thèmes `default` / `nox`, footer configurable, locales neutres, CHANGELOG, privacy |
| **Sortie** | Addon présentable hors Khalandras |
| **Porte** | Prérequis |

---

### Lot 1 — Recrutement solo stable

| | |
|---|---|
| **Version** | 0.4.0 |
| **Modules** | Inbox, Candidates, **Campaigns** (refactor Beacon) |
| **Features** | Stabiliser 0.3 ; éditeur templates ; 2 campagnes (guilde + roster soir MVP) ; lineup manques temporaire dans Campaigns ; triage clic droit ; purge |
| **Sortie** | Un officier gère recrutement + annonces soir sans mélanger les messages |
| **Porte** | Alpha interne |

**Intégration :** `Beacon/` renommé ou alias → `Campaigns/`. `Register.lua` enregistre `Campaigns`. Dashboard onglet Campagnes + `beaconView` sidebar.

---

### Lot 2 — Pipeline et campagnes complètes

| | |
|---|---|
| **Version** | 0.4.5 – 0.5.0-beta |
| **Modules** | + **Replies**, Candidates (tags, stats), Campaigns (fenêtres, anti-spam/campagne, spotlight off) |
| **Features** | Templates MP + Répondre ; tags candidat ; import JSON merge ; calendrier raid ; templates conditionnels ; **Ambassadeur ami** (fiche candidat taguée) ; **Gardien du jour** (`{contact}` rotatif) |
| **Sortie** | Boucle message → décision → réponse ; campagnes structurées |
| **Porte** | Candidat **Porte A** (avec Lot 0 + 3) |

**Intégration Ambassador :** `Candidates/Core/Ambassador.lua` → `Store:AddCandidate(..., { ambassadorKey })`. UI triage badge « parrainé par X ».

**Intégration Gardien :** `Campaigns/Core/Guardian.lua` lit `guildStore.community.guardianSchedule` ou rotation simple dans config campagne.

---

### Lot 3 — Publication plateformes

| | |
|---|---|
| **Version** | 0.5.0 |
| **Modules** | UI (onboarding), Core |
| **Features** | CurseForge/Wago, screenshots default, panneau 1ère utilisation, minimap badge, issues GitHub, `/gb help`, Classic documenté ou retail-only |
| **Sortie** | Publish beta publique |
| **Porte** | **Porte A** |

---

### Lot 4 — Données guilde (fondation sociale)

| | |
|---|---|
| **Version** | 0.5.5 – 0.6.0 |
| **Modules** | **Core/GuildStore**, Candidates, Campaigns, tous futurs |
| **Features** | `guildStores[guildKey]` ; migration profil → guilde ; permissions grade ; `updatedBy` / `updatedAt` ; export guilde filtré ; backup |
| **Sortie** | Plusieurs officiers, une vérité ; base pour roster et membres |
| **Porte** | Prérequis **Porte B** |

**Critique :** Lot 5–7 bloqués en prod multi-officier sans Lot 4.

---

### Lot 5 — Roster, trial, parrain

| | |
|---|---|
| **Version** | 0.6.0 |
| **Modules** | **Roster**, **Trial**, Candidates → Roster |
| **Features** | Onglet **Roster** (core/bench/trial, heatmap) ; **LineupTonight** → `{needs}` Campaigns (plus de doublon) ; accepté → membre roster ; fiche **trial** + checklist ; **parrain** + **bienvenue** trial ; **absence longue** ; présence manuelle début |
| **Sortie** | Du candidat au raider dans un seul outil |
| **Porte** | **Porte B** (noyau) |

**Intégration Trial :** module séparé, écoute `GUILDBEACON_CANDIDATE_UPDATED` ; écrit sur `person.trial` ou `guildStore.trialSessions`.

**Intégration Roster → Campaigns :** event `GUILDBEACON_ROSTER_NEEDS_CHANGED` ; Campaigns `raid_night` lit `LineupTonight:GetNeeds()`.

---

### Lot 6 — Espace membre et brief

| | |
|---|---|
| **Version** | 0.7.0 |
| **Modules** | **MemberPortal**, **Brief**, **Community** (MVP) |
| **Features** | `/gb membre` ; dispo raid ce soir ; **Brief** pré-raid (trials + lineup + absents) ; **Annuaire** qui contacter ; **Focus semaine** (3 puces) ; onboarding bienvenue membre |
| **Sortie** | Membres hors officiers ont une raison d’installer l’addon |
| **Porte** | Porte B+ |

**Intégration MemberPortal :** module léger : détecte grade, ouvre `UI/MemberPortal.lua`, délègue à Roster.Availability, Community (lecture).

**Intégration Brief :** module `Brief` subscribe Roster, Trial, Candidates, Campaigns ; popup avant `raidCalendar` match.

---

### Lot 7 — Jouer ensemble et cohésion

| | |
|---|---|
| **Version** | 0.7.5 – 0.8.0 |
| **Modules** | **Sessions**, **Community** (complet) |
| **Features** | **Sessions M+** multi-perso, multi-bracket, intérêts ; `raid_fill`, `need_help` ; **Merci** guilde ; **Duo surprise** hebdo ; **Événements** RSVP ; **Sondage** rapide ; whisper templates Sessions |
| **Sortie** | Cohésion hors raid sans Discord obligatoire |
| **Porte** | Différenciation CurseForge |

**Intégration Sessions :** store `guildStore.sessions` ; MemberPortal onglet Jouer ensemble ; widget Brief « N sessions actives ».

**Intégration Duo :** `Community/Core/Pairing.lua` lit historique Sessions, poste suggestion aux deux membres.

---

### Lot 8 — Synthèse GM et maturité officier

| | |
|---|---|
| **Version** | 0.8.5 – 0.9.0 |
| **Modules** | Dashboard (onglet ou vue **Synthèse**), Roster (attendance), Sync |
| **Features** | **Synthèse GM** (8 KPI + liens) ; attendance + streak ; **Capsule de tier** (export souvenir) ; handoff pack ; métriques turnover ; mode **guilde calme** ; son MP opt-in |
| **Sortie** | GM voit la santé guilde en 30 s |
| **Porte** | **Porte C** (partiel) |

**Intégration Synthèse :** pas de module ; `Dashboard:RenderOverview()` agrège APIs publiques des modules.

---

### Lot 9 — Sync et écosystème

| | |
|---|---|
| **Version** | 0.9.0 – 1.0.0 |
| **Modules** | Sync (extension export), Campaigns (promo opt-in) |
| **Features** | Export schéma v2 ; import merge ; khalandras.eu opt-in ; roadmap publique ; tests Classic si déclaré |
| **Sortie** | Produit mature option cloud |
| **Porte** | **Porte C** |

---

### Lot 10 — Horizon (post-1.0)

Features créatives **non engagées** pour 1.0 :

| Feature | Module cible | Raison attente |
|---|---|---|
| Roulette bench transparente | Roster | Politique guilde, option |
| BRB raid | Roster | Nice raid |
| Shadow officier | Dashboard | Succession |
| Intent loot tier | Roster | Sensible loot |
| Voix du bench anonyme | Community | Modération |
| Carte coéquipiers habituels | Sessions + Community | Analytics sociale |

---

## 3. Features retenues par lot (récap)

| Feature | Lot | Module |
|---|---|---|
| Thèmes public / Nox | 0 | Core |
| Campagnes multi-types | 1–2 | Campaigns |
| Templates MP / Répondre | 2 | Replies |
| Tags, import, stats | 2 | Candidates |
| Ambassadeur ami | 2 | Candidates |
| Gardien du jour | 2 | Campaigns |
| GuildStore multi-officier | 4 | Core |
| Roster + lineup | 5 | Roster |
| Trial + parrain + bienvenue | 5 | Trial |
| Absence longue | 5 | Roster |
| `/gb membre` | 6 | MemberPortal |
| Brief pré-raid | 6 | Brief |
| Annuaire + Focus semaine | 6 | Community |
| Sessions M+ | 7 | Sessions |
| Merci, Duo, Events, Sondages | 7 | Community |
| Synthèse GM, Capsule tier | 8 | Dashboard + Sync |
| Sync web opt-in | 9 | Sync |

---

## 4. Dashboard et UI

### 4.1 Officier (`/gb`)

| Onglet | Modules |
|---|---|
| À traiter | Inbox, Candidates, Replies |
| Pipeline | Candidates, Trial, Replies |
| Roster | Roster, Trial, Candidates |
| Campagnes | Campaigns, Roster |
| Réglages | Tous + Core |
| **Synthèse** (Lot 8) | Agrégation |

### 4.2 Membre (`/gb membre`)

| Section | Modules |
|---|---|
| Raid ce soir | Roster.Availability |
| Jouer ensemble | Sessions |
| Recrutement / candidater | Campaigns (lecture), Inbox (how-to) |
| Mon essai | Trial |
| Événements / sondages | Community |
| Annuaire | Community.Directory |

### 4.3 Commandes slash

| Commande | Module |
|---|---|
| `/gb` | Dashboard ou MemberPortal selon grade |
| `/gb membre` | MemberPortal |
| `/gb export` | Candidates + GuildStore |
| `/gb beacon` | alias Campaigns |
| `/gb status` | ModuleManager |

---

## 5. TOC cible (ordre de chargement)

```
Config.lua
Locales/*.lua
Core/Init.lua … GuildStore.lua … ModuleManager.lua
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
UI/Widgets … Dashboard.lua … MemberPortal.lua
Init.lua
```

Chaque module : `Register.lua` → `ModuleManager:Register(GetMeta())`.

---

## 6. Events EventBus (complet)

| Event | Émetteur |
|---|---|
| `GUILDBEACON_INBOX_MESSAGE` | Inbox |
| `GUILDBEACON_CANDIDATE_UPDATED` | Candidates |
| `GUILDBEACON_CAMPAIGN_POSTED` | Campaigns |
| `GUILDBEACON_ROSTER_NEEDS_CHANGED` | Roster |
| `GUILDBEACON_TRIAL_UPDATED` | Trial |
| `GUILDBEACON_SESSION_POSTED` | Sessions |
| `GUILDBEACON_SESSION_INTEREST` | Sessions |
| `GUILDBEACON_COMMUNITY_EVENT` | Community |
| `GUILDBEACON_GUILDSTORE_MIGRATED` | GuildStore |

---

## 7. Enchaînement et portes

```
Lot 0 ── Lot 1 ── Lot 2 ── Lot 3 ══════════════► PORTE A
                              │
Lot 4 ── Lot 5 ── Lot 6 ── Lot 7 ── Lot 8 ═════► PORTE B / C
                                              │
Lot 9 ─────────────────────────────────────────► PORTE C
Lot 10 ───────────────────────────────────────► post-1.0
```

**Publish CurseForge :** Lot 0 + 1 + 2 + 3 (documenter : roster/sessions en roadmap).

**Ne pas bloquer** la publication sur Lot 4–7.

---

## 8. Versions ↔ lots

| Version | Lots |
|---|---|
| 0.3.x | actuel |
| 0.4.0 | 0, 1 |
| 0.5.0 | 2, 3 (Porte A) |
| 0.6.0 | 4, 5 |
| 0.7.0 | 6 |
| 0.8.0 | 7 |
| 0.9.0 | 8 |
| 1.0.0 | 9 |

---

## 9. Changelog document

| Version | Date | Changements |
|---|---|---|
| 2.0 | 2026-06-29 | Lots refaits : 10 lots, 10 modules, GuildStore, features sociales |
