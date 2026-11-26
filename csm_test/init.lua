core.log("action", "[CSM TEST] init.lua loaded!")

core.register_on_mods_loaded(function()
    core.display_chat_message(
        "[CSM TEST] Client-side mod loaded successfully!"
    )
end)