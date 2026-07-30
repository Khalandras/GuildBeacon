# GuildBeacon

Standalone World of Warcraft addon (**v1.1.0**) for guild officers: recruitment campaigns, whisper inbox, candidate pipeline, roster, and member portal.

## Quick start

1. Install in `Interface/AddOns/GuildBeacon`
2. `/reload` and enable the addon
3. `/gb` to open the officer panel (`DashboardLite` by default)
4. Campagnes tab: start in **simulation**, then switch to LIVE when ready

## Commands

| Command | Action |
|---|---|
| `/gb` or `/guildbeacon` | Open dashboard |
| `/gb dashboard` | Officer dashboard |
| `/gb config` | Settings |
| `/gb membre` | Member portal |
| `/gb export` | Export guild JSON |
| `/gb status` | Module status |

## Features

- **Campaigns** — Scheduled posts, simulation/LIVE, beacon leader for multi-officer guilds
- **Messages & pipeline** — Inbox, contacts, Raider.IO profile, shadow officer mode
- **Roster** — Members, loot intent, bench roulette (anonymous option)
- **Sync** — Export v3, merge import, local web dashboard (`web/import.html`)
- **Guided tests** — Settings › Diagnostics walkthrough

## Documentation

- [Vision et roadmap](docs/vision-et-roadmap.md)
- [Multi-officier](docs/multi-officier.md)
- [Confidentialité](docs/PRIVACY.md)
- [Fiche CurseForge](docs/curseforge-listing.md)
- [Direction artistique](docs/art-direction.md)

## Web import (Lot 9b / 9c)

- **Local:** open `web/import.html`, paste `/gb export` JSON
- **Hosted:** [khalandras.eu/guildbeacon/import](https://khalandras.eu/guildbeacon/import) (same flow, browser localStorage)

## Releases

- [CHANGELOG.md](CHANGELOG.md)
- Discord: workflow `discord-push-log.yml` (secret `DISCORD_WEBHOOK_URL`)

## License

All rights reserved — Khalandras. See [docs/PRIVACY.md](docs/PRIVACY.md).
