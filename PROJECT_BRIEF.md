# Kaiju Top-Down — Project Brief

A snapshot of the game as of **22 October 2026**, written so it can be shared with a fresh Claude chat
or Project for discussion. The source of truth is the code in this folder; this brief describes it.

---

## 1. The idea

A **1v1 top-down kaiju fighting game**, played in a walled square arena seen from directly above.

- **Main inspiration: Psychic Force 2012** (Taito, 1998). Its 3-button system, dashes, guards, PSY
  gauge, projectile game and command throws, reworked for a flat top-down view.
- **Planned twist: Rampage.** Destructible buildings in the arena (not part of Psychic Force).
- **Lock-on:** the two kaiju always face each other. Every "toward / away / sideways" input is
  relative to the opponent, so the game plays the same from any angle.
- **Goal:** put it on **itch.io** as a browser game with **online play using rollback netcode**,
  the same way the sister project *Kaiju Clash* already works.

**Characters:** a select screen at the start (F3 returns to it) offers **Momo** (the green kaiju),
**Skull Head**, and three colour variants of each (8 in all, two rows on the select screen):
**Red / Purple Kaiju**, **Magmanamus** (see below) and **Marship** (sea blue) / **Crimson Skull** / **Jade Skull**. Variants share their base kaiju's moves and poses; their
sheets are made by `tools/recolor.py`. Both currently share the same moves; Skull Head is a re-skin using
`art/skullheadoverhead.png` (shrunk to `art/skullhead_td.png`), with its poses matched to the green
kaiju's in `skins.gd` (it has its own walk cycle; the big arm-out frame is its punch). Its throw art (`art/skullheadthrowmaster.png`, a grey Skull Head throwing a
brown one, 42 frames in a 10 x 5 grid) is split into `art/skullhead_throw_thrower.png` and
`art/skullhead_throw_victim.png` (plus quarter-size `_td` copies for the game), so the thrower and
the victim can be drawn separately. Skull Head's **SPD** (clinch, lift, slam, stand over)
and **grab** (grab an arm, giant swing, release) play top-down from the thrower sheet, with no
side-view cut-in. The opponent is drawn where the victim is in each frame: the green kaiju in its
hit / knocked-down pose, or, against another Skull Head, the split-off victim art itself. The
victim's place and facing per frame come from `tools/measure_throw_victim.py`. Where one body hid
the other in the original, that part is missing from the split. Placeholder art.

The current kaiju uses **Gudeath's** move set from Psychic Force 2012 (a heavyweight grappler),
plus two borrowed moves for testing: **Burn's Exploder** and **Might's Lightning Sword**.

---

## 2. Tech

- **Engine:** Godot 4.7, GDScript, GL Compatibility renderer (for the web build).
- **Simulation:** fixed 60 ticks per second. Damage is Psychic Force's divided by 10
  (PF's Barrier Break does 200; ours does 20). Health is 100.
- **Main files:**
  - `fighter.gd`: everything about one kaiju (moves, frame data, inputs, states, drawing).
  - `main.gd`: the match (input reading, hits, projectiles, throws, HUD, pause screen, CPU).
  - `cinematic.gd`: the side-view throw cut-ins.
  - `frames.gd`: where each pose sits on the sprite sheet.
  - `hud_bars.gd`: health bars and gauges.
  - `skins.gd`: the playable kaiju (sprite sheet + which pose stands in for which).
  - `select.gd`: the character select screen.
- **Art:** `art/fiverrtopdown.png` (top-down sprite sheet, 80×74 cells, all poses face "up").
  `art/sideview/` holds side-view frames used for the throw cut-ins (piledriver, punch, walk,
  getting up, fight cloud, flame).
- **Input:** Godot Input Map actions (`p1_*`, `p2_*`, `pause`, `reset`), each player with their
  own keyboard keys and their own controller.

---

## 3. Controls

Three main buttons like Psychic Force (Light → **Physical**, Heavy → **Ranged**, Guard), plus a
**Special** button.

| Action | Keyboard P1 | Keyboard P2 | Controller (Xbox [PlayStation]) |
|---|---|---|---|
| Move | WASD | arrows | left stick / d-pad |
| Physical | J | numpad 1 | X [Square] |
| Ranged | K | numpad 2 | Y [Triangle] |
| Guard (hold) | L | numpad 3 | A [Cross] or LB [L1] |
| Special | I | numpad 4 | B [Circle] |
| Dash | Space | numpad 0 or ' | RB [R1] |
| Pause + controls list | Esc | | Start |
| Reset (back to the starting corners) | R | | Back / Select |

Test keys: Right Shift puts P2 in the middle of the arena. F4 brings in a military wave. F2 infinite RAGE on/off. F1 opens the walk speed panel, where 1 / 2 change toward (down / up), 3 / 4 away,
5 / 6 sideways, 7 hit circles, 8 P2 mode (dummy / walks / attacks / human), 9 screen-relative vs
opponent-relative movement, 0 effects on/off, - slow motion, = fireball level.

---

## 4. Movement — slow walk, fast dashes (Dash button)

Walking is deliberately slow, with separate speeds walking toward the opponent (1.0 px per frame), away
(0.7) and sideways (0.85), tunable live (F1, then the 1-6 keys). Dashes (6+ px per frame) are how you cover ground.

| Input | Dash |
|---|---|
| No direction | **Homing dash**: homes straight at the opponent at any distance while held, until it touches them. An energy shell in front blows through projectiles up to level 4. If it reaches them without being cancelled into an attack, it **slams** into them (6 bashing, level 1) and that starts a string like a jab. |
| Any single direction | **Straight dash** that way. |
| (none for now) | **Gold circle dash**: switched off while it's reworked (it was back, forward + Dash; probably Dash plus another button next). A half-circle around obstacles in front, landing back on the line toward the opponent. Projectiles pass through. |

Pressing **Ranged out of any dash always gives the up-close normal** (never a projectile), so dash
cancels are reliable. Presses made slightly early are buffered (12 frames).

---

## 5. Defense — the three Psychic Force guards

| Input | Guard |
|---|---|
| Hold Guard | **Normal guard**: blocks from the front only, gets pushed back. Destroys projectiles up to level 3; level 4–5 break through. |
| Circle + Guard (or spin while guarding) | **Barrier guard ("push shield")**: blocks from all sides and every projectile level, shoves nearby opponents away, drains the gauge while held. |
| Back, forward + Guard while being hit | **Retreat barrier ("gold shield")**: cancels hit stun into a gold-flashing barrier. Costs 50%. |

Grabs and throws go through every guard, but **whiff on an opponent walking away** (PF rule).
Throwers can't be hit mid-throw.

---

## 6. Attacks

### Physical (melee; the direction held picks the attack)
- **Neutral:** jab.
- **Toward:** Momo and Skull Head: the tail swipe swung in **front** of him. The colour variants:
  the overhead claw (a hop-forward punch, long reach), to be reworked later.
- **Sideways:** tail swipe, **to the side you push**. The body twists into the swing and the sprite
  mirrors.
- **Away:** the tail swipe swung **behind** him (hits buildings behind you). The tail spin is now
  Momo and Skull Head's neutral Special.
- **Guard + Physical:** **the grab** (Grab). Goes straight into the **pummel**.
- **Pummel** (automatic after the Grab, or after letting go of Dash in a Tackle): 3 hits on their
  own (4 bashing each). Any time during it: **Physical + a direction = the toss** that way (they
  fly about 100 px, slowing; a wall that close = the wall slam, 18 lethal; otherwise they land,
  8 lethal), or **Special (B) = the SPD slam**. Neither: he lets go with a shove.
  Frame data (60 a second; each hit also freezes the game 4 frames of hitstop):
  - the first punch winds up for 15 frames; after that each punch is 4 frames wind-up, the hit on
    the 1st frame of a 6-frame punch, then 2 frames back (12 a punch);
  - hits land on pummel frames 15, 27 and 39 (with hitstop: 15, 31 and 47 frames after it starts);
  - he lets go at frame 67 (79 with hitstop) if nothing was chosen.
  (Later: the victim can break out of a pummel.)
- **Holds (planned):** like pummels but against a downed opponent (after a slam or knockdown), and
  more damaging. Pummels are for a standing opponent, holds for one on the ground.

### Ranged
- **Momo and Skull Head only, at range: fire charge** (their own move list; the colour variants keep
  the Gravity Bullet and the back, forward + Ranged beam).
  - **Tap** Ranged: one fireball straight ahead, free.
  - **Hold**: he breathes in and can't turn. After a moment it drains the gauge (then health) and
    adds a fireball every 8 frames, up to 16; forward narrows the spread, back widens it.
    **Let go** to fire them (he turns to face the opponent again); the last one knocks down.
    While they come out, left / right turns him and his aim (forward / back don't).
    **Hold Dash while charging** to turn him with the stick (the shot goes where he ends up
    facing); Dash doesn't dash out of the charge.
  - **Special (B) while holding**: the **Kaiju Beam** (50%), with its own startup (28 frames) after the press, then aimed with the stick.
- **At range (everyone else): Gravity Bullet** (his strong shot, 30% gauge). A big pink lightning orb. Steer it up
  to 31° with the stick; **press Ranged again to stop it** in place (it stays ~4.5 s at half
  damage). Without the gauge: a weak, slow shot (Pressure Dust).
- **Up close: strong attack** (two hits).
- **Toward + Ranged up close: Barrier Break** (50%): breaks a barrier guard; the normal guard blocks it.
- **Back, forward + Ranged: Kaiju Beam** (50%). A kaiju move, not from Psychic Force; the look is
  based on the big laser in *Pink Sweets* (white core, yellow, orange, pink fringe, billowing
  edges). Breathes in for 20 frames, then a beam from the mouth for 70 frames. **Aim it with the stick**
  (it swings round toward where you point; he turns with it). It reaches to the wall and **stops at
  whatever it hits first**: the opponent, or a projectile it can't burn through. Hits every 6 frames for 2 lethal (about 24 in all), the last
  hit knocks down. A guard takes no damage and is pushed back. Burns through projectiles up to
  level 3.

### Strings (up close)
- Phys, Phys, Phys
- Phys, Phys, Ranged
- Phys, Ranged
- Phys, Ranged, Ranged (finisher with knockdown)

The strong attack can be **cancelled into any special**. The signature combo is
**Phys, Ranged, then circle + Physical (SPD)**: 41 damage.

### Special button (direction relative to the opponent)

| Input | Move | Notes |
|---|---|---|
| Nothing | **Exploder** (Burn) / **tail spin** | Momo and Skull Head: the **tail spin** (hits all around), but not out of a dash (B in a dash is the Tackle or nothing). Everyone else: the Exploder. He breathes in; hold forward for a narrow fireball stream, back for wide. 7 fireballs, last knocks down. 40%. **Keep holding Special** to keep breathing in: it drains the gauge and adds a fireball about every quarter second (up to 16). With the gauge empty it burns health instead (down to 1). Release to fire. The spread lines are a test aid and will be removed (they give the choice away in 2-player). While the fireballs come out, left / right turns his aim. |
| Toward | **Meteor Hammer** | Two blue rocks swing in from either side and clap together on the opponent (minimum distance 96 px, so it misses up close). Smashes projectiles. 30%. |
| Sideways | **Gravity Infinity** | A black hole on the opponent pulls them in and pelts them with debris. 50%. |
| Away | **Lightning Sword** (Might) | A 150 px electric blade sweeps across the front; cuts projectiles; 23F startup, 39F recovery. 40%. |
| Circle + Special | **Asteroid Belt** | Rocks orbit you and hit on contact; Ranged fires one, Guard + Ranged fires all. 45%. |

### Command throws (stick motions kept on purpose)
**No lag after throws:** the thrower is free the moment a throw ends: right as the toss lets go
(the opponent flies on their own), right after the SPD's slam, and as soon as the Tackle ends.

**The side-view cut-ins are switched off for now** (everything plays top-down); they come back
once pummels and holds are in.

- **Circle + Physical: SPD.** Piledriver, 28 damage.
  Can come out of dashes and strong-attack cancels.
- **Special during a straight (directional) dash: Tackle.** Only from the straight dash (not the
  homing dash). Free (no gauge, for now). It adds no speed: it keeps the dash's speed and eases off
  like the dash. Its grab box is out in front the way the dash was going. Once it connects, **keep holding
  Dash** (B can be let go) to keep shoving them that way. The shove slows right down after the hit
  (3 px a frame easing to 1). Reach a wall and he grinds them along it. **Let go of Dash** and he
  goes straight into the pummel. At any point in the carry, Physical pummels and **B again** goes
  straight into the SPD slam on them. (Planned: the
  opponent gets directional influence during the carry; buildings won't.)

### Universal
- **Seethe:** starts by itself after half a second standing still with nothing pressed (not when
  the gauge is already full; it stops when the gauge fills). Fills the
  gauge fast and heals lethal damage; any button or stick input ends it instantly (and still
  happens). Guard + Dash is now just a dash, so you can dash out of a guard.

---

## 7. Systems

- **RAGE gauge** (Psychic Force's PSY gauge; the name is a placeholder). Holds 100, rising toward
  200 as health drops. Refills standing still, more slowly while walking (not while dashing), slowly while guarding, fast while seething, and when
  hit. Specials, Barrier Break, the retreat barrier and the Gravity Bullet cost it.
- **Three kinds of damage** (World of Darkness style). Health is 100 minus all three; the health
  bar shows each as its own band above the health.
  - **Bashing** (pale): heals back on its own all the time, fast (12 a second), even while being hit.
    Most normal attacks, Pressure Dust, belt rocks and Gravity Infinity debris.
  - **Lethal** (red): heals only while seething, and only once all bashing is gone. Specials:
    Lightning Sword, Meteor Hammer, fireballs and fire breath, Gravity Bullet, Barrier Break,
    the grab's wall slam, Tackle's fling. Holding the Exploder past an empty gauge burns
    lethal on yourself.
  - **Aggravated** (dark, hatched): permanent for the match. SPD, and the Tackle
    grind against the wall.
  - The RAGE cap grows with lethal + aggravated damage (not bashing).
- **Projectile levels 1–5:**
  - **Homing dash** blows through 1–4.
  - **Normal guard** destroys 1–3; 4–5 break it.
  - **Melee** breaks low levels (by move).
  - **Barrier** stops everything.
  - **Slide/circle dash** passes through everything.
- **Hit circles:** all hit and hurt boxes are circles (they don't care about facing).
- **Knockback** is tuned low on string hits so combos connect.
- **HUD:** health bars and gauges standing up the left and right sides (like Psychic Force); a colour-coded controls list on the pause screen.

---

## Buildings (first version)

- **14 small buildings** (smaller than a kaiju, so they can be picked up), in a mirrored layout so
  neither side has an advantage. All the same size; health varies (15, 30 or 50).
  Its health is shown as a red number above it. Placeholder art: a block with windows. Its shade shows how much health it has (lightest = 50),
  so sturdier ones start lighter and every hit darkens it; it cracks at 2/3 and 1/3.
- **Solid:** they block kaiju (walking and dashing) and projectiles.
- **Damaged by:** melee, projectiles, the Kaiju Beam (it stops at them), the Lightning Sword, and
  kaiju or buildings smashed into them (18). (Not yet: Meteor Hammer, Asteroid Belt rocks,
  Gravity Infinity.)
- **Throws:** Grab or Tackle one like an opponent: the pummel (4 a hit). It has to be **pummelled
  free of the ground** before it can be tossed: 1 hit for a 15-health building, 2 for 30, 3 for 50. Then Physical +
  direction **tosses** it (it flies about 100 px and smashes into the first kaiju, building or wall: a kaiju
  takes 10 lethal and is knocked down; both take the impact; landing without hitting anything costs it 10), or B **slams** it (the SPD, 28).
  The Tackle stops dead on a building and pummels it where it stands (no drag); only the
  weakest (15 health) get shoved along. The pummel leaves the building where it is. No directional influence
  for buildings.
- **Rubble** at 0 health: a pile that does nothing yet. Destroying buildings will be its own
  mechanic later (no reward yet). They come back when the arena resets (R).
- **Reaching buildings around you:** the Tackle grabs whichever way you dash; Physical + sideways
  (tail swipe to that side) and Physical + away (tail swipe behind him) hit buildings beside or
  behind you. The neutral jab and the Grab only reach toward the opponent, which is fine for now
  (user's call).

## Head-and-hands placeholder characters

**Magmanamus** (the rock monster, top-right on the select screen, Momo's move list: fire charge, beam from it, tail spin on Special, and the swipes) is the first
character drawn as a floating head and two floating hands (Rayman style) instead of a sprite
sheet: art in `art/magmanamus/`, cut out of `art/just heads hands/magmanamus.png` with
`tools/cutout.py`. The head picks the nearest of 8 facings (the left ones mirror the right; he
has no back-of-head view, so facing up shows the front face); the hands are moved by code: fists
at his sides (bobbing when he walks), a fist out to the hit on every strike, both hands forward
for grabs / throws / the pummel, up together for the guard, orbiting on the tail moves, trailing
in dashes. **Physical + a direction is a punch swipe** (Momo's swipe moves `swipe` / `swipe_back` /
`swipe_front`: the same hit circles, so the same reach all round him), drawn as one hand sweeping a
wide arc round him (`_swipe_hands`: the speed-lines fist along the arc, through the hit circle in
the active frames), his head looking where it goes. **Magmanamus (trying it out): 8-way punch swipes** (skin flag `"swipes8"`, move `arc_swipe`):
Physical + any of 8 directions sweeps about 90 degrees centred on that way (`swipe_angle`; next
ones overlap, so there are no gaps), 15 startup / 5 active / 14 recovery. Its hit isn't one
circle: a curved band round him (`"arc"`: 26 px out, 28 wide), a row of circles that grows along
the sweep through the active frames (`Fighter.hit_circles` / `hit_reaches`, used by every melee
check), drawn as the band swept so far (trail `"sweep"`). The others still have the 3 swipes. A side swipe uses the hand on that side,
sweeping from just in front of him out round to the side. **Magmanamus's swipes start up in 15
frames** (Momo's and the other head-and-hands characters': 8; same active and recovery): a skin
can have its own timing per move (`"frames"` in skins.gd, read by `Fighter.frames_of`). Head-and-hands characters don't twist their body. The straight
punches (`punch_fwd` / `punch_side` / `punch_back`, skin flag `"punches"`) are kept in the game for
later but nobody has them now.

**His SPD has its own cutaway** (`cinematic.gd`, `_draw_parts_spd`, the only cutaway switched on),
animated with the sheet's side-view hand poses (copied into `art/magmanamus/hand_*.png`, listed
under `parts.cut` in `skins.gd`): open palms reach out, cupped hands grip and turn them upside
down, palms up hold them overhead, the hands drive down for the slam, both hands hit the ground
with sparks on impact (flash, shake, dust), then two fists pump while they lie there. The cutaway
stays up 24 frames past the impact (`PARTS_LINGER`; visual only, he is free in the game already).
**His toss and Tackle have cutaways too** (all visual only; the game runs on underneath and
they follow it frame for frame):
- **Toss** (`_draw_parts_toss`, while the victim is flying, `toss_t`): he punches them flying with
  the speed-lines fist, they spin off and hit what the real toss will hit. `main._toss_preview`
  works that out when the toss starts (`Fighter.toss_preview`: distance, and "wall" / "building" /
  "land"), so the barrier or a building is already standing there. They hit it (the building
  cracks), then lie there while he points at them.
- **Tackle carry** (`_draw_parts_carry`, `tackle_carry`): both hands drive them along, with speed
  lines, scrolling ground and dust, all slowing as the carry does. Letting go (pummel) or B (the
  SPD cutaway) cuts straight over. Into a building: it cracks and they drop.
- **Tackle grind** (`_draw_parts_grind`, `tackle_grind`): pinned to the barrier, the slam hands
  shoving them along it in sparks; then the fling drops them off the wall while he pumps his fists.
Each one ending in a hit stays up `PARTS_LINGER` (24) frames after it. Plan: at least 6
characters this way before shipping.

Motion inputs through hitstop: while the game is frozen on a hit, the stick still goes into
each player's motion history (`Fighter.record_stick`), so a 360 rolled during the strong attack's
freeze still cancels it into the SPD (jab → strong → SPD).

**Six more head-and-hands characters** (select screen now 2 rows of 7, 14 in all): top row adds
**Warhawg**, **Beetlehead**, **Boarmonkey**; bottom row adds **Devilsaur**, **Flymask**, **Geon3**.
Heads cut from their green-screen sheets in `art/just heads hands/` by `tools/cut_heads.py` into
`art/<name>/` (head_s / _n / _ne / _se / _e, plus front faces `face_hit`, shown when hit / held /
down, and `face_roar`, shown for the beam, fire charge, seethe, SPD and the like). They use
Magmanamus's hands (the new `hands.png` sheet is cut out in `cutout/hands/` but not used yet) and
his cutaways, and have his move list (Momo's). Built by `Skins._head_kaiju`;
Warhawg and Beetlehead use their up-right view for the side view (their side views are tinted by
the sheet's green effect). A head-and-hands character's head turns to a side or back swipe while
it's out (`_head_angle`), otherwise it faces the opponent.

**Frame data per character**: `docs/frame_data/<Name> (<PF2012 fighter>) Frame Data.xlsx` (just
`<Name> Frame Data.xlsx` for Momo, Skull Head and Magmanamus), one for each of the 16; the Read Me
title and the sheet tab name the Psychic Force 2012 fighter the card is copied from,
each with only that character's moves (the old combined `docs/frame_data.xlsx` is still there).

(For testing, guessing is switched off, `Fighter.CHAIN_GUESSING = false`: the victim can't break it;
and so is the stop before a knockout, `CHAIN_KO_STOP = false`: it goes on at any health.)
**SPD chain throw** (head-and-hands characters, like King's chain throws): during the SPD, from
its frame 30 (`SPD_CHOOSE_FROM`, the lift) until the slam, the thrower's first press of X / A / B
(Physical / Guard / Special) picks what follows the slam straight away (`SPD_CHOICES`):
- X: **POUND** hold: pins them and punches their face 3 times (6 bashing each).
- A: **SQUEEZE** hold: headlock squeezed 3 times (5 lethal each).
- B: **toss** (see the chain's toss below).
Holds are all `HOLD_FRAMES` (72) long with 3 hits (`HOLD_HIT_AT` 20 / 40 / 60); state
`spd_hold`. **The chain loops**: during a hold (frames 10 to 60) the next pick is X **SLAM** (lifted
overhead, driven down in front) / A **SUPLEX** (arced back over his head into the ground behind
him) / B toss (`HOLD_CHOICES`; state `spd_slam`, 72 frames, landing on 48, 12 lethal each); a
slam then takes the SPD's picks again (a hold or the toss), and so on, until the victim guesses a
pick (BREAK), he tosses, he picks nothing (knocked down, let go), or the next hit would knock them
out. Each part takes a new pick and a new guess (`Fighter.chain_window`); "CHAIN n" shows how far
it's gone. **The chain's toss** (state `toss_aim`): picked up in a close-up (`TOSS_PICKUP`, 20
frames), then back to the top-down view held overhead for `TOSS_AIM` (40) frames while the stick
aims it (8 ways, an arrow), then thrown that way; the flight plays top-down (`toss_overhead`).
**The Tackle's two chain starters** (head-and-hands characters, like Marduk's tackle; neither
can be broken): where it connects decides it.
- Close, its first `TACKLE_TAKEDOWN_FROM` (5) active frames (up to about 75 px out of a dash): the
  **LIFT**, scooped up and hoisted overhead across his shoulders (by 40, 4 bashing); picks X SLAM /
  A SUPLEX / B toss, none = SLAM.
- Further out (about 85 to 105 px): the **TAKEDOWN**, charge, shove, driven onto their back (lands
  44, 8 lethal); picks X pound / A squeeze / B toss, none = pound.
- Beyond that: a miss.
Both are chain slams (`spd_slam`, kinds "lift" / "takedown"; `Fighter.chain_choices` gives each
part's picks), with close-ups (`_draw_parts_takedown`, `_draw_lift`); then the chain as usual. Momo
and the sprite characters keep the plain Tackle.

After any slam in the chain lands (the SPD's or a SLAM / SUPLEX), `CHAIN_SETTLE` (24) frames pass
with them lying where they hit before the next part starts, so the landing is seen. Lengths: SPD
112 (lands 88), each hold 72 (hits 20 / 40 / 60), each SLAM / SUPLEX 72 (lands 48), the toss 60
(20 pick-up + 40 aim). **Head-and-hands victims** are drawn in the cutaways as their own head and hands
(`_draw_victim_parts`: smaller than the thrower's, held higher overhead, face up when lying). The victim's first press in the same window is their guess: the
same button **breaks** it (they still take the slam, but land on their feet, "BREAK!"). Nothing
picked: he lets go as before. The SPD cutaway shows the three choices during the window (not the
pick: the victim is guessing). Close-up cutaways for both holds (`_draw_parts_hold`), with the hit
count; the toss uses the toss cutaway. Momo and the sprite characters keep the plain SPD for now.

**Kaiju Beam turning and holding**: one turn speed, very slow (`BEAM_TURN_SLOW`, 0.0015 radians a
frame, about 5 degrees over its normal length; `BEAM_CAN_TURN` false locks it), not for its first
`BEAM_LOCK` (10) frames out. On top of its upfront cost, **while it's firing with Ranged held it
drains** `BEAM_SUSTAIN_DRAIN` (0.5) gauge a frame from its first frame out, then 1 health every
`BEAM_SUSTAIN_HP_EVERY` (4) frames once the gauge is empty, never below 1; held past its normal 70
frames it keeps going (`beam_extra`). Let go: the drain stops and it ends at its normal length (or
at once if past it; the knockdown on its last tick).

**Guard cancels a charge**: during the fire charge (held Ranged) or the Exploder's breath-in
(before its first fireball), Guard goes straight into a block. Nothing is fired; the gauge (or
health) it already drained stays spent. Everyone.

**The beam out of the fire charge always fires** (Momo's move list: Momo, Skull Head, the
head-and-hands characters): Special (B) while charging starts it whatever the gauge; the gauge it's
short of the beam's 50 burns health instead, as lethal damage, `BEAM_HP_PER_GAUGE` (0.5: the
fire charge's own rate), never below 1 health. (Back, forward + Ranged for the colour variants
still needs the 50.)

## Select screen: 16 cards, Psychic Force 2012 names

Two rows of 8 (`select.gd`). Top: Momo, Red / Purple / Gold / Pink Kaiju (Gold is back; Pink is new,
made by `tools/recolor.py`), Magmanamus, Warhawg, Beetlehead. Bottom: Skull Head, Marship, Crimson /
Jade Skull, Boarmonkey, Devilsaur, Flymask, Geon3. Under each name (except Momo, Skull Head and
Magmanamus) is the Psychic Force 2012 character it stands in for (skin key `"pf"`): Red = Burn
Griffiths, Purple = Richard Wong, Gold = Emilio Michaelov, Pink = Patty Myers, Warhawg = Keith Evans,
Beetlehead = Genshin Kenjoh, Marship = Gudeath, Crimson Skull = Regina Belfrond, Jade Skull =
Wendy Ryan, Boarmonkey = Carlo Belfrond, Devilsaur = Might, Flymask = Gates Oltsman, Geon3 =
Setsuna (the 13 of the arcade / Dreamcast cast). Frame data: 16 sheets.

**Keith Evans's specials on Warhawg** (skin flag `"keith"`; read from the move-list video):
Frigid Lance (Ranged at range: an icicle, 30), Frigid Spear (back, forward + Physical: a spear that
flings them into the wall and back, 50), Frigid Spine (back, forward + Ranged: 6 icicles orbiting
for 3 s, 40), Frigid Prison (back, side, forward + Physical: a blizzard that freezes them, 45),
Frigid Shell (back, forward, forward + Physical: an ice bubble that cancels projectiles and takes one
hit, 60), Blizzard Tooth (back, forward, forward + Ranged: a big homing ice dragon, 90). Fighter
moves `frigid_*` / `blizzard_tooth`, `_keith_special`, `_half_circle`; main.gd `blizzards`.
**Genshin Kenjoh's specials on Beetlehead** (skin flag `"genshin"`): Kikakon (Ranged at range: a
ghost), Ren-enhu (back, forward + Physical: a ring of flames), Gohoukyaku (forward, forward +
Physical while the flames are up: a giant foot), Kingourun (back, forward + Ranged: golden wheels
orbiting), Gouraishyu (back, side, forward + Physical: beads, then lightning), Hugoshyutsu (while
guarding, back, side, forward + Guard + Physical: a counter), Jyuubakusatsu (back, forward, forward
+ Ranged: a talisman; then Ranged = the Additional Blow, four kanji blasts; PF's long input
simplified). `_genshin_special`; main.gd `flames` / `feet` / `strikes`.

**Gates Oltsman's specials on Flymask** (skin flags `"missiles"`, `"gates"`): TOW Missile
(Ranged at range), G-Cracker (forward, forward + Physical: an iron ball that splits into sparks),
Stun Spark (back, forward + Physical: a big fan of branching lightning out in front, a cone hitbox 140 px long, stuns long), Plasma Cannon (back, side,
forward + Physical), Boost Arm (back, side, forward + Ranged: his fist flies; then the same motion
+ Physical = Double Boost, the other fist; + Ranged = Pile Bunker: dragged in and impaled if the fist
hit, else a short stab), All Range Missile (back, forward, forward + Ranged: 8 homing missiles).
`_gates_special`; main.gd `split_at` / `boost` shots. Move lists: `docs/psychic_force_2012_moves.md` (read
from the video: yt-dlp + ffmpeg, a frame every few seconds).

Next: give each card its Psychic Force 2012 fighter's specials, starting with Flymask = Gates
Oltsman. Move lists to be pasted into `docs/psychic_force_2012_moves.md` (the Mizuumi wiki blocks
automated readers; Claude can't watch the YouTube video).

**Design idea (not built, still being worked out): strings into throws by hit state.** In PF2012 some
strings knock away (L L H). Here strings will mostly end in **throws** instead, decided by the
victim's get-hit state: hit by the L, then the H -> thrown; only the H connected -> an **auto throw
tech** (to make). Every character gets a **group of throws**, and the chain throw becomes a
**hierarchy** you climb to reach specific, unique throws (today it just loops slam <-> hold).

**Magmanamus's new throws (animations only, not on any button yet; watch them in the cutaway
viewer):** POWER SLAM (scooped up, he spins round with them, hops and lands on top of them; lands
50), the SUPLEX, now always lifted and held upside down overhead for a long pause (frames 24 to 64, a
moment that may become cancellable) and then one of three finishes: BACK (he falls back with them, a
real suplex; lands 84; this is the chain's suplex, A during a hold), DOWN (straight down in front;
lands 78) or SPIN (he turns right round with them, then head first down to his right; lands 88), PILEDRIVER (turned upside down, a
hop, down onto the top of their head; lands 52), GORILLA PRESS (hoisted, pressed up twice slowly,
then heaved up and let fall, a soft landing with no slam; lands 92), and two new holds: FACE RUB
(pinned face down, ground into the floor left and right) and HEAD SLAM (the head grabbed, lifted
and slammed into the floor), 3 hits each like the other holds. Chain slam
kinds "powerslam" / "suplex_back" / "suplex_down" / "suplex_spin" / "piledriver" / "gorilla" and
hold kinds "facerub" / "headslam" (`SLAM_LAND`,
`SLAM_HITS`, `HOLD_HITS` with first-guess damage); close-ups in `_draw_parts_bigslam` /
`_draw_parts_hold`. (The body slam was dropped: it was the same as the SLAM.) Knocked-down
head-and-hands victims lie on their back, face up, with X's over their eyes. **The close-up camera** now keeps the thrower's head in the middle of the
screen in every head-and-hands throw (the cutaway slides, easing along as he moves; bars and words
stay put).

**Training mode** (title screen: TRAINING; mode "training"): P1 against a dummy P2 that does
nothing, in an empty arena. A line between them with the distance (centre to centre, what the game
measures) over it, coloured by what Ranged gives there: red under `BARRIER_BREAK_RANGE` 50 (Strong;
toward = Barrier Break), orange under `STRONG_RANGE` 55 (Strong, the up-close normal), yellow
projectiles, green from `HAMMER_DISTANCE` 96 (Meteor Hammer too). The dummy's options are on the pause
screen (Start / Esc), in this mode only: breaking chain throws (never / always: guesses the pick /
X only / A only / B only: it always presses that one), guard on / off, reset positions, resume.
R resets.

**Keyframed close-up throws** (`throw_anims.gd`, class `ThrowAnims`; animations only, not on any
button yet; they're at the end of the cutaway viewer): Knee Strike, Club to Neck, Scoop Slam, Rib
Breaker, Headlock Takedown, Suplex, Shoulder Breaker, Falling Powerslam, Reverse Suplex, Body Press
Drop, Powerslam, Two Handed Choke Lift, Standing Clothesline, Chokeslam from Hell, Snap Powerbomb,
Tombstone Piledriver, Sideslam, Shin Breaker, Sleeper Hold, Big Clothesline, Counter Elbow Strike,
Counter Russian Leg Sweep. Each is a list of poses (his head's spot / tilt / facing, the victim's
spot / turn / standing-lying-face-down, his hands' pose) and its hits (a blow, or into the ground);
`cinematic.gd` `_draw_keyframed` eases between them (victims drawn `KEYFRAME_SPREAD` 1.6x further
out sideways than written). They run as chain slams of kind "m_<name>", landing on their last
frame. To tune one: edit its numbers in `throw_anims.gd`.

**Cutaway viewer** (title screen: CUTAWAYS; mode "cutaways"): P1 picks the thrower and the victim,
then each throw's close-up plays on its own and loops (`VIEWER_SCENES`: SPD, Pound, Squeeze, Slam,
Face rub, Head slam, Suplex back / down / spin, Power slam, Piledriver, Gorilla press, Takedown, Lift, Tackle grind, Toss pick-up, Toss). Left / right: scene; Physical: replay;
Select / F5: title; F3: characters. P1's buttons drive the viewer, not the fighter, so nothing gets
picked mid-throw. Only head-and-hands throwers have close-ups.

## Title screen and modes

The game opens on a **title screen** (`title.gd`): P1 picks PLAYER VS PLAYER (P2 is a person),
PLAYER VS CPU (P2 attacks on its own; P1 picks P2's kaiju too) or **DEBUG**: P1's kaiju alone in
an empty arena (no buildings, P2 taken out of the game: not ticked or drawn, kept far off past
where he faces so nothing of P2's touches anything), infinite gauge on. Q / E turn him 45
degrees at a time (`debug_face`; there's no opponent to face). Then the character select (P1
only in debug); Guard there with nothing picked goes back to the title. F5, or Select on a pad
(the `title` action), goes back to the title from anywhere; R resets the match. (`main.gd`: `titling`, `mode`, `_title_step`, `_start_mode`, `_debug_anchor`.)

**Heads turn instead of switching views** (`Fighter.ROTATE_HEAD = true`): every head-and-hands
character draws its one front-on head (the one looking down the screen; the hit / roar faces the
same way) turned smoothly to wherever it faces, upside down when that's up the screen. The 8
drawn facings are still there (set ROTATE_HEAD false to go back to them); the close-ups still use
the side view.

Head art: every angled view has to face right (the left ones are mirrored from them);
Magmanamus's `head_se` faced left, so he looked away from an opponent below him; flipped.
Devilsaur was recut with a tighter key (`tools/cut_heads.py ... 22 40`): a green head on a green
screen had holes keyed out of it.

**Homing dash startup** (`DASHES.dash_homing.startup` = 10): it stands still charging up (rings
closing in) for 10 frames, then homes in; the slam fires when it reaches them. Once moving
(`Fighter.homing_moving`) it blows through projectiles up to level 4 and smashes straight through
small buildings (`BUILDING_DRAG_MAX`, 15 health); bigger ones stop it. During the startup it can't
be cancelled and projectiles hit it normally; attacks can cancel it from frame 16 (6 frames after
take-off).

**Beam clash** (built 2026-11-08; `clash.gd` + `_clash_step` in `main.gd`): two Kaiju Beams pointed at
each other lock into a clash and the game stops round it. It runs on the clash system the fight
cloud will share: each round has a set time to pick (1.5 s; a clock, not a reaction or speed
test; the last pick before time runs out counts, hidden from the other side). Buttons: X beats Y,
Y beats B, B beats X (A isn't used); no pick loses. The same button on both sides escalates
(light, medium, heavy, finisher) and they pick again; a win ends it and the winner's hit is the
level's size (10 / 15 / 20 / 30 lethal, knockdown). The direction held with the button is where
it lands: up = head, down = legs, left / right = arms, none = body (stored as `last_part_hit`;
part damage isn't built yet). 6 ties in a row: a draw, both knocked down. The computer picks at
random. The beam changes colour with the level (orange, blue, purple, red and gold) and gets
thicker.

**Fight cloud** (built 2026-11-08, same `Clash` system): two grabs (Grab, Tackle, SPD) landing on
each other on the same frame, or two homing dashes running into each other, put both kaiju in a
cloud (the `art/sideview/Fight Cloud` frames, bigger and tinted as it escalates). Same picks and
levels as the beam clash; the loser is knocked away from the winner with the level's damage on
the picked body part. Later: the cloud's win leads into a throw of that tier, shown in the
close-ups, with per-part damage.

## Shockwaves (the lowest attack level)

Every melee hit that lands (on a kaiju, a building or a military unit, pummel hits included)
leaves a **shockwave** where it landed, like Hulk's Thunderclap in Marvel Tōkon (the hit, then a
blast off it a moment later). After 10 frames it grows over 8 frames to a radius set by the hit's
level (20 px for level 1: jab, pummel hits; 40 for level 2: swipes, claw; 60 for level 3: strong
hits), hitting each building (5 damage) and military unit (one hit) it reaches, once. It **never hurts a kaiju**, which
makes it the first attack below kaiju level; what the punch itself hit isn't hit again by it.

**Planned: one attack-level system** (0 to 5 or 6) for every attack, written up in a design doc.
Levels aren't damage, though they'll loosely correlate. Today's pieces: projectile levels 1-5,
melee "breaks" 1-3 (which also set shockwave size), shockwaves at level 0.

## Military (`military.gd`)

The game starts with **no** military. **F4** (test key) brings in a wave: a tank, a SWAT van, a
helicopter and a fighter jet (plus an airliner every other wave), each from the next entry point.

**They attack** (chip damage: bashing, no stun; a guard blocks it; buildings stop their shots):
- **Tanks** (2 hits): drive the streets; the turret tracks the nearest kaiju and fires a shell
  every 2.5 s (3 damage).
- **SWAT vans** (1 hit): dark blue, red / blue light bar, faster. Within 110 px of a kaiju (or after
  6 s) they stop and **5 soldiers** jump out (specks of light) and fire every 2/3 s (1 a shot).
- **Helicopters** (1 hit): circle the nearest kaiju and fire 3-shot bursts (1 a shot).
- **Fighter jets** (1 hit): fast, dark, swept wings; strafing passes over the kaiju (1 a shot), then
  turn round for another pass.
- **Airliners** (1 hit): harmless, just fly over.

**The kaiju fight back:**
- **One hit destroys any unit** (tanks take two): a punch, a swipe, a projectile or a beam tick.
  The beam stops at units and burns straight through soldiers. Soldiers also die to being stepped on.
- **Grab or Tackle any vehicle or aircraft** (helicopters, jets and airliners too, when one is in
  reach): no pummel, straight into the **unit throw**. He holds it for a moment (12 frames), then
  throws it the instant a direction is held, that way (any direction). No direction for 2 s: it
  goes at the opponent. It flies like a tossed building, hits whatever it reaches (a kaiju:
  10 lethal and knocked down) and is wrecked where it stops. He's free as it leaves his hands.
- Destroyed vehicles leave a burnt-out **wreck**; aircraft crash and leave wreckage.
- **Next up (user, before bed):** the Tackle cancelling straight into a **lift** if a button is
  pressed in time (otherwise the pummel, as now); then possibly the lift itself.

## 8. Parked — "what do we need to go back to?"

1. **Gold circle dash rework:** it isn't working the way it should (it stops short "in front of" the enemy). Probably moving to Dash plus another button. Later.
2. **Defining distances:** named close / mid / long ranges. Right now they're separate numbers
   (strong attack 55 px, Barrier Break 50 px, Meteor Hammer minimum 96 px).

---

## 9. Roadmap (suggested order)

1. **Rollback port + online play** (before adding more systems, so new systems are written
   rollback-safe from the start). Reuse Kaiju Clash's rollback session, WebRTC connection, room
   codes via the Render signaling server, copy & paste codes, and web export for itch.io.
   - Needs: one fixed-step simulation for everything, inputs as bit flags, full save/load of the
     state, and exact tables instead of sin/cos in the game logic.
   - **Hit-confirm cancels (planned, not built):** landing a hit opens a window to cancel into a
     special move, almost always a throw. To be designed together with a possible rework of the
     whole button layout.
2. **Grabs vs throws vs pummels:** grab and hold, pummel while holding (with a struggle to escape),
   throw with a direction.
3. **Chain throws:** throw → pick up → pick again, looping (as in Kaiju Clash).
4. **Buildings (Rampage-style).** Open questions:
   - Do they block movement and projectiles?
   - Do they have health, damage stages and rubble?
   - Can you throw opponents into them?
   - Can you climb them, or throw their pieces?
5. **Rounds and match flow:** KO, timer, round start/end, win screen, rematch, title menu.

Also missing:
- **Wake-up:** invincibility on getting up, and maybe PF's PSY Impulse burst.
- **Roar:** planned as its own attack (the name is taken for that, not for refilling the gauge).
- **Combo rules:** damage scaling, wall bounces.
- **Content:** sound and music, a second character, real art for borrowed poses and the throw
  cut-ins.

**Naming:** the art files and folders still say "Godzilla". That must change before anything is
published (trademark).

---

## 10. Sister project: Kaiju Clash

A side-view (belt-scroller) kaiju fighter in `GitHub/first-mcp-hook`, already **live online on
itch.io**:
- deterministic rollback netcode;
- WebRTC peer-to-peer;
- 4-letter room codes through a signaling server on Render (`kaiju-clash-signal` on GitHub);
- copy & paste invite codes as a no-server backup.

The top-down game will reuse all of that.
