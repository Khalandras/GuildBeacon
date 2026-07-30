# GuildBeacon — DA in-game (intégration par lot)

Checklist direction artistique pour que chaque lot reste **lisible, cohérent et WoW-native** en jeu.

**Version doc :** 1.1  
**Source de vérité :** `docs/art-direction.md`, `Core/NoxWidgets.lua`, `Core/Branding.lua`

---

## 1. Règles non négociables (tous lots)

| # | Règle | Vérification |
|---|---|---|
| D1 | Pas de `BackdropTemplate` / `SetBackdrop` | grep codebase |
| D2 | Tokens via `Branding` / `GB.UI.Widgets.TOKENS` (`Core/NoxWidgets.lua`), pas de hex en dur | review PR |
| D3 | Thème actif : `default` (public) ou `nox` | screenshot les deux avant release |
| D4 | Statuts pipeline : couleurs `GB.UI.Widgets.STATUS_COLORS` uniquement | pas de couleur inventée |
| D5 | Pas de glyphes Unicode non rendus (◈ interdit) | sigil = texture losange |
| D6 | Pas d’animation, dégradé, ombre portée | DA NØX / default |
| D7 | Fermeture Échap + `UISpecialFrames` | test manuel |
| D8 | Combat : pas de `Show`/`Hide`/`SetPoint` sur frames protégées sans garde | `InCombatLockdown()` |
| D9 | Densité : sessions courtes, pas de padding superflu | relecture maquette |
| D10 | Locales FR + EN pour tout texte UI nouveau | `Locales/*.lua` |

---

## 2. Gate qualité DA (fin de chaque lot)

Avant de clore un lot :

1. **Screenshot in-game** 720×600, thème `default`, onglet(s) touchés.
2. **Screenshot** thème `nox` si chrome modifié.
3. **Resize** fenêtre min 560×440 : pas de texte tronqué critique.
4. **`/reload`** : géométrie et onglet mémorisés.
5. **Combat** : ouvrir dashboard en combat → pas d’erreur (ou message blocked).
6. Mettre à jour `docs/dashboard-maquette.md` si layout change.
7. Mettre à jour Canvas mockup si onglet majeur.

---

## 3. DA par lot

| Lot | UI touchée | Livrables DA |
|---|---|---|
| **0** | Chrome global | Registre thèmes `default`/`nox` ; footer configurable ; phosphor seulement en nox ; doc `themes/` si scindé |
| **1** | Onglet Campagnes, `beaconView` | Sidebar 32 % + panneau ; wine 3px ; bande statut ; `DashboardLite` + `CampaignsView.lua` |
| **2** | Triage, Pipeline | Tags pills ; bouton Répondre `primary` wine ; badges Ambassador ; liste rows inchangées |
| **3** | Onboarding, minimap | Panneau 1ère utilisation inset ; **screenshots CurseForge + hero khalandras.eu** (thème default) |
| **4** | — | Minimal ; toast migration guilde si besoin |
| **5** | Onglet **Effectif** (`roster`) | Toolbar + master-detail ; heatmap couleurs sémantiques ; fiche trial inset |
| **6** | **MemberPortal** 480×400 | Même tokens, moins dense ; onglets internes Raid / Infos ; Brief popup non bloquante |
| **7** | Sessions dans membre | Lignes session = pattern `CreateListRow` ; brackets en pills muted/gold |
| **8** | Vue d'ensemble (`overview`) | Tuiles compactes or/muted ; pas de mur de graphiques |
| **9** | Lien sync settings | Bloc Réglages › Sync ; pas de pub khalandras en thème default |

---

## 4. MemberPortal vs Dashboard

| Aspect | Dashboard officier | MemberPortal |
|---|---|---|
| Taille | 720×600 | 480×400 max |
| Accent | gold + signal (bordeaux/phosphor) | idem, moins de wine |
| Densité | haute | moyenne |
| Actions dangere | LIVE campagnes | aucune |

Réutiliser `NoxWidgets.lua`, pas de second design system.

---

## 5. Intégration KhalandrasUICore (option)

Lot 0 ou 3 : `Branding:GetAccentTexture()` si KhalandrasUICore présent. Jamais obligatoire.

---

## 6. Livrables site (DA alignée)

Synchronisé avec lots (voir `sync-khalandras.md`) :

| Lot | Livrable visuel site |
|---|---|
| 3 | Hero `/guildbeacon`, screenshot dashboard default |
| 5 | Capture onglet Roster pour page produit |
| 7 | Capture MemberPortal « Jouer ensemble » |
| 9 | App web master-detail reprend tokens CSS art-direction §6 |

---

## 7. Changelog document

| Version | Date | Changements |
|---|---|---|
| 1.1 | 2026-06-24 | `NoxWidgets`, onglets `DashboardLite`, overview/roster |
| 1.0 | 2026-06-29 | DA transversal et gate par lot |
