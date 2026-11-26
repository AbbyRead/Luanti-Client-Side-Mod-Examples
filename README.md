# Luanti Client-Side Mod Demos

A collection of lightweight client-side mods (CSMs) that add navigation tools, HUD information, alerts, tracking features, and chat utilities.

See [CSM_SETUP.md](CSM_SETUP.md) for some actual help on getting these to work for you. Client-side modding is rough when it comes to support right now.

## Navigation and Position Tools

- **`waypoint_trail`** – Automatically saves periodic waypoints as you travel, keeping the latest 20 locations. Use `.trail list` to view them or `.trail clear` to remove them.
- **`named_waypoint_manager`** – Lets you create, list, delete, and check named waypoints with `.wp` commands. Shows distance and direction to saved locations without teleporting.
- **`coord_hud`** – Displays your current X, Y, and Z coordinates in a continuously updating HUD.
- **`node_info`** – Shows the name and coordinates of the node you're looking at.
- **`position_bookmark`** – Saves a single persistent position bookmark, with commands to view its location, check distance, or clear it.
- **`compass_hud`** – Displays your horizontal facing direction as a compass heading and precise angle in degrees.
- **`altitude_tracker`** – Shows your current altitude and highest altitude reached, saving your personal record between sessions.
- **`node_search`** – Adds `.find` to search for nearby nodes by name and display their closest matches, distances, and coordinates.
- **`minimap_shortcuts`** – Adds `.map` commands to toggle the minimap and change its mode or shape.

## HUD and Player Status

- **`wielded_item_info`** – Displays the currently held item's name and stack count.
- **`light_level`** – Shows the current light level at the player's head position.
- **`speedometer`** – Displays horizontal movement speed in nodes per second.
- **`fall_detector`** – Shows a warning when the player falls faster than a configurable speed threshold.
- **`breath_warning`** – Displays a warning when the player's breath reaches a configured low level.
- **`low_health_warning`** – Displays a blinking warning when health drops below 5 HP.
- **`damage_indicator`** – Briefly displays a warning when the player takes damage.
- **`liquid_detector`** – Indicates whether the player is currently in stable liquid.
- **`session_timer`** – Tracks elapsed session time in the HUD, with a `.session` command to check it in chat.
- **`server_info_hud`** – Displays server connection details, including the address, IP, port, and protocol version. Also provides a `.serverinfo` command.

## Statistics and Tracking

- **`mining_stats`** – Tracks total nodes mined and counts by node type. Use `.mined` to view the total and your five most-mined node types.
- **`placement_stats`** – Tracks total node placements and counts by node type. Use `.placed` to view the total and your five most-placed node types.
- **`jump_counter`** – Counts individual jumps during the current session and provides `.jumps reset` to clear the counter.

## Chat Utilities

- **`chat_notifications`** – Watches incoming chat for selected keywords and displays matching messages as temporary HUD notifications.
- **`chat_filter`** – Hides selected repetitive server reminders and announcements, with `.chatfilter` commands to toggle filtering.

## General Utilities and Testing

- **`stop_undiggable_swing`** – Prevents repeated punching or swinging when targeting nodes that cannot be dug.
- **`csm_test`** – A basic test mod that logs a message and displays a notification when successfully loaded.

## General Notes

- Most listed mods operate client-side and provide local HUD features, tracking, or chat commands.
- Waypoints, bookmarks, and statistics are saved locally when supported by the individual mod.
- Mods that check server restrictions disable themselves when client-side mods are prohibited.
- None of these mods are designed to modify server-side gameplay or world state.