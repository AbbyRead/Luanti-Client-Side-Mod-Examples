# Luanti Client-Side Modding (CSM): Setup and Practical Notes

## What client-side modding can do

Luanti supports client-side mods (CSMs), which run on the player's client rather than on the server.

CSMs can be useful for changing or extending client behavior that is difficult or impossible to achieve through ordinary server-side modding. What got me into this was that I wanted to stop my character from repeatedly punching an unbreakable node while holding left-click. It's simply not doable via normal modding because that's player-controlled immediate visuals that the engine's too stupid to hold itself back from doing.

A lot of what CSM seems to be is centered around mitigating processing cost to the server for things that only benefit one person. But there are also cases like this where you literally can't do a thing from the server (or at least not solely). So keep an open mind, and I will too. I really hope CSM comes along farther and faster now that we might be getting server-sent client-side mods. Some day.

Fun fact: The built-in `builtin` component is technically a client-side mod as well (see `network/networkprotocol.h` in the luanti repo).

**Official API reference:**  
https://github.com/luanti-org/luanti/blob/master/doc/client_lua_api.md

This is the only official documentation source for client-side modding that I know of. A lot of what you read here is on there too. It's worth a look; check it out.

## Enabling client-side modding

Add the following settings to `minetest.conf`:

```ini
enable_client_modding = true
csm_restriction_flags = 54 # Modify to suit your needs
```

The first setting enables client-side modding.

The second changes which CSM capabilities are restricted. In this example, the goal is to remove the restriction on reading node definitions (`READ_NODEDEFS`), which allows a client mod to inspect node definitions and check properties (such as whether a block is unbreakable). This is needed for the `stop_undiggable_swing` clientmod to work. Other restrictions have values to keep or remove from the total set. If a restriction is set, that feature _will not work_ as a client-side mod. If you're playing on multiplayer, it's up to the server admin what's permitted.

### Understanding `csm_restriction_flags`

CSM restrictions are controlled by a bitfield. Each restriction corresponds to a bit with its own numeric value.

The relevant enum from Luanti's `network/networkprotocol.h` is:

| Flag | Hex value | Decimal value | Meaning |
|---|---:|---:|---|
| `CSM_RF_NONE` | `0x00000000` | 0 | No restrictions |
| `CSM_RF_LOAD_CLIENT_MODS` | `0x00000001` | 1 | Disable client-provided mods and, currently, `builtin` |
| `CSM_RF_CHAT_MESSAGES` | `0x00000002` | 2 | Disable chat message sending from CSM |
| `CSM_RF_READ_ITEMDEFS` | `0x00000004` | 4 | Disable item definition lookups |
| `CSM_RF_READ_NODEDEFS` | `0x00000008` | 8 | Disable node definition lookups |
| `CSM_RF_LOOKUP_NODES` | `0x00000010` | 16 | Limit node lookups |
| `CSM_RF_READ_PLAYERINFO` | `0x00000020` | 32 | Disable player information lookups |

The important thing to understand is that these values are bit flags, but `minetest.conf` expects the combined result as a **decimal integer**.

For example:

- The default value of `62` is `2 + 4 + 8 + 16 + 32`. All the listed restrictions other than `LOAD_CLIENT_MODS` are enabled.
- A value of `63` sets all six individual restriction bits, including the one that disables client mods (and `builtin`).
- A value of `54` is `2 + 4 + 16 + 32`. This leaves `READ_NODEDEFS` unrestricted while retaining the other restrictions and leaving `LOAD_CLIENT_MODS` unrestricted.

In binary, `54` is `110110`, corresponding to the restriction bits `0x20`, `0x10`, `0x04`, and `0x02`.

**Configuration gotcha:** The setting is parsed as a decimal number. Do not use hexadecimal notation such as:

```ini
csm_restriction_flags = 0x3F # This is bad. Bad bad bad.
```

When you do this, the parser just stops at the first non-digit, evaluates what it got, and thus, treats it as zero restrictions rather than the hexadecimal value the writer probably intended. Binary-prefix notation (`0b...`) similarly truncates to zero and should not be used. Only use decimal values (base 10) until the Luanti devs start supporting CSM better in regards like this here right here.

Use decimal values instead. A programming calculator can help convert the bitwise combination into decimal.

## Installing and enabling a client mod

Download and unzip this repo, `clientmods.zip` or whatever, as `clientmods/` into your Luanti home folder. Probably `minetest` somewhere. It's different on different OSes and depending on if it's a run-in-place installation. You can easily find it by just starting Luanti, clicking the About tab, and then clicking Open User Data Directory. So yeah, put clientmods/ in there.

Then make sure you edit the mods.conf to enable or disable client mods to your liking.

Each entry needs a `load_mod_` concatenated with the mod's name and then ` = true` for it to be enabled.

For example, to enable a mod named `csm_test`:

```ini
load_mod_csm_test = true
```

**Common mistake:** Writing only `csm_test = true` does not enable it. The `load_mod_` prefix _is_ required.

## Client-side chat commands

Client-side chat commands use a dot (`.`) prefix rather than the slash (`/`) commonly used for server-side commands. Nowhere is this documented (which I found mildly infuriating). chefZander tells me this is common knowledge in the gaming world. This does not make me feel better.

For example:

```text
.pos show
```

The corresponding slash-prefixed command:

```text
/pos show
```

is treated as a server-side command instead.

## Practical takeaways

- CSM is worth investigating when a desired client behavior is difficult or impossible to implement through server-side mods alone.
- The official `client_lua_api.md` documentation is the main starting point for the API.
- Enable CSM with `enable_client_modding = true`.
- Check `csm_restriction_flags` when a client mod cannot access a particular API capability.
- Restriction flags are combined using bitwise values but entered into the configuration as a decimal integer.
- Use the `load_mod_` prefix when enabling a client mod in `mods.conf`.
- Use a dot prefix for client-side chat commands.
- You could probably use this stuff to make cheat mods with.
- You can make the game look and feel better and be more responsive, have more feedback.
- Get more people excited for SSCSM so that it might actually get some support and some fire behind it!