# GuildBeacon — Maquette dashboard (vision produit)

Référence UI pour l’implémentation post-0.3.0 : campagnes beacon, roster du soir, spotlight métiers, pipeline enrichi.

**Version doc :** 1.0 · **Cible addon :** 0.4.0+  
**DA :** `docs/art-direction.md` · **Vision :** `docs/vision-et-roadmap.md` §3  
**Mockup interactif :** [guildbeacon-dashboard-mockup.canvas.tsx](/C:/Users/conta/.cursor/projects/c-Program-Files-x86-World-of-Warcraft-retail-Interface-AddOns/canvases/guildbeacon-dashboard-mockup.canvas.tsx) (Cursor Canvas)  
**Code actuel :** `UI/Dashboard.lua` (4 onglets, balise monolithique à refactorer)

---

## 1. Principes layout

| Règle | Valeur |
|---|---|
| Fenêtre défaut | **720 × 600 px** (min 560×440, max 800×680) |
| Modes corps | `splitView` (liste 35 % + détail 65 %) · `beaconView` (campagnes 32 % + panneau 68 %) · `fullView` (réglages scroll) |
| Un seul mode visible | `Refresh()` bascule `SetShown` |
| Drag | Header + bande titre |
| Fermeture | × custom, Échap (`UISpecialFrames`) |
| Thème default | Accent bordeaux signal ; phosphor réservé thème `nox` |
| Footer | URL configurable ; vide par défaut (public) |

---

## 2. Chrome global (tous onglets)

```
┌─ wine 3px ─────────────────────────────────────────────────────────── [×] ┐
│ ◆ GuildBeacon · Tableau officiers                                       │
│ ─── hairline accent ─── gold rule 1px ───────────────────────────────── │
├─────────────────────────────────────────────────────────────────────────┤
│ Guilde ~48m · Roster OFF · 3 non-lus · 2 essais · simulation ON         │
├─────────────────────────────────────────────────────────────────────────┤
│ [À traiter 3] [Pipeline] [Roster] [Campagnes] [Réglages]                │
│       ▔▔▔▔ or 2px                                                         │
├─────────────────────────────────────────────────────────────────────────┤
│                                                                         │
│                         (corps = onglet actif)                          │
│                                                                         │
├─────────────────────────────────────────────────────────────────────────┤
│ v0.4.0                                                          [?]     │
└─────────────────────────────────────────────────────────────────────────┘
```

### Bande statut (ligne sous header)

Contenu dynamique, texte `muted`, séparateurs ` · ` :

| Segment | Exemple | Source |
|---|---|---|
| Campagne guilde | `Guilde ~48m` ou `Guilde OFF` | prochain post campagne `guild` |
| Campagne roster | `Roster ~18m` · `fenêtre 18h30–20h30` ou `Roster OFF` | campagne `raid_night` |
| Inbox | `3 non-lus` | `Store:GetUnreadCount()` |
| Pipeline | `2 essais` | stats statut `trial` |
| Mode | `simulation ON` / `LIVE` | `beacon.dryRun` global |

Clic sur un segment : ouvre l’onglet concerné (campagnes pré-sélectionne la campagne).

### Onglets

| ID | Label FR | Label EN | Badge | Mode corps |
|---|---|---|---|---|
| `triage` | À traiter | Inbox | non-lus | splitView |
| `pipeline` | Pipeline | Pipeline | essais actifs (opt.) | splitView |
| `roster` | Roster | Roster | manques soir (opt.) | splitView |
| `beacon` | Campagnes | Campaigns | campagnes ON (opt.) | beaconView |
| `settings` | Réglages | Settings | — | fullView scroll |

Renommage : **Balise** → **Campagnes** (reflète le modèle multi-campagnes).

### Footer

- Gauche : version (`v0.4.0`)
- Droite : lien optionnel (`{addon_url}`) ou bouton `?` → aide / première utilisation
- Plus de lien Khalandras imposé (thème public)

---

## 3. Onglet « À traiter » (triage)

Master–detail inchangé dans la structure, actions enrichies.

```
┌─ liste 35% ─────────────┬─ détail 65% ─────────────────────────────────┐
│ [Tout lire]  Filtre v   │  Joueur-Royaume                              │
│                         │  ● nouveau · il y a 12 min · M+ 2845           │
│ ◆ MP  Candidat-Rkt       │  ─────────────────────────────────────────── │
│   « cherche guilde heal»│  Messages                                   │
│ ◆ GU  Membre-Guild       │  ┌ inset ─────────────────────────────────┐  │
│   « je suis dispo soir»  │  │ W  il y a 12 min                       │  │
│   GU  Autre-Rkt          │  │ cherche guilde pour raid, heal rsh     │  │
│   « candidature dps»     │  └────────────────────────────────────────┘  │
│                         │  Tags  [heal] [soir] [+ tag]                   │
│                         │  Notes officier                                │
│                         │  ┌──────────────────────────────────────────┐  │
│                         │  │ Essai prévu mardi, bonne attitude        │  │
│                         │  └──────────────────────────────────────────┘  │
│                         │  Chronologie (3)                               │
│                         │  · statut new -> contacted · il y a 2 h      │
│                         │  ─────────────────────────────────────────── │
│                         │  [Répondre] [Pipeline] [Contacté] [Essai]    │
│                         │  [Rejeter]  [Archiver]                       │
└─────────────────────────┴────────────────────────────────────────────────┘
```

| Élément | Comportement |
|---|---|
| Losange `◆` (texture) | Non-lu ; disparaît au clic / marquer lu |
| Icône canal | `W` whisper · `GU` guilde · `BN` Battle.net |
| Filtre | Non-lus · Canal · Aujourd’hui |
| **Répondre** | Ouvre whisper pré-rempli (template statut `new`) |
| **Pipeline** | Passe statut + bascule onglet pipeline sur la fiche |
| Clic droit ligne | Marquer lu · Archiver · Ouvrir pipeline · Copier nom |

Barre triage (sous onglets, au-dessus liste) : `[Tout lire]` · filtre déroulant · compteur.

---

## 4. Onglet « Pipeline »

Toolbar + master–detail.

```
┌─ toolbar ───────────────────────────────────────────────────────────────┐
│ [Rechercher...]  Statut v  [Tous][Essais][Nouveaux]  Tri: Recent v     │
│ Assigné: [Moi v] [Tous]                                                  │
└─────────────────────────────────────────────────────────────────────────┘
┌─ liste ─────────────────┬─ détail ──────────────────────────────────────┐
│ Heal-Royaume      essai │  Heal-Royaume                                 │
│ · trial · M+ 2845       │  ● essai · assigné Khalandras · 3 msgs        │
│ Dps2-Royaume      nouveau│  ─────────────────────────────────────────── │
│ Melee-Rkt         contacté│  Fiche essai (si statut trial)              │
│ ...                     │  ┌ inset ─────────────────────────────────┐  │
│                         │  │ Début: 24/06 · Objectif: 3 raids       │  │
│                         │  │ [x] Raid 1  [ ] Raid 2  [ ] Raid 3     │  │
│                         │  └────────────────────────────────────────┘  │
│                         │  Tags · Notes · Messages · Chronologie       │
│                         │  [Répondre] [Accepté] [Rejeté] [RIO]         │
└─────────────────────────┴────────────────────────────────────────────────┘
```

| Élément | Vision |
|---|---|
| Filtre **Essais** | `status == trial` |
| **Assigné** | Filtre `assignedTo` (Lot 4 store guilde) |
| Encart **Fiche essai** | Visible si `trial` ; checklist raids (Lot 5) |
| Bouton **RIO** | Refresh enrichissement manuel |

---

## 5. Onglet « Roster » (cible 0.5+)

Module **Roster** : membres stables + lineup du soir. Alimente `{needs}` des Campagnes (plus de saisie dupliquée).

```
┌─ toolbar ───────────────────────────────────────────────────────────────┐
│ [Core] [Bench] [Trial]  │  Vue: [Liste] [Ce soir] [Couverture]        │
└─────────────────────────────────────────────────────────────────────────┘
┌─ liste 35% ─────────────┬─ détail 65% ─────────────────────────────────┐
│ CORE                     │  HealMain-KhazModan · heal · core           │
│ · HealMain         heal  │  Dispo ce soir : oui (déclarée)             │
│ · TankOne          tank  │  Présence : 4/5 derniers raids               │
│ BENCH                    │  ─────────────────────────────────────────── │
│ · DpsBench          dps  │  CE SOIR · 20h30                            │
│ [+ Depuis candidat]      │  Confirmés 18/20 · manque heal, range       │
│                          │  [Éditer lineup] [Annoncer manques]         │
└──────────────────────────┴────────────────────────────────────────────────┘
```

| Élément | Détail |
|---|---|
| **+ Depuis candidat** | Candidat `accepted` → création fiche roster |
| **Ce soir** | LineupTonight : confirmés + manques par rôle |
| **Annoncer manques** | Ouvre Campagnes avec `raid_night` prérempli |
| **Couverture** | Heatmap tank/heal/melee/range (core+bench) |

**Panneau membre** (`/gb membre`, hors dashboard officier) : calendrier raid, déclarer dispo/absent, fill volontaire, lecture essai. Voir [roster-et-membres.md](roster-et-membres.md).

---

## 6. Onglet « Campagnes » (ex-Balise)

Nouveau mode `beaconView` : sidebar campagnes + panneau contextuel.

### 5.1 Vue d’ensemble (défaut)

```
┌─ sidebar 32% ───────────┬─ panneau 68% ────────────────────────────────┐
│ CAMPAGNES               │  Vue d'ensemble                               │
│                         │  Mode: simulation ON  [ ] Passer en LIVE      │
│ [ON]  Guilde            │  [ ] Je confirme les posts canal guilde       │
│       ~48 min · 2/8 jr  │  ─────────────────────────────────────────── │
│                         │  Prochains posts                              │
│ [OFF] Roster ce soir    │  · Guilde      ~48 min  [guilde]              │
│       Activer ce soir   │  · Roster      --        (inactif)            │
│                         │  · Spotlight   lun.      [guilde]              │
│ [OFF] Spotlight         │  ─────────────────────────────────────────── │
│       hebdo             │  Aperçu prochain (Guilde)                     │
│                         │  ┌ inset ─────────────────────────────────┐  │
│ [OFF] Mention addon     │  │ [MaGuilde] On recrute pour Ny'alotha.  │  │
│       mensuel           │  │ MP Khalandras : spec, dispo.           │  │
│                         │  └────────────────────────────────────────┘  │
│ ─────────────────       │  [Poster maintenant v]  [Aperçu tout]         │
│ + Nouvelle campagne     │  ─────────────────────────────────────────── │
│   (horizon)             │  Posts récents (toutes campagnes)             │
│                         │  · il y a 1 h · LIVE · guilde · « On recrute…»│
└─────────────────────────┴────────────────────────────────────────────────┘
```

### 5.2 Détail campagne « Guilde »

```
┌─ sidebar ───────────────┬─ panneau ────────────────────────────────────┐
│ [ON]  Guilde      <<<   │  Campagne · Guilde                           │
│ [OFF] Roster            │  ─────────────────────────────────────────── │
│ ...                     │  [x] Active   Type: guild                     │
│                         │  Intervalle [60] min  Jitter [5] min          │
│                         │  Max posts / jour [8]                         │
│                         │  Canaux [x] Guilde  [ ] Say  [ ] Yell         │
│                         │  Fenêtre: [x] 24h/24  ou  jours/heures...     │
│                         │  ─────────────────────────────────────────── │
│                         │  Templates (rotation)                         │
│                         │  ┌ 1. Recrutement général          [Edit] ┐ │
│                         │  │ [{guild}] On recrute ! MP {contact}...   │ │
│                         │  └─────────────────────────────────────────┘ │
│                         │  ┌ 2. Recrutement raid             [Edit] ┐ │
│                         │  │ [{guild}] Raid {raid_name}...           │ │
│                         │  └─────────────────────────────────────────┘ │
│                         │  [+ Template]                                 │
│                         │  Placeholders: {guild} {contact} {raid_name}  │
└─────────────────────────┴────────────────────────────────────────────────┘
```

### 5.3 Détail campagne « Roster ce soir »

```
┌─ sidebar ───────────────┬─ panneau ────────────────────────────────────┐
│ [ON]  Guilde            │  Campagne · Roster ce soir                   │
│ [ON]  Roster      <<<   │  ─────────────────────────────────────────── │
│ ...                     │  [x] Active ce soir   Heure raid [20:30]     │
│                         │  Fenêtre pré-raid: de [18:30] à [20:30]       │
│                         │  Intervalle [20] min · Max [6] posts / jour   │
│                         │  ─────────────────────────────────────────── │
│                         │  ROSTER DU SOIR                               │
│                         │  Cible: 2T / 4H / 10 DPS (depuis calendrier)  │
│                         │  Manques:                                     │
│                         │  [ ] Tank   [x] Heal   [ ] Mêlée   [x] Range  │
│                         │  → {needs} = « heal, chasseur distance »       │
│                         │  ─────────────────────────────────────────── │
│                         │  Template actif (si manques > 0)              │
│                         │  ┌ inset ─────────────────────────────────┐  │
│                         │  │ [{guild}] Ce soir {raid_time}: besoin   │  │
│                         │  │ {needs_short}. MP {contact}.            │  │
│                         │  └────────────────────────────────────────┘  │
│                         │  Si roster complet: silence ou 1× « complet » │
└─────────────────────────┴────────────────────────────────────────────────┘
```

### 5.4 Détail campagne « Spotlight »

```
│  Campagne · Spotlight métiers                                              │
│  [ ] Active   1 post / semaine · canal guilde                              │
│  ─────────────────────────────────────────────────────────────────────── │
│  Rotation features (cocher celles à inclure):                              │
│  [x] Inbox    [x] Trial    [ ] Roster    [ ] Export                        │
│  Prochain: « MP un officier avec spec et dispos » (feature inbox)          │
│  [Prévisualiser]                                                           │
│  Note: suspendue automatiquement si Roster ce soir actif                    │
```

### 5.5 Éditeur template (panneau modal ou remplace détail)

```
┌─ Éditer template ─────────────────────────────────────────────── [×] ─┐
│ Nom: [Recrutement général]                                            │
│ Corps:                                                                │
│ ┌─────────────────────────────────────────────────────────────────┐   │
│ │ [{guild}] Guilde FR recrute. MP {contact} : spec, dispo.       │   │
│ └─────────────────────────────────────────────────────────────────┘   │
│ Insérer: [guild] [contact] [raid_time] [needs] [addon_name]           │
│ Aperçu live:                                                          │
│ [MaGuilde] Guilde FR recrute. MP Khalandras : spec, dispo.            │
│ Conditions (optionnel):                                               │
│ [ ] Poster seulement si rôle heal manquant                            │
│ [Annuler]                                    [Enregistrer]            │
└───────────────────────────────────────────────────────────────────────┘
```

---

## 7. Onglet « Réglages »

Scroll vertical, sections repliables.

```
┌─ scroll ────────────────────────────────────────────────────────────────┐
│ ▼ INBOX                                                                 │
│   [x] Capturer MP    [x] Capturer chat guilde    Mots-clés [edit]      │
│   Rétention max [300] messages                                          │
│ ─────────────────────────────────────────────────────────────────────── │
│ ▼ CANDIDATS                                                             │
│   [x] Enrichissement Raider.IO    [x] Auto à la réception               │
│   Statuts par défaut · Tags suggérés                                    │
│ ─────────────────────────────────────────────────────────────────────── │
│ ▼ CAMPAGNES (global)                                                    │
│   [x] Officiers uniquement    Grade min [1]                              │
│   [x] Pause en instance    [x] Pause en combat                          │
│   Anti-spam global min [300] s                                          │
│   Calendrier raid: Mar 20h30 · Jeu 20h30  [Modifier]                    │
│ ─────────────────────────────────────────────────────────────────────── │
│ ▼ RÉPONSES MP (templates statut)                                        │
│   new · contacted · trial · accepted  [Éditer chaque]                   │
│ ─────────────────────────────────────────────────────────────────────── │
│ ▼ APPARENCE                                                             │
│   Thème [Default v] [Nox]    Échelle [100%]                             │
│   Footer lien [                    ]  (vide = aucun)                  │
│   [x] Autoriser mention addon dans campagnes promo                      │
│ ─────────────────────────────────────────────────────────────────────── │
│ ▼ DONNÉES                                                               │
│   [Exporter JSON]  [Importer JSON]  [Purger archivés]                    │
│ ─────────────────────────────────────────────────────────────────────── │
│ ▼ DIAGNOSTICS                                      [Replier ^]          │
│   Simulation inbox · Dry beacon tick · Tag [GB_TEST]                    │
│   [Reset UI]                                                            │
└─────────────────────────────────────────────────────────────────────────┘
```

Les réglages **par campagne** restent dans l’onglet Campagnes. Cette vue = defaults globaux + inbox + candidats + apparence.

---

## 8. États et feedback

| État | Traitement visuel |
|---|---|
| simulation ON | Texte `info` dans statut + bandeau discret campagnes |
| LIVE sans confirm | Texte `error` · boutons poster désactivés · lien réglages |
| Campagne active | Pastille `success` dans sidebar |
| Roster urgent (manques + fenêtre) | Segment statut `warning` · badge onglet Campagnes |
| Nouveau MP | Badge onglet À traiter + losange liste |
| Trial actif | Badge pipeline optionnel |

Popup confirmation LIVE (existant, conservé) :

```
Poster ce message sur le canal guilde ?
[Message tronqué…]
[Annuler]  [Confirmer]
```

---

## 9. Responsive (redimensionnement)

| Largeur | Adaptation |
|---|---|
| ≥ 680 | Layout nominal 35/65 ou 32/68 |
| 560–679 | Liste 40 %, police corps inchangée, toolbar pipeline wrap |
| min 560 | Masquer sous-titres liste, truncate 40 car. |

Hauteur < 480 : masquer chronologie détail, garder messages + actions.

---

## 10. Mapping modules ↔ UI

La maquette est organisée par **onglets dashboard**, pas par dossier `Modules/`. Voir [modules-architecture.md](modules-architecture.md) pour le découpage complet.

### 9.1 Modules existants (code 0.3.0)

| Module | Dossier | Rôle | Dans la maquette | Onglet / zone |
|---|---|---|---|---|
| **Inbox** | `Modules/Inbox/` | Capture MP, BNet, chat guilde | Oui | À traiter (liste + détail messages) |
| **Candidates** | `Modules/Candidates/` | Store, statuts, notes, timeline, export | Oui | À traiter + Pipeline |
| **Beacon** | `Modules/Beacon/` | Scheduler, templates, anti-spam, post auto | Partiel | Campagnes (aujourd’hui = 1 balise monolithique ; maquette = multi-campagnes) |

**Sous-composants couverts implicitement :**

| Composant | Fichier | Maquette |
|---|---|---|
| `WhisperCapture` | Inbox | Canal `W` sur lignes triage |
| `GuildCapture` | Inbox | Canal `GU` + mots-clés (Réglages) |
| `Store` | Candidates | Liste, détail, statuts, notes, chronologie |
| `Enrichment` | Candidates | M+ / raid dans méta détail ; bouton RIO (Pipeline) |
| `Scheduler` | Beacon | Bande statut « Guilde ~48m », prochains posts |
| `Templates` | Beacon | Éditeur templates, aperçu, placeholders |
| `AntiSpam` | Beacon | Cooldown / max posts (Réglages + campagnes) |

### 9.2 Surfaces maquette sans module dédié (à créer ou extension)

| Surface UI | Module cible (vision) | Lot | Dans Canvas |
|---|---|---|---|
| Campagnes `guild` / `raid_night` / `spotlight` / `promo` | `Modules/Campaigns/` | 1–2 | Oui (sidebar 4 entrées) |
| Module **Roster** (core/bench, lineup, couverture) | `Modules/Roster/` | 0.5+ | Oui (§5, Canvas à jour) |
| Panneau **membre** | `Modules/MemberPortal/` | 0.6+ | Doc roster-et-membres |
| Templates MP (Répondre) | `Modules/Templates/` ou `Inbox/Replies.lua` | 2 | Oui (bouton Répondre) |
| Tags candidat | Extension `Candidates/Store` | 2 | Oui |
| Fiche essai (checklist raids) | Extension `Candidates/` ou `Modules/Trial/` | 5 | Oui |
| Officier assigné | Extension `Store` + store guilde | 2–4 | Oui (filtre Pipeline) |
| Thèmes Default / Nox | `Core/Branding.lua` | 0 | Oui (toggle Canvas) |
| Brief pré-raid | `Modules/Brief/` (horizon) | 6 | Non |
| Sync web / export enrichi | Hors client | 7 | Non (export dans Réglages seulement) |

### 9.3 Core (pas d’onglet, transversal)

| Core | Maquette |
|---|---|
| `Bootstrap`, `EventBus`, `ModuleManager` | — (invisible) |
| `ProfileManager` / `GuildBeaconDB` | Réglages · Données · profils |
| `Widgets`, `Branding` | Tout le chrome visuel |
| `TestHarness` | Réglages › Diagnostics |
| `Logger` | — |

### 9.4 Synthèse

| Statut | Modules / surfaces |
|---|---|
| **Inclus et codés** | Inbox, Candidates, Beacon (version simple) |
| **Inclus en maquette, pas encore codés** | Campaigns, Roster (onglet §5), MemberPortal, templates MP, tags, essai |
| **Vision, hors maquette dashboard** | Brief, sync khalandras.eu |
| **Canvas** | 4 onglets (Roster doc §5, pas encore dans Canvas) |

---

## 11. Mapping implémentation

| Maquette | Fichier / module | Priorité |
|---|---|---|
| Onglet **Roster** + MemberStore | `Modules/Roster/`, `Dashboard.lua` | Lot 0.5 |
| LineupTonight → Campaigns `{needs}` | `Roster/LineupTonight.lua` | Lot 0.5–0.6 |
| Panneau `/gb membre` | `UI/MemberPortal.lua` | Lot 0.6 |
| Chrome + statut multi-campagnes | `Dashboard.lua` | Lot 2 |
| Renommer onglet Balise → Campagnes | Locales + `TAB_IDS` | Lot 1 |
| `beaconView` + sidebar | `Dashboard.lua` | Lot 2 |
| Fiche roster soir (MVP) | `Modules/Campaigns/` temp. puis Roster | Lot 0.4 |
| Templates éditeur | `Dashboard.lua` + `Templates.lua` | Lot 1 |
| Fiche essai pipeline | `Dashboard.lua` detail | Lot 5 |
| Tags + Répondre | `Dashboard.lua` + store | Lot 2 |
| Settings sections | `RenderSettings()` | Lot 1–2 |
| Thème default footer vide | Lot 0 |

`layoutVersion` : passer à **12** lors du refactor `beaconView`.

---

## 12. Changelog document

| Version | Date | Changements |
|---|---|---|
| 1.0 | 2026-06-29 | Maquette complète alignée vision campagnes, roster, spotlight, pipeline enrichi |
| 1.1 | 2026-06-29 | Lien mockup Canvas interactif v0.4 |
| 1.2 | 2026-06-29 | Section 10 : mapping modules ↔ UI |
| 1.3 | 2026-06-29 | Onglet Roster §5, MemberPortal, lien roster-et-membres.md |
