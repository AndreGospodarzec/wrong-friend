# Wrong Friend: Roadmap

Order set by the owner on 2026-12-28. Changed the same day: the shop is built early, in the seven stages of `Monetization Plan.md` (1 to 3 are done). Jobs are built too. Gameplay steps 6 to 9 are still needed before a round can really be won. A stage starts only when the one before it is finished and the owner agrees.

Changed again on 2026-12-28: the owner asked for a first visual pass before the test with real people. It covers a first version of stages 6 and 7, built in Roblox Studio without Blender. Stage 3 is still open, and what it teaches may change the mall again.

| Stage | What gets made | Finished when |
|---|---|---|
| 1. Finalize the core mechanics (done) | Rules in the Game Design Document | Done 2026-12-28: rules A to D approved with refinements |
| 2. Basic greybox prototype (built, waiting for the test with real people) | Grey rooms and plain shapes, built in the steps below | Full rounds run from start to end without errors |
| 3. Test and refine | Rounds with real people, changed settings, test notes | The greybox test table in the design document is passed |
| 4. Blender integration | One test prop taken from Blender into the game | Blender and Roblox Studio both pass their own check |
| 5. Neon mall in Blender | Reusable shop pieces, fountain, signs, escalators | Pieces stay inside the triangle budget |
| 6. Assemble in Roblox Studio | Grey rooms replaced one area at a time | The game plays the same as the greybox and runs well on a phone |
| 7. Polish | Animations, menus, lighting, sound, effects | New players understand it without help |
| 8. Progression (first version built early, 2026-12-28) | Levels and challenges. Looks only, no paid advantage. The shop has its own plan and starts earlier. | People already come back without them |

Launch isn't on the list yet. It needs its own decision after stage 7.

## Stage 2 in small steps

Each step is tested before the next one starts.

| Step | What gets made | Tested by |
|---|---|---|
| 1 (done 2026-12-28) | Empty project: separate Roblox place, module folders, one settings file | The place runs with no errors |
| 2 (done 2026-12-28) | Grey mall: fountain, eight named rooms, two escalators, balcony | Walking times. Crossing should take 12 to 15 s. |
| 3 (done 2026-12-28) | Round timer, roles, player groups and the one win function (rule D) | Every row of the win table from 4 to 10 players, plus people leaving |
| 4 (done 2026-12-28; leak from the cheat test partly fixed) | Study, Copy and the end of a disguise | Early cheat test: can another device tell who is in a copied body? |
| 5 (done 2026-12-28) | Souvenir and drink, notes, Sightings list (rule A) | The list sends no live positions, and marks appear after 5 s |
| 5b (done 2026-12-28, approved) | Four jobs: arcade machine, guitar, food order, lost clothes | Finishing a job makes a note, and finished jobs are counted. Tested. |
| 6 (done 2026-12-28) | Memory Check, naming and the chase (rules B and C) | A real player passes with wrong answers. A name can't be changed. Chase is 12 s or 6 s. |
| 7 (done 2026-12-28) | Catching and Echoes | An Echo never counts as escaped and can't catch, mark or check |
| 8 (done 2026-12-28) | Lights out, exits and a simple reveal | Copycat and Echoes can't escape. All five round endings work. |
| 9 (built and tested, waiting for the owner's review) | Simple bots for testing alone | Full rounds run from start to end |

## Stage 4 so far

The owner installed the official Blender connector early. On 2026-12-28 reading and editing an open scene worked, and Roblox Studio still answered. Still to do: check that the Blender tools appear in a new chat, and import one model into Studio.


## Big overhaul: audit and priorities (2026-12-28)

**State: P0 to P3 are built and tested in Studio. P4 is open.** Next, in this order: 1. place on Roblox, private, and a real saving test; 2. rounds with at least 4 real people; 3. tune rewards, special rounds and distances from what they say; 4. only then P4 and Robux.

All server modules, the shared modules and most of the screen modules were read before anything was changed. Backup: `Backups/Place1 after first visual pass (before big overhaul).rbxl`.

| Audit | What |
|---|---|
| A. Works, keep | Rounds and the one win function, roles, unlinked bodies (nobody can read who is who), study/copy, sightings, four jobs, Memory Check and chase, catching, Echoes, exits, replay, bots, shop screen, mall |
| B. Incomplete | Coins show 0 and can't be earned, nothing is saved, "Buy" does nothing, 14 of 19 shop items are placeholders |
| C. Missing | XP and levels, achievements, goals, emotes, titles, settings, first-round help, round variety, usage statistics |
| D. Needs improving | Upright phone layout, catch and reveal moments, Photo studio and Music store, same Copycat twice in a row is possible |
| E. Needs testing | All four jobs by hand, Memory Check by hand, all five endings, saving |
| F. Don't change | Round times, win rule, distances, walls, "real players always pass", red only for the Copycat |
| G. Opportunity | Cosmetics only outside rounds, so a lobby with something to do is where progress should be shown |

| Priority | Work |
|---|---|
| P0 critical | Missing heads, request limits on the server |
| P1 core | Saving with fallback, coins, XP, levels, buying with coins, first-round help, upright phone layout |
| P2 fun | Special rounds ("twists"), fairer Copycat draw, guess for escaped friends, stronger catch and reveal |
| P3 return | Achievements, daily and weekly goals, titles, emotes, victory and caught effects, profile, sound settings |
| P4 later | Global leaderboards, party features, seasons, Robux purchases, NPC staff, custom animations made for the game |
