# Wrong Friend: Monetization Plan

Version 1.1, 2026-12-28. **Approved by the owner on 2026-12-28.** The owner then set the order of work below, which replaces section 7.

| Stage | What | State |
|---|---|---|
| 1 | Shop screen and navigation | Built and tested 2026-12-28 |
| 2 | Catalog of all items | Built and tested 2026-12-28 |
| 3 | Previews, inventory, equip and unequip | Built and tested 2026-12-28 |
| 4 | Coins and saving | Built 2026-12-28. Coins tested in Studio. Saving is not tested on Roblox yet. |
| 5 | Buying with coins | Built and tested in Studio 2026-12-28 |
| 6 | Robux: products, passes, bundles | Only after the game is published privately and the Roblox setup is complete |
| 7 | Final polish | |

First categories (owner): lobby outfits, masks, victory animations, emotes and caught effects. Trails, footsteps and name tags wait, because a disguise has to copy them first.

## Proposal for Robux items (2026-12-29, needs the owner's yes)

Nothing below is active. All of it is looks only and never worn during a round, so it can't help anyone win or show who the Copycat is.

| When | Item | State | Suggested price |
|---|---|---|---|
| First | Shop mannequin (outfit) | 3D model finished, not uploaded | 149 Robux |
| First | Golden smile (mask) | 3D model finished, not uploaded | 79 Robux |
| Later, if people come back | VIP: name tag and one outfit | Not made | 299 Robux |
| Not recommended now | Coin packs | Not made | |

Why no coin packs yet: a simulation of the rewards says everything sold for coins takes about 40 to 50 rounds. Selling coins would make that short list even shorter.

Prices are guesses. Roblox pays the creator 70%, so 149 becomes about 104 and 79 about 55.

Before selling: publish privately, make each pass on Roblox, write the purchase module, test a cut-off purchase and the same receipt twice.

## 1. What exists today

Checked in the open place: 21 scripts, and none of them deal with money, saving or a shop.

| Already there | How the shop can use it |
|---|---|
| `Main` + `Modules` (server and player side) | New modules are loaded automatically |
| `GameSettings` | Coin rewards go here |
| `Round.onPhase`, `Round.groupOf` | Opens and closes the shop, and pays coins at the Reveal. The groups still exist then, so Round needs no change. |
| `Bodies` (`lookOf`) | The one place where a player's look is made, so outfits plug in here |
| `Disguise` | Already copies clothes and accessories. Needs an addition so it also copies trails, footsteps and name tags. |
| `Toast` | Short messages such as "+40 coins" |

Not there yet:

- Saved player data, coins, inventory, shop screen, Robux purchases
- Emotes. They stopped working when bodies were unlinked from players.
- A place on Roblox. The game is a file on the Mac. Saving data and creating passes or products both need a published game (it can stay private).
- A complete round. Catching, escaping, jobs and Checks aren't playable yet.

## 2. The rule that protects the game

**A cosmetic must never show who is real or who the Copycat is.** Otherwise buying (or not buying) something changes who wins.

| Item | Risk | Rule |
|---|---|---|
| Outfits, accessories, trails, footsteps, VIP name tag | A copied Alex without Alex's trail is obviously fake | A disguise copies all of them |
| Disguise transformation effect | A rare effect tells everyone which player is the Copycat | In a round everybody sees the same white glow. The bought effect plays at the Reveal and in the shop preview. |
| Elimination effect | Same problem | It belongs to the person who is **caught**: "how I vanish". Everyone knows who that is anyway. |
| Copycat mask skins | Same problem | Shown in the lobby and at the Reveal, not during the round |
| Emotes and dances | Copycat might use one the real person doesn't own | Lobby and Reveal only |
| Trails and footsteps | Bright ones make hiding harder, very faint ones could help | All about equally visible and quiet |

Never sold: study speed, disguise time, marks, extra Checks, chase speed, hints, revives.

## 3. Research

### Verified in Roblox's own documentation (read 2026-12-28)

- Passes are bought once. Developer products can be bought again and again, so they suit coin packs.
- The creator receives 70% of the price. Roblox Plus members pay 10 to 20% less and Roblox covers the difference.
- Prices differ per player (region, Plus, price tests). The shop must ask Roblox for the live price and never have it typed in.
- `BindReceiptHandler` is the newer way to handle product purchases. A purchase must be saved before it is confirmed, with its purchase ID, so it can't be given twice.
- Passes can have free trials (since 2 December 2026). Pass benefits must therefore be checked live and never saved.
- Random boxes bought with Robux, or with coins that can be bought with Robux, must show exact odds and be blocked for some players.
- Discounts must be real. No false countdowns or "almost gone", and no pushy wording such as "LAST CHANCE, ACT NOW".
- Roblox recommends a shop that is easy to find, explains its items, gets new items, and offers a variety of prices.
- Creator Rewards: 5 Robux per day for each active spender who plays 10 minutes or more, if the game is among their first three that day. So people coming back earns money even without a sale.
- Cashing out needs at least 30,000 earned Robux (about $114) and an age of 13 or older.
- Public for ages 16+ needs an age check. All ages also needs verification, 2-step verification, the full questionnaire, an evaluation by Roblox, and either 1,000 Robux (refundable) or two months of Plus or Premium.

### From fan wikis (useful, not official, may be out of date)

- Murder Mystery 2: Elite pass 499 Robux, Radio 475, seasonal knife passes 1,699.
- Forsaken: most skins cost points earned by playing (typically 800). A few packs cost Robux. Character levels unlock free skins.

### Not found

No official figures on which cosmetics sell best, or on normal buying rates per genre. Percentages on guide websites had no source, so this plan doesn't rely on them.

### Claude's recommendations (opinions)

- Follow Forsaken's idea: most items for coins, a small premium range for Robux. Players then have a reason to return.
- Sell what others see most: outfits, trails, footsteps, name tags. Then lobby emotes and victory poses.
- No random boxes at the start. They bring legal rules, and much of the audience is young.
- Weekly free reward and simple daily reward, with no punishment for missing a day.
- One small themed collection a month, with a true end date.

## 4. The shop

**Style:** the third example picture (dark panel, neon borders, slanted tabs) fits the neon mall best. From the first: big, clear price buttons. From the second: a category list at the side. The white mask is the shop's logo. The shapes and icons will be our own.

**Layout**

- Top: title, coin balance with a + for coin packs, close button
- Left: Featured, Outfits, Masks, Effects, Emotes, VIP, Coins
- Middle: item cards with picture, name, rarity and price. Badge: Owned, Equipped or Locked (with how to unlock it).
- Right: big preview on your own avatar that you can turn, with Buy or Equip. On a phone it opens over the cards.

**When it is open:** while waiting, in the lobby, at the Reveal, and for people waiting for the next round. The button is hidden during a round and the shop closes when roles are given out. A purchase that is still running is always completed.

**Buying:** coins ask "Buy for 300 coins?" once. Robux always uses Roblox's own window. Nothing pops up unasked. The celebration plays only after the server has confirmed the purchase.

## 5. What gets built

| New part | Job |
|---|---|
| `Shared.Catalog` | One list of all items: name, type, price, rarity, pass or product ID. A new item of an existing type is one new entry. |
| `PlayerData` (server) | Loads and saves coins, items, equipped items and purchase IDs. Only one server at a time may hold a player's data. If loading fails, nothing is overwritten and buying is switched off. |
| `Coins` (server) | Pays at the Reveal. Also the only way to spend coins. |
| `Inventory` (server) | Checks price, balance and ownership, then gives or equips the item |
| `Purchases` (server) | Robux products and passes |
| `Cosmetics` (server) | Puts equipped items on bodies. Used by `Disguise` too. |
| `ShopScreen` (player side) | Only shows and asks. It never decides. |

A player's device sends only "buy item X" or "equip item X", never a price or a coin amount. Each player's coins and items are sent to that player only.

## 6. First prices (guesses, to be adjusted)

| Coins earned | Amount |
|---|---|
| Finish a round | 40 |
| Win | +25 |
| Each job (when jobs exist) | +5 |
| First round of the day | +50 |

| Item | Price |
|---|---|
| Simple effects, name colours | 150 to 300 coins (about 3 to 6 rounds) |
| Outfits, emotes | 500 to 1,000 coins |
| Best coin item | 2,500 coins |
| Small premium item | 49 to 99 Robux |
| Premium outfit | 149 to 249 Robux |
| Bundle (cheaper than its parts) | 299 to 399 Robux |
| VIP pass | 299 Robux |
| Coin packs | 49, 99 and 249 Robux |

VIP: name tag, one outfit, one footstep effect, a VIP corner in the lobby. No extra coins at first, so it stays purely cosmetic.

Scale: a 99 Robux item earns about 69. The 30,000 needed for a cash-out is about 430 such sales.

**First collection (12 items, simple to make):** 3 trails, 3 footstep effects, 2 caught effects, 2 name tag styles, 2 victory poses. Outfits, masks and emotes follow: outfits and masks need Blender, emotes need a new system. Other creators' Marketplace items won't be resold.

## 7. Order of work (first proposal, replaced by the table at the top)

Each step is tested and shown before the next one starts.

| Step | What | Tested by | Needs from the owner |
|---|---|---|---|
| M1 | Shop screen and navigation with the catalog. Robux items say "Coming soon", and nothing can be bought yet. | Computer and phone sizes, every phase | OK on the look |
| M2 | Coins and saving | Rejoin, two servers at once, failed loading, server closing | Save the place to Roblox (private) and allow Studio to use saved data |
| M3 | Buying with coins, inventory, equipping. Disguise copies all of it. | Fake requests, double clicks, too few coins, copied player looks identical | |
| **Then jobs and gameplay steps 6 to 8** | A round that can really be won | As in the Roadmap | |
| M4 | First collection of 12 items | Speed on a phone, equal visibility | OK on the items |
| M5 | Robux purchases | Test purchases in Studio, interrupted purchase, same receipt twice | |
| M6 | VIP, premium items, coin packs | One real purchase | Create or approve each pass, product and price |
| M7 | Animations, particles, sounds, daily reward | Phone performance | |

**Why gameplay sits in the middle:** M1 to M3 are the foundation and are cheap to do now. But a shop earns only if people stay, and right now nobody can catch, escape or win. Coins for wins and jobs also need those parts. Neon Tile Tumble had a finished shop with five passes, and 5 visits when last checked.

**What this changes:** the Roadmap has monetization as stage 8, after people already come back. M1 to M3 would move to now, the rest to after step 8.

## Sources

- Roblox: [Monetization](https://create.roblox.com/docs/production/monetization), [Monetization foundations](https://create.roblox.com/docs/production/game-design/monetization-foundations), [Passes](https://create.roblox.com/docs/production/monetization/passes), [Developer products](https://create.roblox.com/docs/production/monetization/developer-products), [Managed pricing](https://create.roblox.com/docs/production/monetization/managed-pricing), [Roblox Plus](https://create.roblox.com/docs/production/monetization/roblox-plus), [Paid random items](https://create.roblox.com/docs/production/monetization/paid-random-items), [Creator Rewards](https://create.roblox.com/docs/creator-rewards), [Developer Exchange](https://create.roblox.com/docs/production/monetization/developer-exchange), [Publishing](https://create.roblox.com/docs/production/publishing/publish-games-and-places), [Player data and purchasing](https://create.roblox.com/docs/cloud-services/data-stores/player-data-purchasing), [MarketplaceService](https://create.roblox.com/docs/reference/engine/classes/MarketplaceService)
- Fan wikis: [MM2 passes](https://murder-mystery-2.fandom.com/wiki/Gamepasses), [MM2 Bloom pass](https://murder-mystery-2.fandom.com/wiki/Bloom_Gamepass), [Forsaken skins](https://www.forsakenhub.com/tools/forsaken-skins)
