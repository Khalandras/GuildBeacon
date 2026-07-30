# GuildBeacon — Confidentialité

**Version addon :** 1.1.0  
**Dernière mise à jour :** juin 2026

## Résumé

GuildBeacon stocke les données **localement** sur votre machine (SavedVariables `GuildBeaconDB`). Aucune donnée n'est envoyée automatiquement à un serveur Khalandras, Blizzard ou tiers.

## Données stockées

| Donnée | Où | Pourquoi |
|--------|-----|----------|
| Messages MP / guilde capturés | Profil ou GuildStore | Inbox officiers |
| Fiches contacts / candidats | Idem | Pipeline recrutement |
| Config campagnes, roster | Idem | Fonctionnement guilde |
| Enrichissement Raider.IO | Cache local | Affichage profil (via addon Raider.IO) |

## Export manuel

`/gb export` ou Réglages › Sync copie un JSON dans le presse-papiers. Vous choisissez où le coller (Discord, site, fichier). Khalandras.eu n'est **pas** contacté sans action explicite.

## Site web optionnel

`web/import.html` et [khalandras.eu/guildbeacon/import](https://khalandras.eu/guildbeacon/import) traitent l'export **dans le navigateur** (localStorage). Aucun compte obligatoire pour la version locale.

## Tiers

- **Raider.IO** (addon séparé) : lecture profil public si installé.
- **Discord** : uniquement si vous configurez un webhook côté projet GitHub (releases), pas depuis le client WoW.

## Suppression

Désinstallez l'addon ou supprimez `GuildBeaconDB` dans `WTF/Account/.../SavedVariables/`.

## Contact

Issues GitHub : [Khalandras/GuildBeacon](https://github.com/Khalandras/GuildBeacon)
