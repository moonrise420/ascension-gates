# Changelog

## 1.1.7
**Fixed**
- The Ori staff (and the Goa'uld staff, Wraith blaster, Asuran gun and Ronon's gun) could stop firing with a Lua error (agp_muzzle.lua: attempt to call method 'SetupBones') when the player's game had not yet reported where the weapon's tip is; the server then looked for the tip itself with a function the server does not have. It now works without it.

Content zips uploaded again under this version (no changes since 1.1.5).

## 1.1.6
**Changed**
- With Spacebuild / CAF installed, the ZPM hubs (Atlantis, SGC, Asuran, chair) and the Apple Core keep using PowerGrid's network and make no Spacebuild network of their own. Before, ZPMs in a hub could give no power with Spacebuild installed. Needs PowerGrid 1.1.3; Spacebuild's network is used only when an admin switches PowerGrid's "Always PowerGrid" off.

Content zips uploaded again under this version (no changes since 1.1.5).

## 1.1.5
**New**
- Ship keys > Big ships: the keys of the Al'kesh, Ha'tak, Destiny and the other big ships can be changed there (they had no key page).
- A gate connected to a black hole shows a blue swirling tunnel inside the ring after a minute, for everyone (before, a purple funnel that stuck out behind the gate, and only with another addon installed).
- Four Earth door panels for the Door Controller: blast door button, keycard reader, elevator call panel and touch panel; they light up green, amber or red when pressed (opening, closing, locked).
- The Movie gate can show the symbols from the 1994 film (right-click: Show film symbols): the Giza gate's symbols, or the Abydos gate's when the point of origin is Abydos. Two new spawn entries, Stargate (Movie, Giza) and Stargate (Movie, Abydos), spawn it ready set.
- Spawn entry Stargate (SG-1, Antarctic): the SG-1 gate with the Antarctic point of origin.
- The Ha'tak's staff cannons can be fired by Wire: inputs Fire, Target, Target Pos and Weapon Mode, outputs Weapons Ready and Weapon Charge. Never at the crew. Admin setting (AGP Ships): Wire may fire the cannons, on by default.
- Admin setting (AGP Ships) Cannons need charge, off by default: each Ha'tak volley uses part of a charge that refills with the weapons' power (about 30 s from empty); the weapons console shows CHARGING meanwhile.
- DHD (Movie), a DHD in the style of the 1994 film's gate (the film itself never showed one): the SG-1 DHD's shape in the film gate's weathered metal, the film's symbols on the keys and a quartz centre; pressed keys glow ice-blue. Next to a gate with Abydos as its point of origin (or with no gate near) it shows the Abydos symbols, next to an Earth gate the Giza symbols. Dials like the SG-1 DHD. Name in all 12 languages.
- DHD (Movie, Altar), a second film-style DHD: a painted sandstone offering altar with a winged sun disc, papyrus columns and cream keys with the film's symbols in blue. Dials and switches between the Abydos and Giza symbols like DHD (Movie); the address plate on the front switches with them. Name in all 12 languages.

**Changed**
- The City DHD and the DHD (City, Milky Way) power their gate like every other DHD. Before, they ran on a city's power only and stood dead beside a gate without one.
- The concept DHD (Atlantean stand) shows its letters only around the point you look at, like the other DHDs: full near it, smaller and fading further out; nothing when you look beside the stand. It works the same on the middle button, the edges and between the keys. The three corner keys (IRIS, *, @) have no symbol of their own, so their letters stay whenever the others show.
- The tool tab's categories have names in every language (Settings, Ancient and Alien Tech, Energy, Weapons, Ramps, Ship keys).
- The "Server settings" button (About page and welcome window) shows only for admins. The welcome window's buttons sit in two rows and no longer run out of the window.
- A gate connected to a black hole no longer spins its horizon in jerks; it stays still, like in the series.
- New spawn icons for all Stargates, each showing its own point of origin where the series shows one.
- The Ha'tak's staff cannons fire from the dark outer ring, on its top side and underside, as in the series (24 points, never from the gold pyramid). The old 7 firing points partly floated off the hull. A volley uses the cannons that face the target, so a target below is fired at from the underside; still at most 7 bolts per volley, same damage. The gunner seat has 6 cannon groups (front, right, left; top and underside).

**Fixed**
- The City DHDs' middle button (the point of origin, #) had no letter. It shows "#" like the point-of-origin key of the other DHDs: on the City DHDs when one looks at it or near it, on the DHD (Pegasus concept) always, with its other letters.
- The first time a gate type opened, the game froze for about a quarter of a second, a second after the horizon formed; picture and sound stuttered there. The HD horizon (70 to 105 MB) was only loaded then. It now loads as soon as a gate of that type stands in the game, so the short pause comes with the spawn. (Test dialsmooth: worst frame at the first opening 239-269 ms before, 41-83 ms now.)
- The Ha'tak's door list (ship window, DOORS) showed the doors' English names in every language. All 21 doors have their names in the 12 languages, sorted in the player's language.
- Gravity controllers (also the ones of the map's gate spawner) sent their hum's pitch to every player every tick, and while one moved two settings fought, so the hum wobbled. The pitch is sent only when it changes, and only one setting decides it.
- The server settings window (stargate_settings), first tab: the energy boxes (Stargates need energy, destroyed DHDs give energy and others) were greyed out and could not be ticked, and in most languages the texts ran over the column borders. The tab is rebuilt in three columns with every text inside its column; boxes that only matter when another one is on are greyed until it is. Plain names instead of "convars", the window is bigger, and the note at the bottom says when the settings are saved. The other tabs fill the bigger window too; on the Limits tab the Restore / Save buttons lay on top of the lists, and the Config Editor's Restore / Reload / Save buttons were hidden under its list.
- The server settings window ran any console command a client sent it. It only changes the settings it shows.
- The Ha'tak did not count against the ship limit (sbox / CAP_ships_max), so a server's limit could not stop it.
- Texts cut or outside their boxes in several languages: drop-down choices of the Replicator and AGP ship pages (shorter choices, the detail is in the tooltip), the credit buttons on the About page (a second row when needed), key names on the ship key pages, and the Gate Spawner list (part names in every language, small font when long, the whole row in its tooltip).
- With some menu skins of other addons, every slider label on the AGP pages sat under a dark box and looked greyed out.
- A gate shutting on a build held at its ring no longer kills a player sitting on the build in front of the horizon; only what is really inside the horizon is destroyed.
- The letters on DHD (Movie, Altar) are dark with a light edge, so they can be read on its cream keys.
- Big welded builds pressed into an open horizon no longer drop the game to a few fps (the clipping message was sent for every part on every tick).
- Without PowerGrid installed, the reactor core, the Asgard ion generator and the Destiny lights did not pulse.

**Removed**
- Two unused leftovers of CAP Enhanced: a "debug" setting that nothing read and an unfinished main menu that could not be opened.

New content zips (Resources 1: the film DHDs, Earth door panels, black-hole tunnel and film gate ring; Resources 3: the film DHDs' textures and the new spawn icons).

## 1.1.4
**Fixed**
- Midway station: a gate spawned while looking into one of its open ends stood on top of the station. It now locks into the holder at the end you look at, from outside, inside or the side; if that end is taken, into the other one.
- DHD (Pegasus concept): beside a gate without a power source of its own it was dead, with no letters and no working key. It now powers its gate like the other DHDs.
- DHD (Pegasus concept): the letters disappeared while looking at the middle button or just beside a button, and the back rows were pale. Every letter now shows at full strength until the address is dialled, and none covers another when you stand at it (B stood behind I, C behind J).
- Every DHD: the button under the crosshair is the one that is pressed. From close by, some buttons pressed their neighbour or could not be reached.
- The kawoosh always bursts out of the middle of the event horizon. Sometimes it seemed to begin outside the ring.
- Destiny 2.0: the kawoosh in the gate room was cut off where the walls begin.
- Destiny 2.0: with the ship far out in space the dial menu could list an address for its gate that does not connect.
- Destiny 2.0 and Ha'tak: their DIAL button tells you when a gate is set to Local (every gate from the spawn menu is) and can't be reached because of that. Before, they dialled and nothing connected.
- The edge of the event horizon stands still at the ring; only the middle ripples.
- Ha'tak: the Asgard and Ori beams were drawn through its raised shield to the hull. They now end at the shield.
- Ha'tak: its sensors did not detect ships without a pilot or the crew's own ships, so an empty Destiny beside it could fire at it unseen. Every ship shows now (crew in green), and in DEFEND the Ha'tak fires back. The sensors also went blind near one spot of the map; with too few sensor crystals the radar now says so.
- Ha'tak: your own Destiny on AUTO could fire at your Ha'tak without being taken for an attacker. The Ha'tak now fires back and raises its shield.
- Ha'tak: the game could crash when it took off over finely detailed ground, such as the planets of Spacebuild maps. Its collision is simpler now; the hangar and the glider slots stay open.
- Ha'tak: spawned on a hill it got stuck in the ground. It now stands clear of it.

New content zips (Resources 1: the Ha'tak's collision; Resources 3: the horizon's ripple).

## 1.1.3
**Fixed**
- Destiny 2.0: the ship menu stopped working when a Ha'tak was within its sensor range ("attempt to index local 'object' (a function value)").
- Destiny 2.0 and Ha'tak: every tool was refused inside the ship. Tools that place or link something (gate bearing, ZPM hubs, generators, power links, Wire, lights, buttons ...) work there now; tools that change, copy or remove the ship's own parts stay blocked.
- Destiny 2.0: with a power addon and "Stargates draw energy" on, the gate aboard had no energy source. It now runs on the ship's power reserve: opening takes 2 %, holding it open 0.05 % a second. The Gate switch on the STATUS page cuts that power, and an empty reserve shuts the gate.
- Destiny 2.0: the DIAL button of the ship menu only reached other Universe gates. It now dials the right address for every kind of gate; the Ha'tak's gate room and the Ancient obelisk use the same rule.
- DHD (Pegasus concept): the @ key, the random dial key (*) and the iris button were missing. They sit on the corner stones of the panel, so Universe gates can be dialled with its buttons.
- DHD (Pegasus concept): some buttons did not react or picked the one next to them when aimed at from a normal distance.
- Tel'tak: it could come out of hyperspace with part of its hull in a wall or outside the map. The jump is now shortened until the whole hull fits, or cancelled, like the other ships'.
- Big ships spawned from the menu while standing close to the edge of the map ended up in the wall or outside the map. They appear beside or behind the player there.

Content zips uploaded again under this version (no changes since 1.1.1).

## 1.1.2
**Changed**
- Every gate now shows its event horizon in HD. New setting "HD event horizons" (Q menu, Ascension Gates tab, Config, Misc Visuals), on by default: each gate's standard horizon is drawn with its HD version, only on that player's screen. The gate's horizon type, kawoosh, light and sounds stay as they are, and the Supergate keeps its own horizon. Turn it off for the standard horizons, easier on weaker PCs.
- The HD types can still be picked in the gate's menu (hold C and right-click the gate), as in 1.1.1.

Content zips uploaded again under this version (no changes since 1.1.1).

## 1.1.1
**New**
- HD event horizons, as extra types to choose in the gate's menu (hold C and right-click the gate): SG-1 HD, Standard (SG-1) HD, SGA HD, Atlantis (classic) HD, Infinity HD and Universe HD. Each is a 1024 x 1024 animation made to the colours, glints and movement of the horizon it belongs to: the same look from a normal distance, sharp up close. Every gate's standard horizon stays as it was.

**Changed**
- The Infinity, Tollan and Virgo gates, and the movie gate in classic mode, close with the series-style wormhole collapse sound, like the SG-1 and Pegasus gates.
- The letters on the DHD (Pegasus concept) are solid dark blue (the aimed one orange) and turn to the player, so the ones at the back can be read too.

**Fixed**
- A saved gate spawner file brought the DHD (City, Milky Way) and the DHD (Pegasus concept) back as the plain City DHD; they now keep their look.
- The letters on the DHD (Pegasus concept) could hardly be seen and flickered.

New content zips (Resources 3: the HD horizons).

## 1.1.0
**New**
- Destiny 2.0 (spawn menu, Bigger Motherships): the Destiny you can walk through. Gate room with the Destiny's Stargate on its ramp, a kino and countdown clocks; corridors to the kino room, the interface chair room, the bridge behind its cog door and the observation deck; mess hall, infirmary (its beds heal), crew quarters and shield room; 20 doors that open a step in front of you. Dial its gate to get aboard, fly it from the bridge chair, FTL with the streaks in the windows, star dive with the shield up to refill the reserve. Ship menu (key 1 in a seat): status, FTL, star dive, master code, interface chair, crew, kino, admin settings. The window can be moved and resized and the ship keeps flying while it is open. The flyable Destiny stays in Fleet.
- Stargate (Wormhole X-Treme!), the set gate from the show inside SG-1, with its ramp: chevron lamps, number plates and ramp lights as in the series' drawings. Dials every gate type.
- The Orlin gate's ramp and brace in full size for normal gates (ramp tool); every ring gate snaps into the brace.
- DHD (City, Milky Way): the City DHD with Milky Way glyphs and Earth's symbol on its centre button. DHD (Pegasus concept): the planetside Atlantean DHD from the Atlantis pilot's concept art.
- More points of origin for the SG-1, movie, Infinity and Virgo gates: Earth's Antarctic gate, P7J-989 and the Phoenix planet (right-click menu and Wire), shown on the ring and on the DHD's button.
- Spawn menu: StarGates and Rings in sections (Ramps, Stargates, DHDs, Rings, Gate devices); every ramp is a spawn icon with its own picture; the new parts have icons.
- The Ha'tak's destruction: fireballs burst from the hull from bow to stern, then one orange fireball with a shock ring. The blast burns whoever it kills, its shock wave throws loose props and breaks map glass.
- Ha'tak radar: Wire outputs (contacts, attackers, nearest contact, contact list) and the map drawn from above behind the contacts.
- Server settings agp_destiny_ship_power and agp_destiny_recharge_nostar (Destiny 2.0's shield power and slow recharge on maps without a star).

**Changed**
- Stargates from the spawn menu stand set in the ground with the lower edge of the opening at ground level, as in the series, and stay that way when moved with the physgun.
- Whether something fits through a gate is decided by physics: the ring stops what is too wide, the rest goes through whole; what is still in the horizon when the gate shuts dissolves. Welded builds can no longer be pulled through piece by piece. Props held with the physgun, gravity gun or hands go through like thrown ones.
- The Orlin gate burns out about 3 seconds after a trip.
- Every Ha'tak window (master menu, weapons, engineering, hyperspace, rings, computer core) can be moved and resized, and the ship can be flown while one is open; key 1 swaps the mouse between window and ship.
- The in-game help explains the gate's right-click menu (hold C, right-click the gate) and the points of origin.
- The DHD (Pegasus concept) is about as tall as the other DHDs.

**Fixed**
- Nothing that comes out of a Stargate is left stuck in a floor, ramp, ring or wall: players, NPCs, vehicles and props are set down on free ground in front of the gate.
- A flown ship (a Death Glider hitting a ring, for example) can no longer be pulled through the ground; the Destiny no longer sinks into the map floor when spawned; the stationary railgun stays on its hinge on a moving ship; the flying Ha'tak's hull has no more gaps where things get inside.
- Alteran and Wormhole X-Treme! rings: no slits in their collision.
- A Stargate lying on the ground (toppled or dropped tilted) was taken for one standing in the ground: R would not unfreeze it and letting go of it with the physgun threw it up. It now lies on the ground and behaves like any prop.
- The physgun no longer holds a gate right at the player's eye when aimed exactly along the gate's middle.
- A prop let go at the event horizon can no longer be picked up again while it goes through; a ship lying in front of a gate no longer sinks under the map.
- Destiny 2.0: no flicker on light strips, panels and screens when the view turns; a star dive with the shield up no longer damages the ship on maps whose stars hurt; loose things aboard go back to the hull when the ship is removed.
- A shield generator without physics of its own (parented to a hull, as in SpaceGrid's shield module) no longer gives a Lua error on every hit.
- A drone launcher on a ship with weapon energy set to free never fired; it now follows the energy setting everywhere.
- A gate sound whose file is missing is replaced at the moment it plays, not only when the gate is spawned.

New content zips (models, sounds and materials of the new parts).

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
