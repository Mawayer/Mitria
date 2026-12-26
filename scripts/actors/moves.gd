class_name Moves
## Every move, made by hand for what they carry: key poses in time, and smooth curves through them.
## A key gives what matters only: where each fist is and where its umbrella points, as angles, so a blade always
## travels on an arc. az: 0 ahead, 90 to his left, -90 to his right, 180 behind him. el: up is plus.
##   body  [t, turn, tilt, bank,  hips x y z,  hips yaw pitch roll,  chest yaw pitch roll]
##   R, L  [t, fist az el, how far, blade az el, how open]
##   both  [t, hold, gap]  the left hand joins the right one on its shaft, so far above it
##   feet  [side, from, to, x, z, yaw, heel, lift]  a step, in his own space (ahead is -z)
##   trail [side, from, to, inner, outer, colour]   what the edge paints
## These are the Duelist's; g_ and m_ (scripts/jobs/) are the Guardian's and the Shrine Maiden's.

static var R := _all()
const ALONE := [[0, 0, 0]]
const TWINS := {
	# ---- ways to stand
	"ready": {
		"body": [[0, 0, 0, 0, 0.01, -0.045, 0.0, -14, 4, 0, -20, 6, 0]],
		"R": [[0, -62, -52, 0.30, -128, -12, 0.0]],
		"L": [[0, 12, -38, 0.27, 28, 2, 0.0]],
		"stance": [["R", 0.12, 0.11, -28, 14], ["L", -0.11, -0.12, 6, 0]],
	},
	"carry": {   # running: both trail behind him like a tail
		"body": [[0, 0, 0, 0, 0, 0, 0, 0, 10, 0, 0, 16, 0]],
		"R": [[0, -118, -40, 0.31, -158, 4, 0.10]],
		"L": [[0, 118, -40, 0.31, 158, 4, 0.10]],
	},
	"air": {
		"body": [[0, 0, 0, 0, 0, 0, 0, 0, 6, 0, 0, 10, 0]],
		"R": [[0, -92, -12, 0.32, -128, -14, 0.16]],
		"L": [[0, 92, -12, 0.32, 128, -14, 0.16]],
		"stance": [["R", 0.08, -0.05, 0, 30, 0.14], ["L", -0.08, 0.10, 0, 55, 0.08]],
	},
	"dash": {   # a roll: he makes himself round, the blades lie along his back (Hero turns him over)
		"body": [[0, 0, 0, 0, 0, -0.05, 0, 0, 34, 0, 0, 58, 0]],
		"R": [[0, -52, -34, 0.25, -164, 26, 0.0]],
		"L": [[0, 52, -34, 0.25, 164, 26, 0.0]],
		"stance": [["R", 0.09, -0.06, 0, 30, 0.10], ["L", -0.09, 0.02, 0, 40, 0.08]],
	},
	"glide": {
		"body": [[0, 0, 0, 0, 0, 0, 0, 0, 6, 0, -8, 8, 0]],
		"R": [[0, -85, -40, 0.31, -140, -20, 0.0]],
		"L": [[0, -30, 80, 0.33, 0, 80, 1.0]],
		"stance": [["R", 0.07, 0.08, 0, 50, 0.10], ["L", -0.07, 0.17, 0, 65, 0.15]],
	},
	"parasol": {
		"body": [[0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 4, 0, 0]],
		"R": [[0, -75, -62, 0.32, -85, -72, 0.0]],
		"L": [[0, 5, -28, 0.22, 168, 58, 1.0]],
	},
	"blades": {   # his card: Rain points at the ground, Sun lies on his shoulder
		"body": [[0, 0, 0, 0, 0, -0.03, 0, -10, 0, 0, 8, 0, 0]],
		"R": [[0, -58, -46, 0.32, -64, -34, 0.0]],
		"L": [[0, 26, -20, 0.24, 118, 52, 0.0]],
	},
	"stand": {   # both down at his sides
		"body": [[0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 2, 0, 0]],
		"R": [[0, -75, -62, 0.32, -85, -72, 0.0]],
		"L": [[0, 75, -62, 0.32, 85, -72, 0.0]],
	},
	# ---- the five cuts
	"cut1": {   # Rain draws a rising line, low right to high left
		"len": 0.46, "free": 0.31, "hit": 0.135,
		"body": [
			[0.000, 0, 0, 0, 0.03, -0.07, 0.04, -26, 8, 4, -46, 12, 6],
			[0.075, 0, 0, 0, 0.04, -0.09, 0.05, -34, 10, 5, -66, 14, 8],
			[0.135, 0, 4, 0, 0.00, -0.06, -0.03, 4, 8, 0, 2, 8, 0],
			[0.200, 0, 5, 0, -0.03, -0.03, -0.06, 30, 4, -4, 52, 2, -8],
			[0.460, 0, 2, 0, -0.02, -0.05, -0.03, 24, 4, -3, 44, 4, -6]],
		"R": [
			[0.000, -105, -45, 0.30, -150, -18, 0.0],
			[0.075, -122, -42, 0.32, -172, -14, 0.0],
			[0.112, -62, -34, 0.33, -98, -10, 0.05],
			[0.140, 2, -4, 0.335, -8, 14, 0.08],
			[0.170, 48, 22, 0.33, 74, 38, 0.05],
			[0.215, 72, 36, 0.31, 116, 52, 0.0],
			[0.460, 66, 28, 0.29, 124, 54, 0.0]],
		"L": [
			[0.000, 20, -20, 0.26, 34, 20, 0.0],
			[0.085, 10, -14, 0.28, 24, 28, 0.0],
			[0.200, 104, -14, 0.31, 140, 18, 0.0],
			[0.460, 122, 14, 0.31, 164, 40, 0.0]],
		"feet": [["R", 0.03, 0.15, 0.10, -0.20, -6, 0, 0.05], ["L", 0.07, 0.19, -0.12, 0.17, 32, 32, 0.02]],
		"trail": [["R", 0.088, 0.200, 0.30, 1.38, "silver"]],
	},
	"cut2": {   # Sun answers, falling from high left to low right
		"len": 0.46, "free": 0.31, "hit": 0.130,
		"body": [
			[0.000, 0, 0, 0, -0.03, -0.05, 0.02, 28, 4, -4, 56, 4, -6],
			[0.065, 0, -2, 0, -0.04, -0.04, 0.04, 34, 2, -5, 70, 0, -10],
			[0.130, 0, 4, 0, 0.00, -0.07, -0.03, -2, 10, 0, 0, 14, 2],
			[0.200, 0, 7, 0, 0.03, -0.11, -0.06, -30, 14, 5, -52, 22, 10],
			[0.460, 0, 4, 0, 0.02, -0.09, -0.03, -24, 10, 4, -46, 16, 8]],
		"L": [
			[0.000, 120, 26, 0.31, 158, 46, 0.0],
			[0.065, 128, 38, 0.32, 178, 40, 0.0],
			[0.104, 62, 30, 0.33, 98, 34, 0.05],
			[0.132, 0, 4, 0.335, 10, 12, 0.08],
			[0.162, -46, -26, 0.33, -72, -14, 0.05],
			[0.210, -74, -40, 0.31, -122, -22, 0.0],
			[0.460, -68, -42, 0.29, -128, -16, 0.0]],
		"R": [
			[0.000, 66, 34, 0.30, 116, 56, 0.0],
			[0.070, 40, 52, 0.31, 60, 74, 0.0],
			[0.140, -44, 40, 0.32, -76, 60, 0.0],
			[0.220, -104, 14, 0.32, -142, 30, 0.0],
			[0.460, -108, 6, 0.31, -148, 22, 0.0]],
		"feet": [["L", 0.02, 0.14, -0.10, -0.21, 6, 0, 0.05], ["R", 0.07, 0.19, 0.12, 0.17, -32, 32, 0.02]],
		"trail": [["L", 0.080, 0.196, 0.30, 1.38, "gold"]],
	},
	"cut3": {   # a whirl: both blades cut all round
		"len": 0.60, "free": 0.45, "hit": 0.150, "again": 0.290, "whirls": true,
		"body": [
			[0.000, 0, 0, 0, 0.02, -0.08, 0.02, -26, 10, 4, -50, 16, 6],
			[0.075, -34, 4, 6, 0.02, -0.12, 0.02, -26, 12, 4, -52, 16, 4],
			[0.150, 50, 10, 4, 0.0, -0.02, 0, 0, 4, 0, -6, 4, 0],
			[0.260, 220, 10, -3, 0.0, 0.05, 0, 0, 0, 0, 4, 0, 0],
			[0.360, 338, 6, -2, 0.0, 0.0, 0, 4, 4, 0, 10, 4, 0],
			[0.440, 374, 2, 0, 0.0, -0.09, 0, 10, 8, 0, 18, 10, 0],
			[0.600, 360, 0, 0, 0.0, -0.08, 0, 6, 8, 0, 10, 10, 0]],
		"R": [
			[0.000, -100, -10, 0.31, -140, 8, 0.0],
			[0.075, -112, -14, 0.31, -150, 2, 0.05],
			[0.150, -86, -2, 0.335, -104, 0, 0.30],
			[0.340, -86, 2, 0.335, -102, 4, 0.34],
			[0.440, -96, -18, 0.31, -128, 6, 0.0],
			[0.600, -106, -34, 0.29, -146, 6, 0.0]],
		"L": [
			[0.000, -60, -36, 0.28, -118, -14, 0.0],
			[0.075, -40, -26, 0.28, -84, -4, 0.05],
			[0.150, 80, -2, 0.33, 62, 0, 0.30],
			[0.340, 86, 2, 0.335, 72, 4, 0.34],
			[0.440, 96, -18, 0.31, 112, 6, 0.0],
			[0.600, 106, -34, 0.29, 146, 6, 0.0]],
		"feet": [["R", 0.05, 0.16, 0.06, 0.02, -10, 34, 0.02], ["L", 0.05, 0.16, -0.06, -0.02, 10, 34, 0.05]],
		"trail": [["R", 0.095, 0.400, 0.36, 1.30, "silver"], ["L", 0.110, 0.400, 0.36, 1.30, "gold"]],
	},
	"cut4": {   # both tips go in together, and he rips them apart
		"len": 0.58, "free": 0.42, "hit": 0.150, "again": 0.215,
		"body": [
			[0.000, 0, 0, 0, 0.0, -0.09, 0.03, 8, 8, 0, 14, 8, 0],
			[0.085, 0, -6, 0, 0.0, -0.10, 0.08, 0, 2, 0, 0, -8, 0],
			[0.145, 0, 12, 0, 0.0, -0.10, -0.08, 0, 14, 0, 0, 24, 0],
			[0.220, 0, 13, 0, 0.0, -0.11, -0.10, 0, 15, 0, 0, 24, 0],
			[0.300, 0, 7, 0, 0.0, -0.10, -0.06, 0, 12, 0, 0, 16, 0],
			[0.580, 0, 2, 0, 0.0, -0.08, 0.0, 0, 8, 0, 0, 8, 0]],
		"R": [
			[0.000, -112, -36, 0.29, -60, 10, 0.0],
			[0.085, -140, -30, 0.25, -6, 8, 0.0],
			[0.140, -4, -6, 0.335, 1, 4, 0.0],
			[0.188, -4, -4, 0.335, 2, 5, 0.0],
			[0.232, -58, 2, 0.335, -62, 14, 0.0],
			[0.285, -98, 6, 0.33, -122, 22, 0.0],
			[0.400, -104, 2, 0.32, -134, 28, 0.0],
			[0.580, -96, -10, 0.31, -120, 40, 0.0]],
		"L": [
			[0.000, 112, -36, 0.29, 60, 10, 0.0],
			[0.085, 140, -30, 0.25, 6, 8, 0.0],
			[0.140, 4, -6, 0.335, -1, 4, 0.0],
			[0.188, 4, -4, 0.335, -2, 5, 0.0],
			[0.232, 58, 2, 0.335, 62, 14, 0.0],
			[0.285, 98, 6, 0.33, 122, 22, 0.0],
			[0.400, 104, 2, 0.32, 134, 28, 0.0],
			[0.580, 96, -10, 0.31, 120, 40, 0.0]],
		"feet": [["R", 0.04, 0.15, 0.10, -0.22, -4, 0, 0.06], ["L", 0.08, 0.19, -0.11, 0.18, 24, 40, 0.02]],
		"trail": [["R", 0.192, 0.300, 0.34, 1.34, "silver"], ["L", 0.192, 0.300, 0.34, 1.34, "gold"]],
	},
	"cut5": {   # up, both over his shoulders, and down across each other
		"len": 0.88, "free": 0.62, "hit": 0.285,
		"body": [
			[0.000, 0, 0, 0, 0.0, -0.12, 0.02, 0, 10, 0, 0, 12, 0],
			[0.080, 0, 2, 0, 0.0, -0.15, 0.03, 0, 12, 0, 0, 10, 0],
			[0.190, 0, -8, 0, 0.0, 0.20, 0.0, 0, -8, 0, 0, -18, 0],
			[0.225, 0, -5, 0, 0.0, 0.17, -0.02, 0, -2, 0, 0, -10, 0],
			[0.300, 0, 14, 0, 0.0, -0.14, -0.06, 0, 18, 0, 0, 34, 0],
			[0.440, 0, 14, 0, 0.0, -0.17, -0.06, 0, 18, 0, 0, 34, 0],
			[0.880, 0, 2, 0, 0.0, -0.08, 0.0, -6, 8, 0, -10, 8, 0]],
		"R": [
			[0.000, -96, -10, 0.31, -128, 30, 0.0],
			[0.100, -100, 20, 0.32, -140, 46, 0.0],
			[0.205, -104, 56, 0.33, -158, 44, 0.0],
			[0.250, -62, 42, 0.335, -100, 46, 0.05],
			[0.284, -10, 8, 0.335, -16, 20, 0.05],
			[0.316, 38, -28, 0.33, 62, -14, 0.0],
			[0.370, 58, -42, 0.31, 104, -24, 0.0],
			[0.540, 48, -46, 0.30, 100, -20, 0.0],
			[0.880, -50, -48, 0.30, -110, -10, 0.0]],
		"L": [
			[0.000, 96, -10, 0.31, 128, 30, 0.0],
			[0.100, 100, 20, 0.32, 140, 46, 0.0],
			[0.190, 104, 56, 0.33, 158, 44, 0.0],
			[0.232, 62, 42, 0.335, 100, 46, 0.05],
			[0.266, 10, 8, 0.335, 16, 20, 0.05],
			[0.298, -36, -26, 0.33, -60, -14, 0.0],
			[0.352, -56, -40, 0.31, -102, -20, 0.0],
			[0.520, -46, -44, 0.30, -98, -16, 0.0],
			[0.880, 12, -38, 0.27, 28, 4, 0.0]],
		"feet": [["R", 0.09, 0.27, 0.13, 0.10, -20, 10, 0.20], ["L", 0.09, 0.28, -0.13, -0.16, 12, 0, 0.20]],
		"trail": [["L", 0.214, 0.302, 0.34, 1.44, "sun"], ["R", 0.232, 0.320, 0.34, 1.44, "sun"]],
	},
	# ---- the arts
	"mark": {   # right button: the blades cross before his face, and both points say who
		"len": 0.40, "free": 0.18, "hit": 0.110,
		"body": [
			[0.000, 0, 0, 0, 0.0, -0.05, 0.02, -8, 4, 0, -12, 6, 0],
			[0.055, 0, -3, 0, 0.0, -0.07, 0.03, 0, 2, 0, 0, -6, 0],
			[0.110, 0, 5, 0, 0.0, -0.08, -0.04, 0, 8, 0, 0, 14, 0],
			[0.220, 0, 5, 0, 0.0, -0.08, -0.04, 0, 8, 0, 0, 12, 0],
			[0.400, 0, 0, 0, 0.01, -0.05, 0.0, -14, 4, 0, -20, 6, 0]],
		"R": [
			[0.000, -50, -40, 0.29, -90, 10, 0.0],
			[0.055, 22, 6, 0.27, 46, 62, 0.0],
			[0.110, -16, 2, 0.33, 14, 14, 0.0],
			[0.220, -18, 0, 0.33, 12, 12, 0.0],
			[0.400, -62, -50, 0.30, -126, -10, 0.0]],
		"L": [
			[0.000, 34, -34, 0.28, 50, 14, 0.0],
			[0.055, -22, 6, 0.28, -46, 62, 0.0],
			[0.110, 16, 2, 0.33, -14, 14, 0.0],
			[0.220, 18, 0, 0.33, -12, 12, 0.0],
			[0.400, 12, -38, 0.27, 28, 2, 0.0]],
		"feet": [["R", 0.02, 0.11, 0.11, -0.16, -4, 0, 0.04], ["L", 0.05, 0.14, -0.11, 0.14, 24, 24, 0.02]],
		"trail": [["R", 0.050, 0.125, 0.40, 1.20, "silver"], ["L", 0.050, 0.125, 0.40, 1.20, "gold"]],
	},
	"step": {   # E: he folds up and is gone; behind his man he unfolds, and both blades cross in his back
		"len": 0.62, "free": 0.36, "hit": 0.175,
		"body": [
			[0.000, 0, 10, 0, 0.0, -0.17, -0.02, 0, 22, 0, 0, 38, 0],
			[0.060, 0, -4, 0, 0.0, -0.10, 0.04, 0, 0, 0, 0, -12, 0],
			[0.130, 0, -5, 0, 0.0, -0.06, 0.03, 0, -4, 0, 0, -18, 0],
			[0.195, 0, 13, 0, 0.0, -0.13, -0.08, 0, 16, 0, 0, 30, 0],
			[0.330, 0, 12, 0, 0.0, -0.14, -0.08, 0, 16, 0, 0, 28, 0],
			[0.620, 0, 1, 0, 0.0, -0.06, 0.0, -10, 6, 0, -16, 8, 0]],
		"R": [
			[0.000, 20, -20, 0.24, 120, 10, 0.0],
			[0.070, -96, 44, 0.33, -148, 44, 0.0],
			[0.130, -88, 48, 0.335, -134, 48, 0.0],
			[0.160, -44, 26, 0.335, -62, 36, 0.0],
			[0.182, 4, 0, 0.335, 10, 8, 0.0],
			[0.206, 44, -26, 0.33, 74, -16, 0.0],
			[0.260, 64, -40, 0.31, 114, -26, 0.0],
			[0.400, 52, -44, 0.30, 104, -20, 0.0],
			[0.620, -56, -50, 0.30, -120, -10, 0.0]],
		"L": [
			[0.000, -20, -20, 0.24, -120, 10, 0.0],
			[0.070, 96, 44, 0.33, 148, 44, 0.0],
			[0.122, 88, 48, 0.335, 134, 48, 0.0],
			[0.150, 44, 26, 0.335, 62, 36, 0.0],
			[0.172, -4, 0, 0.335, -10, 8, 0.0],
			[0.196, -44, -26, 0.33, -74, -16, 0.0],
			[0.250, -60, -40, 0.31, -108, -24, 0.0],
			[0.400, -46, -42, 0.30, -98, -18, 0.0],
			[0.620, 12, -38, 0.27, 28, 2, 0.0]],
		"feet": [["R", 0.06, 0.17, 0.13, -0.18, -8, 0, 0.08], ["L", 0.06, 0.18, -0.12, 0.17, 20, 34, 0.04]],
		"trail": [["L", 0.128, 0.232, 0.28, 1.34, "dew"], ["R", 0.138, 0.242, 0.28, 1.34, "rain"]],
	},
	"spin": {   # R: both arms out, he is a top; the last turn throws the water off
		"len": 1.66, "free": 1.48, "whirls": true,
		"body": [
			[0.00, 0, 0, 0, 0, -0.10, 0, 0, 8, 0, 0, 10, 0],
			[0.10, -36, 2, 0, 0, -0.14, 0, -10, 10, 0, -26, 14, 0],
			[0.36, 210, 9, 5, 0, 0.02, 0, 0, 2, 0, 6, 2, 0],
			[0.75, 730, 8, -6, 0, 0.05, 0, 0, 0, 0, 6, 0, 0],
			[1.12, 1240, 9, 5, 0, 0.02, 0, 0, 2, 0, 6, 2, 0],
			[1.34, 1440, 0, 0, 0, -0.13, 0, 0, 6, 0, 0, 2, 0],
			[1.66, 1440, 0, 0, 0, -0.08, 0, 0, 6, 0, 0, 6, 0]],
		"R": [
			[0.00, -100, -20, 0.30, -130, 10, 0.0],
			[0.10, -110, -24, 0.29, -140, 10, 0.1],
			[0.30, -88, 6, 0.335, -94, 12, 1.0],
			[1.18, -88, 6, 0.335, -94, 12, 1.0],
			[1.27, -40, -20, 0.30, -30, 20, 0.35],
			[1.36, -72, 26, 0.335, -62, 34, 1.3],
			[1.66, -80, 0, 0.32, -84, 22, 0.9]],
		"L": [
			[0.00, 60, -30, 0.29, 100, 0, 0.0],
			[0.10, 40, -24, 0.28, 60, 0, 0.1],
			[0.30, 88, 6, 0.335, 82, 12, 1.0],
			[1.18, 88, 6, 0.335, 82, 12, 1.0],
			[1.27, 40, -20, 0.30, 30, 20, 0.35],
			[1.36, 72, 26, 0.335, 62, 34, 1.3],
			[1.66, 80, 0, 0.32, 84, 22, 0.9]],
		"feet": [["R", 0.04, 0.16, 0.06, 0.02, -8, 36, 0.02], ["L", 0.04, 0.16, -0.07, 0.04, 8, 60, 0.12], ["R", 1.20, 1.34, 0.15, 0.03, -22, 0, 0.0], ["L", 1.20, 1.34, -0.15, -0.03, 22, 0, 0.0]],
		"trail": [["R", 0.26, 1.20, 0.35, 1.30, "rain"], ["L", 0.26, 1.20, 0.35, 1.30, "dew"]],
	},
	"plunge": {   # from the air: both tips together, a drill
		"len": 3.0,
		"body": [
			[0.00, 0, 0, 0, 0, 0.02, 0, 0, 10, 0, 0, 4, 0],
			[0.09, 0, 10, 0, 0, 0.0, 0, 0, 26, 0, 0, 30, 0]],
		"R": [
			[0.00, -30, 40, 0.32, -20, 60, 0.0],
			[0.09, 26, -42, 0.32, 6, -66, 0.0]],
		"L": [
			[0.00, 30, 40, 0.32, 20, 60, 0.0],
			[0.09, -26, -42, 0.32, -6, -66, 0.0]],
		"stance": [["R", 0.07, 0.10, 0, 60, 0.20], ["L", -0.07, 0.20, 0, 75, 0.13]],
	},
	"land": {   # both points in the ground before him
		"len": 0.52, "free": 0.24,
		"body": [
			[0.00, 0, 6, 0, 0, -0.20, -0.02, 0, 24, 0, 0, 42, 0],
			[0.16, 0, 5, 0, 0, -0.19, -0.02, 0, 22, 0, 0, 38, 0],
			[0.52, 0, 0, 0, 0.01, -0.06, 0.0, -14, 6, 0, -20, 8, 0]],
		"R": [
			[0.00, 4, -50, 0.33, 34, -30, 0.0],
			[0.16, 0, -50, 0.33, 40, -26, 0.0],
			[0.52, -60, -50, 0.30, -120, -10, 0.0]],
		"L": [
			[0.00, -4, -50, 0.33, -34, -30, 0.0],
			[0.16, 0, -50, 0.33, -40, -26, 0.0],
			[0.52, 14, -38, 0.28, 30, 2, 0.0]],
		"feet": [["R", 0.0, 0.06, 0.13, 0.14, -24, 38, 0.0], ["L", 0.0, 0.06, -0.12, -0.13, 8, 0, 0.0]],
	},
}

static var _tracks := {}


static func _all() -> Dictionary:
	var out := TWINS.duplicate()
	out["flurry"] = flurry(10)
	out["flurry2"] = flurry(14)
	out["flurry4"] = flurry(14, true)
	out.merge(GuardianMoves.ALL)
	out.merge(MaidenMoves.ALL)
	for id: String in ["m_1", "m_2", "m_3", "m_4"]:
		out[id] = _slower(out[id], MaidenMoves.CALM)
	out.merge(NoviceMoves.all())
	return out


## The Duelist's Downpour, `n` cuts long: the hands take turns, each comes back the way it went, no two at one height.
## Then both blades are drawn back behind him and swept through everything in front, at the fourth level `twice`.
static func flurry(n: int, twice := false) -> Dictionary:
	const FIRST := 0.16
	var hit := FIRST + n * Duelist.EVERY + 0.25
	var body := [[0.0, 0, 0, 0, 0, -0.08, 0.02, -10, 8, 0, -16, 12, 0], [0.09, 0, -3, 0, 0, -0.12, 0.05, -14, 4, 0, -30, 0, 4]]
	var hands := [[[0.0, -96, -30, 0.29, -130, 0, 0.0]], [[0.0, 60, -30, 0.28, 90, 0, 0.0]]]
	var trail := []
	var feet := []
	var high := [34.0, -8.0, 14.0, -26.0, 44.0, 2.0, -18.0, 26.0]
	for i in n:
		var t := FIRST + i * Duelist.EVERY
		var hand := i % 2                                    # 0 Rain, 1 Sun
		var way := (1.0 if (i / 2) % 2 == 0 else -1.0) * (1.0 if hand == 0 else -1.0)  # from his right to his left, or back
		var e0: float = high[i % 8]
		var e1: float = -high[(i + 3) % 8] * 0.8
		var keys: Array = hands[hand]
		keys.append([t - 0.046, -way * 98.0, e0, 0.32, -way * 138.0, e0 * 1.1 + 6.0, 0.0])
		keys.append([t, 0.0, (e0 + e1) * 0.5, 0.335, way * 4.0, (e0 + e1) * 0.5 + 6.0, 0.0])
		keys.append([t + 0.046, way * 84.0, e1, 0.32, way * 128.0, e1 * 1.1 + 6.0, 0.0])
		trail.append(["R" if hand == 0 else "L", t - 0.044, t + 0.040, 0.30, 1.42, "rain" if hand == 0 else "dew"])
		body.append([t, 0, 7, 0, 0.012 * way, -0.10 + 0.02 * (i % 3), -0.05, way * 12.0, 10, 0, way * 26.0, 14.0 - 4.0 * (i % 2), -way * 5.0])
		if i % 3 == 2:
			feet.append(["R" if i % 2 else "L", t - 0.05, t + 0.05, 0.12 if i % 2 else -0.12, -0.17 if i % 2 else 0.10, 0, 12, 0.03])
	var back := hit - 0.13
	body.append_array([
		[back, 0, -9, 0, 0, -0.15, 0.09, 0, -4, 0, 0, -26, 0],
		[hit - 0.035, 0, -4, 0, 0, -0.12, 0.05, 0, 0, 0, 0, -16, 0],
		[hit + 0.045, 0, 17, 0, 0, -0.17, -0.12, 0, 20, 0, 0, 36, 0],
		[hit + 0.17, 0, 14, 0, 0, -0.17, -0.11, 0, 18, 0, 0, 30, 0],
		[hit + 0.27] + ([0, -2, 0, 0, -0.06, -0.02, 0, 0, 0, 0, -12, 0] if twice else [0, 12, 0, 0, -0.16, -0.10, 0, 17, 0, 0, 27, 0]),
		[hit + 0.52, 0, 0, 0, 0.01, -0.06, 0.0, -12, 5, 0, -18, 7, 0]])
	for hand in 2:
		var s := -1.0 if hand == 0 else 1.0  # Rain comes from his right, Sun from his left
		var late := 0.010 if hand == 0 else 0.0
		(hands[hand] as Array).append_array([
			[back, s * 118.0, 30, 0.33, s * 168.0, 34, 0.0],
			[hit - 0.045 + late, s * 92.0, 28, 0.335, s * 128.0, 34, 0.0],
			[hit + late, s * 8.0, 4, 0.335, s * 14.0, 12, 0.0],
			[hit + 0.040 + late, s * -62.0, -22, 0.33, s * -98.0, -12, 0.0],
			[hit + 0.13, s * -76.0, -32, 0.31, s * -122.0, -18, 0.0],
			[hit + 0.19, s * -66.0, -34, 0.32, s * -108.0, -26, 0.0]])
		if twice:
			(hands[hand] as Array).append_array([
				[hit + 0.24 + late, s * 0.0, 8, 0.335, s * -4.0, 24, 0.0],
				[hit + 0.29 + late, s * 74.0, 40, 0.33, s * 96.0, 52, 0.0]])
			trail.append(["R" if hand == 0 else "L", hit + 0.195 + late, hit + 0.300 + late, 0.30, 1.50, "sun" if hand == 0 else "warm"])
		else:  # they stay where they ended, crossed
			(hands[hand] as Array).append([hit + 0.31, s * -64.0, -34, 0.32, s * -106.0, -26, 0.0])
		(hands[hand] as Array).append_array([
			[hit + 0.52, s * (62.0 if hand == 0 else 14.0), -46, 0.29, s * (126.0 if hand == 0 else 30.0), -8, 0.0]])
		trail.append(["R" if hand == 0 else "L", hit - 0.065 + late, hit + 0.075 + late, 0.26, 1.72, "sun" if hand == 0 else "warm"])
	feet.append_array([["R", back - 0.04, back + 0.08, 0.16, 0.16, -30, 24, 0.02], ["L", hit - 0.07, hit + 0.03, -0.12, -0.24, 4, 0, 0.09]])
	return {"len": hit + 0.52, "free": hit + (0.20 if n < 12 else 0.32), "hit": hit, "first": FIRST, "body": body, "R": hands[0], "L": hands[1], "feet": feet, "trail": trail}


## The same move, `k` times as long.
static func _slower(m: Dictionary, k: float) -> Dictionary:
	var out := m.duplicate(true)
	for what: String in ["len", "free", "hit", "again"]:
		if out.has(what):
			out[what] *= k
	for what: String in ["body", "R", "L", "both"]:
		for key: Array in out.get(what, []):
			key[0] *= k
	for what: String in ["feet", "trail"]:
		for key: Array in out.get(what, []):
			key[1] *= k
			key[2] *= k
	return out


## Whose weapon paints: how high its paper ends, and how large he carries it.
static func _reach(id: String, right: bool) -> float:
	for job: String in Skills.JOBS:
		var a: Dictionary = Skills.JOBS[job]
		if a.pre != "" and id.begins_with(a.pre):
			return (float(Umbrella.KINDS[a.right].top) + 0.42) * float(a.size)
	return float(Umbrella.KINDS["rain" if right else "sun"].top) + 0.56  # a little past the point


## The pose of a move at a moment, into `out`.
static func pose(id: String, t: float, out: PackedFloat32Array) -> PackedFloat32Array:
	if not _tracks.has(id):
		_tracks[id] = _prepare(R[id])
	var k: Dictionary = _tracks[id]
	out.resize(Puppet.SIZE)
	var b := _at(k.body, t)
	for i in 12:
		out[i] = b[i]
	# he looks where he fights, whatever the chest does
	out[Puppet.NYAW] = b[9] * 0.28
	out[Puppet.NPITCH] = b[10] * 0.35 - 2.0
	out[Puppet.NROLL] = b[11] * 0.30
	for side in 2:
		var h := _at(k.L if side else k.R, t)
		var o := Puppet.LX if side else Puppet.RX
		var fist := Puppet.way(h[0], h[1]) * h[2]
		var blade := Puppet.way(h[3], h[4])
		out[o] = fist.x
		out[o + 1] = fist.y
		out[o + 2] = fist.z
		out[o + 3] = blade.x
		out[o + 4] = blade.y
		out[o + 5] = blade.z
		out[o + 6] = h[5]
	var both := _at(k.both, t)
	out[Puppet.HOLD] = both[0]
	out[Puppet.GAP] = both[1]
	return out


static func _prepare(m: Dictionary) -> Dictionary:
	var k := {}
	for id: String in ["body", "R", "L"]:
		k[id] = _curve(m[id])
	k["both"] = _curve(m.get("both", ALONE))
	return k


## Smooth through every key and never past one: a key that is a turning point is where the move comes to rest.
static func _curve(keys: Array) -> Dictionary:
	var n := keys.size()
	var w: int = keys[0].size() - 1
	var times := PackedFloat32Array()
	var v := PackedFloat32Array()
	var m := PackedFloat32Array()
	for key: Array in keys:
		times.append(key[0])
		for c in w:
			v.append(key[c + 1])
	m.resize(n * w)
	for i in range(1, n - 1):
		var h0 := times[i] - times[i - 1]
		var h1 := times[i + 1] - times[i]
		for c in w:
			var d0 := (v[i * w + c] - v[(i - 1) * w + c]) / h0
			var d1 := (v[(i + 1) * w + c] - v[i * w + c]) / h1
			if d0 * d1 > 0.0:
				var a := 2.0 * h1 + h0
				var b := h1 + 2.0 * h0
				m[i * w + c] = (a + b) / (a / d0 + b / d1)
	return {"t": times, "v": v, "m": m, "w": w}


static func _at(k: Dictionary, t: float) -> PackedFloat32Array:
	var times: PackedFloat32Array = k.t
	var v: PackedFloat32Array = k.v
	var w: int = k.w
	var n := times.size()
	if n == 1 or t <= times[0]:
		return v.slice(0, w)
	if t >= times[n - 1]:
		return v.slice((n - 1) * w)
	var i := 0
	while t > times[i + 1]:
		i += 1
	var h := times[i + 1] - times[i]
	var x := (t - times[i]) / h
	var x2 := x * x
	var x3 := x2 * x
	var a := 2.0 * x3 - 3.0 * x2 + 1.0
	var b := (x3 - 2.0 * x2 + x) * h
	var c := 1.0 - a
	var d := (x3 - x2) * h
	var m: PackedFloat32Array = k.m
	var out := PackedFloat32Array()
	out.resize(w)
	var o := i * w
	for j in w:
		out[j] = v[o + j] * a + m[o + j] * b + v[o + w + j] * c + m[o + w + j] * d
	return out


# ---------------------------------------------------------------- what the edge paints
static var _painted := {}


## The path of each cut as a sheet of light: along it the time (UV.x), across it from the grip to past the tip (UV.y).
static func paint(id: String, puppet: Puppet) -> Array:
	if _painted.has(id):
		return _painted[id]
	var out := []
	var p := pose(id, 0.0, PackedFloat32Array())
	for tr: Array in R[id].get("trail", []):
		var from: float = tr[1]
		var to: float = tr[2]
		var turns := absf(_at(_tracks[id].body, to)[0] - _at(_tracks[id].body, from)[0])
		var n := clampi(ceili(turns / 5.0), 40, 300)  # a turning body needs more, or the ring gets corners
		var rows := 8
		var v := PackedVector3Array()
		var nn := PackedVector3Array()
		var uv := PackedVector2Array()
		var uv2 := PackedVector2Array()
		var idx := PackedInt32Array()
		var arc := 0.0
		var o := 0 if tr[0] == "R" else 2
		var whole_ := _reach(id, tr[0] == "R")
		var at: Array[Vector3] = []
		var way_: Array[Vector3] = []
		var whole := 0.0
		for i in n + 1:
			pose(id, lerpf(from, to, float(i) / n), p)
			var b := puppet.blades(p)
			at.append(b[o])
			way_.append(b[o + 1])
			if i > 0:
				whole += way_[i - 1].angle_to(way_[i])
		# Paper is a slice of a dome: it lies along the steel, and past the tip it curls over (the shader does it, and
		# bends it further where the eye would see only its edge). TANGENT is the way it curls, UV2.y how much.
		var face := []
		var sum := Vector3.ZERO
		for i in n + 1:
			var c := way_[maxi(i - 2, 0)].cross(way_[mini(i + 2, n)])
			face.append(c.normalized() if c.length() > 0.0005 else (face[-1] if i > 0 else Vector3.ZERO))
			sum += face[-1]
		var curl := (-1.0 if sum.dot(Vector3(0, 0.8, 0.6)) > 0.0 else 1.0) * smoothstep(0.5, 1.2, whole)
		if not id.contains("_"):  # steel cuts flat, paper curls
			curl *= 0.25
		var tt := PackedFloat32Array()
		for i in n + 1:
			var k := float(i) / n
			if i > 0:
				arc += way_[i - 1].angle_to(way_[i])
			for r in rows + 1:
				var y := float(r) / rows
				var s: float = whole_ * lerpf(tr[3], tr[4], y)
				var over: float = clampf((s - whole_ * 0.51) / (whole_ * tr[4] - whole_ * 0.51), 0.0, 1.0)
				v.append(at[i] + way_[i] * s)
				tt.append_array([face[i].x, face[i].y, face[i].z, 1.0])
				nn.append(way_[i])
				uv.append(Vector2(k, y))
				uv2.append(Vector2(arc, curl * pow(over, 1.6)))
		for i in n:
			for r in rows:
				var q := i * (rows + 1) + r
				idx.append_array([q, q + 1, q + rows + 1, q + 1, q + rows + 2, q + rows + 1])
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = v
		arr[Mesh.ARRAY_NORMAL] = nn
		arr[Mesh.ARRAY_TANGENT] = tt
		arr[Mesh.ARRAY_TEX_UV] = uv
		arr[Mesh.ARRAY_TEX_UV2] = uv2
		arr[Mesh.ARRAY_INDEX] = idx
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		if not id.contains("_"):
			mesh.set_meta("steel", true)
		out.append([mesh, from, to, tr[5], tr[0]])
	_painted[id] = out
	return out
