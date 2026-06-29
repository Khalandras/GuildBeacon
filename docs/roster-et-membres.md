# GuildBeacon — Roster et espace membres

Extension de périmètre : au-delà du recrutement, l’addon couvre la **gestion roster** (GM/RL) et un **espace membre** léger (joueurs non officiers).

**Version doc :** 1.0  
**Lié à :** `vision-et-roadmap.md`, `modules-architecture.md`, `dashboard-maquette.md`

---

## 1. Pourquoi élargir le périmètre

Le pilier **Roster** de la grille GM/RL (« qui joue quoi, bench, alts, dispos ») ne se limite pas à « annoncer un heal manquant ce soir ». Un RL gère :

- une **liste stable** de raiders (cœur + bench),
- une **composition par soir**,
- des **dispos** et **absences**,
- le lien **candidat accepté → membre roster**.

Les **membres** ont des besoins distincts des officiers : savoir quand est le raid, signaler absent, comprendre comment candidater, suivre sa période d’essai.

GuildBeacon reste une **console guilde**, pas MRT : pas d’invite mass, pas de logs combat, pas d’assigns boss. Le roster sert le **recrutement**, les **campagnes**, le **brief** et la **cohésion**, pas le pull timer.

---

## 2. Deux publics, deux surfaces

| Public | Surface | Principe |
|---|---|---|
| **Officiers** (GM, RL, recruteur) | Dashboard complet (`/gb`) | 5 onglets, écriture, notes privées |
| **Membres** guilde | Panneau membre (`/gb membre` ou onglet si officier absent) | Lecture + actions sur **soi** uniquement |

Les membres n’installent pas un second addon : même `GuildBeacon`, permissions par grade guilde (`CanEditOfficerNote` / rang min).

---

## 3. Module Roster (officiers)

### 3.1 Périmètre

```
Modules/Roster/
├── Core/
│   ├── MemberStore.lua      # roster stable (membres raid)
│   ├── LineupTonight.lua    # composition du soir (lié campagnes)
│   ├── Availability.lua     # dispos déclarées par les membres
│   ├── Attendance.lua       # présence par soir (saisie RL)
│   └── Coverage.lua         # heatmap rôles (tank/heal/melee/range)
├── Module.lua
└── Register.lua
```

### 3.2 Données : membre roster

Entité distincte du **candidat** ; lien quand `status == accepted`.

| Champ | Usage |
|---|---|
| `key` | Nom-royaume |
| `role` | tank / heal / melee / range |
| `mainSpec`, `offSpec` | Texte ou tags |
| `tier` | core / bench / trial / social |
| `alts` | Liste noms (optionnel) |
| `officerNotes` | Privé officiers |
| `joinedAt` | Date entrée roster |
| `sourceCandidateKey` | Lien pipeline |

### 3.3 Composition du soir (lineup)

Alimente la campagne `raid_night` et le Brief.

| Élément | Détail |
|---|---|
| Date / heure | Depuis calendrier guilde ou saisie |
| Slots cible | 2T / 4H / 10 DPS (config) |
| Confirmés | Choisis parmi le roster stable |
| Invités / remplaçants | Joueurs hors roster (guest) |
| **Manques** | Dérivés : slot cible − confirmés par rôle → `{needs}` |

Le **roster du soir** de la maquette actuelle devient le panneau **LineupTonight** dans ce module, pas un simple formulaire isolé dans Campaigns.

### 3.4 Présence et absences

| Action | Qui | Quand |
|---|---|---|
| Déclarer dispo / absent / incertain | Membre | Avant le raid (espace membre) |
| Marquer présent / absent / excusé | RL | Après ou pendant le raid |
| Streak absence | Officier | Flag manuel si 3 absences sans message |

Pas de scraping automatique du journal de combat : saisie humaine, rapide (cases).

### 3.5 Couverture rôles (heatmap)

Vue officier : combien de core/bench par rôle. Saisie ou dérivée du roster stable. Répond à « on est short heal à long terme » sans spreadsheet.

---

## 4. Espace membre

### 4.1 Ce qu’un membre peut faire

| Besoin membre | Feature | Priorité |
|---|---|---|
| **Quand est le prochain raid ?** | Calendrier guilde (lecture) | P1 |
| **Je suis dispo / absent ce soir** | Bouton dispo sur le soir concerné | P1 |
| **Comment candidater ?** | Bloc « Recrutement » (texte + MP contact) | P1 |
| **Où en est mon essai ?** | Si `tier == trial` : objectifs + sessions cochées (lecture) | P2 |
| **Qui compose le raid ce soir ?** | Liste confirmés (noms, pas notes officier) | P2 |
| **Il manque un rôle, je peux fill** | Option « je peux fill [rôle] » si manque | P2 |
| **Annonces guilde** | Dernier message campagne guilde (lecture, option) | P3 |

### 4.2 Ce qu’un membre ne voit pas

- Notes officier sur candidats ou membres
- Pipeline complet, stats turnover
- Édition campagnes, templates, diagnostics
- Notes privées sur autres joueurs

### 4.3 UI membre

Panneau compact (480×400), même DA :

```
┌─ GuildBeacon · Ma guilde ───────────────────────────── [×] ┐
│ Prochain raid : Mardi 20h30                                │
│ ─────────────────────────────────────────────────────────── │
│ Ce soir                                                    │
│   ( ) Dispo   ( ) Absent   ( ) Incertain                  │
│   [ ] Je peux fill heal si besoin                          │
│ ─────────────────────────────────────────────────────────── │
│ Recrutement : MP {contact} avec spec et dispos.            │
│ ─────────────────────────────────────────────────────────── │
│ Mon essai : 1/3 raids validés · objectif M+15            │
└────────────────────────────────────────────────────────────┘
```

Commande : `/gb membre` ou `/gb` si non-officier (détection grade).

---

## 5. Autres besoins membres (banque)

| Domaine | Besoin | Traitement GuildBeacon |
|---|---|---|
| **Info** | Horaires raid, jour farm/prog | Calendrier guilde (config officiers, lecture membres) |
| **Social** | Savoir qui raid avec moi ce soir | Lineup confirmés (lecture) |
| **Carrière guilde** | Passer de trial à membre | Notification in-game discrète quand RL change `tier` |
| **Candidature** | Postuler sans MP perdu | Mots-clés guilde + inbox (déjà Inbox) |
| **Alts** | Signaler un alt pour le bench | Champ `alts` sur fiche membre (officier ou self-service P3) |
| **Social / jouer ensemble** | Poster dispo M+, voir qui est chaud | Sessions (Lot 0.7) |

Voir [play-together-sessions.md](play-together-sessions.md).

---

## 6. Besoins GM/RL complémentaires (liés au roster)

| Besoin | Module | Note |
|---|---|---|
| Candidat accepté → ajout roster | Candidates + Roster | Action « Accepter et ajouter au roster » |
| Bench management | Roster | `tier = bench`, drag vers core |
| Qui fill ce soir | LineupTonight + dispos membres | Liste triée : volontaires fill |
| Préparer annonce manques | Campaigns | `{needs}` depuis LineupTonight |
| Brief pré-raid | Brief | Trials + lineup + absents récurrents |
| Turnover roster | Candidates stats + Roster | Entrées/sorties par mois |
| Handoff GM | Export | Roster + campagnes + pipeline |

---

## 7. Dashboard officiers : 5e onglet

| Onglet | Contenu roster |
|---|---|
| **Roster** (nouveau) | Liste core/bench/trial · fiche membre · heatmap rôles |
| Sous-vue **Ce soir** | Lineup + manques + lien « lancer campagne roster » |
| **Campagnes** | Consomme `{needs}` depuis Roster (plus de saisie dupliquée) |
| **Brief** | Lit Lineup + Attendance + Trial |

Maquette ASCII courte :

```
[À traiter] [Pipeline] [Roster] [Campagnes] [Réglages]

┌─ liste membres ────┬─ fiche / ce soir ─────────────────────┐
│ Core               │  HealMain · heal · core               │
│ · HealMain    heal │  Dispo ce soir : oui (auto)           │
│ · TankOne     tank │  Présence 4/5 derniers raids          │
│ Bench              │  ───────────────────────────────────  │
│ · DpsBench    dps  │  CE SOIR 20h30                        │
│ [+ Depuis candidat]│  Confirmés 18/20 · manque: heal, range │
│                    │  [Éditer lineup] [Annoncer manques]   │
└────────────────────┴───────────────────────────────────────┘
```

---

## 8. Flux de données

```
Candidat (accepted) ──► Membre roster
                              │
         Dispos membres ◄──────┼──────► LineupTonight
                              │              │
                              │              ▼
                         Attendance    Campaigns (raid_night)
                              │              │
                              └──────► Brief (pré-raid)
```

Store guilde (Lot 4) : `rosterMembers`, `lineups`, `availability`, `attendance` partagés entre officiers.

---

## 9. Phasage

| Lot | Roster / membres |
|---|---|
| **0.4** | LineupTonight minimal (manques manuels) dans Campaigns ; pas encore module Roster |
| **0.5** | Module **Roster** : MemberStore, accepté → membre, heatmap simple |
| **0.6** | Lineup lié roster + **Availability** membres + panneau `/gb membre` |
| **0.7** | **Attendance**, streak, Brief intégré |
| **0.8+** | Fill volontaire, absences longues, alts self-service |

---

## 10. Hors périmètre (inchangé)

- Invite automatique, conversion raid/party en masse
- Assigns tactiques, notes boss, cooldowns
- DPS / HPS meters, WCL embed obligatoire
- Calendrier M+ complet type RaiderIO guild

---

## 11. Positionnement produit mis à jour

**Avant :** console recrutement.  
**Après :** console **guilde** pour officiers (recrutement + roster + annonces) et **vitrine opérationnelle** pour les membres (raid, dispos, essai, candidature).

Phrase guide : *Ce qui se passe entre « candidat » et « raider qui revient chaque mardi », dans un seul addon.*

---

## 12. Changelog document

| Version | Date | Changements |
|---|---|---|
| 1.0 | 2026-06-29 | Module Roster, espace membre, 5e onglet, phasage |
