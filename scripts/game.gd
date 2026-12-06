class_name Game
extends RefCounted
## Pure rules of the word solitaire. No nodes, so it can be tested headless.
##
## Cards are word cards or category cards. Category cards open a slot; word cards
## of that category are then collected in the slot. In the tableau, cards of the
## same category may be stacked, and anything may go into an empty column.

const OK := 0
const WRONG := 1        # allowed place, wrong category: counts as a mistake
const BLOCKED := 2      # not a legal place at all
const NEED_CAT := 3     # empty slot needs a category card first

var cats: Array = []    # {name, color, total}
var cards: Array = []   # {cat, is_cat, text, emoji, color, pic}
var cols: Array = []
var stock: Array = []
var waste: Array = []
var slots: Array = []   # {cat, count}
var up: Array = []
var known: Array = []
var done: Array = []
var moves := 0
var mistakes := 0
var par := 0
var history: Array = []
var record := true


func snapshot() -> Dictionary:
	return {"cols": cols.duplicate(true), "stock": stock.duplicate(), "waste": waste.duplicate(),
		"slots": slots.duplicate(true), "up": up.duplicate(), "known": known.duplicate(),
		"done": done.duplicate(), "moves": moves}


func restore(s: Dictionary) -> void:
	cols = s.cols.duplicate(true)
	stock = s.stock.duplicate()
	waste = s.waste.duplicate()
	slots = s.slots.duplicate(true)
	up = s.up.duplicate()
	known = s.known.duplicate()
	done = s.done.duplicate()
	moves = s.moves


func clone() -> Game:
	var g = Game.new()
	g.cats = cats
	g.cards = cards
	g.restore(snapshot())
	g.record = false
	return g


func undo() -> bool:
	if history.is_empty():
		return false
	restore(history.pop_back())
	return true


func is_won() -> bool:
	for d in done:
		if not d:
			return false
	return true


func first_up(c: int) -> int:
	var col: Array = cols[c]
	var i = col.size() - 1
	while i > 0 and up[col[i - 1]]:
		i -= 1
	return max(i, 0)


func src_cards(src: Dictionary) -> Array:
	if src.k == "waste":
		return [waste[-1]] if not waste.is_empty() else []
	return cols[src.i].slice(src.idx)


func check_drop(src: Dictionary, dst: Dictionary) -> int:
	var ids = src_cards(src)
	if ids.is_empty():
		return BLOCKED
	var cat = cards[ids[0]].cat
	if dst.k == "slot":
		var s = slots[dst.i]
		if s.cat == -1:
			for id in ids:
				if cards[id].is_cat:
					return OK
			return NEED_CAT
		return OK if s.cat == cat else WRONG
	if src.k == "col" and src.i == dst.i:
		return BLOCKED
	var col: Array = cols[dst.i]
	if col.is_empty():
		return OK
	if not up[col[-1]]:
		return BLOCKED
	return OK if cards[col[-1]].cat == cat else WRONG


func apply_move(src: Dictionary, dst: Dictionary) -> Dictionary:
	if record:
		history.append(snapshot())
	var ids = src_cards(src)
	if src.k == "waste":
		waste.pop_back()
	else:
		cols[src.i].resize(src.idx)
		if not cols[src.i].is_empty():
			up[cols[src.i][-1]] = true
	var cat = cards[ids[0]].cat
	var ev = {"completed": -1, "slot": -1}
	if dst.k == "slot":
		var s = slots[dst.i]
		s.cat = cat
		for id in ids:
			known[id] = true
			if not cards[id].is_cat:
				s.count += 1
		if s.count >= cats[cat].total:
			done[cat] = true
			slots[dst.i] = {"cat": -1, "count": 0}
			ev = {"completed": cat, "slot": dst.i}
	else:
		var col: Array = cols[dst.i]
		if not col.is_empty():
			known[col[-1]] = true
			for id in ids:
				known[id] = true
		col.append_array(ids)
	moves += 1
	return ev


func draw() -> bool:
	if stock.is_empty() and waste.is_empty():
		return false
	if record:
		history.append(snapshot())
	if stock.is_empty():
		stock = waste.duplicate()
		stock.reverse()
		waste = []
		for id in stock:
			up[id] = false
	else:
		var id = stock.pop_back()
		up[id] = true
		waste.append(id)
	moves += 1
	return true


# ---------------------------------------------------------------- solver ----
# A greedy player that knows every card's category. Used to make sure a deal
# can be won, to set the par, and to give hints.

func policy(rng: RandomNumberGenerator) -> Dictionary:
	var srcs = []
	for c in cols.size():
		if not cols[c].is_empty():
			srcs.append({"k": "col", "i": c, "idx": first_up(c)})
	if not waste.is_empty():
		srcs.append({"k": "waste"})
	for s in srcs:
		var cat = cards[src_cards(s)[0]].cat
		for j in slots.size():
			if slots[j].cat == cat:
				return {"src": s, "dst": {"k": "slot", "i": j}}
	for s in srcs:
		var cat = cards[src_cards(s)[0]].cat
		for c in cols.size():
			if s.k == "col" and s.i == c:
				continue
			var col: Array = cols[c]
			if not col.is_empty() and up[col[-1]] and cards[col[-1]].cat == cat:
				return {"src": s, "dst": {"k": "col", "i": c}}
	var empty_slot = -1
	for j in slots.size():
		if slots[j].cat == -1:
			empty_slot = j
			break
	if empty_slot >= 0:
		var cand = []
		for s in srcs:
			for id in src_cards(s):
				if cards[id].is_cat:
					cand.append(s)
					break
		if not cand.is_empty():
			return {"src": cand[rng.randi() % cand.size()], "dst": {"k": "slot", "i": empty_slot}}
	var empty_col = -1
	for c in cols.size():
		if cols[c].is_empty():
			empty_col = c
			break
	if empty_col >= 0:
		var cand = []
		for s in srcs:
			if s.k == "col" and s.idx > 0:
				cand.append(s)
		if not cand.is_empty():
			return {"src": cand[rng.randi() % cand.size()], "dst": {"k": "col", "i": empty_col}}
		if not waste.is_empty() and rng.randf() < 0.5:
			return {"src": {"k": "waste"}, "dst": {"k": "col", "i": empty_col}}
	if not stock.is_empty() or not waste.is_empty():
		return {"draw": true}
	return {}


## Returns the list of moves of one winning random playout, or [] if it got stuck.
func playout(rng: RandomNumberGenerator, max_steps := 500) -> Array:
	var g = clone()
	var seq = []
	var idle = 0
	while not g.is_won():
		if seq.size() > max_steps:
			return []
		var m = g.policy(rng)
		if m.is_empty():
			return []
		if m.has("draw"):
			idle += 1
			if idle > g.stock.size() + g.waste.size() + 2:
				return []
			g.draw()
		else:
			idle = 0
			g.apply_move(m.src, m.dst)
		seq.append(m)
	return seq


func solve(tries: int, seed_value: int) -> Array:
	var rng = RandomNumberGenerator.new()
	rng.seed = seed_value
	var best = []
	for t in tries:
		var s = playout(rng)
		if not s.is_empty() and (best.is_empty() or s.size() < best.size()):
			best = s
	return best
