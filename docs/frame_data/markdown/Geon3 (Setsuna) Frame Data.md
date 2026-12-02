# Geon3 (Setsuna) Frame Data

## Read Me

Kaiju Top-Down: Geon3 frame data (copied from Setsuna, Psychic Force 2012)
Psychic Force 2012 character: Setsuna. Their specials are not added yet: this card still has the move list below.
The "PF2012 Setsuna" tab has the original arcade move data from the Japanese wiki pf.swiki.jp, for comparing with ours.
Move list: Momo's, with punch swipes (a sweeping hand, the near one) in place of the tail swipes: the same hits.
All numbers are frames at 60 frames a second (60 = 1 second).
Startup = frames before the hit can land. Active = frames it can land. Recovery = frames after, before you can act.
Total is a formula (Startup + Active + Recovery), so it updates if you change those.
Blue numbers were copied from the game code (fighter.gd MOVES and its settings) on 24 Oct 2026. Changing them here does NOT change the game: tell Claude the new numbers, or edit fighter.gd.
Attack level = the move's "breaks" value today (which projectile levels it destroys, and how big its shockwave is). The planned 0 to 5/6 level system will replace it.
Hitstop = frames the whole game freezes. On a kaiju: Damage x Attack level, capped at 8 x Attack level (a formula: change either and it updates). On a building or military unit: 5, or 0 for a level 0 hit. Blocked: see the column. A dash = it cannot be blocked.
* STARTUP: to be reworked. Nothing should have 0 startup, and nothing should start faster than 10 frames; generally all startups go up (user, 24 Oct 2026).
Damage types: bashing heals fast on its own; lethal heals while seething; aggravated is permanent.
The yellow columns (Your notes, and the two blank ones) are yours: add anything you like, and rename the blank headers.
Who has it: Momo & Skull Head have their own move list; the six colour variants keep the original one.

## Geon3 - Setsuna

| Move | Input | Who has it | Startup * | Active | Recovery | Total | Damage | Damage type | Attack level | Gauge cost | Knockdown | Hitstop (on hit) | Hitstop (blocked) | Notes | Code name | Your notes |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| PHYSICAL |  |  |  |  |  |  |  |  |  |  |  |  |  |  |  |  |
| Jab | Physical | Everyone | 6 | 5 | 12 | 23 | 6 | bashing | 1 | 0 | No | 6 | 3 | String starter. | jab |  |
| Homing dash slam | Dash (no direction), held, into them | Everyone | 0 | 4 | 14 | 18 | 6 | bashing | 1 | 0 | No | 6 | 3 | Comes out when the homing dash reaches them without being cancelled (after its 10-frame standing startup). Starts a string like a jab (Physical = bite, Ranged = strong). | jab |  |
| Bite (string 2nd hit) | Physical, Physical | Everyone | 4 | 3 | 9 | 16 | 5 | bashing | 1 | 0 | No | 5 | 3 |  | bite |  |
| Rake (string 3rd hit) | Physical x3 | Everyone | 5 | 5 | 16 | 26 | 6 | bashing | 1 | 0 | No | 6 | 3 |  | rake |  |
| Punch swipe (side) | Physical + sideways | Everyone | 8 | 5 | 14 | 27 | 8 | bashing | 2 | 0 | No | 16 | 3 | Swings to the side you push. | swipe |  |
| Punch swipe (behind) | Physical + away | Everyone | 8 | 5 | 14 | 27 | 8 | bashing | 2 | 0 | No | 16 | 3 |  | swipe_back |  |
| Punch swipe (front) | Physical + toward | Momo & Skull Head | 8 | 5 | 14 | 27 | 8 | bashing | 2 | 0 | No | 16 | 3 |  | swipe_front |  |
| Strong attack (1st hit) | Ranged up close | Everyone | 8 | 3 | 3 | 14 | 7 | bashing | 2 | 0 | No | 14 | 3 | Goes into the 2nd hit; can cancel into specials. | strong |  |
| Strong attack (2nd hit) | (follows on) | Everyone | 4 | 4 | 22 | 30 | 8 | bashing | 2 | 0 | No | 16 | 3 |  | strong_b |  |
| Strong finish | Physical, Ranged, Ranged | Everyone | 8 | 7 | 22 | 37 | 12 | bashing | 3 | 0 | Yes | 24 | 3 | Only from a string started with Physical. | strong_finish |  |
| Barrier Break | Toward + Ranged up close | Everyone | 16 | 7 | 47 | 70 | 20 | lethal | 2 | 50 | Yes | 16 | 3 | Breaks a barrier guard; the normal guard blocks it. | barrier_break |  |
| Tail spin | Special (no direction) | Momo & Skull Head | 12 | 12 | 20 | 44 | 12 | bashing | 3 | 0 | Yes | 24 | 3 | Hits all around. Not out of a dash. | spin |  |
| THROWS |  |  |  |  |  |  |  |  |  |  |  |  |  |  |  |  |
| Grab | Guard + Physical | Everyone | 11 | 1 | 15 | 27 |  | 1 | 1 | 0 | Goes straight into the pummel (or the unit throw on military). | - | - | Goes straight into the pummel (or the unit throw on military). | grab |  |
| Pummel | (automatic after Grab / Tackle) | Everyone | 15 | 25 | 28 | 68 | 4 | bashing | 1 | 0 | No | 0 (throws have none) | - | 4 damage a hit, 3 hits, on pummel frames 15, 27, 39. Physical + direction = toss; Special = SPD slam; neither by 67 = let go. | pummel |  |
| Toss | Physical + direction (in a pummel) | Everyone | 0 | 0 | 0 | 0 | 18 wall / 8 land | lethal | 1 | 0 | Yes | 0 (throws have none) | - | They fly about 100 px. Thrower is free at once. | grab_throw |  |
| SPD (special grab) | Circle + Physical | Everyone | 4 | 4 | 20 | 28 | 28 | aggravated | 4 | 40 | Yes | 0 (throws have none) | - | Grab: 4 startup, 4 active. Slam lands 88 frames after the grab connects; free right after. | spd |  |
| SPD follow-up: POUND hold | X / Physical during the SPD (from its frame 30 until the slam) | Head-and-hands | 20 | 41 | 11 | 72 | 6 x 3 | bashing | 1 | 0 | Yes | 0 (throws have none) | - | After the slam has settled: pins them and punches their face 3 times (hold frames 20, 40, 60); 72 frames, then the next part. During it (frames 10 to 60) pick the next part: X SLAM, A SUPLEX, B toss; none = the last hit knocks them down. Broken if the victim pressed the same button in the window: they land on their feet. | spd_hold |  |
| SPD follow-up: SQUEEZE hold | A / Guard during the SPD (from its frame 30 until the slam) | Head-and-hands | 20 | 41 | 11 | 72 | 5 x 3 | lethal | 1 | 0 | Yes | 0 (throws have none) | - | After the slam has settled: headlock, squeezed 3 times (hold frames 20, 40, 60); 72 frames, then the next part. During it (frames 10 to 60) pick the next part, as for the POUND. | spd_hold |  |
| SPD follow-up: toss | B / Special during the SPD (from its frame 30 until the slam), stick = way | Head-and-hands | 60 | 0 | 0 | 60 | 18 wall / 8 land | lethal | 1 | 0 | Yes | 0 (throws have none) | - | Picked up in a close-up (20 frames), then back to the top-down view held overhead for 40 frames: the stick aims it (8 ways, an arrow shows it), then he throws. The flight plays top-down. Broken by the same button, as above. | grab_throw |  |
| Tackle TAKEDOWN (far) | Tackle connecting 5+ of its active frames in (about 85 to 105 px out of a dash) | Head-and-hands | 44 | 1 | 23 | 68 | 8 | lethal | 1 | 0 | Yes | 0 (throws have none) | - | Charge, shove, driven onto their back: lands on 44; pick X pound / A squeeze / B toss (frames 6 to 44; none = pound); they lie there 24 frames, then the hold. Not breakable. After its active frames the Tackle misses. | spd_slam |  |
| Tackle LIFT (close) | Tackle connecting in its first 5 active frames (up to about 75 px out of a dash) | Head-and-hands | 40 | 1 | 23 | 64 | 4 | bashing | 1 | 0 | No | 0 (throws have none) | - | Scooped up on contact and hoisted overhead across his shoulders by 40; pick X SLAM / A SUPLEX / B toss (frames 6 to 40; none = SLAM); held up 24 frames, then the slam. Not breakable. | spd_slam |  |
| Chain: SLAM | X / Physical during a POUND or SQUEEZE hold (frames 10 to 60) | Head-and-hands | 48 | 1 | 23 | 72 | 12 | lethal | 2 | 0 | Yes | 0 (throws have none) | - | 72 frames: lifted (0 to 28), held overhead (to 36), driven down in front, lands on 48; they lie there 24 frames, then the next part. Picks for after it (frames 6 to 48): X pound, A squeeze, B toss. The chain goes round until he tosses or picks nothing (guessing and the knockout stop are off for testing). | spd_slam |  |
| Chain: SUPLEX | A / Guard during a POUND or SQUEEZE hold (frames 10 to 60) | Head-and-hands | 48 | 1 | 23 | 72 | 12 | lethal | 2 | 0 | Yes | 0 (throws have none) | - | 72 frames: lifted (0 to 28), held overhead (to 36), arced back over his head into the ground behind him, lands on 48; they lie there 24 frames, then the next part. Same picks as after the SLAM. | spd_slam |  |
| Tackle | Special during a straight dash | Everyone | 0 | 14 | 20 | 34 | 1 / 8 frames grind + 8 fling | aggr. + lethal | 1 | 0 | Yes | 0 (throws have none) | - | Skips its 12-frame wind-up (so 0 startup out of a dash). Hold Dash to carry; release = pummel. | tackle |  |
| Unit throw | Grab / Tackle a military unit | Everyone | 12 | 0 | 0 | 12 | 10 | lethal | 1 | 0 | Yes | 8 | - | Held 12 frames, then thrown the moment a direction is held (2 s max). | unit_throw |  |
| RANGED |  |  |  |  |  |  |  |  |  |  |  |  |  |  |  |  |
| Fire charge (tap) | Ranged at range, tap | Momo & Skull Head | 0 | 4 | 18 | 22 | 3 | lethal | 2 | 0 | No | 6 | 0 | Tap = let go within 10 frames: one fireball. Fireball out on frame 0 after letting go. | fire_barrage |  |
| Fire charge (hold) | Ranged at range, hold | Momo & Skull Head | 10 | 28 | 18 | 56 | 3 each, last 6 | lethal | 2 | 0 | Last one | 6 each, last 12 | 0 | +1 fireball every 8 frames held (drains gauge, then health), up to 16; one every 4 frames on release. Guard while charging cancels it into a block (nothing fired; what it drained stays spent). | fire_barrage |  |
| Kaiju Beam | Special (B) during the fire charge (M&S) / back, forward + Ranged | Everyone | 28 | 70 | 24 | 122 | 2 per 6 frames (~24) | lethal | 3 | 50 | Last tick | 6 (first hit only) | 0 | Level 3 on its first hit, 0 after (so only the first hit has hitstop). Stops at what it hits; stick swings it round (not for its first 10 frames out): very slowly: about 5 degrees over its normal length. While it fires with Ranged held it drains 0.5 gauge a frame from its first frame out, then 1 health every 4 frames (never below 1), and keeps going past its 70 frames; let go and the drain stops (it ends at its normal length, or at once if past it). Burns through projectiles up to level 3. Out of the fire charge it always fires: gauge it is short of the 50 comes out of health instead (1 lethal per 2 gauge, never below 1 health). | beam |  |
| SPECIALS |  |  |  |  |  |  |  |  |  |  |  |  |  |  |  |  |
| Meteor Hammer | Special + toward | Everyone | 36 | 8 | 40 | 84 | 24 | lethal | 3 | 30 | Yes | 24 | 0 | Rocks land 36 frames in. Min distance 96 px. | hammer |  |
| Gravity Infinity | Special + sideways | Everyone | 28 | 8 | 18 | 54 | 3 per debris | bashing | 2 | 50 | No | 6 a debris | 0 | Black hole pulls them in. | gravity |  |
| Lightning Sword | Special + away | Everyone | 23 | 9 | 39 | 71 | 30 | lethal | 3 | 40 | Yes | 24 | 4 | 150 px blade; cuts projectiles. | lsword |  |
| Asteroid Belt | Circle + Special | Everyone | 20 | 8 | 8 | 36 | 5 | bashing | 2 | 45 | No | 10 | 0 | Rocks orbit 10 s; Ranged fires one, Guard + Ranged all. | belt |  |
| DASHES |  |  |  |  |  |  |  |  |  |  |  |  |  |  |  |  |
| Homing dash | Dash, no direction (hold) | Everyone | 10 | 8 | 0 | 18 |  |  | 0 | 0 | No | - | 0 | Startup 10: stands still charging up. Then it moves: active = its shortest (8); it keeps going while Dash is held, up to 240. Speed 6.5 px/frame, homes straight at them. Cancel into an attack from frame 16 (6 after take-off). Once moving its shell blows through projectiles up to level 4 and it smashes through small buildings (15 health). Reaching them uncancelled = the Homing dash slam. | dash_homing |  |
| Homing dash slam | Homing dash reaching them | Everyone | 0 | 4 | 14 | 18 | 6 | bashing | 1 | 0 | No | 6 | 0 | Starts a string like a jab (Physical = bite, Ranged = strong). Also listed under Physical. | dash_slam |  |
| Straight dash | Dash + direction | Everyone | 0 | 14 | 0 | 14 |  |  | 0 | 0 | No | - | 0 | Speed 6 px/frame, easing off. Cancel into an attack from frame 9; Special = Tackle. Guard + Dash dashes out of a guard. | dash_normal |  |
| Gold circle dash | (off while it is reworked) | Everyone | 0 | 24 | 0 | 24 |  |  | 0 | 0 | No | - | 0 | Half circle 48 to 130 px across; projectiles pass through. Cancel from frame 18. No input for now. | dash_circle |  |

## Timing & Hitstop

| What | Setting in the code | Value (frames) | File |
|---|---|---|---|
| TIMING SETTINGS |  |  |  |
| Dash: straight | DASHES dash_normal | 14 frames, speed 6 easing off; cancel from frame 9 | fighter.gd |
| Dash: homing | DASHES dash_homing | 10 frames standing startup, then speed 6.5; 8 to 240 frames while held; cancel from frame 16 | fighter.gd |
| Pummel | PUMMEL_FIRST / EVERY / DONE | 15 / 12 / 67 (3 hits, 4 bashing each) | fighter.gd |
| SPD slam lands | SPD_IMPACT | 88 frames after the grab connects | fighter.gd |
| Grab toss | GRAB_AIM_FRAMES + GRAB_HURL_FRAMES | 30 + 18 (toss flight starts after these) | fighter.gd |
| Tackle wind-up (skipped out of a dash) | TACKLE_WINDUP | 12 | fighter.gd |
| Unit throw | UNIT_AIM_FRAMES / UNIT_HOLD_MAX | 12 / 120 | fighter.gd |
| Exploder breath in | EXPLODER_FIRST | 24 (hold Special to keep breathing in) | fighter.gd |
| Fire charge tap window | FIRE_TAP_FRAMES | 10 | fighter.gd |
| Beam charge-up | BEAM_STARTUP | 28 (70 active, 24 recovery) | fighter.gd |
| Retreat barrier | RETREAT_FRAMES | 20 | fighter.gd |
| Seethe starts after | SEETHE_DELAY | 30 frames standing still | fighter.gd |
| Shockwave | SHOCK_DELAY / SHOCK_GROW | 10 / 8; radius 20 x the hit level | main.gd |
| SPD CHAIN THROW (head-and-hands characters; frames from the start of each part) |  |  |  |
| SPD | SPD_IMPACT + CHAIN_SETTLE | grab connects 0; pick from 30; slam lands 88; next part at 112 | fighter.gd |
| POUND / SQUEEZE hold | HOLD_FRAMES, HOLD_HIT_AT | 72: hits on 20, 40, 60; pick from 10 to 60; next part at 72 | fighter.gd |
| SLAM / SUPLEX | SLAM_FRAMES, SLAM_IMPACT | 72: lift to 28, overhead to 36, lands 48; pick from 6 to 48; next part at 72 | fighter.gd |
| Settle after any slam lands | CHAIN_SETTLE | 24 (they lie where they hit) | fighter.gd |
| Tackle TAKEDOWN, far (starts a chain) | TACKLE_TAKEDOWN_FROM, SLAM_LAND | connects 5+ active frames in; lands 44; pick from 6 to 44 (none = pound); next part at 68 | fighter.gd |
| Tackle LIFT, close (starts a chain) | SLAM_LAND | connects in the first 5 active frames; overhead by 40; pick from 6 to 40 (none = SLAM); next part at 64 | fighter.gd |
| Toss | TOSS_PICKUP + TOSS_AIM | 60: pick-up close-up 20, then aim top-down 40, then thrown | fighter.gd |
| Example: SPD, POUND, SLAM, SQUEEZE, SUPLEX, toss |  | 112 + 72 + 72 + 72 + 72 + 60 = 460 (7.7 s) before the toss flies |  |
| HITSTOP (whole game freezes, frames) |  |  |  |
| A hit on a kaiju | _stop_kaiju: damage x attack level | e.g. tail swipe 8 x 2 = 16; SPD 28 x 4 = 112, capped to 32 | main.gd |
| Cap: 8 per attack level (level 5: 40) | HITSTOP_PER_LEVEL | 8 | main.gd |
| A hit on a building or military unit | HITSTOP_THING | 5 | main.gd |
| Throws (pummel, SPD, toss, Tackle), on anything |  | 0 (a cutaway or the throw animation takes that time) | main.gd |
| Any level 0 hit (the shockwave, the beam after its first hit) |  | 0 | main.gd |
| A melee hit that is blocked |  | 3 | main.gd |
| Lightning Sword blocked |  | 4 | main.gd |
| A projectile that is blocked |  | 0 | main.gd |

## PF2012 Setsuna

Setsuna: original Psychic Force 2012 move data
Source: the Japanese strategy wiki, https://pf.swiki.jp/index.php?%E5%88%B9%E9%82%A3/%E9%80%9A%E5%B8%B8%E6%8A%80
Source: the Japanese strategy wiki, https://pf.swiki.jp/index.php?%E5%88%B9%E9%82%A3/%E8%B6%85%E8%83%BD%E5%8A%9B%E6%8A%80
Copied on 2 Dec 2026 exactly as the wiki writes it (Japanese values kept). The move and field names are translated in the English columns. These are the ARCADE game's numbers, for comparing with ours: they are not in our game.
Key
F - frames (60 = 1 second)
弱 / 強 - Light (our Physical, X) / Strong (our Ranged, Y)
→ ← ↓ in commands - forward (toward them) / back (away) / to the side; ←↓→ = back, side, forward
QD / クイックダッシュ - quick dash
ND - normal dash
通常時 - normally (not after a dash)
BB - Barrier Break
あり / なし - yes / no
Damage - the arcade's damage units (not ours: their health bars are a different size)

| Move (English) | Move (Japanese) | Field (English) | Field (Japanese) | Value | Value 2 | Value 3 | Value 4 |
|---|---|---|---|---|---|---|---|
| Light shot: Shadow Flare | シャドウフレア（ 弱ショット ） | Command (input) | コマンド | 遠距離で弱 |  |  |  |
|  |  | PSY cost | PSYゲージ消費 | 0％ |  |  |  |
|  |  | Damage | ダメージ | 100 |  |  |  |
|  |  | Startup | 発生 | 20F |  |  |  |
|  |  | Recovery | 硬直 | 23F |  |  |  |
|  |  | Projectile speed | 弾速 | 56 |  |  |  |
|  |  | Aim choice (shoot in directions) | 方向撃ち分け | ±45°(3方向) |  |  |  |
|  |  | Turns toward opponent | 方向補正 | 無し |  |  |  |
|  |  | Homing | 誘導能力 | 有り |  |  |  |
| Barrier Break | バリアブレイク | Command (input) | コマンド | レバー（ニュートラル以外）＋強 ※近距離時またはQD中に入力 |  |  |  |
|  |  | PSY cost | PSYゲージ消費 | 50% |  |  |  |
|  |  | Damage | ダメージ | 180 |  |  |  |
|  |  | Startup | 発生 | 16F |  |  |  |
|  |  | Duration | 持続 | 4F |  |  |  |
|  |  | Recovery | 硬直 | 47F |  |  |  |
| Catch: Nightmare Thrust | ナイトメアスラスト（ つかみ ） | Command (input) | コマンド | ガード＋弱同時押し |  |  |  |
|  |  | PSY cost | PSYゲージ消費 | 0％ |  |  |  |
|  |  | Damage | ダメージ | 180 |  |  |  |
|  |  | Startup | 発生 | 12F |  |  |  |
|  |  | Duration | 持続 | 1F |  |  |  |
|  |  | Recovery | 硬直 | 空振り時：19F |  |  |  |
|  |  |  | つかみ成功時： 64+54（攻撃）+36F |  |  |  |  |
| Light attack | 弱攻撃 | Command (input) | コマンド | 近距離またはQD中に弱 |  |  |  |
|  |  | PSY cost | PSYゲージ消費 | 0％ |  |  |  |
|  |  | Damage | ダメージ | 30 |  |  |  |
|  |  | Startup | 発生 | 近距離時：15F |  |  |  |
|  |  |  | QD中：11F |  |  |  |  |
|  |  | Duration | 持続 | 近距離時：1F |  |  |  |
|  |  |  | QD中：1F |  |  |  |  |
|  |  | Recovery | 硬直 | 近距離時：6＋16(C)＋8F |  |  |  |
|  |  |  | QD中：6＋17(C)＋10F |  |  |  |  |
| Strong attack | 強攻撃 | Command (input) | コマンド | 近距離またはQD中に強 |  |  |  |
|  |  | PSY cost | PSYゲージ消費 | 0％ |  |  |  |
|  |  | Damage | ダメージ | 110 |  |  |  |
|  |  | Startup | 発生 | 近距離時：18F |  |  |  |
|  |  |  | QD中：13F |  |  |  |  |
|  |  | Duration | 持続 | 近距離時：5F |  |  |  |
|  |  |  | QD中：5F |  |  |  |  |
|  |  | Recovery | 硬直 | 近距離時：35F |  |  |  |
|  |  |  | QD中：37F |  |  |  |  |
| String: L, L, L | 弱・弱・弱 |  |  | 2発目 | 3発目 | 総ダメージ |  |
|  |  | Damage | ダメージ | 40 | 70 | 140 (30+40+70) |  |
|  |  | Startup | 発生 | 15F | 17F |  |  |
|  |  | Duration | 持続 | 2F | 2F |  |  |
|  |  | Recovery | 硬直 | 2+13(C)+16F | 40F |  |  |
| String: L, L, S | 弱・弱・強 |  |  | 2発目 | 3発目 | 総ダメージ |  |
|  |  | Damage | ダメージ | 40 | 80 | 150 (30+40+80) |  |
|  |  | Startup | 発生 | 15F | 22F |  |  |
|  |  | Duration | 持続 | 2F | 9F |  |  |
|  |  | Recovery | 硬直 | 2+13(C)+16F | 7+9(CS)+36F |  |  |
| String: L, S | 弱・強 |  |  | 2発目 | 総ダメージ |  |  |
|  |  | Damage | ダメージ | 80 | 110 (30+80) |  |  |
|  |  | Startup | 発生 | 16F |  |  |  |
|  |  | Duration | 持続 | 9F |  |  |  |
|  |  | Recovery | 硬直 | 5+5(CS)+24F |  |  |  |
| Strong shot: Dark Side Soul | ダークサイドソウル（ 強ショット ） | Command (input) | コマンド | 遠距離で強 |  |  |  |
|  |  |  | →→＋強 |  |  |  |  |
|  |  | PSY cost | PSYゲージ消費 | 30％ |  |  |  |
|  |  | Damage | ダメージ | 40×1～4 |  |  |  |
|  |  | Chip damage | 削りダメージ | 20 |  |  |  |
|  |  | Startup | 発生 | 29F |  |  |  |
|  |  | Recovery | 硬直 | 27F |  |  |  |
|  |  | Projectile speed | 弾速 | 50 |  |  |  |
|  |  | Aim choice (shoot in directions) | 方向撃ち分け | ±33°(3方向) |  |  |  |
|  |  | Turns toward opponent | 方向補正 | 無し |  |  |  |
|  |  | Homing | 誘導能力 | 有り |  |  |  |
| Dark Wedge | ダークウェッジ | Command (input) | コマンド | ←→＋弱 |  |  |  |
|  |  | PSY cost | PSYゲージ消費 | 40％ |  |  |  |
|  |  | Damage | ダメージ | 210×1～2 |  |  |  |
|  |  | Chip damage | 削りダメージ | 105×1～2 |  |  |  |
|  |  | Startup | 発生 | 32F |  |  |  |
|  |  | Recovery | 硬直 | 52F |  |  |  |
|  |  | Projectile speed | 弾速 | 150 |  |  |  |
|  |  | Aim choice (shoot in directions) | 方向撃ち分け | 無し |  |  |  |
|  |  | Turns toward opponent | 方向補正 | 有り |  |  |  |
|  |  | Homing | 誘導能力 | 無し |  |  |  |
| Dark Wedge | ダークウェッジ | Character | キャラ | 超能力技 |  |  |  |
|  |  |  | ウェンディー | ミラージュステップ |  |  |  |
|  |  |  | 玄信 | 符護術 |  |  |  |
|  |  |  | ウォン | 次元の瞬き、運命の選択、虚空の幻影 |  |  |  |
| Mirror's Coffin | ミラーズコフィン | Command (input) | コマンド | ←→＋強 |  |  |  |
|  |  | PSY cost | PSYゲージ消費 | 50％ |  |  |  |
|  |  | Damage | ダメージ | 300 |  |  |  |
|  |  | Chip damage | 削りダメージ | 150 |  |  |  |
|  |  | Startup | 発生 | 38F |  |  |  |
|  |  | Duration | 持続 | 24F |  |  |  |
|  |  | Recovery | 硬直 | 50F |  |  |  |
|  |  | Aim choice (shoot in directions) | 方向撃ち分け | 無し |  |  |  |
|  |  | Turns toward opponent | 方向補正 | 有り |  |  |  |
|  |  | Homing | 誘導能力 | 無し |  |  |  |
| Negative Drain | ネガティブドレイン | Command (input) | コマンド | →→＋弱 |  |  |  |
|  |  | PSY cost | PSYゲージ消費 | 45％ |  |  |  |
|  |  | Damage | ダメージ | 200～240 |  |  |  |
|  |  | Chip damage | 削りダメージ | ノーマルガード不能 |  |  |  |
|  |  | Startup | 発生 | 21F |  |  |  |
|  |  | Duration | 持続 | 1F |  |  |  |
|  |  | Recovery | 硬直 | 30F(空振り時) |  |  |  |
|  |  |  | 132+9+44F (つかみ成功時) |  |  |  |  |
|  |  | Aim choice (shoot in directions) | 方向撃ち分け | 無し |  |  |  |
|  |  | Turns toward opponent | 方向補正 | 無し |  |  |  |
|  |  | Homing | 誘導能力 | 無し |  |  |  |
|  |  | Other notes | その他 | 与えたダメージの3/4のライフを吸収し回復。 相手はレバー＋ボタン連打で被ダメージを軽減可能。 |  |  |  |
| Dagger's Shadow | ダガーズシャドウ | Command (input) | コマンド | ←↓→＋弱 |  |  |  |
|  |  | PSY cost | PSYゲージ消費 | 40％ |  |  |  |
|  |  | Damage | ダメージ | 180×1～11 |  |  |  |
|  |  | Chip damage | 削りダメージ | 90×1～11 |  |  |  |
|  |  | Startup | 発生 | 8＋4～124(溜め可能時間)＋18/19F |  |  |  |
|  |  | Recovery | 硬直 | 43F |  |  |  |
|  |  | Projectile speed | 弾速 | 90～150 |  |  |  |
|  |  | Aim choice (shoot in directions) | 方向撃ち分け | ±23°(3方向) |  |  |  |
|  |  | Turns toward opponent | 方向補正 | 無し |  |  |  |
|  |  | Homing | 誘導能力 | 無し |  |  |  |
|  |  | Other notes | その他 | コマンド入力後に弱押しっぱなしで、 弾数と弾速が増加 |  |  |  |
| Dagger's Shadow | ダガーズシャドウ |  | 溜め時間 | 本数 | 弾速 | 攻撃範囲 |  |
|  |  |  | 4～33F | 3本 | 90 | 22.5° |  |
|  |  |  | 34～63F | 5本 | 105 | 45° |  |
|  |  |  | 64～93F | 7本 | 120 | 67.5° |  |
|  |  |  | 94～123F | 9本 | 135 | 90° |  |
|  |  |  | 124F | 11本 | 150 | 112.5° |  |
| Black Sun | ブラックサン | Command (input) | コマンド | ←↓→＋強 |  |  |  |
|  |  | PSY cost | PSYゲージ消費 | 70％ |  |  |  |
|  |  | Damage | ダメージ | 300～359 |  |  |  |
|  |  | Chip damage | 削りダメージ | 150～179 |  |  |  |
|  |  | Startup | 発生 | 22+12～192(溜め可能時間)+9/10F |  |  |  |
|  |  | Recovery | 硬直 | 50F |  |  |  |
|  |  | Projectile speed | 弾速 | 80～150 |  |  |  |
|  |  | Aim choice (shoot in directions) | 方向撃ち分け | ±90°(5方向) |  |  |  |
|  |  | Turns toward opponent | 方向補正 | 有り |  |  |  |
|  |  | Homing | 誘導能力 | 無し |  |  |  |
|  |  | Other notes | その他 | 相手の超能力技を貫通。（一部例外有り） コマンド入力後に強押しっぱなしで、 ダメージ・弾速・飛距離・攻撃判定が増加 |  |  |  |
| Black Sun | ブラックサン | Character | キャラ | 超能力技 | 備考 |  |  |
|  |  |  | 全キャラ | PSYインパルス | 衝撃波にはかき消される。 技後の硬直中に当てることは可能。 |  |  |
|  |  |  | パティ | リバースノイズ | 超能力技に対する返し技なので、貫通できない。 返し成立後の飛び道具は、互いが貫通する。 |  |  |
|  |  |  | プレリュードキー | 共鳴前は攻撃判定を持たないため、貫通できない。 |  |  |  |
|  |  |  | ウェンディー | ミラージュステップ | 超能力技に対して無敵のため、一方的に抜けられる。 方向補正も利かないため、技が完全に出終わってから発射するか、 方向撃ち分けで直接狙い撃つこと。 |  |  |
|  |  |  | 玄信 | 符護術 | 状況次第だが近～中距離では一方的に潰される、もしくは相討ち。 姿が消えている間は方向補正が利かないため、技が完全に出終わってから発射するか、 方向撃ち分けで直接狙い撃つこと。 |  |  |
|  |  |  | カルロ | バブルマイン | 貫通するが、相殺時の飛沫が起きるため状況次第で不利。 |  |  |
|  |  |  | レジーナ | ハイパーナパーム | 貫通するが、相殺時の爆発が起きるため状況次第で不利。 |  |  |
|  |  |  | フレイムチェイサー | ダッシュ時に発生する炎のみ貫通できる。 |  |  |  |
|  |  |  | エミリオ | プリズムリフレクター | 攻撃判定を持たないため、貫通できない。 |  |  |
|  |  |  | リフレクターダッシュ |  |  |  |  |
|  |  |  | ガデス | メテオハンマー | 互いが貫通する。 |  |  |
|  |  |  | 刹那 | シェイディークラウド | 攻撃判定を持たないため、貫通できない。 |  |  |
|  |  |  | ブラックサン | 互いが貫通する。 |  |  |  |
|  |  |  | ウォン | 次元の瞬き | 技中は完全無敵で、一方的に抜けられる。 方向補正も利かないため、技が完全に出終わってから発射するか、 方向撃ち分けで直接狙い撃つこと。 |  |  |
|  |  |  | 運命の選択 |  |  |  |  |
|  |  |  | 虚空の幻影 |  |  |  |  |
|  |  |  | キース | フリジットシェル | 超能力技に対して無敵のため、一方的にかき消される。 |  |  |
| Shady Cloud | シェイディークラウド | Command (input) | コマンド | ←→→＋弱 |  |  |  |
|  |  | PSY cost | PSYゲージ消費 | 40％ |  |  |  |
|  |  | Damage | ダメージ | 0 |  |  |  |
|  |  | Chip damage | 削りダメージ | 0 |  |  |  |
|  |  | Startup | 発生 | 24F |  |  |  |
|  |  | Recovery | 硬直 | 49F |  |  |  |
|  |  | Projectile speed | 弾速 | 8 |  |  |  |
|  |  | Aim choice (shoot in directions) | 方向撃ち分け | 無し |  |  |  |
|  |  | Turns toward opponent | 方向補正 | 無し |  |  |  |
|  |  | Homing | 誘導能力 | 有り |  |  |  |
|  |  | Other notes | その他 | 中心点が相手の食らい判定に触れると、 PSYゲージを4Fごとに3%吸収。 |  |  |  |
| The Darkness | ザ・ダークネス | Command (input) | コマンド | ←→→＋強 |  |  |  |
|  |  | PSY cost | PSYゲージ消費 | 100％ |  |  |  |
|  |  | Startup | 発生 | 57F |  |  |  |
|  |  | Duration | 持続 | 600F(10秒) |  |  |  |
|  |  | Recovery | 硬直 | 31F |  |  |  |
|  |  | Other notes | その他 | 持続中の性能は以下の通り。 ・同キャラ(刹那)以外はサイコチャージ不可。 ・刹那のダッシュ中、姿が消える(食らい判定は有り)。 |  |  |  |
