class_name Tale
extends RefCounted
## The missions round Parasol and everything that is said there: one row of missions, each a row of steps, kept for each
## class by itself. A step names who or what it wants and where; roam.gd brings it into the world.

const TEACHER := {"duelist": "ren", "guardian": "issei", "maiden": "shiori"}
## do: talk (to who), count (what this class is about), chest (open it), sew (the glyph in), use (it, a few times),
## find (things lying about), storm (see one through), light (lamps), beat (Old Tatters). where "": wherever he is.
## doll: it ends with a doll, so one skill grows
const MISSIONS := [
	{"id": "boat", "name": "The Boat's In", "steps": [
		{"do": "talk", "who": "haru", "goal": "Tell Old Haru who you are"},
		{"do": "talk", "who": "teacher", "goal": "Find %s: "}]},
	{"id": "umbrella", "name": "What the Umbrella Is For", "doll": true, "steps": [
		{"do": "count", "where": "meadow", "n": 5, "goal": ""}]},
	{"id": "chest", "name": "The Chest That Bounced", "steps": [
		{"do": "talk", "who": "daikichi", "goal": "Daikichi has lost a chest"},
		{"do": "chest", "where": "meadow", "goal": "Chase them off the chest, then open it"},
		{"do": "sew", "where": "", "goal": "A glyph: a word for your umbrella. Press G and sew it in"},
		{"do": "use", "where": "meadow", "n": 3, "goal": "See what Rain does for you"}]},
	{"id": "washing", "name": "Flying Washing", "doll": true, "steps": [
		{"do": "talk", "who": "yuzu", "goal": "Yuzu is shouting at the sky"},
		{"do": "find", "where": "meadow", "n": 5, "goal": "Catch the washing. Some of it is up on the roofs"},
		{"do": "talk", "who": "yuzu", "goal": "Bring Yuzu her washing"}]},
	{"id": "drummer", "name": "The Drummer", "steps": [
		{"do": "talk", "who": "issei", "goal": "Issei has heard something"},
		{"do": "storm", "where": "meadow", "goal": "Strike the Drum Stone and see the storm through"}]},
	{"id": "lamps", "name": "Lamps for the Grove", "doll": true, "steps": [
		{"do": "talk", "who": "sachi", "goal": "Sachi keeps looking at the Grove"},
		{"do": "light", "where": "grove", "n": 5, "goal": "Clear them off, then walk up to the lamp"}]},
	{"id": "tatters", "name": "Old Tatters", "doll": true, "steps": [
		{"do": "talk", "who": "shiori", "goal": "Shiori knows who else sits in the Grove"},
		{"do": "beat", "where": "grove", "goal": "Knock the storm out of Old Tatters"},
		{"do": "talk", "who": "shiori", "goal": "Tell Shiori what it said"}]},
]
const COUNTS := {
	"duelist": ["rainbow", 3, "E makes them BLUE. Then cut on: the fifth cut is RED. Or jump and dive"],
	"guardian": ["thunder", 3, "Block a blow, then strike three times: the third lets the THUNDER out"],
	"maiden": ["friend", 2, "Bring them down with your lights. Every third one comes along: a FRIEND"],
}
const SAID := {
	"boat.0": ["There. Parasol. Mind the gap. It goes all the way down.", "Name? ... Hm. It is in the ledger already. In my hand, too. I don't remember writing it.", {
		"duelist": "Two swords, and an umbrella on your back. That's Ren's business. The yard with half a boat in it, over to the east.",
		"guardian": "That is a lot of silver. Issei will want a word. He is at the west gate. He is always at the west gate.",
		"maiden": "A lantern staff. Up the hill with you, behind the great umbrella. Shiori will have the tea on."}],
	"boat.1": {
		"duelist": ["You're the two swords! Hold this plank. No, the other end.", "Rain soaks them, Sun bursts them. BLUE first, then RED. That is all there is to it, and it takes a lifetime.", "West gate, into the puddles. Make three rainbows and we'll call it a lesson."],
		"guardian": ["You carry that dome like a door. Good.", "Let them hit it. It keeps every blow, and your third swing gives it all back: THUNDER.", "The meadow is behind me. Three thunderclaps. I'll hear them from here."],
		"maiden": ["You brought the lantern. Good. They come to a light.", "They aren't wicked. Somebody forgot them, that's all. Shine on them long enough, and every third one remembers and comes along.", "Puddle Meadow, through the west gate. Make two friends. Take your time."]},
	"chest.0": ["You! With the umbrella! My flour went over the rail. Over YOUR meadow, out there!", "It had a little umbrella tied to it, so it came down softly. Then it bounced. Twice.", "Open it for me, would you? And if there is something in it that isn't flour, keep it. I can't bake with surprises."],
	"washing.0": ["Did you see it? Five good sheets! FIVE!", "The wind took the lot over the west gate. Two are up on roofs out there. They are WAVING at me.", "You can jump on roofs. Everything's an umbrella, so everything bounces. Please?"],
	"washing.2": ["My sheets! All five! And only one of them has a footprint on it.", "Take a doll off the line. It makes the weather behave. Well. It makes YOU behave better in it."],
	"drummer.0": ["Listen. ... That is not thunder. That is a drum.", "There is a stone in the meadow with a bolt painted on it. Strike it and he comes. Gorogoro.", "Small ones first, three lots of them. Then him. He only wants to be let in. He is very large about it."],
	"lamps.0": ["You're the one who sent the drummer home. Then a dark wood won't bother you, love.", "There are five lamps in the Grove. My mother lit them, and hers before. They went out, and now there are things sitting round them.", "East gate. Clear them off and walk up to the lamp. It knows an umbrella when it sees one."],
	"tatters.0": ["All five? I saw it from up here. The whole wood looked relieved.", "One of them won't leave. It is so old that others live in its cloth. People say Old Tatters.", "It had a name once. Knock the storm out of it, and listen."],
	"tatters.2": ["What did it say? ... Aki.", "Then it was the first keeper's umbrella. She went to the well one evening, and it has been waiting by the path ever since.", "I'll write it down, so that it can't be lost again. Rest a little. The drum will start again. It always does."],
}
const IDLE := {
	"haru": ["The ledger remembers what you owe. I only remember your face.", "Boats that are umbrellas. Umbrellas that are people. I just row.", "If it floats, I can mend it. If it doesn't, I can still charge for it."],
	"daikichi": ["Welcome, welcome! Everybody's hungry, they just haven't noticed!", "A bun? It is shaped like an umbrella. Everything is. Nobody asked me.", "Eat first. Then save somebody."],
	"sachi": ["A net's only holes tied together, love. Same as this town.", "The Grove was brighter when I was small. So was I, I suppose."],
	"ren": ["She'll float before the lanterns go up. I just need three more planks.", "Measure twice, cut once. Or have two swords and cut five times."],
	"yuzu": ["The wind and I are not on speaking terms.", "If it's wet, I dry it. If it's dry, I wash it. If it moves, I peg it down."],
	"issei": ["Three rings means it is safe to come home. I like ringing three.", "Quiet. Too quiet? No. Just quiet. Good."],
	"shiori": ["Sit, if you like. Nothing up here is in a hurry.", "Say its name when you open it. It makes a difference. To it, and to you."],
}
const DONE := {
	"umbrella": ["Now you know what it is for", "One of your skills grows. Then look in on Daikichi, in the city"],
	"chest": ["Rain is yours", "G takes it out and puts it in again. Of the flour there is no sign. Yuzu is shouting, by the way"],
	"washing": ["Five sheets, one footprint", "One of your skills grows"],
	"drummer": ["He only wanted to be asked in", "They will have heard it in the city. Sachi wants a word"],
	"lamps": ["All five are burning", "One of your skills grows. Shiori will have seen it from her hill"],
	"tatters": ["The boat's in", "That is what they say in Parasol when something went well after all"],
}

var book := fresh()           ## what the class he plays has kept: {m: mission, s: step, did: [], owed, won, then, v}


## then: where he goes on after this mission, when it was put in between: [mission, step, did]
static func fresh() -> Dictionary:
	return {"m": 0, "s": 0, "did": [], "owed": 0, "won": 0, "then": [], "v": 2}


static func index(id: String) -> int:
	for k in MISSIONS.size():
		if MISSIONS[k].id == id:
			return k
	return -1


## What was read from a file, made whole.
static func mend(old: Variant) -> Dictionary:
	var b := fresh()
	if old is Dictionary:
		b.m = clampi(int(old.get("m", 0)), 0, MISSIONS.size())
		if b.m < MISSIONS.size():
			b.s = clampi(int(old.get("s", 0)), 0, MISSIONS[b.m].steps.size() - 1)
			if old.get("did") is Array:
				for k: Variant in old.did:
					if (k is float or k is int) and not b.did.has(int(k)):
						b.did.append(int(k))
		b.owed = clampi(int(old.get("owed", 0)), 0, 4)
		b.won = clampi(int(old.get("won", 0)), -b.owed, 4)  # below nothing: a storm's doll he has yet to take (`Roam.stay`)
		var chest := index("chest")
		if old.get("then") is Array and old.then.size() == 3 and old.then[2] is Array:
			var m := clampi(int(old.then[0]), chest + 1, MISSIONS.size())
			var did := []
			for k: Variant in old.then[2]:
				did.append(int(k))
			b.then = [m, clampi(int(old.then[1]), 0, MISSIONS[m].steps.size() - 1) if m < MISSIONS.size() else 0, did]
		if int(old.get("v", 1)) < 2 and int(old.get("m", 0)) >= chest:
			# from before there was a chest: that comes first now, and then he goes on where he was
			var m := clampi(int(old.m) + 1, chest + 1, MISSIONS.size())
			b.then = [m, clampi(int(old.get("s", 0)), 0, MISSIONS[m].steps.size() - 1) if m < MISSIONS.size() else 0, []]
			if old.get("did") is Array:
				for k: Variant in old.did:
					if (k is float or k is int) and not b.then[2].has(int(k)):
						b.then[2].append(int(k))
			b.m = chest
			b.s = 0
			b.did = []
	return b


func job() -> String:
	return G.hero.id


func over() -> bool:
	return int(book.m) >= MISSIONS.size()


## He has done this mission.
func past(id: String) -> bool:
	return maxi(int(book.m), int(book.then[0]) if not (book.then as Array).is_empty() else 0) > index(id)


## Where this step takes him, seen from the place he is in.
func place(here: String) -> String:
	var w: String = step().get("where", "city")
	return here if w == "" else w


func mission() -> Dictionary:
	return {} if over() else MISSIONS[int(book.m)]


func step() -> Dictionary:
	return {} if over() else mission().steps[int(book.s)]


func is_at(what: String) -> bool:
	return step().get("do", "") == what


## Who he should talk to now, "" when it is something else.
func who() -> String:
	var w: String = step().get("who", "")
	return TEACHER[job()] if w == "teacher" else w


func need() -> int:
	return COUNTS[job()][1] if is_at("count") else int(step().get("n", 1))


## What he has to do a few times, as the hero counts it, "" when it is nothing like that.
func counted() -> String:
	return COUNTS[job()][0] if is_at("count") else ("glyph" if is_at("use") else "")


func have() -> int:
	return (book.did as Array).size()


## The one line at the edge of the picture.
func goal() -> String:
	if is_at("count"):
		return COUNTS[job()][2]
	var g: String = step().get("goal", "")
	if g.contains("%s"):
		var what: String = Folk.ALL[who()].what
		return g % Folk.ALL[who()].name + what.left(1).to_lower() + what.substr(1)
	return g


## What this one says now.
func words(id: String) -> Array:
	if id == who():
		var key := "%s.%d" % [mission().id, int(book.s)]
		var said: Variant = SAID.get(key, [])
		if said is Dictionary:
			said = said[job()]
		return (said as Array).map(func(l: Variant) -> String: return l[job()] if l is Dictionary else l)
	var idle: Array = IDLE[id]
	_told[id] = int(_told.get(id, -1)) + 1
	return [idle[_told[id] % idle.size()]]
var _told := {}


## One more of what the step wants. True when that was the last.
func one(k: int) -> bool:
	if not (book.did as Array).has(k):
		book.did.append(k)
	return have() >= need()


## This step is done. Returns the mission if that ended it.
func on() -> Dictionary:
	if over():
		return {}
	var m := mission()
	book.did = []
	book.s = int(book.s) + 1
	if int(book.s) < m.steps.size():
		return {}
	book.s = 0
	book.m = int(book.m) + 1
	if not (book.then as Array).is_empty():
		book.m = book.then[0]
		book.s = book.then[1]
		book.did = book.then[2]
		book.then = []
	if m.get("doll", false):
		book.owed = int(book.owed) + 1
	return m
