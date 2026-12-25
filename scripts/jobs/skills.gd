class_name Skills
extends RefCounted
## The three classes as a table: who they are and what their four skills say at each level. What the skills do is in
## duelist.gd, guardian.gd and shrine_maiden.gd. Level I is the basic skill; each level after it adds what its line says.
## The Novice (novice.gd) is what everybody is before that: he has a line here too, but only two skills.

const KEYS := ["q", "e", "r", "c"]
const MOST := 4
const ROMAN := ["", "I", "II", "III", "IV"]
const ORDER := ["duelist", "guardian", "maiden"]

const JOBS := {
	"novice": {   # not in ORDER: he is only played before he has chosen
		"type": "", "does": "", "name": "Novice", "line": "One plain umbrella, and no idea yet", "rule": "Everybody starts here",
		"col": Color("e8c98a"), "tall": 1.52, "hearts": 5.0, "run": 6.6, "guard_run": 3.6, "radius": 0.44,
		"pre": "n_", "size": 0.98, "left": "", "right": "plain",
		"cut": ["Three blows", "Hold it. The third snaps open and hits everyone in front"],
		"cover": ["Guard", "Your umbrella keeps blows off in front of you"],
		"token": "", "goal": ["combo", 0, ""],
		"e": {"name": "Gust", "col": Color("f0dcae"), "levels": ["Your umbrella snaps open and blows them away", "", "", ""]},
		"c": {"name": "Dash", "col": Color("cfe6f4"), "levels": ["A quick step. Nothing can touch you in it", "", "", ""]},
	},
	"duelist": {
		"type": "DPS", "does": "you bring them down", "name": "Duelist", "line": "Two umbrellas. Quick, close, never still", "rule": "RED on BLUE bursts into a RAINBOW",
		"col": Color("ff6a4a"), "tall": 1.55, "hearts": 5.0, "run": 6.8, "guard_run": 3.4, "radius": 0.45,
		"pre": "", "size": 0.98, "left": "sun", "right": "rain",
		"cut": ["Five cuts", "Hold it. The fifth is RED. In the air: dive, RED too"],
		"cover": ["Guard", "Sun keeps blows off in front of you"],
		"token": "rainbow", "goal": ["rainbow", 10, "10 rainbows"],
		"q": {"name": "Sunshower", "col": Color("ffc23a"), "levels": [
			"The sun falls on everyone round you: RED",
			"It rains first, so everyone bursts into a RAINBOW. Wider",
			"For 6 seconds every cut is RED. Two hearts come back",
			"The sun falls three times"]},
		"e": {"name": "Flying Rain", "col": Color("58b2ff"), "levels": [
			"Throw Rain: it hangs there and cuts, BLUE. E again calls it back",
			"Wider, and it stays longer",
			"It draws everyone in",
			"Three of them fly"]},
		"r": {"name": "Pinwheel", "col": Color("ff6a4a"), "levels": [
			"A whirl that ends in a RED burst",
			"It draws them in, and the burst is wider",
			"The whirl is BLUE: it makes its own RAINBOWS",
			"A second, greater burst follows"]},
		"c": {"name": "Puddle Step", "col": Color("7fd0ff"), "levels": [
			"Two quick dashes. Through a blow, time slows",
			"Whoever you pass through is cut: BLUE",
			"Three dashes in a row",
			"The first cut after a dash is RED"]},
	},
	"guardian": {
		"type": "Tank", "does": "you stand in front of the others", "name": "Guardian", "line": "One great silver dome. Slow, broad, hard to move", "rule": "Blows you block become THUNDER. Your third blow lets it out",
		"col": Color("ffc93a"), "tall": 1.80, "hearts": 7.0, "run": 6.1, "guard_run": 4.0, "radius": 0.52,
		"pre": "g_", "size": 1.18, "left": "", "right": "dome",
		"cut": ["Heavy blows", "Hold it. The third shakes the ground and lets the THUNDER out"],
		"cover": ["Guard", "The dome keeps blows off on every side and stores THUNDER"],
		"token": "thunder", "goal": ["thunder", 10, "10 thunderclaps"],
		"q": {"name": "Thunderhead", "col": Color("ffd43a"), "levels": [
			"Leap, catch the lightning, and bring it down on them",
			"The lightning leaps on to everyone near",
			"They are stunned, and your THUNDER is full",
			"Two more rings of thunder roll out"]},
		"e": {"name": "Low Pressure", "col": Color("a8c4ee"), "levels": [
			"Breathe in: everyone round you is pulled to you",
			"From further away, and they are left dizzy",
			"One THUNDER for each you catch",
			"And out again: they fly up into the air"]},
		"r": {"name": "Shelter", "col": Color("dfe9f7"), "levels": [
			"Plant a great silver umbrella. No blow lands under it",
			"Wider, and it stands longer",
			"It strikes whoever comes near",
			"Hearts come back under it, and it ends in thunder"]},
		"c": {"name": "Ram", "col": Color("ffc93a"), "levels": [
			"Rush behind the open dome and push them along",
			"Further, and they are left dizzy",
			"Twice in a row",
			"Lightning runs in your track"]},
	},
	"maiden": {
		"type": "Healer", "does": "you keep everybody on their feet", "name": "Shrine Maiden", "line": "A lantern staff. From afar, and never alone", "rule": "FRIENDS fight beside you while their light burns",
		"col": Color("6fd07a"), "tall": 1.48, "hearts": 5.0, "run": 6.7, "guard_run": 3.6, "radius": 0.42,
		"pre": "m_", "size": 1.0, "left": "", "right": "lantern",
		"cut": ["Lights", "Hold it. They find their way. The fourth flowers, and mends you"],
		"cover": ["Guard", "The staff opens and keeps blows off. A POP mends half a heart"],
		"token": "friend", "goal": ["friend", 8, "8 friends made"],
		"q": {"name": "Sunrise", "col": Color("ffc94a"), "levels": [
			"A great flower of light burns them and gives you two hearts",
			"More flowers open further out",
			"Your friends grow into giants",
			"Whoever falls to it changes sides"]},
		"e": {"name": "Warm Rain", "col": Color("8fdcff"), "levels": [
			"A small cloud rains on you: it mends you and hurts them",
			"Wider, and they grow slow in it",
			"The cloud comes along with you",
			"It ends in a burst of flowers"]},
		"r": {"name": "Come Along", "col": Color("7fe08a"), "levels": [
			"A tired spirit changes sides. If none is tired, a sprout comes up",
			"Two friends, and their light burns longer",
			"Their blows mend you",
			"Three friends. One will take a blow meant for you"]},
		"c": {"name": "Drift", "col": Color("ffb0ba"), "levels": [
			"Float away, out of everyone's reach",
			"Twice in a row",
			"Those you leave behind fall asleep",
			"It mends half a heart"]},
	},
}


static func fresh() -> Dictionary:
	return {"begun": false, "storm": 1, "taught": false, "best": {}, "levels": {"q": 1, "e": 1, "r": 1, "c": 1}, "glyphs": [], "glyph": "", "tale": Tale.fresh()}
