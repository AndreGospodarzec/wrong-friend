# Wrong Friend: Status

Updated 2026-12-29 (visual overhaul and sliding doors). Marks: Not started, In progress, Implemented (built, not fully tested), Tested (in Studio), Approved (by the owner), Blocked.

**"Tested" means Studio with bots, simulated players or simulated devices. No real person, real phone, controller or published server has tested this game yet.**

## 1. Current state
A complete round can be played from lobby to reveal and back. The place is on Roblox (133737105483572), private and not published. Last save: **version 53**. All 73 scripts in Studio are the same as in `src`.

**Continue here:** the owner plays a round and looks at the new models, then `Release Checklist.md` from step 2.

## 2. Systems
| System | State |
|---|---|
| Rounds, roles, win rules, leaving and joining | Tested |
| Recovery: script error, stuck Check, failed avatar, falling out of the mall | Tested, except the failed avatar (Implemented) |
| Four jobs | Tested |
| Sightings, "Who is missing?", Memory Check, chase | Tested |
| Copycat: study, copy, catch. Echoes. | Tested |
| Help for stuck players | Tested |
| Special rounds | Implemented (three of five only seen to run) |
| Own movements: idle with five small habits, walk, run, jump, creeping in the dark, a work pose per job, Check, caught, two ways to win and to lose, hiding | Tested. They are in code (`BodyMotion`), nothing was uploaded. The same rules for everyone. |
| Screens on computer, tablet and phones | Tested on simulated devices |
| Controller | Implemented. Buttons fired from a script work. No real controller tried. |
| Sounds | Volumes measured. Nobody has listened yet. |
| Levels, coins, goals, achievements, saving | Tested with a pretend store and once with real storage |
| Shop with coins | Tested |
| Shop with Robux | Blocked: needs the owner's yes |
| 3D models from Blender: 8 large ones, 20 shop pieces, 10 shelf pieces | Tested. In the game, sources in `Blender/` |
| Visual overhaul: 29 more models (doors, exits, shop badges, vending machines, information stands, claw machines, boba bar, tills, make-up mirror, photo booth, headphones, stage monitors, lockers, cones, fuse boxes, mop bucket, trees, flowers, garden bench, bins) | Tested. Installed in version 53, source in `Blender/Mall fittings/` |
| Automatic glass doors in all 19 doorways (`ShopDoors`) | Tested with bots, 4 separate players and by walking through |
| Nobody sees through the arcade machines, fountain, speakers, stands or boba bar | Tested |
| Mask coins after a job, winners' cup at the Reveal, turning coins over the information stands | Tested |

## 3. Next tasks
1. Owner: play a round, look at the shops and the movements.
2. Owner: listen to the sounds and music.
3. Private test with 4 to 8 people: `Tester Guide.md`.
4. Optional, still made of simple blocks: hedges and their flower balls, balloons, sofas and tables, wooden crates and cardboard boxes in the Service hall, the pictures and floor tiles in the Photo studio, records on the wall in the Music store, the big things above the shop signs. They fit the style, so they stayed.

## 4. Known problems
- A cheat that watches every body from the start of a round can work out who is copied.
- A cheat could do a job quickly, because the device needs the answers. It can't skip one, and the server refuses impossible speed.
- If a server crashes, the last 20 seconds or so of coins can be lost.
- The owner's avatar has no head in Studio. Check on Roblox.
- On a sideways phone, open windows cover the round line.
- The help text is small on a television.
- Everything sold for coins is bought after about 40 to 50 rounds. New items will be needed.
- Test windows sometimes hang while loading. Close that one window and try again.
- Chat bubbles and voice probably don't attach to the game's bodies.

## 5. Tested in this pass
| Test | Result |
|---|---|
| Visual overhaul (version 53): two whole rounds with 5 bots, start of a third | No errors. Friends won one (escaped, also through the new south exit), the Copycat won one. |
| All four jobs at their stations, real moves | All finished. The arcade job now has the real machine model. |
| Seeing through arcade machines | Before: the game's sight check passed all four rows, and a person showed through the gap between two machines. Now: 0 of 60 positions, and nothing visible from both sides with the normal camera. Cause: the old blocks were made invisible, and `Sight` ignores invisible parts. Fix: a dark solid "Core" inside the old block. |
| Walking space | All 14 cores are completely inside blocks that were already solid. The new models are not solid. Only new obstacle: the photo booth, against the wall. |
| Sliding doors, recorded in 19 doorways for about 7 minutes | Nobody passed a door that was still shut. No flicker when someone stands on the border. Stay open while someone is in the doorway, close about a second after. Walking stays 16 studs a second, chase speed 19. |
| 4 separate players (plus 2 bots), crossing two doors from both sides | No errors, 60 frames a second in every window, doors right on every screen. This test stopped early in the main part. |
| Lights out | Doors stay open, exits shine through their new windows, machines and signs go dark. |
| Speed, 6 people, the owner's Mac, nine places | 60 frames a second everywhere, slowest frame 18.5 to 21.4 ms (was 17.5 to 18.1). Fountain: about 240 drawing steps (was 159) and 176,000 triangles (was 134,000). Not measured on a phone. |
| Models and movements (version 48): one whole round with 5 bots, lobby to Reveal, then parts of others | No errors. One real guitar job finished, five coins flew and were removed. |
| Speed with the new models, 6 people, on the owner's Mac, seven places | 60 frames a second everywhere, slowest frame 18 ms, as before. The fountain needs more drawing steps than before (159, was 100). Not measured on a phone. |
| 4, 6 and 8 separate players, two rounds each, one leaves, two join. 8 players again after the last changes. | No errors on any device. Only the Copycat gets the Copycat list. |
| 5 rounds in a row with 10 players (9 bots), normal lights out, shorter main part | No errors. Memory and number of objects stay the same. |
| Whole round on a simulated iPhone 7, upright and sideways | No text cut off |
| Shop and all six level pages on iPad, Galaxy A16 and iPhone 7 both ways | Clean. One shop button was too narrow, now fixed and checked. |
| Controller buttons, fired from a script | Shop, level and closing work |
| Escaping | Moved outside, green flash and confetti |
| All messages players can send, read again | Role, phase, distance and waits are checked by the server. Nothing new found. |
| Reward numbers, 400 pretend players | See `Launch Plan.md` |
| Models in a separate local copy of the mall | All eight load and sit right. The statue was not looked at again after the install script, and the fountain's lamps got a new place in the script afterwards. |

## 6. Still to test
Real people. Real phone and tablet. Real controller. How it sounds. Two servers and saving on the published game. A failed avatar. The Copycat falling during a chase. Special rounds Security cameras, Short memory and Double trouble in detail. Speed on a real phone with all models in: the fountain view is the heaviest.

## 7. Speed
| | Earlier today | Now |
|---|---|---|
| Parts in the mall | 6,416 | 6,542 (the street outside) |
| Draw calls | 125 to 164 | 92 (other view, so not a real saving) |
| Triangles | 127,000 to 158,000 | 87,000 (other view) |
| Pictures per second on the owner's Mac | 60, slowest 18 ms | 60, slowest 18 ms |

Nothing got slower. Nothing was removed, because it wasn't needed. The 3D models would add about 75,000 triangles in total and save some parts. A weak phone can be much slower than this Mac.

## 8. Blender
Stages: Modelled, Under review, Approved, Exported, Imported, Tested, Integrated.

| Model | Triangles | Stage |
|---|---|---|
| Copycat mask, version 2 (version 1 kept) | 3,134 | Exported, under review by the owner |
| Golden smile, Neon grin, Cracked porcelain | 4,246 / 3,506 / 3,069 | Exported, under review |
| Shop mannequin (outfit) | 11,398 | Exported, under review |
| Fountain | 14,916 | Exported, under review |
| Arcade machine | 1,776 each, 34 in the mall | Exported, under review |
| Statue of two identical friends | 8,609 | Exported, under review |

Each has a .blend file, a .glb, and pictures from all sides. `Blender/Put the models in the game.luau` puts them all in after the import. The game already looks for them: masks and the outfit use the 3D model as soon as it is there.

**Mall fittings (2026-12-29):** `build_fittings.py` makes them, `Put the fittings in the game.luau` installs them after the import. `Small changes afterwards.md` lists what was done by hand. All 29: Integrated and Tested.

## 9. Money
No Robux purchase is active. The coin shop works. Proposal in `Monetization Plan.md`.

## 10. Ready for release?
**Ready for a private test with friends. Not ready for the public**, because no real person has played it. The way there is in `Release Checklist.md`.

## 11. Owner's open choices
- May bots fill empty places in the public game?
- Jobs, Memory Check, catching, exits, rewards and special rounds still have Claude's first numbers. Decide after a round with real people.
- People who join during a round wait behind a cover until the next lobby (Claude's choice).
- Badges: the code is ready, the badges must be made on Roblox (`BadgeId` in `Progression`).

## Changes in the autonomous pass (2026-12-29)
| What | Why |
|---|---|
| Own movements and poses for everyone | Players used Roblox's standard walk |
| A street outside with "You made it out" | Escaped friends stood on an empty floor |
| Item names, titles and job signs have a largest size in pixels | One name could cover a third of a phone screen. The setting used before did nothing. |
| Controller: D-pad left opens the shop, D-pad right the level page, B closes. The buttons show the key. | Without a mouse the shop could hardly be reached |
| Guess box can be used with a controller | It couldn't be selected |
| Emotes button hides behind the Reveal on small screens | The window covered half of it |
| A little more contrast and colour in the mall, cold colours at lights out | It looked washed out |
| Green flash and confetti when you escape | It was only a line of text |
| Map names in the Reveal are bigger | 8 px was too small on a phone |
| Icon, three thumbnails, tester guide, release checklist, Robux proposal | For the private test and the launch |

Copies: `Backups/src before animations (2026-12-29)/`, `Backups/src, version 31 (2026-12-29)/`, `Backups/src, version 39 (2026-12-29)/`, and all versions on Roblox.

## Tested in the production pass (2026-12-29, earlier)
| Test | Result |
|---|---|
| Script error in the middle of a round (made on purpose) | Back to the lobby after 2 s, next round normal |
| Memory Check that never ends (made on purpose) | Round ends after 27 s |
| Falling out of the mall | New body in the mall, round goes on |
| Walled in, walking in all directions | Moved to a free spot. Walking in one direction only: nothing happens, as planned. |
| 4 separate players, one leaves mid-round, a new one joins | Needed escapes drop from 2 to 1, "Waiting for players", then a normal next round |
| 3 rounds in a row with 10 players (9 bots) | No errors. Number of objects stays the same, so nothing piles up. |
| 1,512 junk messages to all 18 remotes | No error, nothing gained |
| Cheater teleports 40 studs and sets their speed to 120 | Pulled back, server speed stays 16 |
| Win rules | 154 of 154 right |
| Saving and rewards | 27 of 27 right |
| Help window on iPhone 7, both ways | All texts fit |

## Changes in the production pass (2026-12-29)
| What | Why |
|---|---|
| Rounds recover from script errors | One error would have stopped all later rounds on that server |
| Overtime has a limit (27 s) | A Check that broke off would have kept the round going for ever |
| Avatars are tried again, then a plain look | Someone without a body couldn't play. Possibly why one six-player test never started. |
| `Unstuck`: 6 s of trying to walk in different directions moves you at most 10 studs, in the same area | Reset is hidden, so stuck players had no way out. Reset would be a way to flee. |
| Leaving saves only once | It ran twice and gave a false warning |
| `Music`: lobby and chase. Victory and defeat music. | There was none. The mall stays without music in a round, because footsteps are clues. All APM Music from Roblox's library. |
| Shop and help window no longer lie on top of each other | Bug: both could be open |
| Help cards are as high as their text | Everything fits on one page on a computer |
| Late joiners see about when they play | They saw only "You join the next one" |

Copy from before: `Backups/src before production pass (2026-12-29)/`, and version 16 on Roblox.

## Decisions

Approved on 2026-12-28:

1. "Who is missing?" and the Memory Check are the core. No voting, no emote tests.
2. Caught players become Echoes who can't catch anyone.
3. First map: neon mall.
4. Mask instead of a knife. No blood.
5. Greybox test before detailed art.
6. Official Blender connector, without disturbing Roblox Studio.
7. Separate folder and separate Roblox experience.

Also approved on 2026-12-28, with the owner's refinements:

- A. Sightings list with names, last known places and times, and no live locations
- B. One committed name per Check. Right name 12 s chase, otherwise 6 s.
- C. Real players can't fail, and questions use only what they reliably know
- D. Required escapes = ceiling(starting players / 2). Echoes never count.

Details Claude chose to make these work, to be checked in testing: marks appear after 5 s, the list keeps two sightings per name, answers in a Check stay hidden, a drink joins the souvenir at the fountain, the required number drops by one if an active friend leaves the game, and the decoy limit depends on starting players.

## What is in the place

| Where | What |
|---|---|
| `ReplicatedStorage.Shared.GameSettings` | Every number from the design document, locked while the game runs |
| `ServerScriptService.Main` | Loads and starts the server modules |
| `ReplicatedStorage.Shared.RoundState` | Public facts only: phase, end time, how many must escape and have escaped, and the result at the end |
| `ReplicatedStorage.Shared.RoleGiven` | Sends each player their own role |
| `ServerScriptService.Modules.WinRule` | The one function that decides who won |
| `ServerScriptService.Modules.Roles` | Picks the Copycat, keeps every player's group. Stays on the server. |
| `ServerScriptService.Modules.Round` | Runs the phases, gives out bodies, asks WinRule |
| `ReplicatedStorage.Shared.JobList` | Every job in one list. The top of the script says how to add one. |
| `ReplicatedStorage.Shared.JobEvent` | Messages between the job window and the server |
| `ServerScriptService.Modules.Jobs` | Makes the puzzles, checks every move, counts finished jobs. `Jobs.finishedBy` and `Jobs.onFinished` are for the Memory Check. |
| `ServerScriptService.Modules.Checks` | Memory Check: who holds one, the spotlight, the result. Inside it: `Questions`, which picks questions and keeps the right answers. |
| `ServerScriptService.Modules.People` | Everyone who takes part, real players and bots. Other modules use it to list people, send them messages and listen to requests. |
| `ServerScriptService.Modules.Bots` | The test bots: walking, seeing and deciding. Only in Studio. |
| `ServerScriptService.Modules.Exits` | Measures the 3 s at an exit, moves escaped friends outside and back |
| `ServerScriptService.Modules.Replay` | Remembers the Copycat's way and faces. Sent to players only at the Reveal. |
| `ReplicatedStorage.Shared.ExitEvent`, `RevealEvent` | Messages for the exits and the reveal |
| `StarterPlayerScripts.Modules.LightsOut`, `RevealScreen` | The dark mall, exit signs and bar; the result and the replay from above |
| `Workspace.Mall.Exits`, `Outside` | Exit north (Toy shop), Exit south (Garden), and the place where escaped friends wait |
| `ServerScriptService.Modules.Catching` | Raising the mask, the catch, the waits |
| `ServerScriptService.Modules.Echoes` | The pale look, decoys, dimming a shop. `Echoes.looksLike(player)` says whom any body looks like. |
| `ReplicatedStorage.Shared.CatchEvent`, `EchoEvent` | Messages for catching and for Echoes |
| `StarterPlayerScripts.Modules.CatchScreen`, `EchoScreen` | Catch button and warnings, the Echo's panel and the dimmed shop |
| `ServerScriptService.Modules.Chase` | The red shadow, the push, the touch and the hiding place |
| `ReplicatedStorage.Shared.CheckEvent` | Messages of a Memory Check |
| `StarterPlayerScripts.Modules.CheckScreen` | Check button, name window, question window, banner |
| `StarterPlayerScripts.Modules.JobScreen` | Start button, job window and the line with jobs left. Inside it: one module per mini-game, `JobSounds` and `JobStations` (signs, lights, sparks). |
| `Workspace.Mall.Jobs` | The four job stations |
| `ReplicatedStorage.Shared.Catalog` | Every shop item in one list. A wrong entry is left out with a warning. |
| `ReplicatedStorage.Shared.Wardrobe` | How every finished outfit and mask looks. Used for the preview and for real bodies. |
| `ReplicatedStorage.Shared.ShopState`, `EquipItem` | Messages between the shop and the server |
| `ServerScriptService.Modules.Inventory` | What each player owns and wears. The server decides, a device can only ask. |
| `ServerScriptService.Modules.Cosmetics` | Puts equipped items on bodies, only in the lobby |
| `StarterPlayerScripts.Modules.ShopScreen` | Shop button and shop. Inside it: `ShopLook` (neon style and icons) and `ShopPreview` (your avatar). |
| `ReplicatedStorage.Shared.DisguiseEvent` | The Copycat asks for a face; status goes back to the Copycat only |
| `ReplicatedStorage.Shared.BodyControl` | Moves bodies from their player's keys (server and own device) |
| `ReplicatedStorage.Shared.BodyGiven` | Tells a player which body is theirs, and nobody else |
| `ServerScriptService.Modules.Bodies` | Makes, finds and removes bodies. Use `Bodies.of(player)`, never `player.Character`. |
| `ServerScriptService.Modules.Unstuck` | Frees players who are stuck |
| `StarterPlayerScripts.Modules.Music` | Lobby and chase music |
| `StarterPlayerScripts.Modules.OwnBody` | Connects a device to its own body |
| `StarterPlayerScripts.Modules.BodySounds` | Footsteps and jumps of other players |
| `ServerScriptService.Modules.Disguise` | Studying, copying and every way a disguise ends |
| `StarterPlayerScripts.Modules.CopycatScreen` | List of faces and the drop button. Empty for everyone else. |
| `ServerStorage.WinRuleTest` | 154 checks of rule D. Not used by the game; run it again after changing Roles or WinRule. |
| `StarterPlayerScripts.Main` | Loads and starts the modules on the player's device |
| `StarterPlayerScripts.Modules.RoundScreen` | Plain text for the timer, your role and the result |
| `Workspace.Mall` | The grey mall, plain parts in folders: Floor, Rooms, Walls, Signs, Fountain, Balcony, Escalators, Stands |
| `Workspace.Mall.Stands` | Eight stands round the fountain: 4 souvenirs (yellow), 4 drinks (blue) |
| `ReplicatedStorage.Shared.Sight` | "Is there a clear line from here to there?" Used for studying, watching and marking |
| `ReplicatedStorage.Shared.TakeItem`, `NoteAdded`, `MarkPerson`, `SightingsList` | Messages for picking, notes, marks and the list |
| `ServerScriptService.Modules.Souvenirs` | Taking an item, showing it for 4 s, picking for whoever didn't |
| `ServerScriptService.Modules.Notes` | What each player did this round, and which of it the Copycat saw. Stays on the server. |
| `ServerScriptService.Modules.Sightings` | Marks and the shared list |
| `StarterPlayerScripts.Modules.NotesScreen`, `SightingsScreen`, `Toast` | Take button and own notes, the list and tapping, short messages |
| `ReplicatedStorage.Shared.Progression`, `Moves` | Levels, rewards, achievements and goals; the animations used |
| `ReplicatedStorage.Shared.BuyItem`, `ProgressEvent`, `EmoteEvent` | Messages for buying, progress and settings, emotes |
| `ServerScriptService.Modules.PlayerData` | Loads and saves each player. Never writes if loading failed or another server holds the data. |
| `ServerScriptService.Modules.Feats`, `Progress` | Who did what in a round; pays at the Reveal, goals, achievements |
| `ServerScriptService.Modules.Twists` | Special rounds. Settings in `GameSettings.Twists`; `Test` forces one. |
| `ServerScriptService.Modules.Emotes`, `Analytics` | Emotes and winner animation; usage statistics (silent in Studio) |
| `StarterPlayerScripts.Modules.ProgressScreen`, `EmoteBar`, `Coach`, `Moments`, `Options`, `HeadGuard` | Level button and its pages, emotes, tips and guess box, big effects, sound settings, stand-in head |
| `ServerStorage.ProgressTest` | 24 checks of saving and rewards. On the server while playing: `require(game.ServerStorage.ProgressTest)()` |

A module is a ModuleScript that returns a table, with a `Start` function if it has work to do at the start.

## Notification and HUD pass (2026-12-29)
Only screens changed. Movement, distances, mall, round times, jobs and rules are the same.

| What | Before (computer, 1439x733) | Now |
|---|---|---|
| Jobs, Memory Check, notes, tip | Four lines of 546 px in the middle, under the clock | One column of 252 px, top left |
| "Who is missing?" | 431 px wide, top left | 252 px, under those lines |
| Big messages | 428x85, a quarter down the middle | About 185x39, right under the clock |
| Short messages | 575x50, low in the middle | 22 px high, right edge, 3 at most (2 on a phone) |
| Copycat's list | 431 px wide, top right | 252 px, top right; folded on an upright phone |
| Buttons to press | Each at its own height, 46 to 74% down | Bottom of the screen, lowest free place |
| Role card | 330x176 or larger, 45% down | Smaller, higher, 4.5 s |
| Reveal | Middle | Still in the middle, now above the shop buttons on an upright phone |

Also: shorter texts, chat window at the bottom left on a computer, Roblox's player list hidden during a round, item and job signs stop growing when you are close (25 studs).

| Test | Result |
|---|---|
| Copycat with bots, computer and iPhone 13 both ways | Study, copy, drop, catch, reveal, next round work |
| Friend with bots, Galaxy A06 sideways | Two jobs finished, Memory Check earned and used, caught, reveal |
| Friend, iPhone 7 upright | Lights out, exit bar, escape, guess box, reveal |
| 10 players in the lists | Fits on Galaxy A06, iPad and 1920x1080 |
| Echo list | iPad, after a real catch |
| 4 separate test players, what each device got | Only the Copycat got the copy list, other people's items and catch messages. Only the target got "Run!". The name came to the others at the Reveal only. |
| Fired by hand to check the look, not played | Questions window, mask cracked, got away, power cut, refusals |

Not seen: the "Waiting for players" pill, a chase played to the end in this pass, a controller.

Copies from before: `Backups/Wrong Friend before notification pass (2026-12-29).rbxm` and `Backups/src before notification pass (2026-12-29)/`.

## Big overhaul (2026-12-28)
What was added:
- Coins, XP and levels, paid only at the Reveal. Being away pays nothing.
- 16 achievements, 3 daily and 2 weekly goals (the same for everyone, UTC), profile pages, sound settings, "Less flashing and shaking"
- 32 shop entries, buying with coins (two presses), 8 titles, emotes, caught effects
- Special rounds in about 4 of 10 rounds, never in someone's first round. The Copycat draw favours people who waited longer.
- First-round help and tips, a guess for escaped friends, stronger catch, win and reveal moments
- Request limits on the server, about 310 decoration parts in the Photo studio and Music store

Kept: round times, win rule, distances, jobs, Checks, walls, doors, stands, exits.

| Test | Result |
|---|---|
| 4 simulated players: all four jobs | All finished and paid |
| 4 simulated players: Memory Check, crack, right name, chase, touch | Works, ends as Caught |
| 4 simulated players: study, copy, catch | Works. The copied friend can't be caught. |
| All five endings | Caught, Escaped, TooFewLeft, TimeUp, CopycatLeft all came up |
| Rewards | Line totals add up, people who did nothing got nothing |
| 600 buy requests at once | 20 answers, nothing wrongly bought |
| Win rule / saving and rewards | 154 of 154, 24 of 24 (pretend store) |
| Simulated iPhone 7 | Every progress page, shop, buying, equipping, being caught, Echo, escaping and guessing. No text cut off in the Echo view. |
| Speed | 60 frames per second on the owner's Mac with a simulated phone screen, 5 bots. Milliseconds not measured again. |

Bugs found by testing and fixed:
- On an upright phone the Shop and Emotes buttons could be seen but not pressed (Roblox kept an old touch area)
- A list of names longer than 50 characters stopped all rewards
- The Echo's name buttons were too small for a thumb

Copies: `Backups/Place1 after first visual pass (before big overhaul).rbxl` and `Backups/Place1 after big overhaul (progression, special rounds).rbxl`.

## Visual pass (2026-12-28)
What was added:
- `Mall.Look` and `Mall.Furniture`: wall panels, doors, floor rings, balcony and escalator trim, glass roof, shop windows, plants, benches, bins, vending machines, info kiosks, market carts, floating mask, lit upstairs windows
- `Decor` in each of the eight rooms. About 6,100 parts in the mall, 70 lights, all made from Roblox parts. No Blender models.
- Client module `MallLife`: mask, toy train, cleaning robot, equalizer, upstairs shadows, sounds, lamps off at lights out
- `ReplicatedFirst.LoadingScreen`
- Redesigned: clock, role card, notes, sightings list, Copycat panel, messages, item plates. `ShopLook.hudLine` places the three lines under the clock.
- `StreamingMinRadius` from 64 to 256, so the whole mall loads for everyone

What was kept: rules, timings, remotes, walls, shelves, doors, stands, exits and job places. Existing parts only got a new colour or material. No human-looking background shoppers, because players would mistake them for each other.

| Test | Result |
|---|---|
| Three full rounds with bots, normal times | All ended normally (two by too few friends left, one by time). No bot got stuck. No errors. |
| Paths to 86 places: stands, jobs, exits, random spots | All reachable |
| Four real test clients, short round | Every screen appeared in the right phase, only the Copycat saw the Copycat panel. No errors. |
| Lights out | All 70 lamps go off and all come back at the Reveal |
| Dimming a shop (Echo) | 195 parts dimmed, all restored |
| Buttons | Take by key and click, opening a job, copy and marking a person work |
| Simulated iPhone, upright and sideways | No text cut off |
| Speed on the owner's Mac | Worst average 2.5 ms processor and 7.1 ms graphics per frame. 60 frames per second needs under 16.7 ms. |

Not repeated after this pass: finishing all four jobs by hand, a Memory Check by hand, and lone tests of all five endings. The bots go through the same rules in full rounds, but only two endings came up.

Copy from before this pass: `Backups/Place1 after step 9 (before visual overhaul).rbxl`.

## Step 9 test results (2026-12-28)

How to use the bots: press Play in Studio. In `ReplicatedStorage.Shared.GameSettings`, under `Bots`:
- `FillTo = 6`: bots join until 6 people take part. 0 means no bots, 10 is the most.
- `MyRole = "Random"`: change it to `"Copycat"` or `"Friend"` to choose your own role.

| Test | Result |
|---|---|
| 8 full rounds with one real player and 5 or 9 bots | All ran from start to end, no errors from the game |
| How they ended | 4 escaped, 2 too few friends left, 2 caught in a chase |
| 4 real test players and 2 bots | Players can copy, catch, mark and name bots; an Echo can look like one |
| Someone leaves between rounds | A bot fills the place |
| `FillTo = 0` | No bots, the game waits for 4 players |
| Playing as the Copycat with taps on a simulated iPhone | Study, copy, catch, then checked and touched by bots |

The endings "time ran out" and "the Copycat left" didn't happen in bot rounds. They were tested in step 8.
That bots stay away in a published game follows from the code (`RunService:IsStudio()`), but can only be seen after publishing.

Fixed: bots didn't take an item at the fountain, and tried to mark Echoes.

How the bots work:
- They follow the same rules as players and send the same requests. They only know what they can see and what a player's screen would show.
- As a friend they do jobs, mark people, check suspects, run from the mask, chase the shadow and go to an exit.
- As the Copycat they study, copy and catch. As an Echo they become decoys and dim shops.
- They always answer "I don't know" when they could name someone, and they don't talk or bluff.

For later scripted tests with test players: set `FillTo` to 0, otherwise bots fill the round first.

## Step 8 test results (2026-12-28)

Five short rounds in a row with 6 test players, one for each ending. After one fix, the first round was run again. Phase times were changed for the tests and set back.

| Test | Result |
|---|---|
| All five endings (escaped, caught, too few left, time up, Copycat left) | Right result every time. In "caught", the touch was made by the test script; the real touch was tested in step 6. |
| Exits in the main part | Shut |
| Standing at an exit for 3 s | Escaped after 3.1 s, moved outside, counted, everyone is told |
| Stepping away after 2 s | The 3 s start again |
| Copycat (also disguised) and Echoes at an exit | Never get out. Only they see "The door stays shut for you". |
| 9 studs away, or in the spotlight of a Memory Check | No escape |
| After time is up, while a chase still runs | No escape |
| Copied friend escapes | The disguise fades |
| Escaped friend dies / leaves | Comes back outside / still counts |
| Replay | Sent to everyone at the Reveal, never earlier. Way, faces, caught and escaped are right. |
| Walking time to the nearest exit (computed) | 5 to 9 s from the six places tried, up to 17 s to the farther one |
| Computer and simulated iPhone, both ways round | Work, no cut-off text |

Fixed: escaped friends stayed outside during the next lobby. The exit signs weren't visible, so they are now drawn on the screen.

Not run again after the last changes: the multiplayer rounds. Those changes only touched the exit signs and one line of text, and were checked alone.

Choices Claude made, for the owner to check:
- The exits are opposite each other: one in the Toy shop, one in the Garden. They are visible but shut before lights out.
- You must stand within 7 studs of the exit.
- Exit signs with the distance show through walls. An exit behind you is shown at the edge of the screen.
- Everyone has a soft light round their own body that only they see, so it doesn't betray anyone.
- Escaped friends wait on a floor outside the mall and can't come back in that round.
- The replay takes 10 s however long the round was. Pink dots mean it wore a face, white its own body, red the chase, violet a catch.

## Step 7 test results (2026-12-28)

Two scripted rounds with 7 and 6 test players. Phase times were changed for the tests and set back.

| Test | Result |
|---|---|
| Catching in its own body, the copied friend, someone in the spotlight, or an Echo's decoy | Not possible |
| Friends or Echoes sending the catch message | Ignored |
| Running away during the 1 s | Works. Then 4 s until the next try. |
| Catch | Friend becomes an Echo, the disguise stays on, the list says "Caught", 12 s until the next catch |
| A Check on the Copycat while the mask is up | The mask goes down and the friend is safe |
| Echo marks, checks, does a job, escapes, catches or ends a chase | Not possible |
| Who an Echo is told about | It isn't told who the Copycat is. The Copycat is in its list of faces like everyone else. |
| Decoy | Same white glow as the Copycat's change, 8 s, then 20 s wait. A mark on it lists the copied name. |
| Decoys at once | One with 6 starting players, two with 7 |
| Check on a decoy | No questions, pops after the full 10 s, Check used up |
| Copied friend is caught | The decoy ends |
| Dim a shop | Goes dark and comes back on every screen. Not possible at the fountain. |
| Echo dies / leaves | Comes back as an Echo / nothing changes for the others |
| Third catch with 7 players, and a catch in lights out | Copycat wins |
| After the round and in the next one | Everyone looks like themselves, nobody is an Echo |
| Screens on the computer and a simulated iPhone, both ways round | Work. Fixed: names were too small upright. |

Choices Claude made, for the owner to check:
- The mask can be raised within 7 studs. After 1 s the friend must still be within 9 studs.
- The Copycat walks at half speed while the mask is up, so running away can work.
- The friend sees "Run!" and a red edge on the screen.
- After a miss the Copycat waits 4 s.
- Everyone can now walk through everyone. If only Echoes could be walked through, touching one would expose a decoy. It also means nobody can block a door.
- The Copycat isn't offered decoys, so it never wastes a catch on an Echo.
- Dimming has its own 20 s wait.
- "Draws a crowd" means three people within 20 studs of the decoy.

## Step 6 test results (2026-12-28)

Two scripted rounds with 5 and 6 test players. The waits before the main part were shortened, and the main part and lights out were changed to fit the tests. Everything is set back.

| Test | Result |
|---|---|
| One job / two jobs / same job again / extra finish messages | No Check / one Check / not counted / not counted |
| Four jobs | One Check in hand. The second appears after the first is used. |
| Fake start, answer and reward messages, too far away, impossible names | Refused |
| Real player, both answers wrong | Passed, after the full 10 s |
| Changing an answer, or answering for someone else | Not possible |
| Who receives the questions and answers | Only the suspect. Others aren't told who the checker is. |
| Disguised Copycat, no answers, right name | Mask cracks, 12.0 s chase, gets away out of sight, can't copy at once |
| Disguised Copycat, no answers, "I don't know" | 6.0 s chase |
| Disguised Copycat, right answers | "Passed", the same message as for a real player |
| Copycat uses a Check itself | Works like anyone's |
| Friend touches the shadow | Friends win |
| Suspect in the middle of a job | The job stops and doesn't count |
| Suspect can't be caught in the light / checker caught meanwhile | Right / the Check still finishes |
| Suspect leaves | The Check stops and the checker gets it back |
| Check runs into lights out / past the end of the round | Finishes / Check and chase finish first, then time-out counts |
| New round | Everyone starts without a Check |
| Question picker, 7,200 Checks in six situations | Always two questions with four different answers. One bug fixed: a question could name its own answer. |
| Windows, clicked on the computer and on a simulated iPhone (sideways) | Work. Upright was only looked at. No text too long. |

Choices Claude made, for the owner to check:
- Button Q (L1 on a controller) next to someone within 12 studs.
- Four jobs give a second Check, but only after the first is used.
- If the suspect leaves, the Check comes back.
- A touch counts only after the first second of a chase, because the checker stands close.
- The suspect sees whether an answer was right. Nobody else does.
- Place questions use the shared list, which is hidden for the suspect meanwhile.

Not built from the brief: questions about other people ("who was in the arcade?") and about the mall itself, because the questions are about what the suspect did.

## Grey mall test results (2026-12-28)

| Test | Result |
|---|---|
| Walk between opposite rooms | Lost and found to Music store 12.0 s, Toy shop to Garden 13.6 s, Service hall to Food court 14.3 s, Arcade to Photo studio 15.2 s |
| Walk between neighbouring rooms | 4.1 to 7.1 s |
| Fountain to far balcony by escalator | 9.8 s |
| Doorways clear, every area reachable | All 22 doorways, all areas |
| Hop over the railing and drop | Works, no damage |
| How much of the ground floor you can see | Fountain 28%, Food court 18%, other rooms 5 to 7% |
| How much of the fountain area the balcony sees | 64% on average |

Simulation: 10 main parts of 140 s with 8 players walking at random between rooms. A player had about one other person in view on average, nobody in view 49% of the time, and an average longest stretch unseen of 15 s. Nobody went unseen for 45 s, so "Not seen for a while" shouldn't be triggered just by the layout. Real players group up and hide, so this is only a first guess. In the game the list also depends on people making marks.

The view and simulation numbers were measured just before one food court wall was shortened by 2 studs.

## Round test results (2026-12-28)

| Test | Result |
|---|---|
| Win table, every row from 4 to 10 players, plus leaving | 154 of 154 checks passed |
| One round at real times, 4 test players | Roles at 20 s, Fountain 30 s, Mall 50 s, Lights out 190 s, Reveal 230 s, next lobby 245 s |
| All five endings, 5 to 7 live test players | Passed |
| Time runs out during a chase | Round waits, then ends |
| Secret roles, 6 test players | Each device got only its own role. No Copycat hint found in the attributes on players, characters or shared objects. |
| Catching or escaping in the wrong phase | Refused |
| Friend leaves / Echo leaves | Must escape 3 to 2 / stays 3 |
| Joining during a round | No body, screen covered, plays the next round |
| Dying during a round | Comes back in the same group |
| Fewer than 4 players | Back to "Waiting for players" |

For most of the live tests the phases were shortened and then set back.

## Disguise test results (2026-12-28)

Six live test players with different colours and heights. Long timers were shortened for the test and set back.

| Test | Result |
|---|---|
| Studying near with a clear view | Counts, and adds up over several visits |
| Behind a wall at 10 studs, or in the open at 25 studs | Doesn't count |
| Studying at the fountain | Doesn't count |
| Copying a face that isn't unlocked, a friend asking to copy, copying during the wait | Refused |
| Look, height and name | Same as the copied player |
| Change | White glow and hidden name for 1.5 s, then the new look |
| Disguise ends: time over, dropped early, copied friend left (3 s fade), Copycat died, round over, round over in the middle of a change | Own look is back every time |

## Early cheat test (2026-12-28)

Question: can another device tell who is in a copied body? **Yes.**

| What a cheat could read | Result |
|---|---|
| `Player.Character`: which body belongs to which player | Leaks. Roblox sends it to everyone. |
| Name of the body in the game files | Leaks. It keeps the real player's name. |
| The copied body compared with the real one (parts and attributes) | No difference found |
| Role and disguise messages | Go to the Copycat only |
| Another player's movement keys | Not readable |

Normal players can't see any of this. It takes a cheat program.

## Bodies that aren't linked to a player (2026-12-28)

The two leaks in the table above are fixed: other devices now see an empty `Player.Character`, and bodies have random names.

| Test | Result |
|---|---|
| Cheat that reads the player link, or searches a body for names and ids | Finds nothing |
| Cheat that watches every body from the start | Still works: "Player1 wears Player2" |
| Walking, camera, walk animation, real avatar | Work |
| Delay before you start moving, compared with Roblox's own bodies | About the same without lag, on simulated 4G and on simulated 3G. Never slid backwards. |
| Jump | 7.2 studs, the value in the settings. Roblox's linked body reached 9.7 in the same test. The balcony railing can still be jumped. |
| Rounds, all disguise endings, dying, leaving, joining late | Work with 5 players, and with 7 plus a late joiner |
| Phone | Joystick works on a simulated iPhone. Jump button not confirmed. |
| Emotes, Reset button | Don't work. Reset is hidden. |

The version before this change is in `Backups/Place1 after step 4 (before unlinked bodies).rbxl`.

## Souvenir, drink and sightings test results (2026-12-28)

Five live test players, one of them the Copycat. The phases before and after the main part were shortened and set back.

| Test | Result |
|---|---|
| Taking an item too early, too late, from far away, or a second one | Refused |
| Item above the head | Shows, and is gone after 4 s |
| Player who didn't pick in time | Gets a random item and the "Noted" message |
| Copycat looks at someone taking an item / looks away / too far away | Gets the note / doesn't / doesn't |
| Other friends | Never receive someone's notes |
| Mark | Reaches the other devices after 5.05 s. Nothing is sent before that. |
| What the list message contains | Name, area, time, status. No position, and not who marked. |
| Marking through a wall, twice within 3 s, during a look change, or yourself | Refused |
| Marking the disguised Copycat | Counts as the friend it looks like. The list then showed that friend in two far-apart areas. |
| Area names | All ten right |
| "Not seen for a while", "Caught", "Left" | Appear |
| Caught player | Can read the list, can't mark |
| Taking with a click and with E, marking with a click and with a tap on a simulated iPhone | Work |

"No live positions" is about the list. Roblox itself still sends the position of bodies to devices so they can be drawn, as before.

Choices Claude made, to be checked by the owner: marks only in the main part and lights out, up to 100 studs away. Items can be taken within 9 studs and read from 60. No swapping. Seeing someone again in the same area refreshes that line instead of using up the second place. The Copycat sees the notes it witnessed in its own panel. The main hall is called "Fountain" in the list.

## Job test results (2026-12-28)

| Test | Result |
|---|---|
| Each job from start to finish, with mouse and E, and three of them with taps on a simulated iPhone 7 | Work (the food order on the phone was opened and cancelled, not finished) |
| Wrong answers | Shown at once, and the job goes on. The arcade replays the lights. |
| Closing with X, walking away, dying, being caught | Job stops, nothing counted. A new try has a new puzzle. |
| Turning the phone in the middle of a job | Window refits, the job goes on |
| Starting in the lobby, at the fountain, during lights out, or from too far away | Refused |
| Five players at one station at once | All five finished |
| Same job twice, two jobs at once, made-up "finished" messages, impossible values, old messages, answers with no delay, 600 messages in a burst | Nothing counted |
| Disguised Copycat does a job | Counts, and it stays disguised |
| Job open when lights go out | Closes with "The shops are closed" |
| Next round | Everyone starts at zero and can do the jobs again |
| Player leaves in the middle of a job | The others aren't affected |
| Souvenir, drink, marking, sightings list, notes seen by the Copycat | Still work |

Choices Claude made: jobs only in the main part, each job once per round, a finished job is shown above the head for 4 s like a souvenir, start within 9 studs, stop at 12. The window leaves the walking and jumping controls free, and you can still walk.

## Development log

- 2026-12-29: Production pass: audit, safer rounds, help for stuck players, music, screen fixes, Copycat mask in Blender (not imported), cheat test, ten-player run, `Launch Plan.md`. Saved as version 23. Status.md was reordered; the older lists are in GitHub's history.
- 2026-12-29: Notification and HUD pass, saved to Roblox (version 16, not published). 15 scripts changed, no rules. Details under Notification and HUD pass. Tests used pretend progress, so the owner's coins didn't change. All 69 scripts in `src/` match the Roblox copy.
- 2026-12-28: `PlayerData.saveSoon` no longer skips a save that comes within 20 s of the last one; it waits and then saves. ProgressTest has 3 new checks, 27 of 27 right (pretend store). `Place1.rbxl` in GitHub is from before this fix; `src/` has it.
- 2026-12-28: Saving test passed in Studio with real Roblox storage, on the owner's account. Two rounds gave 297 coins, Bubble burst bought for 200, effects volume set to 50%. After leaving and coming back everything was the same: 97 coins, 210 XP, level 2, item owned and worn, 2 achievements, goals, setting.
- 2026-12-28: Studio Access to API Services turned on (Experience Settings, Security), so test games in Studio now use the real saved data. First real save seen: the owner's profile, 0 coins, lock released. Stopped there because usage ran out. Next: play a round, buy an item with coins, change a setting, stop, start again, compare. If Studio's File menu is short after signing in, restart Studio.
- 2026-12-28: Uploaded to GitHub, private: https://github.com/AndreGospodarzec/wrong-friend. Backups, concept pictures and CLAUDE.md are left out. The scripts in `src/` are a copy and don't update by themselves.
- 2026-12-28: Saved to Roblox as Wrong Friend. Private, not published, Team Create on, sharing data for AI training off. Checked: 69 scripts, 6,416 mall parts. From now on the Roblox copy is the one to work in; `Place1.rbxl` is a copy from this day.
- 2026-12-28: Big overhaul built, tested in Studio and saved. Details under Big overhaul. No rules or times changed; Robux purchases stay closed.
- 2026-12-28: First visual pass, on the owner's request and ahead of the test with real people. Details under Visual pass.
- 2026-12-28: Jobs built and tested (step 5b). The clothes job went to Lost and found, because the mall has no clothing store. Tested with 5 and with 4 test players at real round times. Fixed while testing: short messages covered the job window, signs were cut off by walls, and the mouse is freed in first person. Small changes to older parts: `Souvenirs.showItem` can be used by jobs, `NotesScreen` says "finish" for jobs, and `Toast` messages sit lower. Backup from before: `Backups/Place1 after shop stage 3.rbxl`.
- 2026-12-28: Shop stage 3 built. Real clicks: equip, take off, preview without changing the real body. 13 cheating attempts refused. Fast switching and a respawn work. Full round with five test players in costume: no costume seen in 11,958 checks during the round, the Copycat's disguise still worked, and everyone's outfit came back in the next lobby. The test players all have the same basic look, so different real avatars still have to be tried. Fits on a simulated iPhone 7, upright and sideways. `Bodies` got two small additions (`lookOf` can be read, `onGiven`). Backup: `Backups/Place1 after shop stage 2.rbxl`.
- 2026-12-28: Monetization plan approved. Shop stages 1 and 2 built. Checks: 30 catalog checks and 10 button checks passed; mouse, tap, swipe, dragging the avatar and turning the phone work; all item texts fit on iPhone 7, iPhone 17 Pro, Galaxy A06 and iPad (simulated). In a five-player round the shop closed when roles were given out and couldn't be opened until the round ended. Late joiners can use it. Backup before the shop: `Backups/Place1 after step 5 (before the shop).rbxl`.
- 2026-12-28: Owner wants the shop and monetization much earlier. Project inspected, Roblox rules read, plan written in `Monetization Plan.md`. Nothing built. Waiting for the owner's OK.
- 2026-12-28: Stage 2, step 5 built and tested, without jobs. Owner chose: walk to stands, item shown for 4 s, jobs as a separate small step. Fixed while testing: the Copycat's panel covered the phone's jump button (now two columns), and slow taps on a person were ignored.
- 2026-12-28: Bodies are no longer linked to players (owner asked to try this before step 5). Stops cheats that read the link, not cheats that watch every body. Kept, with a backup of the old version.
- 2026-12-28: Stage 2, step 4 built and tested. Owner chose: no studying at the fountain. Claude chose 20 studs as the study distance. Cheat test done: disguises can be read by a cheat.
- 2026-12-28: Stage 2, step 3 built and tested. Characters are now given out by the Round module instead of automatically, so late joiners can't walk around in a running round.
- 2026-12-28: Stage 2, step 2 built and tested. AuthorityMode set to Server. Owner chose: jumping off the balcony allowed, escalators still. Fixed while testing: the solid railing hid the floor (now see-through), it was too dark under the balcony (shadows off), and one wall end caught the route-finder (shortened). The default baseplate became the mall floor.
- 2026-12-28: Owner kept the phase times, so a round is 4 min 5 s. Design document corrected.
- 2026-12-28: Stage 2, step 1 built. Tested with temporary modules on both sides (load order, reading settings, settings can't be changed), then removed them and ran the place clean: no errors or warnings. Tested by one player in Studio only.
- 2026-12-28: Rules A to D approved with refinements. Design document is now version 0.2 and explains how the rules work together. Nine greybox steps now each have a test.
- 2026-12-28: Owner approved all seven decisions and set the order of the roadmap. Folder and documents created. Rules A to D added after checking the mechanics for gaps.
- 2026-12-28: Blender connector tested with one temporary cube, which was removed.
- 2026-12-28: Design review written.
- 2026-12-27: Market research, idea chosen.
