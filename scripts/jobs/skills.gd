class_name Skills
extends RefCounted
## The three classes as a table: who they are and what their skills say at each level. What the skills do is in
## duelist.gd, guardian.gd and shrine_maiden.gd. Level I is the basic skill; each level after it adds what its line says.
## The Novice (novice.gd) is what everybody is before that: he has a line here too, but only two skills.
##
## The slots: shift is how everybody gets out of the way, rmb the right mouse button (a guard for who can block, a skill
## for the others: "cover" or "rmb"), then e, r, c and q. The Duelist has no c. "rmb" has no levels: it is a basic tool.

const KEYS := ["q", "e", "r", "c", "shift"]   ## what a doll can raise, when his class has it: grows()
const MOST := 4
const ROMAN := ["", "I", "II", "III", "IV"]
const ORDER := ["duelist", "guardian", "maiden"]
const SAYS := {"shift": "Shift", "rmb": "Right button", "e": "E", "r": "R", "c": "C", "q": "Q"}

const JOBS := {
	"novice": {   # not in ORDER: he is only played before he has chosen
		"type": "", "does": "", "name": "Novice", "line": "One plain umbrella, and no idea yet", "rule": "Everybody starts here",
		"col": Color("e8c98a"), "tall": 1.52, "hearts": 5.0, "run": 6.2, "guard_run": 3.3, "radius": 0.44,
		"pre": "n_", "size": 0.98, "left": "", "right": "plain", "roof": "",
		"cut": ["Three blows", "Hold it. The third snaps open and hits everyone in front"],
		"cover": ["Guard", "Your umbrella keeps blows off in front of you"],
		"token": "", "goal": ["combo", 0, ""],
		"e": {"name": "Gust", "col": Color("f0dcae"), "levels": ["Your umbrella snaps open and blows them away", "", "", ""]},
		"shift": {"name": "Dash", "col": Color("cfe6f4"), "levels": ["A quick step. Nothing can touch you in it", "", "", ""]},
	},
	"duelist": {
		"type": "DPS", "does": "you bring them down", "name": "Duelist", "line": "Two swords, Sun and Rain. Quick, close, never still", "rule": "RED on BLUE bursts into a RAINBOW",
		"col": Color("ff6a4a"), "tall": 1.55, "hearts": 5.0, "run": 6.4, "guard_run": 3.4, "radius": 0.45,
		"pre": "", "size": 0.98, "left": "sun", "right": "rain", "roof": "roof",
		"cut": ["Five cuts", "Hold it. The fifth is RED. In the air: dive, RED too"],
		"rmb": {"name": "Twin Mark", "col": Color("ffb03a"), "text": "Mark your target for 5 seconds. Both blades cut it 35% harder"},
		"token": "rainbow", "goal": ["rainbow", 10, "10 rainbows"],
		"q": {"name": "Downpour", "col": Color("ffc23a"), "levels": [
			"Ten cuts in one breath, BLUE, then both blades: RED. Nothing touches you",
			"Fourteen cuts",
			"For 6 seconds after it every cut is RED. Two hearts come back",
			"A second great cut crosses the first"]},
		"e": {"name": "Shadowstep", "col": Color("58b2ff"), "levels": [
			"Blink behind your target and cut it: BLUE",
			"Everyone on the way is cut too",
			"Your next cut is RED",
			"Twice in a row"]},
		"r": {"name": "Pinwheel", "col": Color("ff6a4a"), "levels": [
			"A whirl that ends in a RED burst",
			"It draws them in, and the burst is wider",
			"The whirl is BLUE: it makes its own RAINBOWS",
			"A second, greater burst follows"]},
		"shift": {"name": "Roll", "col": Color("7fd0ff"), "levels": [
			"Roll through anything, even out of a cut. Two in a row",
			"Whoever you roll through is cut: BLUE",
			"Three in a row",
			"Each roll brings Shadowstep back a second and a half sooner"]},
	},
	"guardian": {
		"type": "Tank", "does": "you stand in front of the others", "name": "Guardian", "line": "One great silver dome. Slow, broad, hard to move", "rule": "Blows you block become THUNDER. Your third blow lets it out",
		"col": Color("ffc93a"), "tall": 1.80, "hearts": 7.0, "run": 5.7, "guard_run": 3.7, "radius": 0.52,
		"pre": "g_", "size": 1.18, "left": "", "right": "dome", "roof": "",
		"cut": ["Heavy blows", "Hold it. The third shakes the ground and lets the THUNDER out"],
		"cover": ["Guard", "The dome keeps blows off on every side and stores THUNDER. It opens R"],
		"token": "thunder", "goal": ["thunder", 10, "10 thunderclaps"],
		"q": {"name": "Slam", "col": Color("ffd43a"), "levels": [
			"Leap, and bring the whole dome down on them",
			"The ground shakes further out",
			"They are stunned for longer",
			"A second wave rolls out"]},
		"e": {"name": "Low Pressure", "col": Color("a8c4ee"), "levels": [
			"Pull everyone round you in: they turn on YOU. You take 60% less damage in it",
			"From further away, and they are left dizzy",
			"One THUNDER for each you catch",
			"And out again: they fly up into the air"]},
		"r": {"name": "Rampart Strike", "col": Color("ff9a4a"), "levels": [
			"A block opens it for 2.5 seconds: strike with the open dome, hard, right ahead",
			"They are left dizzy",
			"Wider, further and harder",
			"It lets the THUNDER out"]},
		"c": {"name": "Shelter", "col": Color("dfe9f7"), "levels": [
			"Plant a great silver umbrella. No blow lands under it",
			"Wider, and it stands longer",
			"It strikes whoever comes near",
			"Hearts come back under it, and it ends in thunder"]},
		"shift": {"name": "Ram", "col": Color("ffc93a"), "levels": [
			"Rush behind the open dome and push them along. Nothing gets through",
			"Further, and they are left dizzy",
			"Twice in a row",
			"Lightning runs in your track"]},
	},
	"maiden": {
		"type": "Healer", "does": "you keep everybody on their feet", "name": "Shrine Maiden", "line": "A lantern staff. From afar, and never alone", "rule": "Every third one you bring down comes along: a FRIEND",
		"col": Color("6fd07a"), "tall": 1.48, "hearts": 5.0, "run": 6.2, "guard_run": 3.4, "radius": 0.42,
		"pre": "m_", "size": 1.0, "left": "", "right": "lantern", "roof": "",
		"cut": ["Lights", "Hold it. They find their way. The fourth flowers, and mends you"],
		"rmb": {"name": "Mending Touch", "col": Color("8fe6a0"), "text": "Mends the friend you look at, or you when nobody is there"},
		"token": "friend", "goal": ["friend", 6, "6 friends made"],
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
		"r": {"name": "Sunfall Pillar", "col": Color("ffb648"), "levels": [
			"A column of light crashes down on your target and hits everyone in it",
			"The column is wider",
			"The ground burns for 3 seconds",
			"Two more columns follow it"]},
		"c": {"name": "Sacred Edge", "col": Color("ffe08a"), "levels": [
			"Everyone near you strikes 15% harder for 8 seconds, and so do you",
			"It lasts 10 seconds",
			"It reaches half as far again",
			"It lasts 12 seconds and is ready sooner"]},
		"shift": {"name": "Drift", "col": Color("ffb0ba"), "levels": [
			"Float away, out of everyone's reach",
			"Twice in a row",
			"Those you leave behind fall asleep",
			"It mends half a heart"]},
	},
}


## The skills of this class that dolls can raise, in the order the pages show them.
static func grows(id: String) -> Array:
	return KEYS.filter(func(k: String) -> bool: return JOBS[id].has(k) and JOBS[id][k].levels[1] != "")


static func first() -> Dictionary:
	return {"q": 1, "e": 1, "r": 1, "c": 1, "shift": 1}


## A save from before December 26, 2026 has no "shift": the step was on C then, and the Guardian's Shelter on R. What he
## has raised goes along with it; a skill that is new begins at I.
static func moved(id: String, old: Dictionary) -> Dictionary:
	if old.has("shift"):
		return old
	var now := old.duplicate()
	now["shift"] = old.get("c", 1)
	now["c"] = old.get("r", 1) if id == "guardian" else 1
	if id == "guardian":
		now["r"] = 1
	return now


static func fresh() -> Dictionary:
	return {"begun": false, "storm": 1, "taught": false, "best": {}, "levels": first(), "glyphs": [], "glyph": "", "tale": Tale.fresh()}
