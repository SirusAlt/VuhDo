function VUHDO_activateLayout(aName)
	local layout = VUHDO_SPELL_LAYOUTS and VUHDO_SPELL_LAYOUTS[aName]
    if type(layout) ~= "table" then return end
    if type(layout.MOUSE) == "table" then VUHDO_SPELL_ASSIGNMENTS = VUHDO_deepCopyTable(layout.MOUSE) end
    if type(layout.HOSTILE_MOUSE) == "table" then VUHDO_HOSTILE_SPELL_ASSIGNMENTS = VUHDO_deepCopyTable(layout.HOSTILE_MOUSE) end
    if type(layout.KEYS) == "table" then VUHDO_SPELLS_KEYBOARD = VUHDO_deepCopyTable(layout.KEYS) end
    if type(layout.HOTS) == "table" and VUHDO_SPELL_CONFIG.IS_LOAD_HOTS then
        if layout.HOTS[1] ~= nil then
            VUHDO_PANEL_SETUP.HOTS.SLOTS = VUHDO_deepCopyTable(layout.HOTS)
        else
            VUHDO_PANEL_SETUP.HOTS = VUHDO_deepCopyTable(layout.HOTS)
        end
        VUHDO_prepareHotSlots(VUHDO_PANEL_SETUP.HOTS)
    end
    if type(layout.FIRE) == "table" then
        local fields = {T1="IS_FIRE_TRINKET_1", T2="IS_FIRE_TRINKET_2", I1="IS_FIRE_CUSTOM_1", I2="IS_FIRE_CUSTOM_2", I1N="FIRE_CUSTOM_1_SPELL", I2N="FIRE_CUSTOM_2_SPELL"}
        for k, field in pairs(fields) do
            if layout.FIRE[k] ~= nil then VUHDO_SPELL_CONFIG[field] = layout.FIRE[k] end
        end
    end
    VUHDO_SPEC_LAYOUTS["selected"] = aName;
	VUHDO_Msg("Key layout \"" .. aName .. "\" successfully loaded.");

	VUHDO_loadVariables();
	VUHDO_keySetupInitBurst();
	VUHDO_macroFactoryInitBurst();
	VUHDO_initFromSpellbook();
	VUHDO_registerAllBouquets();
	VUHDO_initBuffs();
	VUHDO_initDebuffs();
	VUHDO_initKeyboardMacros();
	VUHDO_timeReloadUI(1);
end
