# Multi-officier — routine GuildBeacon

## Une vérité guilde

Avec **GuildStore** activé (`useGuildStore`), candidats, campagnes et roster sont partagés via `GuildBeaconDB.guildStores[guildKey]`.

## Qui fait tourner la balise ?

WoW ne peut poster que depuis **un personnage connecté**.

1. **Responsable balise** — Réglages › Campagnes › champ « Responsable posts auto » (`beaconLeader`).
2. Seul ce personnage lance les **posts automatiques** (timer). Les autres officiers peuvent toujours poster **manuellement** via Poster.
3. Si le champ est vide, le premier officier qui démarre les campagnes devient responsable.

## Export / import

| Quand | Qui | Action |
|-------|-----|--------|
| Fin de soirée raid | Responsable ou GM | `/gb export` → copier JSON |
| Début de session autre officier | Second officier | Réglages › Sync › import merge (ou fichier partagé Discord) |

L'import **merge** conserve l'historique local et fusionne les contacts guilde.

## Mode shadow officier

Réglages › Campagnes › **Mode shadow** : les templates utilisent le contact gardien (`{contact}`) à la place de votre pseudo pour `{player}`. Utile si plusieurs officiers partagent un compte de recrutement public.

## Site khalandras.eu

Collez l'export sur [khalandras.eu/guildbeacon/import](https://khalandras.eu/guildbeacon/import) ou ouvrez `web/import.html` en local. Pas de sync automatique depuis WoW.
