# GuildBeacon — Jouer ensemble (Sessions M+ et plus)

Coordination **guilde-only** : un membre annonce une plage de dispo, ses persos possibles, les niveaux de clés visés ; les autres répondent par une **coche d’intérêt**. Objectif : jouer ensemble sans Discord obligatoire ni LFG public.

**Version doc :** 1.0  
**Retail prioritaire** (Mythic+). Classic : sessions « groupe » génériques sans clés.  
**Lié à :** `roster-et-membres.md`, `modules-architecture.md`

---

## 1. Le besoin (ton exemple, formalisé)

> « Je serai co entre 16h et 18h avec tel(s) perso(s), chaud pour des +8 et/ou des +16. Je déco mais les autres voient que je reviens et peuvent se noter dispo pour les +16 avec moi. »

Ce n’est pas un **planner M+** (composition optimale, score RIO, routing dungeon). C’est un **tableau d’intentions** social :

| Ce que c’est | Ce que ce n’est pas |
|---|---|
| Signal « je serai là » + intérêt mutuel | Premade Group Finder |
| Multi-persos, multi-niveaux de clés | Obligation de former le groupe |
| Persistant pendant la plage horaire | Bot Discord à maintenir |
| Guilde uniquement | Annonce sur le canal guilde en spam |

---

## 2. Concept : Session de jeu

Une **session** = une proposition ouverte par un membre.

```
Session
├── id, authorKey
├── windowStart, windowEnd      -- ex. aujourd’hui 16:00–18:00 (heure serveur ou locale affichée)
├── characters[]               -- 1 à N persos (main + alts)
├── activities[]               -- mplus, raid_fill, farm, social, ...
├── mplusBrackets[]            -- ex. [8, 16] ou [12] (Retail)
├── note                       -- optionnel, 80 car. max
├── status                     -- active | expired | cancelled
├── createdAt, expiresAt
└── interests[]                -- réponses des autres membres
```

### 2.1 Intérêt (réponse)

```
Interest
├── sessionId
├── memberKey                  -- qui répond
├── characters[]               -- perso(s) avec lesquels il viendrait (optionnel)
├── brackets[]                 -- sous-ensemble des brackets de la session (ex. seulement +16)
├── at
└── note                       -- optionnel court
```

**Règle :** cocher +16 sur une session [+8, +16] = « je suis chaud pour les +16 avec toi dans cette plage », pas engagement ferme.

---

## 3. Parcours membre

### 3.1 Poster une session

```
┌─ Nouvelle session ─────────────────────────────────────────┐
│ Quand : [Aujourd’hui]  De [16:00] à [18:00]              │
│ Persos : [x] HealMain  [x] AltDps  [ ] TankAlt  [+ autre] │
│ Activité : (•) M+  ( ) Raid fill  ( ) Farm / social       │
│ Niveaux clés : [x] +8  [ ] +10  [x] +16  [ ] +20         │
│ Note : « farm vault puis push si on est chaud »            │
│                              [Publier]  [Annuler]         │
└────────────────────────────────────────────────────────────┘
```

- **Persos** : liste issue du roster + alts enregistrés + persos guilde détectés au login (opt-in).
- **Plusieurs persos** : « je peux heal ou dps selon le groupe ».
- **Plusieurs brackets** : l’auteur coche +8 **et** +16 ; les répondants précisent lesquels les intéressent.

Après publication : le membre peut **se déconnecter**. La session reste visible jusqu’à `windowEnd`.

### 3.2 Voir les sessions actives

```
┌─ Jouer ensemble · 3 sessions actives ────────────────────┐
│ HealMain · 16h–18h · M+ +8 +16                           │
│   Persos : HealMain, AltDps                              │
│   Intéressés : DpsOne (+16), TankTwo (+8, +16)           │
│   [ ] Je suis chaud · Niveaux : [x]+8 [x]+16  [Répondre] │
│ ───────────────────────────────────────────────────────── │
│ SocialGuy · 20h–22h · Farm / transmog                    │
│   Intéressés : 1                                         │
└──────────────────────────────────────────────────────────┘
```

### 3.3 Après la coche

- L’**auteur** voit au prochain `/gb membre` (ou notif discrète) : « DpsOne est chaud pour +16 ».
- Bouton **Contacter** : whisper pré-rempli (`« Up pour les +16 vers 16h30 ? »`).
- Pas de création de groupe auto (combat lockdown, hors scope).

---

## 4. Extensions du même moteur

Une session n’est pas que M+ :

| `activity` | Usage |
|---|---|
| `mplus` | Clés, brackets, RIO affiché en info (lecture seule) |
| `raid_fill` | « Je peux fill ce soir si besoin » (lien module Roster) |
| `farm` | Transmog, monture, réput |
| `leveling` | Alts, zones, Classic |
| `achievement` | Meta, chasseur de hauts faits |
| `social` | « Juste en ligne, pas d’objectif précis » |

**Raid fill** : si le RL manque un heal, les sessions `raid_fill` du soir remontent en tête pour les officiers (widget Brief).

**Trial** : badge « essai » sur les sessions d’un membre `tier == trial` pour encourager les core à les inviter en M+ guilde.

---

## 5. Lien roster et alts

| Source perso | Détail |
|---|---|
| Roster `MemberStore` | Main + champ `alts[]` |
| Login | Proposition « ajouter ce perso à mes alts connus » |
| Multi-sélection | Aucun perso obligatoire : « n’importe lequel de ces 3 » |

Enrichissement **optionnel** Raider.IO par perso sur la session (score affiché, pas filtre obligatoire).

---

## 6. Visibilité et permissions

| Rôle | Droits |
|---|---|
| Membre guilde | Créer session (max 2 actives), répondre, voir sessions actives |
| Officier | Tout membre + vue agrégée « qui joue avec qui » + modération (retirer session spam) |
| Hors guilde | Rien |

Données dans **store guilde** (`guildStore.sessions`), pas export public par défaut.

---

## 7. Anti-spam et expiration

| Règle | Valeur suggérée |
|---|---|
| Sessions actives max / joueur | 2 |
| Durée max fenêtre | 6 h |
| Rétention après fin | 24 h puis archivage |
| Cooldown nouvelle session | 15 min |
| Canal guilde | Pas de post auto (éviter spam) ; option officier « résumer les 3 sessions du soir » en campagne spotlight |

`expiresAt` = `windowEnd` ; statut `expired` au tick scheduler.

---

## 8. Module technique

```
Modules/Sessions/          # nom produit : « Jouer ensemble »
├── Core/
│   ├── SessionStore.lua
│   ├── InterestStore.lua
│   ├── CharacterPicker.lua   # alts connus
│   ├── Expiry.lua            # timer expiration
│   └── Notifications.lua     # badge + résumé au login
├── Module.lua
└── Register.lua
```

**Events :** `GUILDBEACON_SESSION_POSTED`, `GUILDBEACON_SESSION_INTEREST`, `GUILDBEACON_SESSION_EXPIRED`.

**UI :**

| Surface | Contenu |
|---|---|
| `/gb membre` | Onglet ou section **Jouer ensemble** |
| Dashboard officier | Widget optionnel Roster / Brief : « 4 sessions M+ ce soir » |
| Campagne spotlight | Template « Postez vos dispos M+ dans /gb membre » |

---

## 9. Matching intelligent (léger, pas IA)

Sans imposer une composition :

| Signal | Affichage |
|---|---|
| Même bracket | « 3 personnes chaudes pour +16 » |
| Rôle complémentaire | Si perso heal + intérêts dps/tank (depuis spec roster) : pastille « compo possible » |
| Ami / core | Option « priorité roster » en tri (core avant social) |
| Ton essai | « 1 membre en essai cherche M+ guilde » (officier ou core) |

Pas de score d’équipe optimale. Juste des **indices** pour décider de MP.

---

## 10. Whisper et suite humaine

GuildBeacon s’arrête à la **mise en relation** :

```
« Salut, j’ai vu ta dispo 16h–18h pour +16. Dispo avec MonDps si tu veux. »
```

Templates `Sessions` :

- « Je réponds à ta session +16 »
- « On part sur +8 d’abord ? »
- « Je peux fill heal sur ton alt »

---

## 11. Différenciation

| Outil | Limite |
|---|---|
| Raider.IO LFG | Public, score-centric, pas guilde |
| Discord #mplus | Hors jeu, vieillit vite, pas structuré |
| Canal guilde | Spam, noyé dans le bruit |
| **GuildBeacon Sessions** | In-game, structuré, multi-perso, multi-bracket, intérêt mutuel |

Argument CurseForge : *« Coordonnez M+ et farm en guilde sans spammer le chat. »*

---

## 12. Phasage

| Version | Contenu |
|---|---|
| **0.6** | MemberPortal + dispos raid (base) |
| **0.7** | **Sessions** MVP : M+ seulement, poster + cocher + whisper |
| **0.8** | `raid_fill`, activités farm/social, widget officier |
| **0.9** | Hints rôle/compo, trial badge, spotlight campagne |

Classic / Era : `activity` sans `mplusBrackets`, sessions « groupe » génériques.

---

## 13. Maquette UI (membre)

```
┌─ GuildBeacon · Ma guilde ───────────────────────────── [×] ┐
│ [Raid] [Jouer ensemble] [Recrutement]                      │
├────────────────────────────────────────────────────────────┤
│ [+ Proposer une session]                                   │
│                                                            │
│ ▼ Aujourd’hui                                              │
│ ┌────────────────────────────────────────────────────────┐ │
│ │ HealMain · 16:00–18:00 · M+ +8 +16                     │ │
│ │ Persos : HealMain, AltDps                               │ │
│ │ 2 intéressés · DpsOne (+16), TankTwo (+8,+16)          │ │
│ │ [Répondre]                                             │ │
│ └────────────────────────────────────────────────────────┘ │
│ ┌────────────────────────────────────────────────────────┐ │
│ │ Ma session · 20:00–22:00 · +12                         │ │
│ │ 0 intéressé · [Modifier] [Annuler]                     │ │
│ └────────────────────────────────────────────────────────┘ │
└────────────────────────────────────────────────────────────┘
```

Réponse (modal) :

```
Intérêt pour la session de HealMain (16h–18h)
Niveaux : [x] +8  [x] +16
Perso : [MonTank v]
[Confirmer]
```

---

## 14. Métriques guilde (officier, option)

Sans surveillance toxique :

- Sessions / semaine
- Membres ayant posté ou répondu au moins 1×
- Taux « session avec ≥1 intérêt »

Utile GM pour voir si la guilde **joue ensemble** hors raid.

---

## 15. Changelog document

| Version | Date | Changements |
|---|---|---|
| 1.0 | 2026-06-29 | Concept Sessions M+, intérêts multi-bracket, multi-perso, extensions |
