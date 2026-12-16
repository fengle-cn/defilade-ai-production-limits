# AI Production Limits · All Units

Automatically detects the enemy factions of the current match and lets you ban any unit the enemy AI can produce — vehicles, infantry squad cards, individual soldier classes and support strikes. Only the AI is affected; your own production is untouched.

Since 1.6.0 (official v0.1.241) it supports the Western, Eastern and Rebel factions together, including multi-faction matches with three or six sides: all enemy factions are listed and every entry is tagged with its faction.

## Usage

1. Press `F4` in a match (menu; `Esc` closes it).
2. Click anywhere on a row (the checkbox square or the text) to toggle it: **orange ✓ + `[禁止]`** = AI cannot produce it; **empty box + `[允许]`** = AI may produce it. The header shows which enemies were detected (e.g. "Team 1 · East (Red)"). With several AI teams (spectating AI-vs-AI, 2v2), team tabs appear at the top: `All AI (shared)` applies to every AI, `Team 0`/`Team 1` apply on top of it for that team only. Note the vehicle roster is faction-level, so two AI teams of the same faction share one vehicle ban table; queue interception stays per team.
3. The top `启用限制 —— 当前：已开启/已暂停` row is the master switch. Paused: the list is dimmed and no rules apply (your ticked settings are kept). Enabled again: rules take effect immediately.
4. Quick buttons: `Ban all` / `Allow all` (`本队全部禁止` / `本队全部允许` on a team tab — they affect only the current tab), `Restore defaults` (ten RED vehicles), `Vehicles only`.

Since 1.5.1 the menu keeps processing input while the game is paused (tactical pause / pause menu).

Since 1.6.3 the no-workshop package bundles DefiladeSE 1.1.3 as its native bootstrap: press F9 for the DefiladeSE mod menu (to confirm the mod loaded) and F4 in a match for this mod's panel.

Settings persist in `user://ai_limits_all.cfg`.

F4 is free: F6 compact HUD, F7 hide HUD, F8 speed bar, F11 screenshot belong to other modules.

## Support strikes (since 1.6.2)

The `Support` section can ban six AI support types: airstrike (legacy bomber), A-10 / SU-35 strike, guided bomb, mine drop, napalm and one-way drone (Shahed). Support units queued at the helipad are cancelled and refunded by the queue watchdog; support already launched is identified by its aircraft/payload in `game.bombers`, removed immediately and refunded at its supply cost. Player support is never touched. Tactical nuke is not in this list.

## How it works (four layers, all real)

1. **Roster erase** — banned vehicles are removed from the enemy faction's `Faction.ROSTER`, so the AI general never picks them.
2. **Start sweep** — banned vehicles already spawned at match start are removed.
3. **Queue watchdog** — every 0.4 s the enemy barracks/factory/quarters queues are scanned; banned entries are cancelled and fully refunded (supply + manpower).
4. **Support removal** — every 0.4 s `game.bombers` is scanned; banned AI support aircraft (legacy airstrike, A-10 / SU-35, JDAM, mine drop, napalm, Shahed) are retired with `retire_bomber` and refunded at their supply cost. Player aircraft are skipped.

## Compatibility

No `project.binary` replacement, no pck edits: a single script node, safe alongside other workshop mods (localization, co-op unlock, spectator HUD). The no-workshop package uses the DefiladeSE 1.1.3 native bootstrap (replaces the `libsentry` bootstrap DLL and installs `mods\DefiladeSE`) and only installs DefiladeSE plus this mod; when DefiladeSE 1.1.3 is already present it only installs `mods\ai_all_units`.

MIT License — see [LICENSE](LICENSE).
