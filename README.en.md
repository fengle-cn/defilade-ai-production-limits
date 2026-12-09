# AI Production Limits · All Units

Automatically detects the enemy factions of the current match and lets you ban any unit the enemy AI can produce — vehicles, infantry squad cards and individual soldier classes. Only the AI is affected; your own production is untouched.

## Usage

1. Press `F4` in a match (menu; `Esc` closes it).
2. Tick the units you want banned. The header shows which enemies were detected (e.g. "Team 1 · East (Red)"). With several AI teams (spectating AI-vs-AI, 2v2), team tabs appear at the top: `All AI (shared)` applies to every AI, `Team 0`/`Team 1` apply on top of it for that team only. Note the vehicle roster is faction-level, so two AI teams of the same faction share one vehicle ban table; queue interception stays per team.
3. Quick buttons: `Ban all`, `Allow all`, `Restore defaults` (ten RED vehicles), `Vehicles only`.

Settings persist in `user://ai_limits_all.cfg`.

F4 is free: F6 compact HUD, F7 hide HUD, F8 speed bar, F11 screenshot belong to other modules.

## How it works (three layers, all real)

1. **Roster erase** — banned vehicles are removed from the enemy faction's `Faction.ROSTER`, so the AI general never picks them.
2. **Start sweep** — banned vehicles already spawned at match start are removed.
3. **Queue watchdog** — every 0.4 s the enemy barracks/factory/quarters queues are scanned; banned entries are cancelled and fully refunded (supply + manpower).

## Compatibility

No `project.binary` replacement, no pck edits: a single script node, safe alongside other workshop mods (localization, co-op unlock, spectator HUD).

MIT License — see [LICENSE](LICENSE).
