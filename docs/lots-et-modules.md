# GuildBeacon — Lots de travail et intégration modules

Roadmap exécutable : lots, versions, modules `ModuleManager`, features retenues, dépendances.

**Version doc :** 2.2 · **Addon :** **1.0.1** (DB **v27**)  
**Voir aussi :** `vision-et-roadmap.md`, `modules-architecture.md`, `da-in-game.md`, `sync-khalandras.md`

---

## 1. Carte modules (cible 1.0)

```
                         Core/
                    Bootstrap · EventBus
                    ModuleManager · ProfileManager
                    GuildStore · Branding · NoxWidgets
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
                         SYNC (export v3, merge, capsule)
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
| **Sync** | `Modules/Sync/` | **true** | Export schéma **v3**, merge import, meta khalandras.eu, rappel export (pas d’HTTP in-game) |

**Pas un module :** `UI/DashboardLite.lua` (officiers, **UI par défaut**), `UI/Dashboard.lua` (mode Nox / legacy), `Core/GuildStore` (données guilde).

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

## 2. Fils transversaux

Chaque lot livre du **code** et passe la **gate DA** (`da-in-game.md` §2). La **sync site** avance par paliers (`sync-khalandras.md` §4).

| Fil | Doc | Rôle |
|---|---|---|
| **DA in-game** | `da-in-game.md` | Tokens, thèmes, screenshots, resize, combat, maquette |
| **Sync khalandras.eu** | `sync-khalandras.md` | Export JSON, import site, dashboard web, Discord |

```
Lots 0–8 : feature + gate DA (screenshot lot)
Lots 2–8 : schéma export enrichi (côté addon)
Lots 3–9 : livrables site (pages, app, bot)
Lot 9    : module Sync + app web complète
```

---

## 3. Lots (détail)

Chaque lot : **version**, **modules**, **features**, **DA**, **sync site**, **sortie**, **porte**.

---

### Lot 0 — Fondations publiques

| | |
|---|---|
| **Version** | 0.3.1 |
| **Modules** | `Core/Branding`, `Core/NoxWidgets.lua` |
| **Features** | Thèmes `default` / `nox`, footer configurable, locales neutres, CHANGELOG, privacy |
| **DA** | Registre thèmes ; footer neutre public ; gate D1–D10 ; screenshot chrome default + nox |
| **Sync site** | Variables CSS `/guildbeacon` alignées `art-direction.md` §6 (si page live) |
| **Sortie** | Addon présentable hors Khalandras |
| **Porte** | Prérequis |

---

### Lot 1 — Recrutement solo stable

| | |
|---|---|
| **Version** | 0.4.0 |
| **Modules** | Inbox, Candidates, **Campaigns** (refactor Beacon) |
| **Features** | Stabiliser 0.3 ; éditeur templates ; 2 campagnes (guilde + roster soir MVP) ; lineup manques temporaire dans Campaigns ; triage clic droit ; purge |
| **DA** | Onglet Campagnes : sidebar 32 %, wine 3px, bande statut ; `layoutVersion` 12 ; maquette + canvas à jour |
| **Sync site** | — |
| **Sortie** | Un officier gère recrutement + annonces soir sans mélanger les messages |
| **Porte** | Alpha interne |

**Intégration :** module `Campaigns/` (alias `GB.Modules.Beacon`). UI : onglet Campagnes dans `DashboardLite` (sidebar + éditeur sectionné).

**État 1.0.1 :** livré — guilde, `raid_night`, `spotlight` ; fenêtres horaires ; canaux `/1–/5` ; simulation / live ; gardien `{contact}`.

---

### Lot 2 — Pipeline et campagnes complètes

| | |
|---|---|
| **Version** | 0.4.5 – 0.5.0-beta |
| **Modules** | + **Replies**, Candidates (tags, stats), Campaigns (fenêtres, anti-spam/campagne, spotlight off) |
| **Features** | Templates MP + Répondre ; tags candidat ; import JSON merge ; calendrier raid ; templates conditionnels ; **Ambassadeur ami** (fiche candidat taguée) ; **Gardien du jour** (`{contact}` rotatif) |
| **DA** | Tags pills, bouton Répondre wine, badge Ambassador ; gate screenshot Triage + Pipeline |
| **Sync site** | Schéma export **v1** documenté ; page `/guildbeacon/import` MVP (coller JSON → liste candidats) |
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
| **DA** | **Screenshots officiels** thème `default` (720×600) ; onboarding inset ; hero khalandras.eu = même capture |
| **Sync site** | Page produit `/guildbeacon` + patch notes `{version}` ; lien footer optionnel |
| **Sortie** | Publish beta publique |
| **Porte** | **Porte A** |

---

### Lot 4 — Données guilde (fondation sociale)

| | |
|---|---|
| **Version** | 0.5.5 – 0.6.0 |
| **Modules** | **Core/GuildStore**, Candidates, Campaigns, tous futurs |
| **Features** | `guildStores[guildKey]` ; migration profil → guilde ; permissions grade ; `updatedBy` / `updatedAt` ; export guilde filtré ; backup |
| **DA** | Toast migration discret ; pas de refonte chrome |
| **Sync site** | Export **v1.5** : `guildKey`, `meta`, config campagnes ; auth guilde site (compte = officier, manuel) |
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
| **DA** | **5e onglet** Roster : toolbar, master-detail, heatmap sémantique ; screenshot Roster default ; canvas 5e onglet |
| **Sync site** | Export **v2** : roster + trial ; dashboard web onglets Candidats + Roster |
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
| **DA** | MemberPortal 480×400, même tokens ; Brief popup non bloquante ; screenshot membre + brief |
| **Sync site** | App `/guildbeacon/app` : vue membre read-only (dispo, focus) option |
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
| **DA** | Lignes session = `CreateListRow` ; pills bracket ; screenshot « Jouer ensemble » |
| **Sync site** | Export **v2.5** : sessions agrégées ; widget activité M+ sur app |
| **Sortie** | Cohésion hors raid sans Discord obligatoire |
| **Porte** | Différenciation CurseForge |

**Intégration Sessions :** store `guildStore.sessions` ; MemberPortal onglet Jouer ensemble ; widget Brief « N sessions actives ».

**Intégration Duo :** `Community/Core/Pairing.lua` lit historique Sessions, poste suggestion aux deux membres.

---

### Lot 8 — Synthèse GM et maturité officier

| | |
|---|---|
| **Version** | 0.8.5 – 0.9.0 |
| **Modules** | Dashboard (onglet ou vue **Synthèse**), Roster (attendance), Sync (Serializer) |
| **Features** | **Synthèse GM** (8 KPI + liens) ; attendance + streak ; **Capsule de tier** (export souvenir) ; handoff pack ; métriques turnover ; mode **guilde calme** ; son MP opt-in |
| **DA** | Tuiles Synthèse compactes or/muted ; pas de graphiques lourds ; screenshot Synthèse |
| **Sync site** | Capsule tier archivée sur site ; export v2 complet prêt pour Lot 9 |
| **Sortie** | GM voit la santé guilde en 30 s |
| **Porte** | **Porte C** (partiel) |

**Intégration Synthèse :** pas de module ; `Dashboard:RenderOverview()` agrège APIs publiques des modules.

---

### Lot 9 — Sync et écosystème

| | |
|---|---|
| **Version** | 0.9.0 – 1.0.0 |
| **Modules** | **Sync** (Schema, Serializer, Merger, KhalandrasMeta), Campaigns (promo opt-in) |
| **Features** | Export schéma **v3** snapshot ; import merge v2+ ; opt-in sync khalandras.eu ; rappel export 7j ; handoff import ; roadmap publique ; tests Classic si déclaré |
| **DA** | Bloc Réglages › Sync sobre ; pas de pub site en thème default |
| **Sync site** | App `/guildbeacon/app` complète ; import/export bidirectionnel (site ↔ JSON) ; bot Discord résumé pipeline hebdo |
| **Sortie** | Produit mature, écosystème opt-in |
| **Porte** | **Porte C** |

**Sous-lots (parallélisables) :**

| Sous-lot | Côté | Livrable |
|---|---|---|
| **9a** | Addon `Modules/Sync/` | v3 export, merge, meta, rappel |
| **9b** | Repo addon `web/` + Khalandras.eu (cible) | **`web/import.html` + `web/app.html`** (local, sans serveur) ; app hébergée + API = hors repo |
| **9c** | Discord | Webhook résumé (données site, pas addon) |

---

### Lot 10 — Horizon et extensions 1.0

Partiellement livré en **1.0.0** ; le reste reste post-1.0.

| Feature | Module | État (1.0.1) |
|---|---|---|
| Roulette bench transparente | Roster (`BenchRoulette`) | **Livré** — Réglages communauté |
| BRB raid ce soir | Roster (`Brb`) | **Livré** — portail membre + brief |
| Carte coéquipiers habituels | Sessions (`CoPlay`) | **Livré** — top paires Réglages |
| Shadow officier | Dashboard | À faire |
| Intent loot tier | Roster | À faire |
| Voix du bench anonyme | Community | À faire |

---

## 4. Features retenues par lot (récap)

| Feature | Lot | Module |
|---|---|---|
| Thèmes public / Nox | 0 | Core |
| Gate DA (screenshots, resize) | 0–9 | tous |
| Campagnes multi-types | 1–2 | Campaigns |
| Templates MP / Répondre | 2 | Replies |
| Tags, import, stats | 2 | Candidates |
| Ambassadeur ami | 2 | Candidates |
| Gardien du jour | 2 | Campaigns |
| Export v1 + import site MVP | 2 | Sync |
| Screenshots CurseForge + hero site | 3 | DA |
| GuildStore multi-officier | 4 | Core |
| Export v1.5 guildKey | 4 | Sync |
| Roster + lineup | 5 | Roster |
| Trial + parrain + bienvenue | 5 | Trial |
| Absence longue | 5 | Roster |
| Export v2 + dashboard Roster web | 5 | Sync |
| `/gb membre` | 6 | MemberPortal |
| Brief pré-raid | 6 | Brief |
| Annuaire + Focus semaine | 6 | Community |
| Sessions M+ | 7 | Sessions |
| Merci, Duo, Events, Sondages | 7 | Community |
| Export v2.5 sessions | 7 | Sync |
| Synthèse GM, Capsule tier | 8 | Dashboard + Sync |
| Module Sync + export v3 + merge | 9 | Sync |
| App web statique import/dashboard | 9b | `web/*.html` |
| BRB, roulette bench, coéquipiers | 10 | Roster + Sessions |
| Profil jeu candidat (RIO, ilvl, opti) | 1.0.1 | Candidates (`PlayerInsight`) |

---

## 5. Dashboard et UI

### 5.1 Officier (`/gb` → `DashboardLite` par défaut)

`config.ui.mode` : `lite` (défaut), `nox` (`Dashboard.lua`), ou `auto` (essaie Nox puis Lite).

| Onglet UI (`tabId`) | Libellé FR | Modules |
|---|---|---|
| `triage` | Messages | Inbox, Candidates, Replies |
| `pipeline` | Candidats | Candidates, Trial, Replies |
| `campaigns` | Campagnes | Campaigns, Roster (`LineupTonight`) |
| `roster` | Effectif | Roster, Trial, Candidates |
| `overview` | Vue d'ensemble | Agrégation (`OverviewView`, lot 8) |
| `settings` | Réglages | Tous + Core + Sync |

Fichiers : `UI/DashboardLite.lua` (principal), `UI/CampaignsView.lua`, `UI/RosterView.lua`, `UI/OverviewView.lua`.

### 5.2 Membre (`/gb membre`)

| Section | Modules |
|---|---|
| Raid ce soir | Roster.Availability |
| Jouer ensemble | Sessions |
| Recrutement / candidater | Campaigns (lecture), Inbox (how-to) |
| Mon essai | Trial |
| Événements / sondages | Community |
| Annuaire | Community.Directory |

### 5.3 Commandes slash

| Commande | Module |
|---|---|
| `/gb` | `DashboardLite` (ou Nox si `ui.mode = nox`) |
| `/gb membre` | MemberPortal |
| `/gb export` | Candidates + GuildStore |
| `/gb beacon` | alias Campaigns |
| `/gb status` | ModuleManager |

---

## 6. TOC cible (ordre de chargement)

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
Modules/Sync/*
UI/NoxWidgets.lua … DashboardLite.lua … Dashboard.lua … MemberPortal.lua
Init.lua
```

Chaque module : `Register.lua` → `ModuleManager:Register(GetMeta())`.

---

## 7. Events EventBus (complet)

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
| `GUILDBEACON_EXPORT_READY` | Sync |

---

## 8. Enchaînement et portes

```
Lot 0 ── Lot 1 ── Lot 2 ── Lot 3 ══════════════► PORTE A
         │ DA gate    │ sync v1 site MVP
                              │
Lot 4 ── Lot 5 ── Lot 6 ── Lot 7 ── Lot 8 ═════► PORTE B / C
         │ v1.5  v2 web      │ v2.5
                                              │
Lot 9 (9a addon ✓ + 9b web statique ✓ + 9c Discord / site live) ══► PORTE C
Lot 10 (partiel en 1.0.0) ─────────────────────────────► post-1.0 (reste)
```

**Publish CurseForge :** Lot 0 + 1 + 2 + 3 (documenter : roster/sessions en roadmap).

**Ne pas bloquer** la publication sur Lot 4–7.

---

## 9. Versions ↔ lots

| Version | Lots / contenu |
|---|---|
| 0.3.x – 0.7.0 | Fondations → campagnes → pipeline (historique) |
| 0.8.0 – 0.9.1 | Sessions, social, synthèse, sync v3, mémoire recrutement |
| **1.0.0** | GuildStore (4), sondages/duo (7), BRB + bench (10), web statique (9b) |
| **1.0.1** | Profil jeu (`PlayerInsight`), UX campagnes/canaux, DB v26–27 |

**Référence code :** `Config.lua` (`GB.Version`), `CHANGELOG.md`, migrations `GB.MigrateDB`.

---

## 10. Changelog document

| Version | Date | Changements |
|---|---|---|
| 2.2 | 2026-06-24 | Alignement **addon 1.0.1** : DashboardLite défaut, Sync enabled, lot 10 partiel, web `web/`, NoxWidgets |
| 2.1 | 2026-06-29 | Fils DA + sync khalandras.eu par lot ; module Sync ; docs `da-in-game.md`, `sync-khalandras.md` |
| 2.0 | 2026-06-29 | Lots refaits : 10 lots, 10 modules, GuildStore, features sociales |
