local GetNumRaidMembers = GetNumRaidMembers or function() return IsInRaid() and GetNumGroupMembers() or 0 end;
local GetNumPartyMembers = GetNumPartyMembers or function()
    if IsInRaid() then return 0 end
    if GetNumSubgroupMembers then return GetNumSubgroupMembers() end
    return math.max(0, GetNumGroupMembers() - 1)
end;
local table = table;
local tonumber = tonumber;
local pairs = pairs;

VUHDO_PROFILES = {};

VUHDO_DEBUG_AUTO_ARRANG = nil;
VUHDO_IS_SHOWN_BY_GROUP = true;
local tNumMembers;
local tCnt, tIndex;
local tAutoProfileIndices = {"1", "5", "10", "15", "25", "40"};
local VUHDO_PROFILE_CFG;
local function migrateIndex(t, old, new)
    if type(t) == "table" and t[old] ~= nil and t[new] == nil then
        t[new], t[old] = t[old], nil
    end
end

function VUHDO_prepareHotSlots(hots)
    if type(hots) ~= "table" then return end
    for i = 1, 9 do
        migrateIndex(hots.SLOTS, tostring(i), i)
        migrateIndex(hots.SLOTCFG, i, tostring(i))
        if type(hots.SLOTS) == "table" and hots.SLOTS[i] ~= nil then
            hots.SLOTS.firstFlood = nil
        end
    end
end

local function preparePanels(panels)
    if type(panels) ~= "table" then return end
    for i = 1, VUHDO_MAX_PANELS do migrateIndex(panels, tostring(i), i) end
    VUHDO_prepareHotSlots(panels.HOTS)
end

function VUHDO_prepareLegacySettings()
    if type(VUHDO_PROFILES) ~= "table" then VUHDO_PROFILES = {} end
    if type(VUHDO_ARRANGEMENTS) == "table" and not VUHDO_ARRANGEMENTS_MIGRATED then
        for _, old in pairs(VUHDO_ARRANGEMENTS) do
            if type(old) == "table" and type(old.NAME) == "string" and type(old.DATA) == "table" and not VUHDO_getProfileNamed(old.NAME) then
                local panels = VUHDO_deepCopyTable(old.DATA)
                local buffs = panels.BUFF_CONFIG
                panels.BUFF_CONFIG = nil
                table.insert(VUHDO_PROFILES, {NAME=old.NAME, PANEL_SETUP=panels, BUFF_SETTINGS={CONFIG=buffs}, ORIGINATOR_TOON=old.ORIGINATOR_TOON or "Import", ORIGINATOR_CLASS=old.ORIGINATOR_CLASS})
            end
        end
        VUHDO_ARRANGEMENTS_MIGRATED = true
    end
    for _, profile in pairs(VUHDO_PROFILES) do
        if type(profile) == "table" then preparePanels(profile.PANEL_SETUP) end
    end
    preparePanels(VUHDO_PANEL_SETUP)
    if type(VUHDO_CONFIG) == "table" then
        local cfg = VUHDO_CONFIG
        if not cfg.REBORN_ARRANGEMENTS_IMPORTED and type(cfg.AUTO_ARRANGEMENTS) == "table" then
            cfg.AUTO_PROFILES = cfg.AUTO_PROFILES or {}
            for k, v in pairs(cfg.AUTO_ARRANGEMENTS) do
                local key = tostring(k)
                if cfg.AUTO_PROFILES[key] == nil then cfg.AUTO_PROFILES[key] = v end
            end
        end
        if not cfg.REBORN_ARRANGEMENTS_IMPORTED and (not cfg.CURRENT_PROFILE or cfg.CURRENT_PROFILE == "") and cfg.CURRENT_ARRANGEMENT and VUHDO_getProfileNamed(cfg.CURRENT_ARRANGEMENT) then
            cfg.CURRENT_PROFILE = cfg.CURRENT_ARRANGEMENT
        end
        if cfg.AUTO_ARRANGEMENTS or cfg.CURRENT_ARRANGEMENT then cfg.REBORN_ARRANGEMENTS_IMPORTED = true end
        for _, key in ipairs(tAutoProfileIndices) do
            migrateIndex(VUHDO_CONFIG.AUTO_PROFILES, tonumber(key), key)
        end
    end
    for i = 1, 2 do migrateIndex(VUHDO_SPEC_LAYOUTS, i, tostring(i)) end
end

function VUHDO_getAutoProfile()
	tNumMembers = 1;
	if (GetNumRaidMembers() > 0 or VUHDO_IS_CONFIG) then
		tNumMembers = GetNumRaidMembers();

		if (not VUHDO_IS_SHOWN_BY_GROUP and VUHDO_CONFIG["SHOW_PANELS"]) then
			VUHDO_IS_SHOWN_BY_GROUP = true;
			VUHDO_timeReloadUI(0.1);
		end
	elseif (GetNumPartyMembers() > 0) then
		tNumMembers = GetNumPartyMembers() + 1;

		if (not VUHDO_IS_SHOWN_BY_GROUP) then
			if (not VUHDO_CONFIG["HIDE_PANELS_PARTY"] and VUHDO_CONFIG["SHOW_PANELS"]) then
				VUHDO_IS_SHOWN_BY_GROUP = true;
				VUHDO_timeReloadUI(0.1);
			end
		else
			if (VUHDO_CONFIG["HIDE_PANELS_PARTY"]) then
				VUHDO_IS_SHOWN_BY_GROUP = false;
				VUHDO_timeReloadUI(0.1);
			end
		end
	else
		if (not VUHDO_IS_SHOWN_BY_GROUP) then
			if (not VUHDO_CONFIG["HIDE_PANELS_SOLO"] and VUHDO_CONFIG["SHOW_PANELS"]) then
				VUHDO_IS_SHOWN_BY_GROUP = true;
				VUHDO_timeReloadUI(0.1);
			end
		else
			if (VUHDO_CONFIG["HIDE_PANELS_SOLO"]) then
				VUHDO_IS_SHOWN_BY_GROUP = false;
				VUHDO_timeReloadUI(0.1);
			end
		end
	end

	if (VUHDO_DEBUG_AUTO_ARRANG ~= nil) then
		tNumMembers = VUHDO_DEBUG_AUTO_ARRANG;
	end

	if (tNumMembers == 1) then
		table.wipe(VUHDO_MAINTANK_NAMES);
	end

	VUHDO_PROFILE_CFG = VUHDO_CONFIG["AUTO_PROFILES"] or {};
	for _, tIndex in ipairs(tAutoProfileIndices) do
		if (tNumMembers <= tonumber(tIndex) and VUHDO_PROFILE_CFG[tIndex] and VUHDO_PROFILE_CFG[tIndex] ~= "" and VUHDO_getProfileNamed(VUHDO_PROFILE_CFG[tIndex])) then
			return VUHDO_PROFILE_CFG[tIndex], tNumMembers;
		end
	end

	return nil, nil;
end

VUHDO_PROFILE_MODEL_MATCH_ALL = 0;
VUHDO_PROFILE_MODEL_MATCH_CLASS = 1;
VUHDO_PROFILE_MODEL_MATCH_TOON = 2;
VUHDO_PROFILE_MODEL_MATCH_NEVER = 99;

local tIndex, tValue;
function VUHDO_getProfileNamed(aName)
	for tIndex, tValue in pairs(VUHDO_PROFILES) do
		if (type(tValue) == "table" and aName and tValue["NAME"] == aName) then
			return tIndex, tValue;
		end
	end
	return nil, nil;
end

local function profileBindings()
    return {
        MOUSE = VUHDO_deepCopyTable(VUHDO_SPELL_ASSIGNMENTS),
        HOSTILE_MOUSE = VUHDO_deepCopyTable(VUHDO_HOSTILE_SPELL_ASSIGNMENTS),
        KEYS = VUHDO_deepCopyTable(VUHDO_SPELLS_KEYBOARD),
        LAYOUT = VUHDO_SPEC_LAYOUTS.selected or ""
    }
end

local function restoreBindings(profile)
    if profile.ORIGINATOR_CLASS ~= VUHDO_PLAYER_CLASS then return end
    local saved = profile.BINDINGS
    if type(saved) ~= "table" then return end
    if type(saved.MOUSE) == "table" then VUHDO_SPELL_ASSIGNMENTS = VUHDO_deepCopyTable(saved.MOUSE) end
    if type(saved.HOSTILE_MOUSE) == "table" then VUHDO_HOSTILE_SPELL_ASSIGNMENTS = VUHDO_deepCopyTable(saved.HOSTILE_MOUSE) end
    if type(saved.KEYS) == "table" then VUHDO_SPELLS_KEYBOARD = VUHDO_deepCopyTable(saved.KEYS) end
    if type(VUHDO_SPEC_LAYOUTS) == "table" then
        local name = saved.LAYOUT
        VUHDO_SPEC_LAYOUTS.selected = name and VUHDO_SPELL_LAYOUTS and VUHDO_SPELL_LAYOUTS[name] and name or ""
    end
end

local function VUHDO_createNewProfile(aName)
	local _, tProfile = VUHDO_getProfileNamed(VUHDO_CONFIG["CURRENT_PROFILE"]);
	return {
		["NAME"] = aName,
        ["BINDINGS"] = profileBindings(),
		["LOCKED"] = tProfile ~= nil and tProfile["LOCKED"],
		["ORIGINATOR_CLASS"] = VUHDO_PLAYER_CLASS,
		["ORIGINATOR_TOON"] = VUHDO_PLAYER_NAME,
		["CONFIG"] = VUHDO_deepCopyTable(VUHDO_CONFIG),
		["PANEL_SETUP"] = VUHDO_deepCopyTable(VUHDO_PANEL_SETUP),
		["POWER_TYPE_COLORS"] = VUHDO_deepCopyTable(VUHDO_POWER_TYPE_COLORS),
		["SPELL_CONFIG"] = VUHDO_deepCopyTable(VUHDO_SPELL_CONFIG),
		["BUFF_SETTINGS"] = VUHDO_deepCopyTable(VUHDO_BUFF_SETTINGS),
		["BUFF_ORDER"] = VUHDO_deepCopyTable(VUHDO_BUFF_ORDER),
		["INDICATOR_CONFIG"] = VUHDO_deepCopyTable(VUHDO_INDICATOR_CONFIG)
	};

end

local function VUHDO_createNewProfileName(aName)
	local tIdx = 1;
	local tProfile = {};
	local tPrefix = VUHDO_PLAYER_NAME .. ": ";

	while (tProfile ~= nil) do
		tNewName = tPrefix .. aName;
		_, tProfile = VUHDO_getProfileNamed(tNewName);

		tIdx = tIdx + 1;
		tPrefix = VUHDO_PLAYER_NAME .. "(" .. tIdx .. "): ";
	end
	return tNewName;
end

local VUHDO_TARGET_PROFILE_NAME = nil;

local function VUHDO_askSaveProfileCallback(aButtonNum)
	if (1 == aButtonNum) then -- Copy
		VUHDO_TARGET_PROFILE_NAME = VUHDO_createNewProfileName(VUHDO_TARGET_PROFILE_NAME);
		VUHDO_CONFIG["CURRENT_PROFILE"] = VUHDO_TARGET_PROFILE_NAME;
	elseif (2 == aButtonNum) then -- Overwrite
	elseif (3 == aButtonNum) then -- Discard
		return;
	end

	local tIndex = VUHDO_getProfileNamed(VUHDO_TARGET_PROFILE_NAME);
	if (tIndex == nil) then
		tIndex = #VUHDO_PROFILES + 1;
	end

	VUHDO_PROFILES[tIndex] = VUHDO_createNewProfile(VUHDO_TARGET_PROFILE_NAME);
	VUHDO_Msg(VUHDO_I18N_PROFILE_SAVED .. "\"" .. VUHDO_TARGET_PROFILE_NAME .. "\"");
	VUHDO_updateProfileSelectCombo();
end

function VUHDO_saveProfile(aName)
	local tExistingIndex, tExistingProfile = VUHDO_getProfileNamed(aName);
	if (tExistingProfile ~= nil) then
		VUHDO_TARGET_PROFILE_NAME = aName;

		if (tExistingProfile["ORIGINATOR_TOON"] ~= VUHDO_PLAYER_NAME and not VUHDO_CONFIG["IS_ALWAYS_OVERWRITE_PROFILE"]) then

			VuhDoThreeSelectFrameText:SetText(VUHDO_I18N_PROFILE_OVERWRITE_1 .. " \"" .. aName .. "\" " .. VUHDO_I18N_PROFILE_OVERWRITE_2 .. " (" .. (tExistingProfile["ORIGINATOR_TOON"] or "?") .. ")." .. VUHDO_I18N_PROFILE_OVERWRITE_3);
			VuhDoThreeSelectFrameButton1:SetText(VUHDO_I18N_COPY);
			VuhDoThreeSelectFrameButton2:SetText(VUHDO_I18N_OVERWRITE);
			VuhDoThreeSelectFrameButton3:SetText(VUHDO_I18N_DISCARD);
			VuhDoThreeSelectFrame:SetAttribute("callback", VUHDO_askSaveProfileCallback);
			VuhDoThreeSelectFrame:Show();
		else
			VUHDO_askSaveProfileCallback(2);
		end
	else
		VUHDO_TARGET_PROFILE_NAME = aName;
		VUHDO_askSaveProfileCallback(2);
	end
end

function VUHDO_saveCurrentProfile()
	local _, tProfile = VUHDO_getProfileNamed(VUHDO_CONFIG["CURRENT_PROFILE"]);
	if (tProfile ~= nil and not tProfile["LOCKED"]) then
		VUHDO_saveProfile(VUHDO_CONFIG["CURRENT_PROFILE"]);
	end
end

function VUHDO_saveCurrentProfilePanelPosition(aPanelNum)
	local _, tProfile = VUHDO_getProfileNamed(VUHDO_CONFIG["CURRENT_PROFILE"]);
	if tProfile and not tProfile.LOCKED and type(tProfile.PANEL_SETUP) == "table" then
        if type(tProfile.PANEL_SETUP[aPanelNum]) ~= "table" then tProfile.PANEL_SETUP[aPanelNum] = {} end
		tProfile["PANEL_SETUP"][aPanelNum]["POSITION"] = VUHDO_deepCopyTable(VUHDO_PANEL_SETUP[aPanelNum]["POSITION"]);
	end
end

local function VUHDO_isProfileRuleAllowed(tRule, aClass, aToon)
	if (VUHDO_PROFILE_MODEL_MATCH_ALL == tRule) then
		return true;
	elseif (VUHDO_PROFILE_MODEL_MATCH_CLASS == tRule) then
		return VUHDO_PLAYER_CLASS == aClass;
	elseif (VUHDO_PROFILE_MODEL_MATCH_TOON == tRule) then
		return VUHDO_PLAYER_NAME == aToon;
	elseif (VUHDO_PROFILE_MODEL_MATCH_NEVER == tRule) then
		return false;
	else
		return true;
	end
end

local VUHDO_PER_PANEL_PROFILE_MODEL = {
	["-root-"] = VUHDO_PROFILE_MODEL_MATCH_ALL
}

local VUHDO_PROFILE_MODEL = {
	["CONFIG"] = {
		["-root-"] = VUHDO_PROFILE_MODEL_MATCH_ALL,
		["RANGE_SPELL"] = VUHDO_PROFILE_MODEL_MATCH_NEVER,
		["RANGE_PESSIMISTIC"] = VUHDO_PROFILE_MODEL_MATCH_NEVER,
		["CURRENT_PROFILE"] = VUHDO_PROFILE_MODEL_MATCH_NEVER,
		["IS_CLIQUE_COMPAT_MODE"] = VUHDO_PROFILE_MODEL_MATCH_NEVER,
		["REBORN_ARRANGEMENTS_IMPORTED"] = VUHDO_PROFILE_MODEL_MATCH_NEVER,
        ["AUTO_ARRANGEMENTS"] = VUHDO_PROFILE_MODEL_MATCH_NEVER,
        ["CURRENT_ARRANGEMENT"] = VUHDO_PROFILE_MODEL_MATCH_NEVER,
        ["AUTO_PROFILES"] = {
			["-root-"] = VUHDO_PROFILE_MODEL_MATCH_NEVER
		},
		["CLUSTER"] = {
			["-root-"] = VUHDO_PROFILE_MODEL_MATCH_CLASS
		}
	},

	["PANEL_SETUP"] = {
		["-root-"] = VUHDO_PROFILE_MODEL_MATCH_ALL,

		["HOTS"] = {
			["-root-"] = VUHDO_PROFILE_MODEL_MATCH_ALL,

			["SLOTS"] = {
				["-root-"] = VUHDO_PROFILE_MODEL_MATCH_CLASS
			},

			["SLOTCFG"] = {
				["-root-"] = VUHDO_PROFILE_MODEL_MATCH_CLASS
			}
		},

		[1] = VUHDO_PER_PANEL_PROFILE_MODEL,
		[2] = VUHDO_PER_PANEL_PROFILE_MODEL,
		[3] = VUHDO_PER_PANEL_PROFILE_MODEL,
		[4] = VUHDO_PER_PANEL_PROFILE_MODEL,
		[5] = VUHDO_PER_PANEL_PROFILE_MODEL,
		[6] = VUHDO_PER_PANEL_PROFILE_MODEL,
		[7] = VUHDO_PER_PANEL_PROFILE_MODEL,
		[8] = VUHDO_PER_PANEL_PROFILE_MODEL,
		[9] = VUHDO_PER_PANEL_PROFILE_MODEL,
		[10] = VUHDO_PER_PANEL_PROFILE_MODEL
	},

	["POWER_TYPE_COLORS"] = {
		["-root-"] = VUHDO_PROFILE_MODEL_MATCH_ALL
	},

	["SPELL_CONFIG"] = {
		["-root-"] = VUHDO_PROFILE_MODEL_MATCH_TOON
	},

	["BUFF_SETTINGS"] = {
		["-root-"] = VUHDO_PROFILE_MODEL_MATCH_CLASS,

		["CONFIG"] = {
			["-root-"] = VUHDO_PROFILE_MODEL_MATCH_ALL
		}
	},

	["BUFF_ORDER"] = {
		["-root-"] = VUHDO_PROFILE_MODEL_MATCH_CLASS
	},

	["INDICATOR_CONFIG"] = {
		["-root-"] = VUHDO_PROFILE_MODEL_MATCH_ALL
	}
};

local tOriginatorClass, tOriginatorToon
local function VUHDO_smartLoadFromProfile(dest, source, model, inherited)
    if type(source) ~= "table" then return dest end
    if type(dest) ~= "table" then dest = {} end
    local root = model and model["-root-"] or inherited
    for key, value in pairs(source) do
        local sub = model and model[key]
        local rule = type(sub) == "number" and sub or root
        if type(value) == "table" then
            if type(sub) == "table" or VUHDO_isProfileRuleAllowed(rule, tOriginatorClass, tOriginatorToon) then
                if dest[key] == nil or type(dest[key]) == "table" then
                    dest[key] = VUHDO_smartLoadFromProfile(dest[key], value, type(sub) == "table" and sub or nil, rule)
                end
            end
        elseif type(dest[key]) ~= "table" and type(sub) ~= "table" and VUHDO_isProfileRuleAllowed(rule, tOriginatorClass, tOriginatorToon) then
            dest[key] = value
        end
    end
    return dest
end

local function VUHDO_fixDominantProfileSettings(profile)
    local panels = profile.PANEL_SETUP
    if type(panels) ~= "table" or type(VUHDO_PANEL_SETUP) ~= "table" then return end
    for i = 1, VUHDO_MAX_PANELS do
        local src, dst = panels[i], VUHDO_PANEL_SETUP[i]
        if type(src) == "table" and type(src.MODEL) == "table" and type(dst) == "table" and type(dst.MODEL) == "table" then
            if src.MODEL.groups == nil then
                dst.MODEL.groups = nil
            elseif type(src.MODEL.groups) == "table" then
                dst.MODEL.groups = VUHDO_deepCopyTable(src.MODEL.groups)
            end
        end
    end
    if type(panels.HOTS) == "table" and type(panels.HOTS.SLOTS) == "table" and type(VUHDO_PANEL_SETUP.HOTS) == "table" and VUHDO_PLAYER_CLASS == tOriginatorClass then
        VUHDO_PANEL_SETUP.HOTS.SLOTS = VUHDO_deepCopyTable(panels.HOTS.SLOTS)
    end
end

function VUHDO_loadProfileNoInit(aName)
	local tIndex, tProfile = VUHDO_getProfileNamed(aName);
	if (tIndex == nil) then
		VUHDO_Msg(VUHDO_I18N_ERROR_NO_PROFILE .. "\"" .. aName .. "\" !", 1, 0.4, 0.4);
		return;
	end

	tOriginatorClass = tProfile["ORIGINATOR_CLASS"];
	tOriginatorToon = tProfile["ORIGINATOR_TOON"];

	VUHDO_CONFIG = VUHDO_smartLoadFromProfile(VUHDO_CONFIG, tProfile["CONFIG"], VUHDO_PROFILE_MODEL["CONFIG"], VUHDO_PROFILE_MODEL_MATCH_ALL);
	VUHDO_PANEL_SETUP = VUHDO_smartLoadFromProfile(VUHDO_PANEL_SETUP, tProfile["PANEL_SETUP"], VUHDO_PROFILE_MODEL["PANEL_SETUP"], VUHDO_PROFILE_MODEL_MATCH_ALL);
	VUHDO_POWER_TYPE_COLORS = VUHDO_smartLoadFromProfile(VUHDO_POWER_TYPE_COLORS, tProfile["POWER_TYPE_COLORS"], VUHDO_PROFILE_MODEL["POWER_TYPE_COLORS"], VUHDO_PROFILE_MODEL_MATCH_ALL);
	VUHDO_SPELL_CONFIG = VUHDO_smartLoadFromProfile(VUHDO_SPELL_CONFIG, tProfile["SPELL_CONFIG"], VUHDO_PROFILE_MODEL["SPELL_CONFIG"], VUHDO_PROFILE_MODEL_MATCH_ALL);
	VUHDO_BUFF_SETTINGS = VUHDO_smartLoadFromProfile(VUHDO_BUFF_SETTINGS, tProfile["BUFF_SETTINGS"], VUHDO_PROFILE_MODEL["BUFF_SETTINGS"], VUHDO_PROFILE_MODEL_MATCH_ALL);
	VUHDO_BUFF_ORDER = VUHDO_smartLoadFromProfile(VUHDO_BUFF_ORDER, tProfile["BUFF_ORDER"], VUHDO_PROFILE_MODEL["BUFF_ORDER"], VUHDO_PROFILE_MODEL_MATCH_ALL);
	VUHDO_INDICATOR_CONFIG = VUHDO_smartLoadFromProfile(VUHDO_INDICATOR_CONFIG, tProfile["INDICATOR_CONFIG"], VUHDO_PROFILE_MODEL["INDICATOR_CONFIG"], VUHDO_PROFILE_MODEL_MATCH_ALL);

	VUHDO_fixDominantProfileSettings(tProfile);
    restoreBindings(tProfile)
	VUHDO_CONFIG["CURRENT_PROFILE"] = aName;
	return true
end

function VUHDO_loadProfile(aName)
	if InCombatLockdown() then
        VUHDO_pendingProfile = aName
        return
    end
    if not VUHDO_loadProfileNoInit(aName) then return end
    VUHDO_loadVariables()
    VUHDO_initAllBurstCaches()
    VUHDO_initFromSpellbook()
    VUHDO_initKeyboardMacros()
    VUHDO_initBuffs()
	VUHDO_initPanelModels();
	VUHDO_initDynamicPanelModels();
	VUHDO_registerAllBouquets();
	VUHDO_initAllEventBouquets();
	VUHDO_initDebuffs();
	VUHDO_reloadUI();
	VUHDO_resetTooltip();
	VUHDO_initBlizzFrames();
	if (VUHDO_initCustomDebuffComboModel ~= nil) then
		VUHDO_initCustomDebuffComboModel();
	end
    VUHDO_Msg(VUHDO_I18N_PROFILE_LOADED .. aName)
end

--[[
local Arrangement;
local tProfile;
local tCnt;
local tName;
function VUHDO_importSkinsArrangements()
	VUHDO_SKINS = nil;
	VUHDO_CONFIG["CURRENT_SKIN"] = nil;

	if (VUHDO_ARRANGEMENTS ~= nil) then
		for _, tArrangement in pairs(VUHDO_ARRANGEMENTS) do
			tName = tArrangement["NAME"];
			if (VUHDO_getProfileNamed(tName) == nil) then
				tProfile = {
					["NAME"] = tName,
					["ORIGINATOR_CLASS"] = -1,
					["ORIGINATOR_TOON"] = "*ImportBot*",
					["PANEL_SETUP"] = {},
					["BUFF_SETTINGS"] = {}
				};

				for tCnt = 1, VUHDO_MAX_PANELS do
					tProfile["PANEL_SETUP"][tCnt] = VUHDO_deepCopyTable(tArrangement["DATA"][tCnt]);
				end

				tProfile["BUFF_SETTINGS"]["CONFIG"] = VUHDO_deepCopyTable(tArrangement["DATA"]["BUFF_CONFIG"]);
				tinsert(VUHDO_PROFILES, tProfile);
				-- VUHDO_Msg("Profile import: " .. tName);
			end
		end
		if (VUHDO_CONFIG["AUTO_ARRANGEMENTS"] ~= nil) then
			VUHDO_CONFIG["AUTO_PROFILES"] = VUHDO_deepCopyTable(VUHDO_CONFIG["AUTO_ARRANGEMENTS"]);
			VUHDO_CONFIG["AUTO_ARRANGEMENTS"] = nil;
		end

		VUHDO_ARRANGEMENTS = nil;
		VUHDO_CONFIG["CURRENT_ARRANGEMENT"] = nil
	end
end
--]]
