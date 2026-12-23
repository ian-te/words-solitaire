class_name Content
extends RefCounted
## Loads the category bank and deals levels. Level N is the same deal for
## everyone who plays with the same language settings.

const PALETTE = ["EF6548", "3B8AD6", "2FA883", "B25BCB", "E58E26", "E2588F", "1D9FB3", "7F6DDC"]

static var _cats: Array = []


static func load_data() -> void:
	if not _cats.is_empty():
		return
	var txt = FileAccess.get_file_as_string("res://data/content.json")
	_cats = JSON.parse_string(txt).categories


const DIFFS = 4
const LEVELS = 300   # per difficulty; every one is open from the start


## What a deal of difficulty `diff` (0 easy .. 3 expert) is made of. The level number
## only varies the size a little, so a difficulty feels the same from 1 to 300.
static func params(diff: int, n: int) -> Dictionary:
	var p = {}
	match diff:
		0:
			p.cats = 3 if n <= 3 else 4
			p.words = 3 if n <= 3 else 4
			p.max_tier = 1
			p.hard = 0.0
			p.similar = 0.1
		1:
			p.cats = 5
			p.words = 4 + (n % 2)
			p.max_tier = 2
			p.hard = 0.25
			p.similar = 0.35
		2:
			p.cats = 6
			p.words = 5 + (n % 2)
			p.max_tier = 3
			p.hard = 0.5
			p.similar = 0.6
		_:
			p.cats = 6 + (n % 2)
			p.words = 6
			p.max_tier = 3
			p.hard = 0.75      # chance to accept a tier 2-3 category
			p.similar = 0.8    # chance to pick a look-alike category
	p.slots = 4
	p.pics = diff > 0 or n >= 4      # picture-only cards
	p.swatches = diff > 0            # colour-only cards
	return p


static func _shuffle(a: Array, rng: RandomNumberGenerator) -> void:
	for i in range(a.size() - 1, 0, -1):
		var j = rng.randi() % (i + 1)
		var t = a[i]
		a[i] = a[j]
		a[j] = t


static func build(diff: int, n: int, word_lang: String, cat_lang: String, use_emoji: bool) -> Game:
	load_data()
	var g: Game = null
	for attempt in 80:
		var rng = RandomNumberGenerator.new()
		rng.seed = ("level:%d:%d:%d:%s" % [diff, n, attempt, word_lang]).hash()
		g = _make(params(diff, n), word_lang, cat_lang, use_emoji, rng)
		var sol = g.solve(24, rng.randi())
		if not sol.is_empty():
			g.par = sol.size()
			return g
	g.par = g.cards.size() * 2
	return g


static func _make(p: Dictionary, wl: String, cl: String, use_emoji: bool, rng: RandomNumberGenerator) -> Game:
	var mixed = wl != cl
	var pool = []
	for c in _cats:
		if int(c.tier) > p.max_tier:
			continue
		if c.has("lang") and (mixed or c.lang != wl):
			continue
		pool.append(c)
	var chosen = []      # [category, items]
	var used = {}
	var wordplay = 0
	var guard = 0
	while chosen.size() < p.cats and guard < 600:
		guard += 1
		var c = pool[rng.randi() % pool.size()]
		if not chosen.is_empty() and rng.randf() < p.similar:
			var alike = []
			for q in pool:
				for ch in chosen:
					if q.tag == ch[0].tag and q.tag != "wordplay":
						alike.append(q)
						break
			if not alike.is_empty():
				c = alike[rng.randi() % alike.size()]
		var dup = false
		for ch in chosen:
			if ch[0].id == c.id:
				dup = true
		if dup:
			continue
		if int(c.tier) > 1 and rng.randf() > p.hard and guard < 300:
			continue
		if c.has("lang") and wordplay >= 2:
			continue
		# a category's name must not also be a word on the table (and the reverse)
		var cname = String(c.name[c.lang if c.has("lang") else cl]).to_lower()
		if used.has(cname):
			continue
		var items = c.items.duplicate()
		_shuffle(items, rng)
		var k = clamp(p.words + rng.randi_range(-1, 1), 3, items.size())
		var picked = []
		for it in items:
			var key = String(it.w[wl]).to_lower()
			if used.has(key) or key == cname:
				continue
			picked.append(it)
			if picked.size() >= k:
				break
		if picked.size() < 3:
			continue
		for it in picked:
			used[String(it.w[wl]).to_lower()] = true
		used[cname] = true
		if c.has("lang"):
			wordplay += 1
		chosen.append([c, picked])

	var g = Game.new()
	var colors = PALETTE.duplicate()
	_shuffle(colors, rng)
	for ci in chosen.size():
		var c = chosen[ci][0]
		var name_lang = c.lang if c.has("lang") else cl
		g.cats.append({"name": c.name[name_lang], "color": Color.html(colors[ci % colors.size()]), "total": chosen[ci][1].size()})
		g.cards.append({"cat": ci, "is_cat": true, "text": c.name[name_lang], "emoji": "", "color": "", "pic": false, "tr": ""})
		for it in chosen[ci][1]:
			var card = {"cat": ci, "is_cat": false, "text": it.w[wl], "emoji": "", "color": "", "pic": false, "tr": ""}
			# the same word in the interface language, shown on a long press
			if wl != cl and it.w.has(cl) and it.w[cl] != it.w[wl]:
				card.tr = it.w[cl]
			if it.has("e") and use_emoji:
				card.emoji = it.e
				var chance = 0.5 if c.id == "countries" else 0.22
				card.pic = p.pics and rng.randf() < chance
			if it.has("c"):
				card.color = it.c
				card.pic = p.swatches and rng.randf() < 0.35
			g.cards.append(card)

	var total = g.cards.size()
	var order = range(total)
	_shuffle(order, rng)
	g.up.resize(total)
	g.up.fill(false)
	g.known.resize(total)
	g.known.fill(false)
	g.done.resize(g.cats.size())
	g.done.fill(false)
	for j in p.slots:
		g.slots.append({"cat": -1, "count": 0})
	var ncols = 4
	var in_tab = int(round(total * 0.55))
	var heights = []
	for c in ncols:
		heights.append(int(in_tab / ncols))
	for c in in_tab % ncols:
		heights[ncols - 1 - c] += 1
	if heights[0] > 1:
		heights[0] -= 1
		heights[ncols - 1] += 1
	var pos = 0
	for c in ncols:
		var col = []
		for i in heights[c]:
			col.append(order[pos])
			pos += 1
		g.up[col[-1]] = true
		g.cols.append(col)
	while pos < total:
		g.stock.append(order[pos])
		pos += 1
	return g
