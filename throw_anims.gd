class_name ThrowAnims
## Keyframed close-up throws (head-and-hands characters), drawn by cinematic.gd's
## _draw_keyframed. Each move is a list of poses on its frames; the cutaway eases between them.
## Animations only for now: none is on a button; the cutaway viewer plays them (they run as chain
## slams, spd_slam kind "m_<key>", landing on their last frame).
##
## A pose: [frame, his head x, y, tilt, facing (1 right / -1 left),
##          victim x, y, turn, how they are, his hands]
##   victim "s": standing / held, at x, y, turned by turn (0 upright, PI upside down, -PI/2 lying
##        with their head toward him, PI/2 head away);
##   "l": knocked down on their back at x (X'd-out eyes); "f": face down at x.
##   hands: "rest" (fists at his sides), "grip" (round them), "hold" (palms up under them), "raise"
##        (both fists up over his head), "club" (both fists down on them), "upper" (a fist / knee up
##        into them), "lariat" (an arm out across their neck), "elbow" (a quick elbow / fist to the
##        head), "wrap" (both round their head), "choke" (both at their neck), "choke1" (one hand
##        under their neck), "pin" (palms down on them), "slam" (both hands into the ground with them).
## hits: [frame, "h" (a blow: a small flash) or "g" (into the ground: flash, shake, dust)].
##
## Screen spots used: his head at rest (420, 300); them standing (640, 330); the ground is y 470.
## (The cutaway draws them KEYFRAME_SPREAD times further from x 420 sideways than written here.)

const MOVES := {
	"knee_strike": {"name": "KNEE STRIKE", "len": 40, "hits": [[20, "h"]], "keys": [
		[0, 420, 300, 0.0, 1, 640, 330, 0.0, "s", "rest"],
		[14, 470, 300, 0.1, 1, 640, 330, 0.0, "s", "rest"],
		[20, 500, 295, 0.15, 1, 650, 318, -0.45, "s", "upper"],
		[40, 470, 300, 0.0, 1, 690, 340, -0.3, "s", "rest"]]},
	"club_to_neck": {"name": "CLUB TO NECK", "len": 48, "hits": [[26, "h"]], "keys": [
		[0, 420, 300, 0.0, 1, 600, 330, 0.0, "s", "rest"],
		[16, 430, 290, -0.1, 1, 600, 330, -0.15, "s", "raise"],
		[26, 450, 305, 0.2, 1, 605, 350, -0.6, "s", "club"],
		[48, 440, 300, 0.0, 1, 620, 395, -0.75, "s", "rest"]]},
	"scoop_slam": {"name": "SCOOP SLAM", "len": 50, "hits": [[40, "g"]], "keys": [
		[0, 420, 300, 0.0, 1, 620, 330, 0.0, "s", "grip"],
		[14, 420, 295, -0.05, 1, 540, 250, -1.57, "s", "hold"],
		[26, 425, 290, 0.0, 1, 545, 210, -3.14, "s", "hold"],
		[40, 440, 310, 0.15, 1, 630, 425, -4.71, "s", "slam"],
		[41, 440, 310, 0.1, 1, 640, 0, 0.0, "l", "pin"],
		[50, 430, 300, 0.0, 1, 640, 0, 0.0, "l", "rest"]]},
	"rib_breaker": {"name": "RIB BREAKER", "len": 62, "hits": [[40, "h"]], "keys": [
		[0, 420, 300, 0.0, 1, 620, 330, 0.0, "s", "grip"],
		[18, 420, 290, 0.0, 1, 470, 200, -1.57, "s", "hold"],
		[40, 420, 345, 0.1, 1, 450, 300, -1.57, "s", "hold"],
		[52, 420, 330, 0.0, 1, 560, 420, -1.2, "s", "rest"],
		[53, 420, 320, 0.0, 1, 580, 0, 0.0, "l", "rest"],
		[62, 420, 300, 0.0, 1, 580, 0, 0.0, "l", "rest"]]},
	"headlock_takedown": {"name": "HEADLOCK TAKEDOWN", "len": 56, "hits": [[40, "g"]], "keys": [
		[0, 420, 300, 0.0, 1, 600, 330, 0.0, "s", "rest"],
		[12, 470, 300, 0.1, 1, 580, 330, -0.2, "s", "wrap"],
		[28, 480, 320, 0.3, 1, 570, 350, -0.6, "s", "wrap"],
		[40, 470, 400, 0.6, 1, 560, 420, -1.4, "s", "wrap"],
		[41, 470, 400, 0.6, 1, 560, 0, 0.0, "f", "pin"],
		[56, 460, 380, 0.4, 1, 560, 0, 0.0, "f", "pin"]]},
	"suplex": {"name": "SUPLEX", "len": 70, "hits": [[58, "g"]], "keys": [
		[0, 420, 300, 0.0, 1, 620, 330, 0.0, "s", "grip"],
		[22, 420, 300, 0.0, 1, 430, 130, 3.14, "s", "grip"],
		[40, 420, 300, 0.0, 1, 432, 128, 3.14, "s", "grip"],
		[58, 370, 345, -0.7, 1, 200, 420, 4.7, "s", "grip"],
		[59, 370, 345, -0.7, 1, 190, 0, 0.0, "l", "rest"],
		[70, 410, 305, -0.1, 1, 190, 0, 0.0, "l", "rest"]]},
	"shoulder_breaker": {"name": "SHOULDER BREAKER", "len": 62, "hits": [[42, "h"]], "keys": [
		[0, 420, 300, 0.0, 1, 620, 330, 0.0, "s", "grip"],
		[20, 420, 295, 0.0, 1, 440, 150, 1.57, "s", "hold"],
		[42, 420, 345, 0.1, 1, 455, 270, 2.0, "s", "hold"],
		[54, 420, 330, 0.0, 1, 590, 420, 1.4, "s", "rest"],
		[55, 420, 320, 0.0, 1, 600, 0, 0.0, "l", "rest"],
		[62, 420, 300, 0.0, 1, 600, 0, 0.0, "l", "rest"]]},
	"falling_powerslam": {"name": "FALLING POWERSLAM", "len": 56, "hits": [[44, "g"]], "keys": [
		[0, 420, 300, 0.0, 1, 620, 330, 0.0, "s", "grip"],
		[14, 420, 300, 0.0, 1, 540, 240, -1.57, "s", "hold"],
		[30, 480, 295, 0.1, 1, 600, 235, -1.57, "s", "hold"],
		[44, 560, 380, 0.5, 1, 660, 420, -1.57, "s", "pin"],
		[45, 560, 380, 0.5, 1, 660, 0, 0.0, "l", "pin"],
		[56, 555, 370, 0.4, 1, 660, 0, 0.0, "l", "pin"]]},
	"reverse_suplex": {"name": "REVERSE SUPLEX", "len": 66, "hits": [[56, "g"]], "keys": [
		[0, 420, 300, 0.0, 1, 610, 330, 0.0, "s", "grip"],
		[22, 420, 300, 0.0, 1, 430, 130, 3.14, "s", "grip"],
		[38, 420, 300, 0.0, 1, 432, 128, 3.14, "s", "grip"],
		[56, 470, 340, 0.6, 1, 640, 420, 1.57, "s", "slam"],
		[57, 470, 340, 0.5, 1, 650, 0, 0.0, "f", "rest"],
		[66, 430, 305, 0.1, 1, 650, 0, 0.0, "f", "rest"]]},
	"body_press_drop": {"name": "BODY PRESS DROP", "len": 64, "hits": [[50, "g"]], "keys": [
		[0, 420, 300, 0.0, 1, 620, 330, 0.0, "s", "grip"],
		[22, 420, 300, 0.0, 1, 440, 150, -1.57, "s", "hold"],
		[36, 420, 305, 0.0, 1, 440, 140, -1.57, "s", "hold"],
		[50, 430, 300, 0.1, 1, 600, 430, -1.57, "s", "rest"],
		[51, 430, 300, 0.1, 1, 610, 0, 0.0, "f", "rest"],
		[64, 420, 300, 0.0, 1, 610, 0, 0.0, "f", "rest"]]},
	"powerslam": {"name": "POWERSLAM", "len": 58, "hits": [[46, "g"]], "keys": [
		[0, 420, 300, 0.0, 1, 620, 330, 0.0, "s", "grip"],
		[14, 420, 300, 0.0, 1, 540, 240, -1.57, "s", "hold"],
		[24, 420, 290, 0.0, 0, 420, 220, -1.57, "s", "hold"],
		[34, 420, 285, 0.0, -1, 300, 240, -1.57, "s", "hold"],
		[46, 320, 380, -0.4, -1, 280, 420, -1.57, "s", "pin"],
		[47, 320, 380, -0.4, -1, 280, 0, 0.0, "l", "pin"],
		[58, 325, 370, -0.3, -1, 280, 0, 0.0, "l", "pin"]]},
	"two_handed_choke_lift": {"name": "TWO HANDED CHOKE LIFT", "len": 76, "hits": [[66, "g"]], "keys": [
		[0, 420, 300, 0.0, 1, 600, 330, 0.0, "s", "rest"],
		[12, 440, 300, 0.0, 1, 590, 320, 0.0, "s", "choke"],
		[30, 440, 295, -0.1, 1, 580, 190, 0.1, "s", "choke"],
		[50, 440, 295, -0.1, 1, 584, 186, -0.1, "s", "choke"],
		[66, 440, 300, 0.0, 1, 600, 420, -1.2, "s", "rest"],
		[67, 440, 300, 0.0, 1, 610, 0, 0.0, "l", "rest"],
		[76, 430, 300, 0.0, 1, 610, 0, 0.0, "l", "rest"]]},
	"standing_clothesline": {"name": "STANDING CLOTHESLINE", "len": 44, "hits": [[16, "h"], [36, "g"]], "keys": [
		[0, 420, 300, 0.0, 1, 600, 330, 0.0, "s", "rest"],
		[16, 450, 300, 0.1, 1, 600, 320, 0.4, "s", "lariat"],
		[28, 440, 300, 0.0, 1, 660, 300, 2.2, "s", "rest"],
		[36, 430, 300, 0.0, 1, 690, 420, 1.57, "s", "rest"],
		[37, 430, 300, 0.0, 1, 700, 0, 0.0, "l", "rest"],
		[44, 420, 300, 0.0, 1, 700, 0, 0.0, "l", "rest"]]},
	"chokeslam_from_hell": {"name": "CHOKESLAM FROM HELL", "len": 80, "hits": [[66, "g"]], "keys": [
		[0, 420, 300, 0.0, 1, 600, 330, 0.0, "s", "rest"],
		[12, 440, 300, 0.0, 1, 590, 320, 0.0, "s", "choke1"],
		[34, 430, 290, -0.15, 1, 560, 110, 0.15, "s", "choke1"],
		[52, 430, 290, -0.15, 1, 562, 105, -0.1, "s", "choke1"],
		[66, 460, 330, 0.3, 1, 620, 425, -1.57, "s", "slam"],
		[67, 460, 330, 0.3, 1, 630, 0, 0.0, "l", "pin"],
		[80, 440, 305, 0.1, 1, 630, 0, 0.0, "l", "rest"]]},
	"snap_powerbomb": {"name": "SNAP POWERBOMB", "len": 56, "hits": [[44, "g"]], "keys": [
		[0, 420, 300, 0.0, 1, 610, 330, 0.0, "s", "grip"],
		[16, 420, 300, 0.0, 1, 440, 150, 2.8, "s", "hold"],
		[30, 420, 295, 0.0, 1, 445, 140, 2.9, "s", "hold"],
		[44, 450, 330, 0.2, 1, 610, 425, 4.71, "s", "slam"],
		[45, 450, 330, 0.2, 1, 620, 0, 0.0, "l", "pin"],
		[56, 430, 305, 0.0, 1, 620, 0, 0.0, "l", "rest"]]},
	"tombstone_piledriver": {"name": "TOMBSTONE PILEDRIVER", "len": 68, "hits": [[50, "g"]], "keys": [
		[0, 420, 300, 0.0, 1, 610, 330, 0.0, "s", "grip"],
		[20, 420, 300, 0.0, 1, 560, 250, 3.14, "s", "grip"],
		[36, 420, 300, 0.0, 1, 561, 248, 3.14, "s", "grip"],
		[50, 420, 360, 0.0, 1, 560, 400, 3.14, "s", "grip"],
		[58, 420, 345, 0.0, 1, 600, 420, 3.6, "s", "rest"],
		[59, 420, 340, 0.0, 1, 610, 0, 0.0, "l", "rest"],
		[68, 420, 300, 0.0, 1, 610, 0, 0.0, "l", "rest"]]},
	"sideslam": {"name": "SIDESLAM", "len": 52, "hits": [[38, "g"]], "keys": [
		[0, 420, 300, 0.0, 1, 610, 330, 0.0, "s", "grip"],
		[16, 420, 295, 0.0, 1, 540, 230, -1.2, "s", "hold"],
		[38, 440, 360, 0.2, 1, 560, 425, -1.57, "s", "slam"],
		[39, 440, 360, 0.2, 1, 570, 0, 0.0, "l", "pin"],
		[52, 430, 310, 0.0, 1, 570, 0, 0.0, "l", "rest"]]},
	"shin_breaker": {"name": "SHIN BREAKER", "len": 54, "hits": [[34, "h"]], "keys": [
		[0, 420, 300, 0.0, 1, 610, 330, 0.0, "s", "grip"],
		[18, 420, 295, 0.0, 1, 520, 240, 0.0, "s", "hold"],
		[34, 420, 345, 0.1, 1, 520, 300, 0.1, "s", "hold"],
		[46, 420, 310, 0.0, 1, 660, 330, 0.25, "s", "rest"],
		[54, 420, 300, 0.0, 1, 680, 335, 0.2, "s", "rest"]]},
	"sleeper_hold": {"name": "SLEEPER HOLD", "len": 92, "hits": [[80, "g"]], "keys": [
		[0, 420, 300, 0.0, 1, 600, 330, 0.0, "s", "rest"],
		[14, 560, 290, 0.0, 1, 620, 330, 0.0, "s", "wrap"],
		[40, 565, 300, 0.05, 1, 622, 345, -0.15, "s", "wrap"],
		[64, 570, 320, 0.1, 1, 625, 380, -0.45, "s", "wrap"],
		[80, 570, 330, 0.1, 1, 640, 425, -1.4, "s", "rest"],
		[81, 570, 330, 0.1, 1, 650, 0, 0.0, "f", "rest"],
		[92, 560, 310, 0.0, 1, 650, 0, 0.0, "f", "rest"]]},
	"big_clothesline": {"name": "BIG CLOTHESLINE", "len": 50, "hits": [[22, "h"], [42, "g"]], "keys": [
		[0, 280, 300, 0.2, 1, 640, 330, 0.0, "s", "rest"],
		[22, 560, 300, 0.25, 1, 640, 320, 0.6, "s", "lariat"],
		[32, 560, 300, 0.1, 1, 700, 270, 3.4, "s", "rest"],
		[42, 550, 300, 0.0, 1, 740, 420, 4.71, "s", "rest"],
		[43, 550, 300, 0.0, 1, 750, 0, 0.0, "l", "rest"],
		[50, 540, 300, 0.0, 1, 750, 0, 0.0, "l", "rest"]]},
	"counter_elbow_strike": {"name": "COUNTER ELBOW STRIKE", "len": 44, "hits": [[20, "h"], [40, "g"]], "keys": [
		[0, 420, 300, 0.0, 1, 680, 330, 0.0, "s", "rest"],
		[14, 420, 300, -0.1, 1, 570, 325, -0.35, "s", "rest"],
		[20, 440, 300, 0.25, 1, 565, 325, -0.2, "s", "elbow"],
		[32, 430, 300, 0.0, 1, 660, 360, 0.7, "s", "rest"],
		[40, 425, 300, 0.0, 1, 700, 420, 1.4, "s", "rest"],
		[41, 425, 300, 0.0, 1, 710, 0, 0.0, "l", "rest"],
		[44, 420, 300, 0.0, 1, 710, 0, 0.0, "l", "rest"]]},
	"counter_russian_leg_sweep": {"name": "COUNTER RUSSIAN LEG SWEEP", "len": 58, "hits": [[42, "g"]], "keys": [
		[0, 420, 300, 0.0, 1, 680, 330, 0.0, "s", "rest"],
		[14, 420, 300, -0.1, 1, 570, 325, -0.35, "s", "rest"],
		[22, 520, 300, 0.0, 0, 560, 330, -0.1, "s", "wrap"],
		[30, 600, 300, -0.2, -1, 560, 330, 0.3, "s", "wrap"],
		[42, 640, 390, -0.7, -1, 560, 420, 1.4, "s", "wrap"],
		[43, 640, 390, -0.7, -1, 560, 0, 0.0, "l", "rest"],
		[58, 620, 330, -0.2, -1, 560, 0, 0.0, "l", "rest"]]},
}


## How long a keyframed move runs (its last frame), or 0 if kind isn't one.
static func length(kind: String) -> int:
	var key := kind.trim_prefix("m_")
	return int(MOVES[key]["len"]) if MOVES.has(key) else 0
