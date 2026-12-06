## Grave marks (1.3): where the last ten runs ended and what ended them.
## The player's own data only: each run end is stored as [metres, killer]
## in user://compress.cfg ([graves] runs), newest last, at most KEEP.
## The score screen draws them on a distance strip, and one line names the
## killer that got the player most often ("Wizards got you 6 of 10").
class_name Graves
extends RefCounted

const KEEP := 10
const MIN_RUNS_FOR_LINE := 3  # "got you 1 of 1" says nothing
const MIN_SHARE_FOR_LINE := 2  # one each is not a pattern

const WIZARD := "wizard"
const KNIGHT := "knight"
const GHOST := "ghost"
const PIG := "pig"
const DEVOURER := "devourer"
const KINDS := [WIZARD, KNIGHT, GHOST, PIG, DEVOURER]

## One line per killer, with the count and the number of runs.
const LINES := {
	WIZARD: "Wizards got you %d of %d",
	KNIGHT: "Knights got you %d of %d",
	GHOST: "Ghosts got you %d of %d",
	PIG: "Pigs got you %d of %d",
	DEVOURER: "The Devourer got you %d of %d",
}


## The killer key for what GameWorld.killer holds (a wizard's fire counts as
## the wizard). Unknown or none: "".
static func kind_of(killer: Object) -> String:
	if killer is Boss:
		return DEVOURER
	if killer is Enemy:
		match (killer as Enemy).type:
			Enemy.Type.WIZARD: return WIZARD
			Enemy.Type.KNIGHT: return KNIGHT
			Enemy.Type.SUMMONER: return GHOST
			Enemy.Type.PIG: return PIG
	return ""


## Adds one run end and keeps the newest KEEP. Returns a new array.
static func record(runs: Array, metres: int, kind: String) -> Array:
	var out := clean(runs)
	out.append([maxi(metres, 0), kind])
	while out.size() > KEEP:
		out.remove_at(0)
	return out


## Drops anything malformed (an old or hand-edited prefs file), keeps the order.
static func clean(runs: Variant) -> Array:
	var out := []
	if not runs is Array:
		return out
	for r in runs:
		if r is Array and r.size() == 2 and (r[0] is int or r[0] is float) and r[1] is String:
			out.append([int(r[0]), String(r[1])])
	while out.size() > KEEP:
		out.remove_at(0)
	return out


## [kind, count] of the killer that ended the most of these runs. A tie goes
## to the one that got the player most recently. ["", 0] when none is known.
static func top_killer(runs: Array) -> Array:
	var counts := {}
	var last := {}
	for i in runs.size():
		var k: String = runs[i][1]
		if k == "":
			continue
		counts[k] = counts.get(k, 0) + 1
		last[k] = i
	var best := ""
	for k in counts:
		if best == "" or counts[k] > counts[best] or (counts[k] == counts[best] and last[k] > last[best]):
			best = k
	return [best, counts.get(best, 0)]


## The line under the strip, untranslated key and its two numbers, or [] when
## there are too few runs or no killer stands out.
static func line_parts(runs: Array) -> Array:
	if runs.size() < MIN_RUNS_FOR_LINE:
		return []
	var top := top_killer(runs)
	if top[0] == "" or top[1] < MIN_SHARE_FOR_LINE:
		return []
	return [LINES[top[0]], top[1], runs.size()]


## The line, translated.
static func line(runs: Array) -> String:
	var p := line_parts(runs)
	if p.is_empty():
		return ""
	return String(TranslationServer.translate(p[0])) % [p[1], p[2]]


## The strip's far end in metres: the longest of these runs, rounded up to a
## round number so the marks never sit on the end.
static func strip_end(runs: Array) -> int:
	var m := 0
	for r in runs:
		m = maxi(m, r[0])
	var step := 50 if m <= 300 else (100 if m <= 1000 else 250)
	return maxi(step, int(ceil((m + 1) / float(step))) * step)


## The strip cut into n equal cells from 0 to `end` metres: per cell, the
## killers of the runs that ended there as [kind, count], most first (a tie
## goes to the more recent). Marks that would pile up are drawn as one sprite
## with a count instead.
static func bins(runs: Array, end: int, n: int) -> Array:
	var out := []
	for i in n:
		out.append([])
	var last_seen := {}
	for j in runs.size():
		var m: int = runs[j][0]
		var c := clampi(int(floor(float(m) / maxf(end, 1) * n)), 0, n - 1)
		var k: String = runs[j][1]
		var found := false
		for e in out[c]:
			if e[0] == k:
				e[1] += 1
				found = true
		if not found:
			out[c].append([k, 1])
		last_seen["%d/%s" % [c, k]] = j
	for c in n:
		out[c].sort_custom(func(a, b): return a[1] > b[1] or (a[1] == b[1] and last_seen["%d/%s" % [c, a[0]]] > last_seen["%d/%s" % [c, b[0]]]))
	return out
