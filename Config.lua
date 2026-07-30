--- Defaults and migrations for GuildBeacon.

GuildBeacon = GuildBeacon or {}
local GB = GuildBeacon

GB.ADDON_NAME = "GuildBeacon"
GB.Version = "1.2.0"

local function DefaultGuildCampaign()
    return {
        id = "guild",
        type = "guild",
        label = "Recrutement guilde",
        enabled = true,
        intervalMinutes = 60,
        jitterMinutes = 5,
        channels = { "guild" },
        rotateChannels = false,
        templates = {
            {
                id = "default",
                label = "Recrutement",
                body = "[{guild}] Recrutement actif — MP {contact} avec votre spec et vos dispos raid / M+.",
            },
            {
                id = "raid",
                label = "Raid",
                body = "[{guild}] Recrutement raid : MP {contact} pour infos, spec et dispo.",
            },
        },
        rotateTemplates = true,
        activeTemplateId = "default",
        antiSpam = {
            minSecondsBetweenPosts = 600,
            allowRepeatAfter = 0,
            maxPostsPerDay = 8,
        },
        window = { mode = "always" },
        state = {
            templateIndex = 1,
            channelIndex = 1,
            lastPostedAt = 0,
            lastPostedBody = "",
            postsToday = 0,
            postsDayKey = "",
            completePostedToday = false,
        },
    }
end

local function DefaultRaidNightCampaign()
    return {
        id = "raid_night",
        type = "raid_night",
        label = "Roster du soir",
        enabled = false,
        onlyWhenLineupActive = true,
        intervalMinutes = 20,
        jitterMinutes = 2,
        channels = { "guild" },
        rotateChannels = false,
        templates = {
            {
                id = "needs",
                label = "Manques",
                body = "[{guild}] Ce soir {raid_time} : il nous manque {needs_short}. MP {contact} si dispo (trial ok).",
                conditions = { rosterNotFull = true },
            },
            {
                id = "complete",
                label = "Complet",
                body = "[{guild}] Roster complet pour ce soir {raid_time}. Merci a tous.",
                conditions = { rosterFull = true },
            },
        },
        rotateTemplates = false,
        activeTemplateId = "needs",
        antiSpam = {
            minSecondsBetweenPosts = 900,
            allowRepeatAfter = 1200,
            maxPostsPerDay = 6,
        },
        window = { mode = "raid_calendar" },
        state = {
            templateIndex = 1,
            channelIndex = 1,
            lastPostedAt = 0,
            lastPostedBody = "",
            postsToday = 0,
            postsDayKey = "",
            completePostedToday = false,
        },
    }
end

local function DefaultSpotlightCampaign()
    return {
        id = "spotlight",
        type = "spotlight",
        label = "Spotlight",
        enabled = false,
        intervalMinutes = 10080,
        jitterMinutes = 60,
        channels = { "guild" },
        rotateChannels = false,
        templates = {
            {
                id = "feature",
                label = "Feature",
                body = "[{guild}] {addon_name} aide les officiers : inbox, pipeline, campagnes. {addon_url}",
            },
        },
        rotateTemplates = false,
        activeTemplateId = "feature",
        antiSpam = { minSecondsBetweenPosts = 3600, maxPostsPerDay = 1 },
        window = { mode = "always" },
        state = {
            templateIndex = 1,
            channelIndex = 1,
            lastPostedAt = 0,
            lastPostedBody = "",
            postsToday = 0,
            postsDayKey = "",
        },
    }
end

GB.DEFAULTS = {
    campaigns = {
        enabled = false,
        dryRun = true,
        livePostConfirmed = false,
        quietMode = false,
        onlyWhenOfficer = true,
        minOfficerRank = 1,
        pauseInInstance = true,
        pauseInCombat = true,
        contact = "",
        guildDisplayName = "",
        raidName = "",
        addonUrl = "",
        beaconLeader = "",
        shadowOfficer = false,
        helpersEnabled = true,
        helpers = {},
        guardian = {
            enabled = false,
            officers = {},
            index = 1,
        },
        lineupTonight = {
            enabled = false,
            raidTime = "20:30",
            needs = { tank = false, heal = false, melee = false, range = false },
        },
        raidCalendar = {
            raidDay = 3,
            windowStart = "18:30",
            windowEnd = "20:30",
        },
        list = {
            DefaultGuildCampaign(),
            DefaultRaidNightCampaign(),
            DefaultSpotlightCampaign(),
        },
        state = {
            postHistory = {},
        },
    },
    inbox = {
        enabled = true,
        captureWhispers = true,
        captureGuildChat = true,
        guildKeywords = { "recrute", "recruit", "candidature", "apply", "mp", "whisper" },
        maxEntries = 300,
        soundOnWhisper = false,
    },
    candidates = {
        enabled = true,
        statuses = { "new", "contacted", "trial", "accepted", "rejected", "archived" },
        defaultStatus = "new",
        enrichRaiderIO = true,
        autoEnrichOnMessage = true,
        staleDays = 5,
        autoArchiveAcceptedDays = 14,
        trialGoalRaids = 3,
    },
    replies = {
        enabled = true,
        templates = {},
    },
    recruitment = {
        discordInviteUrl = "",
    },
    ui = {
        dashboardMode = "lite",
        theme = "default",
        dashboardScale = 1,
        frameWidth = 720,
        frameHeight = 560,
        layoutVersion = 12,
        lastTab = "applications",
        applicationFilter = "to_handle",
        applicationSort = "priority",
        showLegacyModules = false,
        recruitModeSeen = false,
        followupReminderShown = nil,
        selectedKey = nil,
        statusFilter = "",
        searchQuery = "",
        diagnosticsOpen = false,
        framePoint = nil,
        selectedCampaignId = "guild",
        sortBy = "recent",
        onboardingSeen = false,
        onboardingChecks = {},
        campaignWizardDone = false,
        triageFilter = "all",
        footerUrl = "",
        minimapHide = false,
        minimapAngle = 220,
        rosterFilter = "all",
        rosterSelectedKey = nil,
        memberOnboardingSeen = false,
        briefLastShown = nil,
        staleReminderShown = nil,
    },
    brief = {
        enabled = true,
    },
    sync = {
        khalandrasOptIn = false,
        exportReminderDays = 3,
        lastExportAt = 0,
        lastReminderAt = 0,
        siteUrl = "https://khalandras.eu/guildbeacon/import",
        promoOptIn = false,
    },
    useGuildStore = true,
}

GB.DB_VERSION = 35

local function DeepCopy(value)
    if type(value) ~= "table" then
        return value
    end
    local copy = {}
    for k, v in pairs(value) do
        copy[k] = DeepCopy(v)
    end
    return copy
end

function GB.MigrateBeaconToCampaigns(profile)
    if not profile or profile.campaigns then
        return
    end
    local beacon = profile.beacon
    if not beacon then
        profile.campaigns = DeepCopy(GB.DEFAULTS.campaigns)
        return
    end
    local guild = DefaultGuildCampaign()
    guild.enabled = true
    guild.intervalMinutes = beacon.intervalMinutes or guild.intervalMinutes
    guild.jitterMinutes = beacon.jitterMinutes or guild.jitterMinutes
    guild.channels = beacon.channels or guild.channels
    guild.rotateChannels = beacon.rotateChannels
    guild.templates = beacon.templates or guild.templates
    guild.rotateTemplates = beacon.rotateTemplates
    guild.activeTemplateId = beacon.activeTemplateId or guild.activeTemplateId
    guild.antiSpam.minSecondsBetweenPosts = beacon.minSecondsBetweenPosts or guild.antiSpam.minSecondsBetweenPosts
    if beacon.state then
        guild.state.templateIndex = beacon.state.templateIndex or 1
        guild.state.channelIndex = beacon.state.channelIndex or 1
        guild.state.lastPostedAt = beacon.state.lastPostedAt or 0
        guild.state.lastPostedBody = beacon.state.lastPostedBody or ""
    end
    profile.campaigns = {
        enabled = beacon.enabled == true,
        dryRun = beacon.dryRun ~= false,
        livePostConfirmed = beacon.livePostConfirmed == true,
        onlyWhenOfficer = beacon.onlyWhenOfficer ~= false,
        minOfficerRank = beacon.minOfficerRank or 1,
        pauseInInstance = beacon.pauseInInstance ~= false,
        pauseInCombat = beacon.pauseInCombat ~= false,
        contact = "",
        raidName = "",
        addonUrl = "",
        lineupTonight = {
            enabled = false,
            raidTime = "20:30",
            needs = { tank = false, heal = false, melee = false, range = false },
        },
        list = {
            guild,
            DefaultRaidNightCampaign(),
        },
        state = {
            postHistory = (beacon.state and beacon.state.postHistory) or {},
        },
    }
end

function GB.MigrateDB(db)
    if not db then
        return
    end
    db.version = db.version or 0
    if db.version < 1 then
        db.version = 1
    end
    if db.version < 2 then
        for _, profile in pairs(db.profiles or {}) do
            profile.beacon = profile.beacon or {}
            profile.beacon.state = profile.beacon.state or {}
            profile.inbox = profile.inbox or {}
            if profile.inbox.guildKeywords == nil then
                profile.inbox.guildKeywords = GB.DEFAULTS.inbox.guildKeywords
            end
            profile.candidates = profile.candidates or { messages = {}, people = {} }
        end
        db.version = 2
    end
    if db.version < 3 then
        for _, profile in pairs(db.profiles or {}) do
            profile.ui = profile.ui or {}
            local ui = profile.ui
            if ui.lastTab == nil then
                ui.lastTab = "triage"
            end
            if ui.lastTab == "candidates" or ui.lastTab == "inbox" then
                ui.lastTab = "triage"
            elseif ui.lastTab == "tests" then
                ui.lastTab = "settings"
                ui.diagnosticsOpen = true
            end
            if ui.sortBy == nil then
                ui.sortBy = "recent"
            end
            if ui.diagnosticsOpen == nil then
                ui.diagnosticsOpen = false
            end
        end
        db.version = 3
    end
    if db.version < 4 then
        for _, profile in pairs(db.profiles or {}) do
            profile.candidateStore = profile.candidateStore or { messages = {}, people = {} }
            local legacy = profile.candidates
            if type(legacy) == "table" then
                if legacy.messages and not profile.candidateStore.messages[1] then
                    profile.candidateStore.messages = legacy.messages
                    legacy.messages = nil
                end
                if legacy.people and not next(profile.candidateStore.people) then
                    profile.candidateStore.people = legacy.people
                    legacy.people = nil
                end
            end
            profile.candidateStore.messages = profile.candidateStore.messages or {}
            profile.candidateStore.people = profile.candidateStore.people or {}
        end
        db.version = 4
    end
    if db.version < 5 then
        for _, profile in pairs(db.profiles or {}) do
            profile.ui = profile.ui or {}
            local ui = profile.ui
            ui.frameWidth = ui.frameWidth or 680
            ui.frameHeight = ui.frameHeight or 520
            ui.layoutVersion = 2
        end
        db.version = 5
    end
    if db.version < 6 then
        local seq = 0
        for _, profile in pairs(db.profiles or {}) do
            local store = profile.candidateStore
            if store and type(store.messages) == "table" then
                for _, msg in ipairs(store.messages) do
                    if type(msg) == "table" then
                        if not msg.id or msg.id == "" then
                            seq = seq + 1
                            msg.id = string.format("migrated-%d-%d", time(), seq)
                        end
                        if msg.read == nil then
                            msg.read = false
                        end
                    end
                end
            end
        end
        db.version = 6
    end
    if db.version < 7 then
        for _, profile in pairs(db.profiles or {}) do
            profile.ui = profile.ui or {}
            profile.ui.layoutVersion = 3
        end
        db.version = 7
    end
    if db.version < 8 then
        for _, profile in pairs(db.profiles or {}) do
            profile.ui = profile.ui or {}
            profile.ui.layoutVersion = 4
        end
        db.version = 8
    end
    if db.version < 9 then
        for _, profile in pairs(db.profiles or {}) do
            profile.ui = profile.ui or {}
            profile.ui.layoutVersion = 5
        end
        db.version = 9
    end
    if db.version < 10 then
        for _, profile in pairs(db.profiles or {}) do
            profile.ui = profile.ui or {}
            profile.ui.layoutVersion = 6
        end
        db.version = 10
    end
    if db.version < 11 then
        for _, profile in pairs(db.profiles or {}) do
            profile.ui = profile.ui or {}
            profile.ui.layoutVersion = 7
        end
        db.version = 11
    end
    if db.version < 12 then
        for _, profile in pairs(db.profiles or {}) do
            profile.ui = profile.ui or {}
            profile.ui.layoutVersion = 8
        end
        db.version = 12
    end
    if db.version < 13 then
        for _, profile in pairs(db.profiles or {}) do
            profile.ui = profile.ui or {}
            profile.ui.layoutVersion = 9
        end
        db.version = 13
    end
    if db.version < 14 then
        local function knownTab(tab)
            tab = string.lower(tostring(tab or ""))
            return tab == "triage" or tab == "pipeline" or tab == "beacon" or tab == "settings"
        end
        for _, profile in pairs(db.profiles or {}) do
            profile.ui = profile.ui or {}
            profile.ui.layoutVersion = 10
            local tab = profile.ui.lastTab
            if tab == "inbox" then
                profile.ui.lastTab = "triage"
            elseif tab == "candidates" or tab == "candidats" then
                profile.ui.lastTab = "pipeline"
            elseif tab == "tests" or tab == "test" then
                profile.ui.lastTab = "settings"
                profile.ui.diagnosticsOpen = true
            elseif tab and tab ~= "" and not knownTab(tab) then
                profile.ui.lastTab = "triage"
            end
        end
        db.version = 14
    end
    if db.version < 15 then
        for _, profile in pairs(db.profiles or {}) do
            profile.ui = profile.ui or {}
            profile.ui.layoutVersion = 11
        end
        db.version = 15
    end
    if db.version < 16 then
        for _, profile in pairs(db.profiles or {}) do
            profile.ui = profile.ui or {}
            if profile.ui.dashboardMode == nil then
                profile.ui.dashboardMode = "lite"
            end
            profile.ui.layoutVersion = 12
        end
        db.version = 16
    end
    if db.version < 17 then
        for _, profile in pairs(db.profiles or {}) do
            GB.MigrateBeaconToCampaigns(profile)
            profile.ui = profile.ui or {}
            if profile.ui.selectedCampaignId == nil then
                profile.ui.selectedCampaignId = "guild"
            end
        end
        db.version = 17
    end
    if db.version < 18 then
        for _, profile in pairs(db.profiles or {}) do
            profile.ui = profile.ui or {}
            if profile.ui.lastTab == "beacon" then
                profile.ui.lastTab = "campaigns"
            end
        end
        db.version = 18
    end
    if db.version < 19 then
        for _, profile in pairs(db.profiles or {}) do
            if GB.Internal.GuildStore and GB.Internal.GuildStore.MigrateProfile then
                GB.Internal.GuildStore:MigrateProfile(profile)
            end
            profile.ui = profile.ui or {}
            if profile.ui.onboardingSeen == nil then
                profile.ui.onboardingSeen = false
            end
            if profile.ui.footerUrl == nil then
                profile.ui.footerUrl = ""
            end
            profile.campaigns = profile.campaigns or {}
            profile.campaigns.raidCalendar = profile.campaigns.raidCalendar or {
                raidDay = 3,
                windowStart = "18:30",
                windowEnd = "20:30",
            }
            for _, camp in ipairs(profile.campaigns.list or {}) do
                if not camp.window then
                    camp.window = { mode = camp.type == "raid_night" and "raid_calendar" or "always" }
                end
            end
            local hasSpotlight = false
            for _, camp in ipairs(profile.campaigns.list or {}) do
                if camp.id == "spotlight" then
                    hasSpotlight = true
                    break
                end
            end
            if not hasSpotlight then
                profile.campaigns.list[#profile.campaigns.list + 1] = DefaultSpotlightCampaign()
            end
        end
        db.version = 19
    end
    if db.version < 20 then
        for _, profile in pairs(db.profiles or {}) do
            profile.ui = profile.ui or {}
            if profile.ui.memberOnboardingSeen == nil then
                profile.ui.memberOnboardingSeen = false
            end
            profile.brief = profile.brief or { enabled = true }
            if GB.Modules.Community and GB.Modules.Community.Store then
                GB.Modules.Community.Store:EnsureDefaults()
            end
        end
        db.version = 20
    end
    if db.version < 21 then
        for _, profile in pairs(db.profiles or {}) do
            profile.sync = profile.sync or {
                khalandrasOptIn = false,
                exportReminderDays = 7,
                lastExportAt = 0,
                lastReminderAt = 0,
                siteUrl = "https://khalandras.eu/guildbeacon/import",
                promoOptIn = false,
            }
        end
        db.version = 21
    end
    if db.version < 22 then
        for _, profile in pairs(db.profiles or {}) do
            profile.candidates = profile.candidates or {}
            if profile.candidates.staleDays == nil then
                profile.candidates.staleDays = 5
            end
            if profile.candidates.autoArchiveAcceptedDays == nil then
                profile.candidates.autoArchiveAcceptedDays = 14
            end
            local store = profile.candidateStore
            if store and store.people then
                for key, person in pairs(store.people) do
                    person.key = person.key or key
                    if person.status == "contacted" and not person.contactedAt then
                        person.contactedAt = person.firstSeen
                    end
                    if person.status == "trial" and not person.trialStartedAt then
                        person.trialStartedAt = person.trial and person.trial.startAt or person.firstSeen
                    end
                    if person.status == "accepted" and not person.acceptedAt then
                        person.acceptedAt = person.lastSeen
                    end
                end
            end
        end
        db.version = 22
    end
    if db.version < 23 then
        for _, profile in pairs(db.profiles or {}) do
            profile.ui = profile.ui or {}
            profile.ui.layoutVersion = 13
        end
        db.version = 23
    end
    if db.version < 24 then
        for _, profile in pairs(db.profiles or {}) do
            profile.ui = profile.ui or {}
            profile.ui.theme = profile.ui.theme or "default"
            profile.inbox = profile.inbox or {}
            if profile.inbox.soundOnWhisper == nil then
                profile.inbox.soundOnWhisper = false
            end
            profile.campaigns = profile.campaigns or {}
            if profile.campaigns.quietMode == nil then
                profile.campaigns.quietMode = false
            end
        end
        db.version = 24
    end
    if db.version < 25 then
        for _, profile in pairs(db.profiles or {}) do
            if profile.useGuildStore == nil then
                profile.useGuildStore = true
            end
            if GB.Internal.GuildStore and GB.Internal.GuildStore.MigrateProfile then
                GB.Internal.GuildStore:MigrateProfile(profile)
            end
            profile.community = profile.community or {}
            profile.community.polls = profile.community.polls or {}
            profile.community.duoSuggestions = profile.community.duoSuggestions or {}
        end
        db.version = 25
    end
    if db.version < 26 then
        local oldDefaults = {
            "[{guild}] Nous recrutons ! MP {contact} ou repondez ici pour candidater.",
            "[{guild}] Nous recrutons ! MP {player} ou repondez ici pour candidater.",
        }
        local newDefault = "[{guild}] 4/9 MM | Fin des PU, roster stable en finition | Recrute DPS distant (AUG • Equi • Autre) / Heal (hors Druide/Sham) | Jeu/Dim 20h45-23h30 | MP {contact}"
        for _, profile in pairs(db.profiles or {}) do
            profile.campaigns = profile.campaigns or {}
            for _, camp in ipairs(profile.campaigns.list or {}) do
                if camp.id == "guild" and camp.templates then
                    for _, tpl in ipairs(camp.templates) do
                        if tpl.id == "default" then
                            for _, oldBody in ipairs(oldDefaults) do
                                if tpl.body == oldBody then
                                    tpl.body = newDefault
                                    break
                                end
                            end
                        end
                    end
                end
            end
        end
        db.version = 26
    end
    if db.version < 27 then
        for _, profile in pairs(db.profiles or {}) do
            local campaigns = profile.campaigns
            if campaigns and campaigns.guildDisplayName then
                local name = campaigns.guildDisplayName
                if #name > 48 or name:find("{", 1, true) or name:find("|", 1, true) or name:find("\n", 1, true) then
                    campaigns.guildDisplayName = ""
                end
            end
        end
        db.version = 27
    end
    if db.version < 28 then
        for _, profile in pairs(db.profiles or {}) do
            profile.ui = profile.ui or {}
            if profile.ui.onboardingChecks == nil then
                profile.ui.onboardingChecks = {}
            end
            if profile.ui.campaignWizardDone == nil then
                profile.ui.campaignWizardDone = profile.ui.onboardingSeen == true
            end
            if profile.ui.triageFilter == nil then
                profile.ui.triageFilter = "all"
            end
        end
        db.version = 28
    end
    if db.version < 29 then
        for _, profile in pairs(db.profiles or {}) do
            profile.campaigns = profile.campaigns or {}
            if profile.campaigns.beaconLeader == nil then
                profile.campaigns.beaconLeader = ""
            end
            if profile.campaigns.shadowOfficer == nil then
                profile.campaigns.shadowOfficer = false
            end
            profile.ui = profile.ui or {}
            if profile.ui.guidedTests == nil then
                profile.ui.guidedTests = {}
            end
        end
        db.version = 29
    end
    if db.version < 30 then
        local function ensureCampaignPresets(campaigns)
            if type(campaigns) ~= "table" or type(campaigns.list) ~= "table" then
                return
            end
            for _, camp in ipairs(campaigns.list) do
                camp.templates = camp.templates or {}
                if #camp.templates == 0 then
                    camp.templates[1] = { id = "default", label = "Recrutement", body = "" }
                end
                for i, tpl in ipairs(camp.templates) do
                    if not tpl.id or tpl.id == "" then
                        tpl.id = "preset" .. i
                    end
                    if not tpl.label or tpl.label == "" then
                        tpl.label = tpl.id
                    end
                    tpl.body = tpl.body or ""
                end
                local active = camp.activeTemplateId
                local found = false
                for _, tpl in ipairs(camp.templates) do
                    if tpl.id == active then
                        found = true
                        break
                    end
                end
                if not found then
                    camp.activeTemplateId = camp.templates[1].id
                end
            end
        end
        for _, profile in pairs(db.profiles or {}) do
            ensureCampaignPresets(profile.campaigns)
        end
        for _, record in pairs(db.guildStores or {}) do
            ensureCampaignPresets(record.campaigns)
        end
        db.version = 30
    end
    if db.version < 31 then
        for _, profile in pairs(db.profiles or {}) do
            profile.campaigns = profile.campaigns or {}
            if profile.campaigns.helpers == nil then
                profile.campaigns.helpers = {}
            end
            if profile.campaigns.helpersEnabled == nil then
                profile.campaigns.helpersEnabled = true
            end
        end
        for _, record in pairs(db.guildStores or {}) do
            if record.campaigns then
                record.campaigns.helpers = record.campaigns.helpers or {}
                if record.campaigns.helpersEnabled == nil then
                    record.campaigns.helpersEnabled = true
                end
            end
        end
        db.version = 31
    end
    if db.version < 32 then
        local function migratePeople(store)
            if not store or not store.people then
                return
            end
            for key, person in pairs(store.people) do
                person.key = person.key or key
                person.fields = person.fields or {
                    specRole = "",
                    schedule = "",
                    logsUrl = "",
                    prevGuild = "",
                    motivation = "",
                    discord = "",
                }
                if person.referredBy and person.referredBy ~= "" and not person.source then
                    person.source = "referral"
                elseif not person.source then
                    person.source = "whisper"
                end
                if person.hints and person.hints.role and person.fields.specRole == "" then
                    person.fields.specRole = person.hints.role
                end
            end
        end
        for _, profile in pairs(db.profiles or {}) do
            migratePeople(profile.candidateStore)
        end
        for _, record in pairs(db.guildStores or {}) do
            migratePeople(record.candidateStore)
        end
        db.version = 32
    end
    if db.version < 33 then
        local function migrateOwnership(store)
            if not store or not store.people then
                return
            end
            for key, person in pairs(store.people) do
                person.key = person.key or key
                if person.owner == nil then
                    person.owner = nil
                end
                if person.ownerSince == nil then
                    person.ownerSince = nil
                end
                if person.nextActionAt == nil then
                    person.nextActionAt = nil
                end
                if person.nextActionNote == nil then
                    person.nextActionNote = ""
                end
            end
        end
        for _, profile in pairs(db.profiles or {}) do
            migrateOwnership(profile.candidateStore)
            profile.ui = profile.ui or {}
            if profile.ui.applicationFilter == nil then
                profile.ui.applicationFilter = "to_handle"
            end
            if profile.ui.applicationSort == nil then
                profile.ui.applicationSort = "priority"
            end
            if profile.ui.lastTab == "triage" or profile.ui.lastTab == "pipeline" then
                profile.ui.lastTab = "applications"
            end
        end
        for _, record in pairs(db.guildStores or {}) do
            migrateOwnership(record.candidateStore)
        end
        db.version = 33
    end
    if db.version < 34 then
        for _, profile in pairs(db.profiles or {}) do
            profile.ui = profile.ui or {}
            if profile.ui.showLegacyModules == nil then
                profile.ui.showLegacyModules = false
            end
            profile.sync = profile.sync or {}
            if profile.sync.exportReminderDays == 7 then
                profile.sync.exportReminderDays = 3
            end
        end
        db.version = 34
    end
    if db.version < 35 then
        for _, profile in pairs(db.profiles or {}) do
            profile.ui = profile.ui or {}
            if profile.ui.recruitModeSeen == nil then
                profile.ui.recruitModeSeen = false
            end
        end
        db.version = 35
    end
end
