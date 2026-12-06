## Unit test for grave marks (scripts/graves.gd), known answers only.
## Run: godot --headless --path . res://tests/graves_test.tscn
extends Node

var failures := 0


func _check(cond: bool, what: String) -> void:
	print(("ok   " if cond else "FAIL ") + what)
	if not cond:
		failures += 1


func _ready() -> void:
	# Ten runs: six wizards, two knights, one pig, one Devourer.
	var runs := []
	for r in [[120, "wizard"], [80, "knight"], [210, "wizard"], [95, "wizard"], [300, "pig"],
			[150, "wizard"], [60, "knight"], [410, "devourer"], [130, "wizard"], [175, "wizard"]]:
		runs = Graves.record(runs, r[0], r[1])
	_check(runs.size() == 10, "ten runs kept")
	_check(Graves.top_killer(runs) == ["wizard", 6], "wizards top with 6 %s" % str(Graves.top_killer(runs)))
	TranslationServer.set_locale("en")
	_check(Graves.line(runs) == "Wizards got you 6 of 10", "line reads 'Wizards got you 6 of 10' (%s)" % Graves.line(runs))
	_check(Graves.strip_end(runs) == 500, "strip ends at 500 m past a 410 m run (%d)" % Graves.strip_end(runs))

	# An eleventh run pushes the oldest (120 m, wizard) out.
	runs = Graves.record(runs, 40, "ghost")
	_check(runs.size() == 10 and runs[0] == [80, "knight"] and runs[9] == [40, "ghost"], "oldest dropped, newest last")
	_check(Graves.top_killer(runs) == ["wizard", 5], "wizards now 5 of 10")
	_check(Graves.line(runs) == "Wizards got you 5 of 10", "line follows (%s)" % Graves.line(runs))

	# A tie goes to the one that got you most recently.
	var tie := Graves.record(Graves.record(Graves.record(Graves.record([], 10, "knight"), 20, "pig"), 30, "pig"), 40, "knight")
	_check(Graves.top_killer(tie) == ["knight", 2], "tie 2-2 goes to the most recent (knight)")

	# Too few runs, or nothing stands out: no line.
	_check(Graves.line(Graves.record(Graves.record([], 50, "pig"), 60, "pig")) == "", "no line under 3 runs")
	_check(Graves.line([[10, "pig"], [20, "knight"], [30, "ghost"]]) == "", "no line when each killer got you once")
	_check(Graves.line([[10, ""], [20, ""], [30, ""]]) == "", "no line when no killer is known")

	# Killer keys from game objects: the fire belongs to the wizard.
	var slots: Array[int] = [0, 0]
	_check(Graves.kind_of(Wizard.new(10, 10, -50, slots)) == "wizard", "a wizard (and its fire) -> wizard")
	_check(Graves.kind_of(Knight.new(10, 10, -50, slots)) == "knight", "knight -> knight")
	_check(Graves.kind_of(Summoner.new(10, 10, -50)) == "ghost", "summoner -> ghost")
	_check(Graves.kind_of(Pig.new()) == "pig", "pig -> pig")
	_check(Graves.kind_of(Boss.new()) == "devourer", "boss -> devourer")
	_check(Graves.kind_of(null) == "", "no killer -> empty key")

	# Bad prefs: anything malformed is dropped, the rest kept in order.
	var cleaned := Graves.clean([[100, "pig"], "junk", [1, 2, 3], [55.0, "knight"], [7, 7]])
	_check(cleaned == [[100, "pig"], [55, "knight"]], "malformed entries dropped %s" % str(cleaned))
	_check(Graves.clean(null) == [] and Graves.clean("x") == [], "non-array prefs read as no runs")

	# Strip ends are round numbers past the longest run.
	_check(Graves.strip_end([[0, ""]]) == 50, "empty-ish strip ends at 50")
	_check(Graves.strip_end([[50, ""]]) == 100, "a 50 m run is not on the end (100)")
	_check(Graves.strip_end([[999, ""]]) == 1000, "999 m -> 1000")
	_check(Graves.strip_end([[1001, ""]]) == 1250, "1001 m -> 1250")

	# Bins: 0-500 m in 5 cells of 100 m. Earlier runs [80 knight, 210 wizard, 95 wizard,
	# 300 pig, 150 wizard, 64 knight, 410 devourer, 133 wizard, 175 wizard].
	var earlier := [[80, "knight"], [210, "wizard"], [95, "wizard"], [300, "pig"], [150, "wizard"],
		[64, "knight"], [410, "devourer"], [133, "wizard"], [175, "wizard"]]
	var b := Graves.bins(earlier, 500, 5)
	_check(b[0] == [["knight", 2], ["wizard", 1]], "0-100 m: knights 2, wizard 1 %s" % str(b[0]))
	_check(b[1] == [["wizard", 3]], "100-200 m: wizards 3 %s" % str(b[1]))
	_check(b[2] == [["wizard", 1]] and b[3] == [["pig", 1]] and b[4] == [["devourer", 1]], "200-500 m one each %s" % str(b))
	_check(Graves.bins([[500, "pig"], [-5, "pig"]], 500, 5)[4] == [["pig", 1]], "the end lands in the last cell")
	_check(Graves.bins([[10, "pig"], [20, "ghost"]], 500, 5)[0] == [["ghost", 1], ["pig", 1]], "a tie: the more recent first")

	# Every locale: the line has both numbers in it.
	for loc in ["es", "pt_BR", "fr", "de", "ja", "ko", "zh_Hans"]:
		TranslationServer.set_locale(loc)
		for k in Graves.KINDS:
			var s := String(TranslationServer.translate(Graves.LINES[k]))
			_check(s != Graves.LINES[k] and (s % [6, 10]).contains("6") and (s % [6, 10]).contains("10"),
				"%s %s translated with both numbers (%s)" % [loc, k, s % [6, 10]])
	TranslationServer.set_locale("en")
	print("RESULT: ", "PASS" if failures == 0 else "FAIL (%d)" % failures)
	get_tree().quit(1 if failures else 0)
