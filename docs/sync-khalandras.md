# GuildBeacon — Sync khalandras.eu

Pont entre l’addon in-game et le site **khalandras.eu/guildbeacon** : export, import, dashboard web, Discord.

**Version doc :** 1.1 · **Addon :** **1.0.1**  
**Lié à :** `lots-et-modules.md`, `art-direction.md`

---

## 1. Contrainte WoW

L’addon **ne fait pas d’HTTP** vers khalandras.eu (API Blizzard, sécurité, maintenance).

| Canal | Rôle |
|---|---|
| **Export JSON** (`/gb export`) | Source de vérité sortante |
| **Import JSON** (Réglages) | Merge entrant (backup, autre officier) |
| **Clipboard** | `C_ChatInfo.CopyChatLine` |
| **Site web** | Upload manuel ou companion hors client (futur) |
| **Discord** | Webhook release (déjà `.github/workflows/`) |

La sync « cloud » = **opt-in** : l’officier colle l’export sur le site ou autorise un outil externe.

---

## 2. Architecture

```
Addon WoW                          khalandras.eu
──────────                         ─────────────
GuildStore + Candidates  ──export──►  POST /api/guildbeacon/import
     ▲                                    │
     │                                    ▼
     └──────── import merge ◄────  Dashboard web (lecture / écriture officiers)
                                          │
                                          ▼
                                   Bot Discord (résumé hebdo, option)
```

### 2.1 Module Sync (addon)

```
Modules/Sync/
├── Core/
│   ├── Schema.lua          -- versions schéma, migrations export
│   ├── Serializer.lua      -- GuildStore → JSON
│   ├── Merger.lua          -- import merge (déjà partiel Candidates)
│   └── KhalandrasMeta.lua  -- guildKey, site URL, opt-in flags
├── Module.lua
└── Register.lua
```

Pas de `Http.lua` in-game. `KhalandrasMeta` stocke URL footer optionnelle + « rappel export vers site ».

### 2.2 Site (cible khalandras.eu + livrable local)

| Page | URL cible | Livrable repo (1.0.0) |
|---|---|---|
| Produit | `/guildbeacon` | — (hors repo) |
| Patch notes | `/guildbeacon/patchnotes/{version}` | `CHANGELOG.md` |
| Import | `/guildbeacon/import` | **`web/import.html`** |
| App | `/guildbeacon/app` | **`web/app.html`** |

L’app locale utilise `localStorage` : pas d’auth, pas d’API. Le site hébergé (9c) reste à déployer sur Khalandras.eu.

---

## 3. Schéma export (versions)

| Version | Lot | Contenu |
|---|---|---|
| **v1** | 2 | `candidateStore` seul (actuel) |
| **v1.5** | 4–5 | + `guildKey`, `meta`, `campaigns` config |
| **v2** | 5–8 | + `roster`, `trial`, stats agrégées |
| **v2.5** | 7–8 | + `sessions` actives (lecture web), `community` events |
| **v3** | 9 | Snapshot complet + `capsule` tier (**actuel**, addon 1.0.x) |

Chaque export :

```json
{
  "schemaVersion": 3,
  "exportedAt": 1710000000,
  "guildKey": "MaGuilde-Royaume",
  "addonVersion": "1.0.1",
  "generator": "GuildBeacon",
  "data": { ... }
}
```

---

## 4. Phasage sync par lot

| Lot | Addon | Site khalandras.eu |
|---|---|---|
| **0** | — | Variables CSS guildbeacon sur site (si page existe) |
| **2** | Doc schéma v1, export stable | Page import MVP (coller JSON, liste candidats) |
| **3** | Lien patch notes configurable | Hero + screenshot Porte A |
| **4** | `guildKey` + meta officiers dans export | Auth guilde (compte site = officier WoW manuel) |
| **5** | Export v2 roster + trial | Dashboard : onglets Candidats + Roster |
| **6** | — | App : vue membre read-only (option) |
| **7** | Export sessions (agrégat anonymisé option) | Widget « activité M+ guilde » |
| **8** | Capsule tier export, handoff pack | Archive tier sur site |
| **9** | Module Sync **enabled**, rappel export, merge import v3 | App locale `web/` ✓ ; app hébergée + bot Discord = 9c |

---

## 5. Parcours officier (cible)

1. Configurer `guildKey` (auto depuis `GetGuildInfo()`).
2. Activer « Sync khalandras.eu » (opt-in).
3. Après session recrutement : `/gb export` ou bouton Réglages.
4. Ouvrir `web/import.html` (local) ou `khalandras.eu/guildbeacon/import` (quand live), coller, valider.
5. Dashboard web à jour pour les autres officiers.

Rappel discret si pas d’export depuis 7 jours (configurable).

---

## 6. Discord

| Flux | État |
|---|---|
| Push `main` → embed patch notes | Existant (workflow GuildBeacon) |
| Résumé hebdo pipeline | Lot 9, webhook option, données depuis site pas addon |

---

## 7. Public vs Khalandras

| | Public CurseForge | Guilde Khalandras |
|---|---|---|
| Export | JSON local, pas de site imposé | Opt-in khalandras.eu |
| Footer | Vide ou GitHub | `khalandras.eu/guildbeacon` |
| Dashboard web | Self-host import ou ignorer | App guilde |

---

## 8. Changelog document

| Version | Date | Changements |
|---|---|---|
| 1.1 | 2026-06-24 | État **1.0.1** : schéma v3, `web/` livré, Sync enabled, 9c hors repo |
| 1.0 | 2026-06-29 | Sync phasée par lot, module Sync, schéma export |
