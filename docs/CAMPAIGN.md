# Campaign design (2026-12-23)

Agreed with the family by voice unless marked *(suggested)*. **Not built yet.** Where this disagrees with older notes, this
wins. The family reads and edits a Claude doc called "Isle Raiders: campaign design"; carry changes both ways.

**Keep it simple.** If it needs explaining twice, it is too complicated.

## Shape

**Words:** a *campaign* is the whole thing, from an empty home island onwards, many expeditions long. An
*expedition* is one trip. One keepsake is earned per campaign, so a big collection takes a long time.

- **Campaign is its own mode,** chosen on the first screen. Quests, home islands, horns and heroes belong to it and stay out of
  quickplay (decided 2026-12-23).
- **Quickplay:** one island, one battle, nothing kept. This is what exists today.
- **Campaign:** persistent home island > horn > expedition > rewards > home. Home, unlocks and boat persist **for
  the length of a campaign.**

- **Roguelike. Replayability is key.** Each campaign rolls its own mix of islands; the dragon crags, say, may never appear.
  So no unit, building or final battle may depend on one particular island turning up. Keep the mix in `data/`, picked by seed.
- **Four players, four styles, in every campaign.** Unlocks are shared by everyone who went, so most of the difference must
  come from what each player invests in. Upgrades need to branch and go deep, not just add numbers. When rolling a mix, check
  that it supports at least four distinct styles, counting the ones always available from the start; add a test for this.

- **Keepsakes** (the kids' decision). At the end of a campaign each player is offered two or three of the things
  they earned in the campaign (see Big upgrades) and picks one to keep forever; the rest stays behind with that campaign; the collection grows over time and becomes that player's personality. One source can offer several forms: a dragon
  egg (start with one), a dragon compass (the dragon island is on any future map), dragon lore (dragons stay unlocked). Each
  player chooses alone. A finished island may be saved as a trophy.
  - **You start each campaign with everything you have kept** (2026-12-23; replaces bringing only one set). If collections get
    too big the rewards can be reset, *maybe* as seasons. Length not decided: a week, two weeks? After a season you
    may get a **unique skin** for the things you kept, or a buff (not decided). Suggested: a skin, since buffs would bring back the
    head start a reset removes; count campaigns rather than days; keep old collections viewable in a trophy room. Tag each keepsake with its season from the first save version.
  - Keepsakes are the only thing that outlives a campaign. Store them apart from the home island, with their own version.
  - They are long-lived and precious: never let an update or a failed save lose one. Include them in the backup code.
  - A compass changes the shared island mix, so the mix is rolled after everyone's keepsakes are known.
  - **Keepsakes come in sets that build a fantasy.** About five to a set. Hold all five dragon keepsakes and you have the best
    dragons possible. A finished set should **feel overpowered**: that is a goal, not a bug. The best sets end in something
    insane, such as a Star Heart forge. Sets live in `data/`; a set needs a name, its pieces in order, and what each does.
  - **Compass or lore?** The compass puts the dragon island on the map, so everyone in that campaign gets a shot at
    dragons. Lore unlocks dragons for its owner only, and is harder to earn because it is the strongest.
  - "Three at a time" was suggested and not taken up. Do not cap a set. Everything comes along (see above).
  - **Finding something you already have is a bonus, never a dud.** If you own dragons and the group finds dragons, you get
    more, such as two dragons at once. Every reward needs a "you already have this" version. Neither
    dragon uses a squad slot.
- **You always get stronger.** The family's firmest rule. Upgrades must make the game feel easier and grander, never more tedious.
  Enemies scale with the **number of players and the trip chosen (normal or scary), never with how upgraded anyone is.** Someone
  who wants a challenge picks a scary trip. A maxed tower nearly winning alone (the Star Tower does) is right: leave it.
- **Never show locked legendary things.** Keep them secret until found; a locked button only disappoints.

## Home island

- One per player, slightly larger than a battle island. Never several on one screen.
- **One of each main building** (hall, dragon nest and so on), and as many mundane ones as you want. **No fixed plots:** build
  anywhere, on an island with some larger open areas so there is always room (2026-12-23). The "everything stays reachable" rule and the lit-up tiles stay.
- Gold mine on a gold vein: extra supplies in battles. Farm, upgradable: bigger squads. Mage tower: needed to field mages,
  unlocked at the mage college. Dragon nest: unlocked by an egg; sells dragon upgrades. Sheep farm: from sheep island.
- **Only the main hall brings raiders** (decided 2026-12-23; it used to be every big build). Each base has one main building.
  Upgrading it draws an attack aimed at it. Mines, farms, nests and the rest are built in peace.
  A pop-up warns first; then choose help horn or alone. Win: finished. Lose: the hall keeps its old level *(suggested)*, try again.
  What a bigger hall gives is open; suggested: other buildings can be upgraded only as high as the hall.
- **Rebuild anything for a modest cost** (2026-12-23). Whatever unique thing it took (Star Heart, dragon egg) **always comes back
  in full.** A wrong choice must never be able to ruin an island.
- Alone pays a small bonus. Helpers earn resources for their own islands.

### Choices and flavor

- **In battle you can build only the towers you have at home.** Home upgrades are the point, and a rare one is why friends
  want you along. Quickplay keeps every tower open to everyone *(suggested)*.
- **Nobody can have everything.** Space and resources at home are limited, so islands differ: one player goes for trebuchets
  and catapults, another for dragons. Never add a way to max out everything.

## Playing together (rebuilt 2026-12-23, after the family tried horns that called people from separate games: nobody saw them)

- **Everyone is in the same campaign from the start.** All build at the same time, and nobody is hurried.
- **The horn is a call, and everyone answers it** (reworked 2026-12-24 in 0.10). A small box in the corner, never a popup in the way, says "Maddie is
  calling! Defend Maddie's hall" with "I'm in!" and "Not now". Once everyone has answered, a short countdown runs. Whoever is coming can ask for more time once per trip, which never adds up, and the leader (who sounded the horn first) has "Go now" to end the wait (0.15.1: someone tapped it on and on and nobody could sail).
- **Nobody is ever taken along without saying so.** Whoever stays home can jump in later. Anyone can sail home from a battle, the host too, and is
  still in the alliance. "The alliance just persists. You guys are all doing your own thing, but every now and then the call goes out."
- **The game opens on your island** (2026-12-23), as you left it. There is no "campaign" to choose; quick games are behind Menu.
- **Your island is always yours.** Anyone can leave or lose the connection and carry on alone; the others go on too, and someone takes over
  when the host goes.
- **Friends find each other.** On the family network every island can be seen: whoever is alone gets a popup with a horn when a friend is
  playing, and can drop in at any time, even into a battle. On the public site a player chooses to let friends in.
- **You can sail alone.** *Maybe* NPC helpers later: from islands you saved, buffed by your upgrades, needing no orders.

## The island alliance (2026-12-24; replaces the words "campaign", "host" and "join" on screen)

- **Your island is the game.** You wake up, open it, and there it is. Nothing to click first. Like a quiet round of Islanders next to the
  battles. It lives on in and out of any alliance, and gets livelier over time (birds flying by, and more).
- **Linking islands is an alliance.** Behind the scenes it is a hosted room; nobody needs to know. The corner of the screen lists every island
  in your alliance and any others in sight, each with one tap to link. Built in 0.7.1.
- **A call for help reaches everyone nearby,** linked or not: "James is calling for help! I'm coming!" Built in 0.7.1.
- **Your island is refreshed when you start over:** a new one with a new theme, and better each time. *Which things carry over is open.*

### Squads that last (built in 0.11)

- Every squad has a **leader with a name**, who stands a head taller. Levels are kept from battle to battle (`rank_deeds`, up to 10).
- **The roster** lists everyone you lead, on the boat or at home. Tap to swap. The boat holds two (`ship_sizes`: 2, 3, 4, 5); bigger ships will carry more, and on a
  crowded island the rest wait on the boat and come ashore for nothing when there is room.
- They are drawn at home: whoever is coming stands beside your boat. Tap a squad, then a spot, to send them somewhere, just for fun.
- **A beaten squad rests,** even if it was brought back during the battle: two trips, or one with a healer's hut (Dan, 2026-12-24). Never gone for good.
  Someone else takes their place on the boat by themselves, so small kids need not think about it.
- A new kind of soldier brings a squad of them along. More squads cost gold, eight at most.
- Still to come: faces, renaming, bigger boats.

### Seven steps for towers, five for walls (built in 0.23)

- A kind that ends in "+" is the step in between: the same building with something added (`view/models_plus.gd`: shields, banners, gold bands, torches, crystals). `tower` > `tower+` > arrow, mage or trebuchet > `+` > the
  next > `+` > the legendary one, which still needs a Star Heart. `wall` > `wall+` > archer wall > `stone_wall+` > `rampart` (the castle wall), or a gatehouse on the way.
- To add a step: a new kind in `data/buildings.json` between two others, its name in `data/maps.json`, and what it adds in `PlusModels.add`. A check walks every way up and wants each step to be better than the last.
- `learn` still names only the big steps; the ones in between come free with the one before.
- **Squad gear:** levels 3, 6 and 9 put new gear on every member: steel, then cape and plume, then gold and wings. Animals and siege machines have their own. Dragons and giants grow in their own way instead.

### Unlock by unlock (agreed 2026-12-24, next)

- **What you can build at home and on an expedition is the same.** Today an expedition offers more, and nothing says why.
- You start with little (wooden stockades) and **unlock in many small steps** through quests, rewards and events. It unlocks at home, and then it is
  yours on every trip. There is always a next thing, and a reason for one more trip.
- What is not upgraded yet must not be too soft in the first few missions, and the people who can build better things should come early.
- Always show clearly what is locked and what would open it.

### Three ways to get stronger (agreed 2026-12-24; the first was built in 0.23, stronger than planned here)

Today squad levels, upgrade cards and the forge do nearly the same thing, and the family finds that clunky. Each gets its own job:

1. **Squads level up** by fighting, for good: a bit more health, attack and defense each time. Small numbers, always growing.
2. **Your island sells lasting gear:** better swords, arrows and so on. Gear for troops and gear for mages come from **separate buildings**. More
   kinds of building at home, such as a siege workshop.
3. **Cards between waves are mostly for this battle,** shared by the team, roguelike and random, from a **much bigger pool**. They must *look*
   temporary: extra fighters are villagers in other clothes who run out of the houses, health is a blessing that a mage casts or a tower glows
   with, arrows catch fire. **A few cards are small and last forever** (gold border *(suggested)*).

- **Squad size is not a lasting card,** or squads would grow to hundreds. Lasting growth must feel strong but stay bounded.
- A helper arrives **in their own boat,** with the squads they equipped at home, and can build basic things.

### Longer battles with a shape (built in 0.9.0, except the mother dragon, who needs the dragon chain)

- **About ten waves** per battle; the first trips have four today, which is too short.
- Harder within a battle, and harder from trip to trip, as one related progression.
- **Mini bosses and bosses.** Each island has its own shape: a mini boss at 5 and a boss at 10; or a mini boss at 9 and a bigger one at 10; or the
  mother dragon circling through wave 9 and coming down on 10.

### New things without a new version (agreed 2026-12-24, not built)

- The aim: a room full of kids is playing, and a new unit or an easier setting reaches them **without changing the game**.
- *Numbers* (health, damage, costs, waves, bosses, card odds): live. This must cover **everything needed to tune how hard it is.** No dial for
  players: Dan says "too hard" or "too easy" and the numbers change (2026-12-24).
- *New mixes of known parts* (a unit from an existing body, a color and an existing attack; a card from existing effects; an island): live too.
- *Truly new* models, moves or behavior: a new version. So build a good box of parts early.
- How: the server hands out the `data/` files, the host's copy is sent to guests with the island, and a battle keeps the one it started with. Data that
  does not pass the checks in `_test_data` is refused, and the built-in copy is used.

### Helping a friend's hall (built in 0.10; replaces the rickety towers)

- **What anyone builds while defending a home island stays there,** win or lose, with a flag in the color of whoever built it. Dan: little kids
  "should be getting a big boost" from friends who are good at building. Your own buildings stay too, and yours are never lost.
- Gifts can be upgraded and taken down, but are worth 1 gold, or friends could build money.
- Helpers win 45 gold and a Star Heart. Helping should be a better deal than going off alone.

### Wishes from 2026-12-24, for later

**Expeditions:** choose the length (easy and short, medium, long) apart from how scary it is; quest finds are better the longer and scarier it is. Whole
quest chains arrive at once, as a series of about ten islands with their own bosses; the mother dragon belongs to the dragon chain.
**Fewer, scarier enemies** as things get harder, never hordes (Bad North, not Diplomacy Is Not an Option).
**Upgrades must be felt.** Never 1%.
**Siege engineer** found on an island: builds a siege workshop at home, turns squads into catapult crews, and unlocks trebuchet towers that shoot slowly
and very far.
**Cards for buildings** (spikes, stronger walls). Team cards stack up fast: watch "More friends".
**Home:** move your squads around, a training ground where they spar, birds, a name for your island ("Laser City"), slopes that look like wood or
stone, more house tiers below the castle with archers (stone, spikes, two floors), walls that bend into the cliff beside them.
**Walls:** double-tap to pick a whole stretch and upgrade it at once; corner towers stand taller; no brown pad under wall archers.
**Dragons:** one more nest level; spearmen run to the nest and climb on.
**Map maker:** small, medium, large and extra large.
**Look:** spearmen's hats are too much like archers' hats; make it clear which squad is picked; alliance list in the top right.

## Making islands (built in 0.8.0)

- "Make an island" on the home screen and in the menu. Brushes: land, water, hill, high hill, slope, house, villagers, towers (every tower, wall and forge). "Change the look" picks a tile set. A new tile set or building goes into `data/maps.json` too; a test checks. Undo, a big brush, two
  fingers (or the right mouse button) to turn.
- **Small kids can't get stuck:** "Fix it for me" makes any scribble playable, and changes as little as it can.
- Every stroke is kept. "Play it now" tries it alone, "Play it together" asks the alliance, which pays a little and uses no trip.
- **"Add to our islands" puts it in the family pool** on the home server. Trips (`trip_chance`) and quick games (`quick_chance`, `data/maps.json`) land
  there sometimes, with the maker's name. Never the first trip or the last battle. Rewards are the same as on a random island.
- On the public site there is no family pool; "Map code" carries an island anywhere.
- Next, maybe: reshaping your own home island, for gold.

## Expedition islands

Start with guards and archers. Every other unit is earned from an island, often after fighting beside it or using it there.
Everyone who joined gets a reward (see Rewards).

| Island | Trip | Battle | Reward |
|---|---|---|---|
| Village | normal | defend; a random name, and an NPC squad: spearmen the first time, then anyone you know | that squad joins you |
| Any other place | both | | about one in three also sends you a squad, as a surprise (Dan, 2026-12-25) |
| Mage college | normal | defend | mage squads or upgrades |
| Sheep island | normal | lots of sheep | sheep farm |
| The siege engineer | quest | keep her workshop standing; boss is a catapult ship (built in 0.13) | catapult crews, trebuchets |
| Raider camp | open | storm from the sea, then defend it; ruins cheap to patch | gold, rare items |
| Dragon crags | scary | no houses; defend a nest of eggs | an egg each |
| Kraken graveyard, undead island | scary | open | open |

- **Quest items:** find, then do something to keep (eggs). **Rewards:** given for winning (an ancient horn).

### Rewards: Star Hearts for all, treasures of your own

- **Star Hearts are the main currency,** the reason to sail. Nearly every expedition gives each player one, or something just as good
  such as a dragon egg. Not every single battle phase. At home, a Star Heart opens the next tier of a building.
- **Treasures make players unique.** All four players holding the Grail would make it "not the Grail". So after an expedition
  each player is offered **two treasures drawn from a pool of five or six, and keeps one** *(our reading; confirm)*.
  Different players should see different offers, and a hero item someone holds should leave the pool for the others *(suggested)*.
- **Getting the same treasure again upgrades it:** a second hammer makes your Builder better. Going deep on one or collecting
  them all are both good plans.
- Open: does every player still get an egg at the dragon crags (agreed earlier), or does the egg become a treasure pick?

## Dragon chain

Crags, skulls, bones, scorched rock > mother dragon circles and roars early as a warning > she attacks in the last wave, and
only arrows and mage towers can hurt her; under-upgraded players are meant to lose > an egg each > build a nest at home
(in peace) > the dragon comes to every battle and **uses no squad slot** (changed 2026-12-23). In battle it circles; the player picks where it FOOMS next.

### The three islands (Dan, 2026-12-24: ten was "too much", "Let's do 3 islands"; built in 0.12)

Story: something burns islands; hunters are after it; they turn out to be egg thieves; the mother takes you for one too. Beaten, she lands, sees the eggs are safe
and gives one to each player. She never dies. **Only hunters and dragons to fight:** no rats or witches here.

| Island | Rounds | What happens | Boss | Also gives |
|---|---|---|---|---|
| 1 The burned village | 10 | nets hold a squad until a friend frees it; her shadow, then a first flyover burns a beach | Net Master | sky bows: arrow towers reach farther, hit flyers harder |
| 2 The egg thieves | 10 | the hunters' own island; they grab eggs and run for the boats | Hunter King with the egg basket | dragon-scale cloaks: squads stand fire longer |
| 3 The crags | 12 | no houses, defend the nest; she circles, burns, lands in round 12 | the mother dragon | an egg each |

Islands 1 and 2 have a smaller hunter boss around round 5.

- **The crags have their own tile set and models** (Dan, 2026-12-24: "spikes, darkness, charred, overall look should look very dragon graveyardy. Big bones"). Black
  cracked rock with embers, ash for sand, no grass; jagged spiked cliffs; rib cages to walk under, house-sized skulls, half-buried spines; burned trunks; dark sky and
  sea with a red glow and drifting ash; a nest of bones and burned logs with glowing eggs. Squads, enemies and fire warnings stay bright enough to read *(suggested)*.
  Build it as a theme in `data/`, so later islands can have their own and later quests can reuse this one: Dan wants "some kind of dragon
  upgrade thing you seek out later".
- **How hard:** `fierce` in `data/campaign.json` makes each hunter tougher and harder hitting. More hunters (`scale`) do not make it harder, since they pay more supplies, and they
  are hordes. Aim: an average player alone wins the crags, or the siege quarry, about two times in three. In round 12 hunters storm the nest while she fights, because she never harms it.
- **The mother:** shadow first; burns a strip at a time and the ground glows before; only arrows and magic reach her in the air; every squad can charge when she lands to
  rest; wilder as she tires.
- **The prize:** the egg rides home on the boat, hatches in the nest in the owner's color, gets a name, grows up over the next few battles.
- **At the nest you pick which squad rides** (Dan, 2026-12-24). That squad is the dragon for the whole trip, and every trip until you pick another. It keeps its own
  leader and level. This replaces "uses no squad slot". A beaten one rests like any squad.
- Taking the nest down gives the egg back. The dragon keeps its name and size. A new keepsake, the dragon egg, starts the next campaign with one.
- Friends at different points of the story each see their own next island at the horn; whoever helps win one is as far along as the rest.
- Its own choice at the horn. Winning opens the next island; losing means trying the same one again. Whoever helps win the crags gets an egg.
- Until a player has beaten it, the nest is shown nowhere, not even locked.

## Quests are surprises (Dan, 2026-12-24; built in 0.16)

**All quests are on super scary trips, and half of those trips are a quest** (`quest_chance`), as long as there is one left to find. Normal trips are just normal; short trips are gone, and the
last battle is on hold (`last_battle` in `campaign.json`) until its prize is worth it (Dan, 2026-12-26). `CoreCampaign.surprise` throws the coin anew every sailing (`home.sailed`). `home.met` lists the quests
you have been to: from then on the next island (or another try) is a choice at the horn. Won quests stop turning up unless a friend on the trip still needs one.

## Giant quest (built in 0.16; Dan, 2026-12-24)

1. **The smashed village, 6 rounds.** Boulders come over the hill, then a giant drops by three times and wanders off tired, then fights. Beaten, he sits down and cries: zombies took over his lawn.
2. **The giant's lawn, 10 rounds.** A tribute to the classic zombies-on-the-lawn game, in our own style: no names, looks, music or words from it. `core/lawn.gd`.
   - Rows. Zombies climb out of graves (a grave shakes first; a squad standing on it keeps it shut) and never leave their row. **Squads stand in rows too** and mind their own row.
   - Clutter keeps you from building, and never stops a zombie.
   - Garden helpers only here: beehive, scarecrow, sprinkler, compost, garden gate. Rock towers work too.
   - One boulder for each row and side when a zombie reaches the end; after that they pound on his door.
   - Gravedigger in round 5, Bell Ringer in round 10, when the giant bursts out and anyone may lead him.
- **The prize:** heavy boots after island 1. Then the giant: **one named unit of his own, not a squad turned into him** (Dan), who **takes one squad's spot on the boat** (Dan). Swings at
  everybody in front of him, steps over walls, stomps, eats a snack beside a house to heal. One each. Ogres are something else, smaller, for later.
- Keepsake: the giant's flower.

## Fairy fox quest (built in 0.17; Dan, 2026-12-24)

Three islands with a look of their own (`fairy`): she steals your flag (mushroom meadow, 8 rounds, the Toad Baron who leaps on a marked spot), runs through magic doors that your
squads can use too (lantern woods, 8, the Twin Tricksters who swap places), and leads you to her forest (10, guard the great tree from creeping brambles, the Bramble King who heals
while brambles stand).

- **Tag:** the fox runs about in some rounds. Two squads close to her at once catch her: 5 supplies each, and one squad turns into animals until the round ends. Nobody hurts her.
- **The prize:** her den at home. The Animals button there (or on the den) turns a squad into an animal: tap a squad, tap a picture. **It changes on your island at once, and sails and fights like that** (`wild`; Dan, 2026-12-26).
  In battle the button above a card opens a row of pictures: every animal you have unlocked, or back to themselves, **until you turn them back** (Dan). Once you have one animal, every squad can turn into something.
  Each animal is a class of its own: cows charge, dogs or cats fight as a pack, bears block, owls fly over anything, bunnies stab with knives (boing, boing) and dig a burrow from where they stand to where you send them
  that every squad can hop through (`core/animals.gd`). An animal has `pack` in `data/units.json`: how many of them a squad of five becomes.
- **One animal for each win** (Dan). She keeps turning up (`again` in the quest) until you have them all. More can be added to `animals` in `data/campaign.json`.
- On the way: lucky paw (squads 12% faster), fox lantern (boats take 25% longer). Keepsake: the fox's bell.

## Learning to build, step by step (built in 0.20; Dan, 2026-12-24)

- A **new** island starts with rock and arrow towers, wooden walls and a forge. Each ordinary trip you win teaches the next thing in `learn` (`data/campaign.json`): gatehouse, archer wall, crossbow
  tower, great gatehouse. Quests teach the rest (`learn_from`: the college teaches mage and crystal towers; the engineer still brings trebuchets).
- What you learn is yours at home and on every trip. **In battle the team shares it:** one friend who knows is enough for everybody. Quick games have everything.
- **A home from before 0.20 keeps everything it could build** (Dan). A saved home without `knows` counts as knowing it all.
- At home one grey card shows the next thing a won trip will teach. A tower's panel shows what is still locked and what opens it. Legendary things stay a secret.
- To put a new building behind this, give it `learn` in `data/buildings.json` and add it to one of the two lists.

## Mage college quest (built in 0.20)

One island, ten rounds, from the third trip on (`college`). The great crystal cracked and every spell got loose. A squad of mages fights beside you while the others mend it; it grows after rounds 3, 6
and 9, and shoots by itself, harder each time.

- **Loose spells:** spellbooks that fly about and spit sparks, empty armor (arrows bounce off, mage fire doesn't), golems that fall apart into three pebbles, and **hushers: no tower near one shoots**, so a
  squad has to go and deal with it. The Great Golem (falls apart into two golems) in round 5, the Great Hush in round 10.
- **The prize:** mages, a new kind of squad whose fire burns a crowd; mage towers and crystal towers. Keepsake: the mage's hat.

## Sheep quest (built in 0.20)

One island, ten rounds, from the second trip on (`pasture`, `core/flock.gd`). The shepherd's flock **moves to a new meadow every round**, marked with a flag, so squads matter more than towers.

- Rustlers carry sheep to the boats; beat one and the sheep hops down. Every round a lamb is born for each player, and more friends means a bigger flock. Fewer than four sheep left, or the barn down, and it is lost.
- Now and then a rustler picks a grumpy sheep, which blows him up and trots back. Some sheep off the boats are wolves in disguise, and nobody sees through it until they are close.
- The Shear Terror in round 5. The Big Bad Wolf in round 10 huffs and puffs: step out of the circle or fall over.
- **The prize:** a sheep farm at home that sends an exploding sheep into every battle by itself, every 15, 11 or 7 seconds. Keepsake: the shepherd's bell.

## Farm quest (built in 0.18; Dan, 2026-12-24)

One island, eight rounds (`harvest`). Three fields that grow after rounds 2, 4 and 7. A field is a nest whose eggs are crops (`eggs`, `replant`: two supplies a crop). Raccoons carry crops to
the boats, crows fly over everything (only arrows and magic reach them), goats and hogs eat on the spot (`gobbles`). The Raccoon Boss in round 4, the Great Gobbler in round 8.

- **Nobody has a farm before winning this.** It has `first`, so it is the first surprise on normal trips. A farm from before 0.18 is packed away on loading (`farm_was`): its gold and Star
  Hearts stay in it, and **it comes back at its old size** with the first win (Dan).
- **Every return and win unlocks the next size** (Dan): `farm_size`, up to the windmill farm. Magic seeds, the keepsake, count as having won.

## Old keep quest (built in 0.18; Dan, 2026-12-24)

One island made by `core/oldkeep.gd`, ten rounds (`ruins`). A hall on a hill with sixteen ruins round it. After every round each player taps ruins (three alone, two each for two, one each for
more) and **the Crenellator** walks there and builds them back, hiding under his bucket when raiders come close. Ladder crews climb walls nobody guards, siege towers pour raiders over them. The Wall Breaker in
round 5, the Raider Warlord in round 10.

- **The prize:** he moves in with a License to Crenellate and opens the later upgrades of the hall: the royal castle, and a new fourth level, the crenellated castle, whose archers shoot by themselves.
  The mine and the farm get a fourth level with it. The stone keep stays open to everyone, and nobody loses a castle they have (Dan). Until then the hall shows no next level.
- Keepsake: the golden trowel. This replaces the broken fortress island; super walls could come from him later.

## Kraken quest (built in 0.19; Dan, 2026-12-24)

One giant island made by `core/kraken.gd`: a ship graveyard atoll, a ring of land round a lagoon of four pools with a gap between each. Only on scary trips. A wild young kraken swims in the lagoon.
**Herd it into the cage in the last pool with foghorns** (3 supplies each, only on this island): it swims to the quietest water it can reach, so put them behind it and leave the way ahead quiet.

- **It really swims** (Dan, 2026-12-25): away from noise, through the gaps, from pool to pool, in a round and between rounds. There is no bar and nothing to wait for. When it swims into the cage, the door
  falls shut. After three rounds in one pool it gets restless and goes on by itself, so a hunt always ends. Old Pincher and the Chain Captain turn up after it reaches pools 3 and 4, and nothing depends on them.
- It looks like a squid: the long body lies under the water, the arms are long (Dan).
- The farthest pool is saved (`home.pool`): lose or leave, and next time you start there.
- Noise on every side makes it panic and smash a horn. It splashes squads that stand by the water; they fall over and get up again.
- **The Wreckers:** wreckers, divers (come up on any beach, only bubbles give them away), chain hookers (pull a soldier out of line), crab riders, horn breakers (go for the foghorns).
- Once it is caged, the Wreck Queen comes to steal it, in a ship made of a hundred wrecks. When she is half beaten the kraken holds her still and squeezes: now it trusts you. The last blow is yours; it never pulls a boss under (Dan, 2026-12-25).
- **One foghorn each per round** (Dan, 2026-12-25), so a hunt takes time: about ten rounds. It stays at least two rounds in a pool. With more players it is braver.
- **The prize** (Dan): a kraken of your own, with a name. It never takes a place on the boat and takes no orders: in every battle it pulls a raider boat under now and then (every other round; every round once it has
  grown twice; sometimes two when it is full grown), and holds a boss's ship still for a moment. It lives in the water by your boat at home. Keepsake: the kraken whistle.
- **Taking a boat is a show** (Dan, 2026-12-25), over five seconds: arms come up, the boat stops and shakes, breaks in two and is pulled under. It looks out of the water here and there all through a battle.
  Then it rests: 20 seconds for one player, 10 more for each friend (`kraken_rests`; Dan). A boss whose boat is taken swims ashore, soaked and sore, with 70% of his health.

## Grail quest (built in 0.22; Dan, 2026-12-26)

For King Arthur. Three islands, from the fourth trip on (`britain`, `core/grail.gd`, models in `view/models_grail.gd`). The only quest where **you attack**.

- **Arthur** fights beside you and never dies: beaten, he kneels until a squad stands beside him or the round is over.
- **1. The king's camp,** 8 rounds. Guard the ram while it is built (it grows after rounds 2, 4 and 6). The Black Knight walks from squad to squad and leaves houses alone (`duels`). Prize: Arthur's banner, squads
  learn 30% faster (`banner`).
- **2. The castle gate,** up to 10 rounds. **One gate and one ram for every two players.** A ram rolls and knocks only with a squad beside it and no enemy close. Each round the king's stone thrower takes a bit off
  every gate, so it always ends. When the last gate falls the Gatekeeper comes out in that very round, and beating him wins it. Prize: the king's shield, 20% more arrows bounce off (`shield`).
- **3. The Grail,** 6 rounds or fewer to take the castle, then 6 to hold it. Stand beside a tower with no enemy near and it is yours. With all four, the ram breaks into the keep, the Grail stands up every fallen squad,
  and the castle is ours. If a round goes by without a tower, the king's knights take one; by round 6 it is found anyway. The Baron rides at people in a straight line, shown on the ground first (`lance`).
- **The end:** a squad picks up the Grail and brings it to Arthur, and he keeps it (Dan). If nobody does, he comes for it. **He retires and names you king or queen of the Britons** (Dan): a crown over your hall, and your title at home.
- **The prize: battering rams.** Any squad can bring them (`ram`, the Rams button at home). They charge in a straight line and send everyone flying, bosses too. Keepsake: the king's crown.
- Boulders from catapults and trebuchets keep a castle tower quiet for four seconds and break gates.

## Siege quest (built in 0.13)

One island, ten rounds, open from the third trip on. An old quarry: raiders want the engineer's machines. **Keep her workshop standing.** A trebuchet already stands there and everyone
may build more, so you use the prize before you own it.

- **Raiders with siege gear, few and scary:** rams ignore soldiers and break buildings; powder carriers blow up what they reach, or their own friends if you are quick; fire-pot
  throwers; the Great Ram in round 5.
- **The Catapult Ship** in round 10 never lands. It sails round the island, marks spots with red circles, and boulders come down there. It also sends boats. Arrows, magic, dragons and
  boulders reach it; any beach is close enough for archers when it passes. Below two thirds and one third of its health it throws faster and more.
- **The prize:** the engineer moves to your island. Her workshop is free, one per home. There you pick which squads bring **catapults**: two machines that throw over
  everybody's heads, slow, and bad at anything close. Any number of squads may; tap again to change back. A dragon rider can't be a crew as well.
- **Trebuchet towers** grow from a rock tower: trebuchet, great trebuchet, comet trebuchet (legendary: three burning comets). Very far, very slow, never at their own feet. **One player
  who knows the engineer is enough: then the whole team may build them.** Until someone does, they are shown nowhere.
- Keepsake: siege plans, which start the next campaign with her.

## Ship quest (built in 0.15)

One island, ten rounds, open from the third trip on: a palm cove with old wrecks.

- **Round 1 is a rescue.** The shipwright sits in a cage on the far side. Guards jump out when the fight starts. Beat them and stand beside the cage; it opens by itself. He walks to the beach alone,
  ducks when raiders come close, and can't be hurt. Boats keep coming until he is there, so it always ends one way or the other; towers all round the ship don't stop him.
- **Rounds 2 to 10: guard the ship he builds.** It grows after rounds 3, 6 and 9. Torch bearers set it alight; a squad beside it puts the fire out faster. The Jailer comes in round 5, the
  Raider Admiral in round 10 and sends more torches.
- **The prize:** a sailing ship in your color with a name of your own. Three squads instead of two. On every trip she sails round the island until you tap a golden beach. Then she stays there and
  shoots, as your first tower. She sails on until you do, and shoots meanwhile. Sunk? She is as good as new at home. Friends without a ship start ashore as before.
- Keepsake: the ship's wheel, which starts the next campaign with one.

## Boats

- You bring the boat you built. Weapons fire while circling. Tap a beach to land; until then you circle. Their towers shoot back.
- The landed boat stays put and acts as a tower. A sunk boat breaks up and a rowboat carries on to the beach.

## Bigger ships (built in 0.21; Dan, 2026-12-25)

- **At sea:** your ship goes round and shoots. She glides in where you tap, in 1.8 seconds. Afterwards a tap on her card sets sail again and another tap picks a new beach; her squads stay ashore. She mends at sea.
- **Boats can be sunk** by ships, trebuchets and the captured fort (`sinks` in `buildings.json`, `boat_hp` in `rules.json`), never those of bosses. Arrows don't.
  A sunk boat pays everyone for each raider aboard, plus `sunk_supplies` and `sunk_score`, and teaches every squad a little (`level_for_boat`). The same goes for a boat your kraken takes.
- **The lumber camp** (second island of the ship quest): guard the sawmill. Giant trees stand half cut through; when three raiders or something big walk where one would fall: TIMBER! Beavers gnaw wood three times as
  fast. Old Chompers, then King Gnaw. Prize: the big ship, with a tower on deck and room for four squads.
- **The shipyard** (third): the biggest ship ever is built here and starts shooting from her second stage on. Raider gunboats stay at sea. The Jailer returns, then the Iron Lobster. Prize: the warship, five squads, throws rocks.
- **The raider camp** turns up on about three in ten scary trips that are not a quest: storm the fort, stand beside it, and it is yours; then they want it back.
- The ship's wheel starts the next island with the first ship; the bigger ones you win again.

### Upgrading the ship (2026-12-23)

Everyone starts with a rowboat. The family's idea is a chain of quest islands, leaning toward one per ship upgrade, each opened by the last:

1. **Rescue the shipwright:** break in and bring him back to the beach. He builds you a sailing ship *(suggested)* and leaves to build
   his masterpiece.
2. **Defend the lumber camp** until the wood is loaded *(suggested: a bigger ship that carries a tower)*.
3. **Guard the shipyard:** the same shipwright asks for help again. Sail to his island, where the masterpiece stands half built *(suggested: a warship whose weapons fire while circling)*.

Quest 1 needs a rescue goal (reach someone, then escort them), which battles do not have yet; 2 and 3 are defenses with something other
than houses to protect, like the hall in an attack. Everyone who came gets the upgrade.

## Squads and walls

- Squads start smaller than nine and grow with upgrades and the farm. Pick units before a trip from what you have unlocked:
  swordsmen, spearmen, archers, mages, catapults, drakes and so on. A hero takes a squad's place; a dragon from your own nest does not. Caps unchanged.
- Upgradable walls; an upgraded wall holds one archer per segment. Gatehouses pass friends and close during an attack.

### Heroes

- A hero takes one squad slot and changes the battle for the **whole team**. Test for any hero idea: is everyone glad you brought
  them?
- **The Builder** (name open): no squad. Upgrades all buildings by himself as the battle goes on, teammates' towers included.
  Houses shoot arrows and send out fighters of their own. He should not spend anyone's supplies *(suggested)*, and legendary
  tiers still need a Star Heart *(suggested)*.

- **A hero is controlled, not just carried.** The player who brings one gets actions nobody else has. For the Builder: ground traps,
  trenches, pits, and **sea spikes** in the shallows that hole and sink raider boats, denying a stretch of beach. (Rule to
  keep: raiders must always have somewhere to land.)
- **Heroes are drawn by quest items.** The Grail brings King Arthur; a magic hammer brings the Builder, who wants to use it.

### Big upgrades

The family's list of grand prizes (2026-12-23). **Every big upgrade has its own island and quest.
Finish it and you have the upgrade right away; during the campaign you get and use everything you win.** At the end each player is
offered two or three of the things they earned and picks one to keep forever. It belongs to that player alone.

- **Super mage tower**, and **super walls**.
- **Dragon nest**, for its owner only: a permanent dragon that does not take away a unit.
- **Sheep farm** that keeps producing exploding sheep all battle long.
- **Ogre** that walks around the island smashing raiders.
- **Floating archer platforms** out on the water, for shooting boats on their way in.

Four more, suggested by Claude and approved by the family (2026-12-23):

- **Friendly kraken** that pulls a boat under now and then.
- **Ghost guard:** fallen soldiers fight on as ghosts until the wave ends.
- **Storm lighthouse** that slows boats and strikes the lit one with lightning. **Built in the water just off the sand, anywhere
  around the island,** so building needs shallow-water spots (the archer platforms can use the same ones).
- **Giant's drum** that knocks every raider down once a wave.

**Shared building, private powers** (2026-12-23). Anyone may repair or upgrade a special building; certain features work only for
the player who holds the unlock. Example *(suggested)*: all may strengthen a dragon nest, only its owner aims the dragon. The first
half exists already (`_cmd_upgrade` and `_cmd_repair` take any player). Build the second half with the first building that needs
it: an `owner_only` list of actions in `data/buildings.json`, checked in one place in `CoreSim.apply`, never per building. The
panel shows friends what the owner can do, without a dead button. If the owner leaves mid-battle the
building keeps working by itself and the power waits for their return.

Agreed split: **dragon nest** all repair and strengthen, owner aims the FOOM; **lighthouse** all repair and brighten, owner aims
the beam; **drum** all repair, owner bangs it; **ogre** all feed him to heal, owner points him at a target; **Builder's traps** all
repair, owner places.

| Upgrade | Island | Quest *(suggested, except the crags)* |
|---|---|---|
| Super mage tower | Mage college | guard the mages while they mend the cracked great crystal; it blasts the last wave |
| Dragon nest | Dragon crags | defend the eggs, then the mother dragon |
| Sheep farm | Sheep island | raiders steal the flock; keep enough sheep safe |
| Super walls | Broken fortress | hold each gap while the masons rebuild the wall |
| Ogre | Ogre's hollow | he smashes everybody until you win back his stolen dinner |
| Floating archer platforms | Stilt village | houses in the water; fight from rafts and docks |
| Friendly kraken | Kraken graveyard | cut a young kraken out of the nets before the boats drag it off |
| Ghost guard | Undead island | keep the lanterns lit until dawn |
| Storm lighthouse | Lighthouse rock | keep the lamp burning through a storm |
| Giant's drum | Giant's table | take the drum back before the raiders wake the giant |

No limit on how many you use in one battle: you get all the rewards.

### Quests

- Win an island and its mayor may come out with a story: an item of power on another island. That opens a quest expedition.
- Whoever sounds the horn picks: follow the quest, or a normal expedition.

### Themed islands

- The island's shape stays random; a **theme** dresses it with its own tile set, plants and buildings: grass roofs, old Norse timber,
  little stone houses, winter, tropical (palms, an atoll with shallows you can wade, broken boats), and craggy, nasty ones for
  scary trips and quests (kraken graveyard).
- **The look hints at the loot.** Each theme has its own pool: Norse islands lean toward boat upgrades, stone villages toward the
  Builder. Themes and pools are data files.

### Ending or going on

- A campaign is **10 expeditions** for now (2026-12-23). Keep the number in `data/`.
- When a campaign's last battle is won: **take your keepsake and start fresh, or keep going without it.** (Quickplay already
  has "Keep going".) The end of a good run needs a proper celebration and reward: the kids were chanting on wave 8.

### Art upgrade, when it comes

- A procedure that builds each theme from a tile set, over the same random shapes. Rounded corners everywhere, more detail, a
  richer look, still blocky and simple. About Bad North's level of detail, never its style: keep our fantasy look.

## Open: ask the family

0. How long is a season, and is the prize a skin or a buff? What are the first sets? Is a campaign
   shared, so everyone gets the same mix (suggested: yes)?
1. *(answered: rebuild anything, see Home island)*
2. What does losing an expedition cost?
3. *(answered: yes, see Horns)*
4. What happens when one kid is far ahead?
5. Who are the other heroes, and what is the Builder called? What do bonus points buy? Solo squad cap (4 for now)?
6. Where is home saved? Browser storage is per web address and per computer, so a home made on the LAN server will not show
   up on games.julicher.net. Suggested start: browser save plus a backup code. The relay stores nothing; saving on the site
   needs its owner.

## Engineering notes

- A help-horn battle should be hosted by the island's owner. Today, if the host leaves, the match ends: fix handover or
  make sure a lost battle never damages the saved home.
- Save data needs a version number from day one.
- Check for a full-size home plus helpers' squads against the unit counts in `tests/balance.gd`.
