# Changelog

## 1.0.9
**Changed**
- Milky Way and Pegasus gates close with the series-style wormhole collapse sound instead of the short one. The sound file was a 32 kHz WAV, which the game refuses to play; it is now 44.1 kHz. New content zips (Resources 1 changed).

**Fixed**
- The Control Chair's activation hum never played (called by a name with no sound behind it; its file was a 48 kHz WAV the game refuses). It now plays once when you walk up to the chair, never two at a time.
- 28 more sound files the game refuses (32/48 kHz) are now 44.1 kHz. Nothing in AGP plays them today; other addons and saves that use them get sound now.
- The sound fallback from 1.0.8 also catches WAV files the game refuses because of their sample rate (they stayed silent like a missing file): the gate's own sound plays instead.

## 1.0.8
**Fixed**
- A gate stayed silent when opening if its opening or closing sound pointed to a sound file that is not installed - for example a gate saved or duped while CAP Enhanced was installed (its HD sound files are gone with it), or another addon that swaps the sounds. The event horizon now plays the gate's own sound in that case (all gate types). Sounds that exist are kept, and so are sound script names.

## 1.0.7
**Fixed**
- Lag: the Replicators' background map feeler (Tick hook AGPRepFeltIdle) ran on every server, also with Replicators switched off or none on the map - up to 3 ms a tick, with stalls of up to ~90 ms on full servers. It now only runs while Replicators are on and at least one bug, Queen or block is on the map, at most 0.5 ms a tick while no bug walks, and it works through one player's area at a time.

## 1.0.6
**Fixed**
- The automatic gate placer works on every map (on gm_modern_island_04 it placed nothing). It starts from the player spawns and the map's arrival points, swims (sea bed, underwater rooms), leaves the 3D skybox out and places 3 to 6 gates by map size.
- The DHD stood straight in front of its gate, where the kawoosh destroys it. It now stands beside the gate, on the gate's own floor.

**Changed**
- The first gate stands near where players appear, facing them: in the middle of a big spawn hall or outside, with its back to a wall in a small spawn room. Its kawoosh may cross spawn points, but no spawn point is ever inside the ring.
- High places (roofs, tower tops, mountain tops), caves, water and rooms are mixed. No gate stands on a road or on rails.
- Maps with a gate spawner file get up to 3 extra gates only where the file has none; where the file has enough, nothing is added. A map with only a file for the other address system (galaxy or group) uses that file.
- On Spacebuild maps gates stand on the planets under the open sky, not underneath them.

## 1.0.5
**Replicators**
- Replicators are heard further: every Replicator sound (walking, calls, eating, breaking apart, building, the Queen) carries further.
- A Replicator eating a ship it stands on (for example put on a SpaceGrid ship's roof) keeps eating and replicates. Standing still to eat counted as being stuck, and it gave the ship up and walked off.
- Climbing a wall they never climbed before, Replicators go over its top cleanly. They used to rock at its foot or hang upside down under the edge.
- They follow you in through a first-floor window instead of going up and down the wall under it, and they come in over the sill, not up under your floor.
- On their way to a ship on a roof they no longer press into a thin wall inside the building.
- They no longer walk, pounce or drop into an incoming Stargate horizon, and one standing right in it is pushed out to the front.
- Walking into an open gate on purpose, they go through instead of vanishing now and then.
- Chasing you through a gate, they don't turn round and walk straight back into it.
- A group that rings or dials away to start a new colony stays there instead of walking back to the old swarm.
- A stuck Queen falls apart and builds herself again where her parts land.
- The anti-Replicator gun takes the bugs in its reach where its wave stops. It used to hit the ground just short of them.
- Killed Replicator blocks lose their lightning at once.
- A Replicator in the air inside a SpaceGrid ship no longer passes through its thin walls.

**Ships and shields**
- Turning on a Daedalus, Tel'tak or Aurora shield no longer freezes the server for several seconds.
- The Ha'tak shield keeps small ships out (an Al'kesh could fly through) and costs less with several Ha'taks around.
- Things coming out of a Stargate keep their own collision rules (ship keels, docked ships, Replicators lost them).
- A Stargate spawned on the floor of a SpaceGrid ship or on a prop stands a little above it. It sank into the floor, could not be moved, and its kawoosh tore into the floor. On the map ground it stands as before.
- A Wire value that is no number (0/0, 1/0) no longer flies a Ha'tak at full speed or gives ships and drones an impossible target.
- A black hole thrown at the ground stays in the map.
- Russian, Czech and other letters are drawn in the addon's own fonts.
- The Goa'uld Iris tool's colour label is in every language (it was English).

**Settings**
- New player setting "Messages in chat" (spawn menu, Stargate tab, Config, "Language and chat") turns AGP's "[AGP] ..." chat messages off: hints and answers.

## 1.0.4
**Replicators**
- Big swarms lag much less. With 60 bugs chasing a player I went from about 2 to about 30 fps.
- Replicators standing on a SpaceGrid ship stay aboard when it takes off, also through a Supergate. They used to get thrown under the map.
- They don't get stuck at thin walls anymore on their way to a ship parked on a roof.
- They keep away from an incoming gate's horizon instead of stepping into it.
- Crates riding on a flying ship no longer slow the server down while Replicators are around.

**Gates and transport on ships**
- Transport rings work on a flying ship: the rings rise with the platform and take you to the right spot, also from one flying ship to another. Before, they often took nobody.
- The Asgard transporter puts you exactly on the spot when you beam onto or off a flying ship (you used to land far behind it).
- The Atlantis transporter on a flying ship only takes who stands in it, and you don't fly off with the ship's speed when you arrive on the ground.
- A ship with a Stargate, iris or DHD on board can fly through another gate. The gate on board closes its own wormhole first.
- A gate that shuts only destroys what reaches through its horizon, not parts of a ship that already went through.
- A gate standing inside a hall or hangar no longer pulls in or destroys the whole building. The wormhole and the kawoosh only take what is really in front of the gate.
- Leaving the Puddle Jumper with its shield on puts you in the cabin, not under the Jumper.
- Dakara set to props now also dissolves placed weapons like turrets and cannons.
- A drone that got stuck somewhere doesn't stay there glowing and humming forever.
- A shield hit flashes on the shield itself, not somewhere in front of it, and things touching a shield cost much less fps.
- The speed readout in AGP ships doesn't jump around anymore.
- In the Ascension Gates tool menu, Energy sits right under Tech.
- Nobody can get up from a seat while in the wormhole, and nobody falls through the floor of a big ship in the gate.

**Shields and weapons**
- A shield on a StarCore ship without its own power source runs on the ship's power, like the weapons (admin setting "Weapons and shields use the ship's power").
- The parts of a turret or railgun stay together on a SpaceGrid ship.
- Lots of weak hits on a shield don't eat your fps anymore.

## 1.0.3
**New**
- A few seconds after the game starts, Ascension Gates checks that Resources 1, 2 and 3 are installed. If one is missing, a window names it (why things look like purple-black squares or ERROR) with a button that opens its Workshop page. Console command `agp_res_check` checks again.

**Fixed**
- A new Atlantis transporter gets a free name by itself (Transporter 1, Transporter 2, ...), so it shows in the other transporters' dial menu at once; before, one without a name never showed and could not be called. Opening the dial menu also sends the whole list again, so players who joined the server later no longer see an empty list.
- The pilot of a SpaceGrid ship sees the wormhole tunnel on the way through a Stargate.
- A ship or contraption comes out of the far gate at the height above the ground it went in; it could come out slightly in the ground.

## 1.0.2
**New**
- Admin setting "Weapons against ships" (Stargate > Config > AGP Ships, `agp_weapon_balance`): Series power (default) ranks the weapons as in the series - Ori beam, Asgard beam and drones on top, hand weapons do 5 %. AGP sandbox keeps every weapon's own damage.
- In Series power a ship's shield pauses its recharge for 3 seconds after a hit from a ship weapon, so a shield under fire really falls.
- Admin setting "Weapons use energy": Never, When connected (default), Always.
- Admin setting "Weapons use the ship's power" (`agp_ship_power`, on by default): a weapon on a StarCore ship pays from the ship's ZPMs, generators and batteries, cabled or not, else from the ship's own power. The drone launcher too.
- 11 ship weapons for your own builds (Asgard beam, staff cannon, drone launcher, Ori beam, Destiny turrets, rail gun, ion cannon, Vanir and Wraith plasma cannons) never hit their own ship and fire out through its own shield.
- A SpaceGrid ship can fly through a Stargate; a StarCore ship docked in a carrier goes through with it.

**Replicators**
- They walk on a felt map of the ground by default (saved per map): smoother, no wobbling in corners, no sliding on their backs, and big swarms lag much less.
- They find their way by the real shape of the map: over curbs, window sills and low steps, onto roofs, out of water, out from under a roof.
- They eat a flying StarCore or SpaceGrid ship from inside until it breaks apart, without lag; the core counts as hull, resting bugs hold on to the deck, new ones made aboard stay inside.
- They walk straight through an open Stargate; colonists start a new swarm where they arrive and explore from there.
- They fall when the ground under them is gone, and glide up stairs and steps.
- The Queen walks stairs, steps over edges up to 26 high, hides from players, takes cover when seen and keeps watch at her nest.
- Bugs resting on a StarCore ship that breaks apart fall with the wreck instead of hanging in the air.

**Fixed**
- Walking through the Ha'tak's doorway (in and out) is seamless: no flash of sky, no dark frame. A glider's camera follows it through the launch slots.
- Drones, mini drones and missiles drain a shield when they hit it. A ship shield on a flying SpaceGrid ship counts as moving.
- A shield core stops the blast of staff pulses and rockets: it reached what the shield protects.
- Shields on a StarCore ship use the ship's energy; launcher drones fly through their own ship.
- A Ha'tak's volleys hit StarCore ships as a Ha'tak, not as a hand weapon.
- Charging cannons (staff cannon, Wraith and Vanir plasma, Asgard and Ori beam) paid their cost every tick - the staff cannon took as much as eleven Naquadah Generators. Now they pay per second.
- A ZPM hub on a SpaceGrid ship works: ZPMs sit in their slots and slide in and out with E, also in flight.
- One font for every entry of the tool list; the Config entries line up.
- Tel'tak and Ha'tak Staff Cannon are found by the spawn menu search; the Virgo gate's name is translated; small text fixes.

## 1.0.1
- Built ships (StarCore ships, welded props) ride the wormhole in one piece, and their pilots see the tunnel; every ship comes out wholly in front of the far gate
- Replicators: far less lag in big swarms, better paths through buildings, they plan around players' props and climb them, climb past a lip without flipping over, no more climbing up thin air
- Puddle Jumper fixes (pods, exit spot, windshield frame)
- Spawn icons for the two Goa'uld chairs; Ascension Gates, SpaceGrid and PowerGrid tabs side by side
- Clearer texts in all 12 languages

## 1.0.0
First release.

- Built on Carter's Addon Pack and CAP Enhanced, with bug fixes and many new parts
- Old saves and dupes keep working
- Walkable Ha'tak with decks, crystals, glider bay and hijacking; Replicators that build, eat metal and follow you through the gate
- All texts in 12 languages, an in-game help (agp_wiki)
- Energy and life support through PowerGrid
