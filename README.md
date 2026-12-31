# Wrong Friend

![Wrong Friend](<Branding/Thumbnail 1, who is it.png>)

A social deception game for Roblox, set in a neon mall after closing time. One player is the **Copycat** and can look exactly like any friend. The others remember who took what, do jobs, test suspects with a **Memory Check** and try to get out when the lights go off.

It is my second Roblox game. Built with Claude Code.

| | |
|---|---|
| ![Fountain](<Branding/Screenshots/Fountain.jpg>) | ![Shop doors](<Branding/Screenshots/Shop doors.jpg>) |
| ![Arcade](<Branding/Screenshots/Arcade.jpg>) | ![Food court](<Branding/Screenshots/Food court.jpg>) |

## How a round works

1. Everyone picks a souvenir and a drink at the fountain. Those are the first memories.
2. Friends do jobs. Every two jobs earn one Memory Check.
3. The Copycat studies a friend, copies their look, and tries to catch people.
4. A shared list shows who was seen where. Someone in two places at once is a clue.
5. A Memory Check asks the suspect about the person they look like. A Copycat who answers wrong loses the mask and can be tagged.
6. At lights out, enough friends must reach an exit.

## What is in it

- About 14,000 lines of Luau in 73 scripts
- The server decides roles, jobs, catches, Checks and wins, and tells each player only what they may know
- Four job mini-games, bots, special rounds, coins, levels and a shop for looks
- Layouts for computer, tablet and phone
- 3D models made in Blender from Python scripts, plus the scripts that place them in the game

## State

Work in progress and not published. Tested in Roblox Studio with bots, up to 8 separate test players and simulated phones. A group of real people has not played it yet. Details and known problems are in [Status.md](Status.md).

## Where to look

| Path | What |
|---|---|
| [`src/`](src) | All scripts |
| [`Checks.luau`](src/ServerScriptService/Modules/Checks.luau), [`Disguise.luau`](src/ServerScriptService/Modules/Disguise.luau), [`Round.luau`](src/ServerScriptService/Modules/Round.luau) | The heart of the game |
| [`Game Design Document.md`](<Game Design Document.md>) | The rules and the reasons behind them |
| [`Blender/`](Blender) | 3D models, their scripts and pictures |
| [`Branding/`](Branding) | Icon, thumbnails and screenshots |
| `Roadmap.md`, `Launch Plan.md`, `Monetization Plan.md`, `Tester Guide.md`, `Release Checklist.md` | Plans |
| `Place1.rbxl` | An old copy. The current game is on Roblox (private). |
