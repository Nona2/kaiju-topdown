# Crimson Skull (Regina Belfrond) Frame Data

## Read Me

Kaiju Top-Down: Crimson Skull frame data (copied from Regina Belfrond, Psychic Force 2012)
Psychic Force 2012 character: Regina Belfrond. Their specials are not added yet: this card still has the move list below.
The "PF2012 Regina Belfrond" tab has the original arcade move data from the Japanese wiki pf.swiki.jp, for comparing with ours.
Move list: the original kaiju list (claw, Gravity Bullet, weak shot, Exploder, beam from back, forward).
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

## Crimson Skull - Regina Belfrond

| Move | Input | Who has it | Startup * | Active | Recovery | Total | Damage | Damage type | Attack level | Gauge cost | Knockdown | Hitstop (on hit) | Hitstop (blocked) | Notes | Code name | Your notes |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| PHYSICAL |  |  |  |  |  |  |  |  |  |  |  |  |  |  |  |  |
| Jab | Physical | Everyone | 6 | 5 | 12 | 23 | 6 | bashing | 1 | 0 | No | 6 | 3 | String starter. | jab |  |
| Homing dash slam | Dash (no direction), held, into them | Everyone | 0 | 4 | 14 | 18 | 6 | bashing | 1 | 0 | No | 6 | 3 | Comes out when the homing dash reaches them without being cancelled (after its 10-frame standing startup). Starts a string like a jab (Physical = bite, Ranged = strong). | jab |  |
| Bite (string 2nd hit) | Physical, Physical | Everyone | 4 | 3 | 9 | 16 | 5 | bashing | 1 | 0 | No | 5 | 3 |  | bite |  |
| Rake (string 3rd hit) | Physical x3 | Everyone | 5 | 5 | 16 | 26 | 6 | bashing | 1 | 0 | No | 6 | 3 |  | rake |  |
| Tail swipe (side) | Physical + sideways | Everyone | 8 | 5 | 14 | 27 | 8 | bashing | 2 | 0 | No | 16 | 3 | Swings to the side you push. | swipe |  |
| Tail swipe (behind) | Physical + away | Everyone | 8 | 5 | 14 | 27 | 8 | bashing | 2 | 0 | No | 16 | 3 |  | swipe_back |  |
| Overhead claw | Physical + toward | Colour variants | 14 | 4 | 16 | 34 | 10 | bashing | 2 | 0 | No | 16 | 3 | Hop-forward punch; to rework. | claw |  |
| Strong attack (1st hit) | Ranged up close | Everyone | 8 | 3 | 3 | 14 | 7 | bashing | 2 | 0 | No | 14 | 3 | Goes into the 2nd hit; can cancel into specials. | strong |  |
| Strong attack (2nd hit) | (follows on) | Everyone | 4 | 4 | 22 | 30 | 8 | bashing | 2 | 0 | No | 16 | 3 |  | strong_b |  |
| Strong finish | Physical, Ranged, Ranged | Everyone | 8 | 7 | 22 | 37 | 12 | bashing | 3 | 0 | Yes | 24 | 3 | Only from a string started with Physical. | strong_finish |  |
| Barrier Break | Toward + Ranged up close | Everyone | 16 | 7 | 47 | 70 | 20 | lethal | 2 | 50 | Yes | 16 | 3 | Breaks a barrier guard; the normal guard blocks it. | barrier_break |  |
| THROWS |  |  |  |  |  |  |  |  |  |  |  |  |  |  |  |  |
| Grab | Guard + Physical | Everyone | 11 | 1 | 15 | 27 |  | 1 | 1 | 0 | Goes straight into the pummel (or the unit throw on military). | - | - | Goes straight into the pummel (or the unit throw on military). | grab |  |
| Pummel | (automatic after Grab / Tackle) | Everyone | 15 | 25 | 28 | 68 | 4 | bashing | 1 | 0 | No | 0 (throws have none) | - | 4 damage a hit, 3 hits, on pummel frames 15, 27, 39. Physical + direction = toss; Special = SPD slam; neither by 67 = let go. | pummel |  |
| Toss | Physical + direction (in a pummel) | Everyone | 0 | 0 | 0 | 0 | 18 wall / 8 land | lethal | 1 | 0 | Yes | 0 (throws have none) | - | They fly about 100 px. Thrower is free at once. | grab_throw |  |
| SPD (special grab) | Circle + Physical | Everyone | 4 | 4 | 20 | 28 | 28 | aggravated | 4 | 40 | Yes | 0 (throws have none) | - | Grab: 4 startup, 4 active. Slam lands 88 frames after the grab connects; free right after. | spd |  |
| Tackle | Special during a straight dash | Everyone | 0 | 14 | 20 | 34 | 1 / 8 frames grind + 8 fling | aggr. + lethal | 1 | 0 | Yes | 0 (throws have none) | - | Skips its 12-frame wind-up (so 0 startup out of a dash). Hold Dash to carry; release = pummel. | tackle |  |
| Unit throw | Grab / Tackle a military unit | Everyone | 12 | 0 | 0 | 12 | 10 | lethal | 1 | 0 | Yes | 8 | - | Held 12 frames, then thrown the moment a direction is held (2 s max). | unit_throw |  |
| RANGED |  |  |  |  |  |  |  |  |  |  |  |  |  |  |  |  |
| Gravity Bullet | Ranged at range | Colour variants | 27 | 8 | 27 | 62 | 18 | lethal | 3 | 30 | No | 24 | 0 | Ranged again stops it (half damage when placed). | bullet |  |
| Pressure Dust (weak shot) | Ranged at range, no gauge | Colour variants | 12 | 4 | 34 | 50 | 10 | bashing | 1 | 0 | No | 8 | 0 | Very slow. | weak_shot |  |
| Kaiju Beam | Special (B) during the fire charge (M&S) / back, forward + Ranged | Everyone | 28 | 70 | 24 | 122 | 2 per 6 frames (~24) | lethal | 3 | 50 | Last tick | 6 (first hit only) | 0 | Level 3 on its first hit, 0 after (so only the first hit has hitstop). Stops at what it hits; stick swings it round (not for its first 10 frames out): very slowly: about 5 degrees over its normal length. While it fires with Ranged held it drains 0.5 gauge a frame from its first frame out, then 1 health every 4 frames (never below 1), and keeps going past its 70 frames; let go and the drain stops (it ends at its normal length, or at once if past it). Burns through projectiles up to level 3. Out of the fire charge it always fires: gauge it is short of the 50 comes out of health instead (1 lethal per 2 gauge, never below 1 health). | beam |  |
| SPECIALS |  |  |  |  |  |  |  |  |  |  |  |  |  |  |  |  |
| Exploder | Special (no direction) | Colour variants | 24 | 28 | 18 | 70 | 3 each, last 6 | lethal | 2 | 40 | Last one | 6 each, last 12 | 0 | 24-frame breath in (hold Special for more fireballs); 7 fireballs, one every 4 frames. Guard while breathing in cancels it into a block (nothing fired; what it drained stays spent). | exploder |  |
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

## PF2012 Regina Belfrond

Regina Belfrond: original Psychic Force 2012 move data
Source: the Japanese strategy wiki, https://pf.swiki.jp/index.php?%E3%83%AC%E3%82%B8%E3%83%BC%E3%83%8A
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
| Light attack | 弱攻撃 | Damage | ダメージ | 40 |  |  |  |
| Light attack | 弱攻撃 | Startup | 発生 | 16F |  |  |  |
|  |  | Duration | 持続 | 3F |  |  |  |
|  |  | Recovery | 硬直 | 4+11(C)+13F |  |  |  |
| Dash light attack | ダッシュ弱攻撃 | Damage | ダメージ | 40 |  |  |  |
| Dash light attack | ダッシュ弱攻撃 | Startup | 発生 | 11F |  |  |  |
|  |  | Duration | 持続 | 3F |  |  |  |
|  |  | Recovery | 硬直 | 4+12(C)+14F |  |  |  |
| Strong attack | 強攻撃 | Damage | ダメージ | 60+60 |  |  |  |
| Strong attack | 強攻撃 | Startup | 発生 | 19+12F |  |  |  |
|  |  | Duration | 持続 | 2+2F |  |  |  |
|  |  | Recovery | 硬直 | 28F |  |  |  |
| Dash strong attack | ダッシュ強攻撃 | Damage | ダメージ | 60+60 |  |  |  |
| Dash strong attack | ダッシュ強攻撃 | Startup | 発生 | 14+12F |  |  |  |
|  |  | Duration | 持続 | 2+2F |  |  |  |
|  |  | Recovery | 硬直 | 39F |  |  |  |
| Light shot: Heat Rouge | 弱ショット 【技名：ヒートルージュ】 | Damage | ダメージ | 100 |  |  |  |
| Light shot: Heat Rouge | 弱ショット 【技名：ヒートルージュ】 | Startup | 発生 | 18F |  |  |  |
|  |  | Recovery | 硬直 | 24F |  |  |  |
|  |  | Projectile speed | 弾速 | 58 |  |  |  |
| Light shot: Heat Rouge | 弱ショット 【技名：ヒートルージュ】 | Homing | 誘導能力 | あり |  |  |  |
|  |  | Aim (direction) | 方向指定 | ±45°/ 3方向 |  |  |  |
| Catch: Vestal Heaven | つかみ技 【技名：ヴェスタルヘヴン】 | Damage | ダメージ | 180 |  |  |  |
| Catch: Vestal Heaven | つかみ技 【技名：ヴェスタルヘヴン】 | Startup | 発生 | 12F |  |  |  |
|  |  | Duration | 持続 | 1F |  |  |  |
|  |  | Recovery | 硬直 | 78+2(攻撃)+42F |  |  |  |
|  |  | Recovery on whiff | 空振り硬直 | 19F |  |  |  |
| Barrier Break | バリアブレイク | PSY cost | 消費PSY | 50％ |  |  |  |
|  |  | Damage | ダメージ | 180 |  |  |  |
| Barrier Break | バリアブレイク | Startup | 発生 | 18F |  |  |  |
|  |  | Duration | 持続 | 8F |  |  |  |
|  |  | Recovery | 硬直 | 43F |  |  |  |
| PSY Impulse (light) | PSYインパルス・弱 | Damage | ダメージ | 120 |  |  |  |
| PSY Impulse (light) | PSYインパルス・弱 | Startup | 発生 | 14F |  |  |  |
|  |  | Duration | 持続 | 10F |  |  |  |
|  |  | Recovery | 硬直 | 12F |  |  |  |
| PSY Impulse (strong) | PSYインパルス・強 | Damage | ダメージ | 120 |  |  |  |
| PSY Impulse (strong) | PSYインパルス・強 | Startup | 発生 | 22F |  |  |  |
|  |  | Duration | 持続 | 5F |  |  |  |
|  |  | Recovery | 硬直 | 31F |  |  |  |
| String: L, L, L | 弱・弱・弱 | Damage | ダメージ | 40+30+70(110) |  |  |  |
| String: L, L, L | 弱・弱・弱 | Hits | 段数 | 発生 | 持続 | 硬直 |  |
|  |  | 2nd hit | 2発目 | 20F | 3F | 10(C)+18F |  |
|  |  | 3rd hit | 3発目 | 14F | 2F | 39F |  |
| String: L, S | 弱・強 | Damage | ダメージ | 40+90(130) |  |  |  |
| String: L, S | 弱・強 | Hits | 段数 | 発生 | 持続 | 硬直 |  |
|  |  | 2nd hit | 2発目 | 20F | 2F | 8+10(CS)+23F |  |
| String: L, L, S | 弱・弱・強 | Damage | ダメージ | 40+30+40+40(150) |  |  |  |
| String: L, L, S | 弱・弱・強 | Hits | 段数 | 発生 | 持続 | 硬直 |  |
|  |  | 2nd hit | 2発目 | 20F | 3F | 10(C)+18F |  |
|  |  | 3rd hit | 3発目 | 15+11F | 5+4F | 12+32(CS)F |  |
| Blaze Shot | ブレイズショット | Command (input) | コマンド | 強 or →→強 |  |  |  |
|  |  | PSY cost | 消費PSY | 30％ |  |  |  |
|  |  | Damage | ダメージ | 200（分裂時：60×5） |  |  |  |
| Blaze Shot | ブレイズショット | Startup | 発生 | 24F |  |  |  |
|  |  | Recovery | 硬直 | 8+37(追加受付)F / 分裂時：+46F |  |  |  |
|  |  | Projectile speed | 弾速 | 72 |  |  |  |
| Blaze Shot | ブレイズショット | Duration | 持続時間 | - |  |  |  |
|  |  | Homing | 誘導能力 | なし |  |  |  |
|  |  | Aim (direction) | 方向指定 | ±35°/ 3方向 |  |  |  |
| Spark Rain | スパークレイン | Command (input) | コマンド | ←→弱 |  |  |  |
|  |  | PSY cost | 消費PSY | 40％ |  |  |  |
|  |  | Damage | ダメージ | 200×1～6 |  |  |  |
| Spark Rain | スパークレイン | Startup | 発生 | 26+6+6+6+6+6F |  |  |  |
|  |  | Recovery | 硬直 | 43F |  |  |  |
|  |  | Projectile speed | 弾速 | 57.6 |  |  |  |
| Spark Rain | スパークレイン | Duration | 持続時間 | - |  |  |  |
|  |  | Homing | 誘導能力 | なし |  |  |  |
|  |  | Aim (direction) | 方向指定 | ±41°/ 3方向 |  |  |  |
| Flare Blast | フレアブラスト | Command (input) | コマンド | ←→強 |  |  |  |
|  |  | PSY cost | 消費PSY | 40％ |  |  |  |
|  |  | Damage | ダメージ | 280 |  |  |  |
| Flare Blast | フレアブラスト | Startup | 発生 | 14F |  |  |  |
|  |  | Recovery | 硬直 | 58F |  |  |  |
|  |  | Projectile speed | 弾速 | - |  |  |  |
| Flare Blast | フレアブラスト | Duration | 持続時間 | 7F |  |  |  |
|  |  | Homing | 誘導能力 | なし |  |  |  |
|  |  | Aim (direction) | 方向指定 | 不可 |  |  |  |
| Burst Whip | バーストウィップ | Command (input) | コマンド | ←↓→弱 |  |  |  |
|  |  | PSY cost | 消費PSY | 40％ |  |  |  |
|  |  | Damage | ダメージ | 1hit 160 |  |  |  |
| Burst Whip | バーストウィップ | Startup | 発生 | 20F(発射・軌道修正の入力受付開始) +2+2+2+2+2+2+2+2F(火花発生・軌道修正の入力受付) +15F(軌道修正の入力受付終了〜引き戻し) +8+4+4+4+4+4+4F(起爆) |  |  |  |
|  |  | Recovery | 硬直 | 17F(引き戻し開始からの硬直時間) |  |  |  |
|  |  | Projectile speed | 弾速 | - |  |  |  |
| Burst Whip | バーストウィップ | Duration | 持続時間 | 34 |  |  |  |
|  |  | Homing | 誘導能力 | なし |  |  |  |
|  |  | Aim (direction) | 方向指定 | ±32°/ 3方向 |  |  |  |
| Hyper Napalm | ハイパーナパーム | Command (input) | コマンド | ←↓→強 発射後さらに 強で点火 |  |  |  |
|  |  | PSY cost | 消費PSY | 40％ |  |  |  |
|  |  | Damage | ダメージ | 直撃：280　相殺：340　点火：220 |  |  |  |
| Hyper Napalm | ハイパーナパーム | Startup | 発生 | 40F |  |  |  |
|  |  | Recovery | 硬直 | 直撃・相殺：83F / 点火：58F |  |  |  |
|  |  | Projectile speed | 弾速 | 60 |  |  |  |
| Hyper Napalm | ハイパーナパーム | Duration | 持続時間 | - |  |  |  |
|  |  | Homing | 誘導能力 | なし |  |  |  |
|  |  | Aim (direction) | 方向指定 | ±40°/ 3方向 |  |  |  |
| Flame Chaser | フレイムチェイサー | Command (input) | コマンド | ←→→弱 |  |  |  |
|  |  | PSY cost | 消費PSY | 50％ |  |  |  |
|  |  | Damage | ダメージ | 1hit 160 |  |  |  |
| Flame Chaser | フレイムチェイサー | Startup | 発生 | 62F |  |  |  |
|  |  | Recovery | 硬直 | 0F |  |  |  |
|  |  | Projectile speed | 弾速 | - |  |  |  |
| Flame Chaser | フレイムチェイサー | Duration | 持続時間 | 420F(7秒) |  |  |  |
|  |  | Homing | 誘導能力 | なし |  |  |  |
|  |  | Aim (direction) | 方向指定 | 不可 |  |  |  |
|  |  | Other notes | その他 | 各種ダッシュの拘束解除後に炎が発生 炎の攻撃持続時間は20F |  |  |  |
| Atomic Burner | アトミックバーナー | Command (input) | コマンド | ←→→強 |  |  |  |
|  |  | PSY cost | 消費PSY | 80％ |  |  |  |
|  |  | Damage | ダメージ | 375 |  |  |  |
| Atomic Burner | アトミックバーナー | Startup | 発生 | 33+2+2+2+2+2F |  |  |  |
|  |  | Recovery | 硬直 | 48F |  |  |  |
|  |  | Projectile speed | 弾速 | ？ |  |  |  |
| Atomic Burner | アトミックバーナー | Duration | 持続時間 | -F |  |  |  |
|  |  | Homing | 誘導能力 | なし |  |  |  |
|  |  | Aim (direction) | 方向指定 | 不可 |  |  |  |
