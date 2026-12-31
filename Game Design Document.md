# Wrong Friend: Game Design Document

Version 0.2, 2026-12-28. Nothing is built yet. All times and distances are starting guesses for the greybox test.

## The game in two sentences

One player is the Copycat, who can wear a friend's face and steal other faces. Everyone else works out who is missing, tests suspects on what they really did, and tries to get out of the mall.

## Decisions approved by the owner (2026-12-28)

1. The core is "Who is missing?" and the Memory Check. No voting and no emote tests for now. It must feel intuitive and fair, never like random guessing.
2. Caught players become Echoes. They distract and deceive, and can never catch or eliminate anyone.
3. The first map is a neon mall: polished, futuristic, slightly mysterious, and laid out for gameplay first.
4. A mask replaces the knife. No blood, gore or unnecessary violence. The mask is part of the game's identity and branding.
5. Greybox test first. Detailed art only after the core is fun.
6. Blender's official connector, used at the Blender stage, without disturbing the Roblox Studio connection.
7. The project lives in `Documents/Roblox/Wrong Friend` with its own Roblox experience. The ragdoll arena is never modified or reused.

## Rules A to D, approved by the owner (2026-12-28)

| Rule | Problem it solves | Owner's refinement |
|---|---|---|
| A. Sightings list | Hard to tell who is missing in a big mall | Names, last known places and times. No live locations. Deception must stay possible. |
| B. Name the missing person when starting a Check | Working out who is missing had no reward | 12 s chase if right, 6 s if wrong. One committed answer per Check. |
| C. A real player can never fail a Check | Real players could fail on purpose to prove they are real | Ask only what the real player can reliably know, no random trivia |
| D. Half of the starting players must escape | "Two must escape" was too easy with eight players | Required escapes = ceiling(starting players / 2). Echoes counted consistently. |

## One round (4 min 5 s in total)

| Phase | Time | What happens |
|---|---|---|
| Lobby | 20 s | Players gather |
| Roles | 10 s | Each player privately sees their role |
| Fountain | 20 s | Everyone is together and picks a souvenir and a drink by walking to small stands (4 of each). The item shows above the head for 4 s. Whoever is too late gets a random one. This gives each person two first memories. No copying or catching. |
| Main part | 140 s | Jobs, copying, catching, Checks |
| Lights out | 40 s | The mall goes dark and two exits open, in the Toy shop and the Garden. Escaping takes 3 s of standing at an exit; stepping away starts it again. Signs show where the exits are. Escaped friends wait outside. |
| Reveal | 15 s | Who won, and a 10 s replay from above: where the Copycat went, whose face it wore, and where it caught someone |

The target is 8 players, with 4 to 10 allowed.

### Winning

Required escapes = ceiling(starting players / 2). The Copycat is included in "starting players". The number is fixed when roles are given out.

| Starting players | Friends | Must escape | Catches the Copycat needs |
|---|---|---|---|
| 4 | 3 | 2 | 2 |
| 5 | 4 | 3 | 2 |
| 6 | 5 | 3 | 3 |
| 7 | 6 | 4 | 3 |
| 8 | 7 | 4 | 4 |
| 9 | 8 | 5 | 4 |
| 10 | 9 | 5 | 5 |

Every starting player is always in exactly one group:

| Group | Can still escape? | Counts as escaped? |
|---|---|---|
| Active friend | Yes | No |
| Escaped friend | Already out | Yes, for the rest of the round |
| Echo | No, never again this round | No |
| Copycat | No | No |
| Left the game | No | Only if they had already escaped |

The round ends at the first of these:

1. A friend touches the unmasked Copycat: friends win.
2. Escaped friends reach the required number: friends win.
3. Escaped friends plus active friends is below the required number: the Copycat wins.
4. Time runs out before enough friends escape: the Copycat wins. A Check or chase already running is finished first.
5. The Copycat leaves the game: the round ends with no loss for anyone.

If an active friend leaves the game, the required number drops by one (never below 1). The Copycat then needs just as many catches as before, so leaving helps neither side, unless so many leave that the number reaches 1. An Echo leaving changes nothing.

### Safety rules (added 2026-12-29)

These change nothing in a normal round.

- Overtime ends after 27 s at the latest (a 10 s Check, a 12 s chase and 5 s to spare).
- There is no Reset, because a new body would be a way to flee. Whoever tries to walk in different directions for 6 s without getting anywhere is moved to the nearest free spot, at most 10 studs away and in the same area.
- If a script fails, the round stops without a winner or reward and a new lobby starts.

### Special rounds

About 4 of 10 rounds have one special rule, shown to everyone. Never when someone plays their first round. In 1 of 5 of those, nobody is told the rule until the Reveal (Mystery round).

| Name | What changes |
|---|---|
| Rush hour | One job is enough for a Memory Check |
| Security cameras | Marks are on the list almost at once |
| Short memory | The list keeps only the newest place |
| Double trouble | Echoes can send out more decoys |
| Power cuts | The lights fail twice for 10 s |

The Copycat is drawn at random, but people who haven't been it for a while have a better chance (at most 5 to 1).

Escaped friends may guess once who the Copycat is. It pays a little and changes nothing in the round.

### Rewards

Paid at the Reveal, by the server. Being away pays nothing. Coins buy looks only.

| For | Coins | XP |
|---|---|---|
| Round played (half if under 45 s) | 40 | 50 |
| Your side won | 25 | 50 |
| Each job | 5 | 10 |
| Escaping | 5 | 15 |
| Naming the Copycat in a Check / touching the shadow | 10 | 25 / 30 |
| Each friend caught | 5 | 10 |
| Fooling someone as an Echo (up to 5) | 2 | 5 |
| Right guess after escaping | 5 | 15 |
| First round of the day | 50 | 25 |
| New level | 25 | |

## Who is missing?

When the Copycat wears Alex's face, its own body is gone. If the Copycat is really Fay, nobody can find Fay during that time.

### Sightings list (rule A)

Tap a person you can clearly see to mark them. The shared list then looks like this:

| Name | Last known places | Status |
|---|---|---|
| Alex | Photo studio, 9 s ago. Before that: Arcade, 12 s ago | |
| Bo | Toy shop, 31 s ago | |
| Fay | Garden, 74 s ago | Not seen for a while |
| Gus | Music store, 50 s ago | Caught |

- It keeps the last two sightings of each name, because two far-apart places a few seconds apart show that one of them is fake.
- It shows the area name only. No map dots, no arrows, no automatic tracking.
- A mark appears on the list 5 s after it is made, so it always describes the past.
- A mark records what someone looks like. A Copycat dressed as Alex is listed as Alex, and so is an Echo decoy.
- The list doesn't say who made a mark, because that would give away where the marker is and whether they are real.
- The Copycat can use the list too, and can choose what to mark or leave out. It can't write a false entry.
- One mark every 3 s per player. Echoes can read the list but can't mark.
- Seeing someone again in the same area refreshes that line. It doesn't push out the older place.
- "Not seen for a while" appears after 45 s. It may only mean that the person is alone.

## Jobs

| Job | Where | What you do |
|---|---|---|
| Fix the machine | Arcade | Watch the colored lights and repeat them: first three, then four |
| Tune the guitar | Music store | Bring three needles into the green |
| Prepare an order | Food court | Add four ingredients in the order on the ticket |
| Fold the clothes | Lost and found | Put six shirts in the box with the same pattern |

- Friends and the Copycat get the same jobs and the same messages.
- Only in the main part. Each job counts once per round for each player.
- A mistake costs time, never the job. Closing the window or walking away counts nothing.
- A finished job becomes a note and is shown above the head for 4 s, so the Copycat can see it.
- Caught players can't do jobs.
- The clothes job is in Lost and found because the mall has no clothing store.

## Memory Check

1. Anyone, the Copycat too, earns a Check by finishing two jobs and can hold one at a time. A second one, from jobs three and four, appears after the first is used. The whole group waits 15 s between Checks.
2. Next to a suspect, the friend picks who they think is under the mask, or "I don't know". The choices are everyone who hasn't been caught, escaped or left, except the checker and the name the suspect is wearing. The Copycat's real name is always among them unless the Copycat is in its own body.
3. That answer is locked and the Check is spent. It can't be changed, and naming someone else takes a new Check.
4. A spotlight holds the suspect for 10 s. Nobody can be caught inside it.
5. The suspect gets two questions with four answers each. Other players see that a Check is running, but never the questions or answers.
6. After the full 10 s everyone sees the result. The named person is shown only to the checker.
7. If the suspect leaves the game, the Check stops and the checker gets it back.

| Suspect | Result |
|---|---|
| Real player | Always "Passed", whatever they answer (rule C) |
| Copycat with both answers right | "Passed" |
| Copycat with any wrong or missing answer | The mask cracks and the chase begins |
| Copycat in its own body | "Passed", because it answers about itself |
| Echo decoy | The decoy pops and the Check is used up |

"Passed" means "real, or a Copycat who watched closely". It looks the same in both cases and never says whether the named person was right.

### The chase

The Copycat becomes a nameless red shadow, pushes nearby players back a little and moves slightly faster. Any friend who touches it wins the round for the friends. The chase lasts 12 s if the checker named the right person, and 6 s for a wrong name or "I don't know". No timer is shown. The checker can still feel the difference, which is a fair reward for a good guess. If it gets away, it returns as itself, out of sight, and can't copy for 15 s.

### Fair questions

- Ask only about things the player chose to do this round: souvenir, drink, first job, last job, and the last two places on the "Who is missing?" list. That list is hidden for the suspect during the Check.
- When one of these happens, a short "Noted" message appears, so the player knows it counts.
- The real player's own notes are on screen during the Check. Nobody has to remember them.
- The Copycat sees only the notes for things that happened in its own view.
- Everyone picks a souvenir and a drink at the fountain, so two questions are always possible, even about someone who did no jobs.
- Newer facts come first, with at most one fountain question if there is something newer.
- The fact must be at least 10 s old and something others could have seen.
- Wrong answers must be possible ones, such as shops that are open.
- The answer can't be visible on the suspect at that moment.
- Never ask about chance details (who stood nearby, how many lamps) or anything personal.

Chance that a fake passes, if it guesses what it didn't see:

| Share of the target's notes it saw | 0% | 25% | 50% | 75% | 100% |
|---|---|---|---|---|---|
| Passes both questions | 6% | 19% | 39% | 66% | 100% |

## The Copycat

- Study: 5 s in total near a living player, with a clear view, unlocks that face for the round. Studying starts with the main part, not at the fountain (owner, 2026-12-28). "Near" is 20 studs for now, a first guess.
- Copy: wear it for up to 45 s, then wait 15 s. The change takes 1.5 s and can be seen, so do it out of sight.
- Steal a face: raise the mask for 1 s next to a friend, who can still run. This only works in disguise. Wait 12 s between catches, and 4 s after a miss. While the mask is up the Copycat walks at half speed, everyone near can see it, and the friend is warned.
- The disguise flickers for a moment after each catch.
- It can't catch the person it is currently copying, because the list would show Alex as caught while "Alex" still walks around.
- It can only copy active friends. If the copied friend escapes or leaves the game, the disguise fades after 3 s.
- It can do jobs, make marks and use Checks to look innocent.
- It can stand at an exit, but the door never opens for it. Only the Copycat itself is told so.

## Echoes

An Echo looks like a pale masked figure when not disguised, so it is easy to recognise.

- Decoy: look like any living player for 8 s, then recharge for 20 s.
- Flicker: dim the shop you stand in for 3 s, then wait 20 s. Players stay visible.
- Echoes earn points when a decoy is marked, wastes a Check or draws a crowd (three people within 20 studs). Each time pays a little, up to five times a round.
- A decoy changes with the same white glow as the Copycat, and ends at once if the copied person is caught, escapes or leaves.
- One decoy at a time in games that start with up to 6 players, two with 7 or more. (Changed: the old limit depended on the friends left, and the new win rule ends the round before it would matter.)
- Being caught is permanent for the round. An Echo is never missing, never counts as a possible escape and can't be named in a Check.
- Echoes can't catch, block paths, use Checks, mark people, open exits or end a chase.
- Everyone walks through everyone, so nobody can block a path and a touch can't expose a decoy.
- Echoes aren't told who the Copycat is, so they can't give it away on a call.

Ideas to try later: Echo challenges ("fool two people as Bo") and a guess about who will win.

## How the rules work together

One example with 8 players. Four must escape, so the Copycat needs four catches. The Copycat is Fay.

1. At the fountain Fay watches Alex choose a teddy and a cola. Those two notes are now Fay's too.
2. Fay changes into Alex in the service hall. Fay's own body is gone, so nobody can mark Fay.
3. Bo marks Alex in the Arcade. Three seconds later Dee marks Alex in the Photo studio, on the other side of the mall. The list now has a contradiction, and Fay hasn't been seen for a while.
4. Bo spends a Check on one Alex and commits to the name Fay.
5. If this is the real Alex, the result is "Passed". Bo has lost the Check and learned little for certain, because a well-prepared Copycat gets the same result.
6. If it is Fay and the questions are about the teddy and the cola, Fay also passes. If one is about a job Fay didn't see, Fay has to guess.
7. If the mask cracks, Bo named the right person, so the chase lasts 12 s. Any friend who touches the shadow wins the round.
8. If it was an Echo dressed as Alex, the decoy pops. An alert Bo could have noticed that nobody was missing.

| Rule | With the Copycat | With the Memory Check | With Echoes |
|---|---|---|---|
| A. Sightings | Staying disguised makes its own name go quiet, so it has to show its real body sometimes | Tells friends whom to check and whom to name | Decoys create false contradictions |
| B. Naming | A right name doubles the time it must run | Locked before the questions, so the result can't guide the name | Echoes can't be named, so each catch shortens the list of names |
| C. Real players pass | It can hide behind "Passed" if it watched well | Only a fake can crack, so a crack is always proof | A decoy is no real player, so it pops |
| D. Half escape | It needs a fixed number of catches | A cracked mask can win at any time | Every Echo is one escape fewer |

Things to watch in testing:

- In 4 or 5 player games it is easy to name the missing person. Rule B will mean more with 6 or more.
- Friends who work out that Fay is the Copycat may follow Fay everywhere, which could be dull for Fay.
- Each catch makes the next name easier to guess, which helps the friends who are behind. That may be good for balance.
- Friends on a voice call can confirm who is real. A Check is still needed to crack the mask.

## Neon mall layout (greybox first)

- A central fountain with eight areas around it: arcade, toy shop, music store, food court, photo studio, garden, service hall, lost and found.
- Two escalators lead to a balcony that overlooks the fountain. Good for spotting two of the same person.
- Every area has at least two ways out and one or two jobs.
- The food court and fountain are open meeting places. The service hall and photo studio are quiet places to change faces.
- Short sight lines at shop doors create surprise meetings. Long ones across the fountain let people compare notes.
- Crossing the mall should take 12 to 15 s, so two far-apart sightings of one person mean something.
- Since the first visual pass (2026-12-28) each area is a detailed shop with its own colour and its name on large signs. Walls, doors and distances are the same as in the greybox.
- No human-looking background shoppers. Players must never mistake decoration for a person.
- Players can hop over the balcony railing and drop down without damage (owner, 2026-12-28).
- The escalators stand still and work both ways, like ramps (owner, 2026-12-28).

Built on 2026-12-28 (224 x 224 studs). Clockwise from the top left: Arcade, Toy shop, Food court, Music store, Photo studio, Garden, Service hall, Lost and found. Back doors join neighbouring rooms, so there is a full route round the mall that avoids the fountain. A tall screen behind most shop doors stops people looking straight in. Since 2026-12-29 every doorway has glass doors that slide open for anyone who comes near. They never block anyone, make no sound, can be seen through and stay open during lights out.

## Mood and mask

Night indigo and violet, neon blue for safety, warm light in shops, red only for the Copycat. The white grinning mask is the logo, the catch effect and later the main collectible. The aim is suspense and a Mild rating. At lights out all lamps go off, the colours turn cold, and mostly the exits glow. Whoever escapes stands on a small street outside. The final thumbnail must not show the Roblox logo, blood-like splatter or a knife.

## Technical rules

- Everyone moves in exactly the same way (walking, running, jumping, and the poses for work, a Check, being caught, winning and losing). The Copycat never gets a movement or pose of its own, except the raised mask that everyone near can see.
- One server function decides who has won, using the groups in the Winning section. Nothing else may end a round.
- The server never sends whether a Check suspect was real, or whether the name was right.
- The server chooses roles, records notes and decides every catch, Check and win. A player's device is told only what that player may know.
- Small modules: Round, Roles, Disguise, Sightings, Notes, Checks, Catching, Echoes. All timings sit in one settings file.
- Follow current Roblox guidance on server authority. The catch is a custom action, not a Tool.
- Prepare all copied looks before the round starts to avoid stutter on phones.
- Names, height, walk, emotes, sounds and pets must be copied or hidden.
- Free text chat and voice off during rounds (assumption, to be tested).
- Bodies are not linked to players (`Player.Character` stays empty), because any device could read that link and see through a disguise. Emotes, chat bubbles, voice and Reset need their own solution if we want them.
- Remaining problem (tested 2026-12-28): a cheat that watches every body from the start of a round can still work out who is copied.

## Greybox test: what has to be true before art

Test with real people: at least 4, better 6 to 8. Bots can prove the rules work, but not that the game is fun. They exist only in Studio, never in a published game.

| Question | Continue if |
|---|---|
| Is it understandable? | New testers can explain the goal after two rounds |
| Is it fun? | Most testers ask for another round without being prompted |
| Is it fair? | Most losing players can say what gave it away or what they missed |
| Is it more than guessing? | Checks find the Copycat clearly more often than picking someone at random would |
| Is it balanced? | The Copycat wins about 40 to 50% over at least 20 rounds |
| Are Echoes fun? | Caught players keep playing until the end |
| Does it run well? | No stutter when faces change on a phone |

If the Check feels like a quiz, try one question instead of two before changing anything else.

## Shop and cosmetics

Approved by the owner on 2026-12-28. Details are in `Monetization Plan.md`.

- Cosmetics only. They never show who the Copycat is and never help anyone win.
- Anything seen during a round must be copied by a disguise. Outfits and masks are only worn in the lobby and are taken off when roles are given out. Emotes and victory animations are only for the lobby and the Reveal.
- A caught effect belongs to the person who is caught.
- Never sold: faster studying, longer disguises, extra Memory Checks, more marks, movement advantages, hints.
- The shop is open between rounds and for people waiting for the next one. It closes when roles are given out.
