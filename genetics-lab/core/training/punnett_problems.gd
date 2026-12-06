# Punnett-square training problems, written for this lab. ASU's Punnett training exists
# (verified ids: intro, solveEntireSquare, sandbox) but its exact steps could not be
# verified, so the module structure below is our own, building from easy to full squares.
# Every answer is computed by the genetics engine (Cross.cross), never typed by hand.
extends Reference

const Cross = preload("res://core/genetics/cross.gd")
const Pea = preload("res://core/genetics/pea_traits.gd")

# task: "headers" (place the gametes), "cells" (fill the boxes), "question" (read a filled
#       square), "parents" (find the parents), "whole" (headers + boxes + question),
#       "dihybrid" (place 4 gametes per side, then a question)
const MODULES = [
	{"title": "Set up the square", "task": "headers",
		"intro": "Each parent's gametes go on one side of the square. A gamete carries ONE allele of each gene. Tap a header box, then tap the gamete that belongs there.",
		"problems": [["stem_length", "Tt", "tt"], ["seed_shape", "RR", "Rr"], ["flower_colour", "Pp", "Pp"], ["seed_colour", "Yy", "yy"]]},
	{"title": "Fill the boxes", "task": "cells",
		"intro": "Each box gets the gamete at the top of its column plus the gamete at the start of its row. Write the dominant allele first (Tt, not tT).",
		"problems": [["seed_shape", "Rr", "Rr"], ["pod_colour", "Gg", "gg"], ["pod_shape", "II", "ii"], ["flower_position", "Aa", "Aa"]]},
	{"title": "Ratios and percentages", "task": "question",
		"intro": "A filled square shows every equally likely outcome. Count the boxes to get ratios, fractions and percentages.",
		"problems": [["stem_length", "Tt", "Tt", "pheno_ratio"], ["seed_shape", "Rr", "rr", "pct_recessive"],
			["flower_colour", "Pp", "Pp", "geno_ratio"], ["seed_colour", "Yy", "Yy", "frac_het"]]},
	{"title": "Find the parents", "task": "parents",
		"intro": "Work backwards: from the offspring, decide which parents could have produced them.",
		"problems": [["stem_length", "Tt", "Tt"], ["stem_length", "Tt", "tt"], ["seed_shape", "RR", "rr"], ["flower_colour", "pp", "pp"]]},
	{"title": "Solve the whole square", "task": "whole",
		"intro": "Now do everything: place both parents' gametes, fill every box, then answer the question.",
		"problems": [["flower_position", "Aa", "aa", "pheno_ratio"], ["stem_length", "Tt", "Tt", "pct_recessive"], ["pod_colour", "Gg", "Gg", "geno_ratio"]]},
	{"title": "Two traits (dihybrid)", "task": "dihybrid",
		"intro": "With two genes, each parent can make up to 4 gamete types (law of independent assortment). Place them; the 16 boxes are then filled for you.",
		"problems": [[["seed_shape", "seed_colour"], "RrYy", "RrYy", "pheno_ratio"], [["seed_shape", "seed_colour"], "RrYy", "rryy", "pheno_ratio"]]},
]

const RATIO_POOL = ["3:1", "1:2:1", "1:1", "1", "9:3:3:1", "1:1:1:1", "2:1"]
const PCT_POOL = ["0%", "25%", "50%", "75%", "100%"]
const FRAC_POOL = ["0", "1/4", "1/2", "3/4", "1"]


static func module_count() -> int:
	return MODULES.size()


static func problem_count(m: int) -> int:
	return MODULES[m].problems.size()


# Build one problem: {genes, result, task, palette (header/cell options), question}
static func make(m: int, i: int) -> Dictionary:
	var mod = MODULES[m]
	var spec = mod.problems[i]
	var keys = spec[0] if typeof(spec[0]) == TYPE_ARRAY else [spec[0]]
	var genes = Pea.genes(keys)
	var res = Cross.cross(genes, spec[1], spec[2])
	var p = {"module": m, "index": i, "task": mod.task, "genes": genes, "result": res,
		"p1": res.parent1.genotype, "p2": res.parent2.genotype}
	p["header_palette"] = _header_palette(genes)
	p["cell_palette"] = genes[0].genotype_order() if genes.size() == 1 else []
	var qkind = spec[3] if spec.size() > 3 else ""
	if mod.task == "parents":
		p["question"] = _parents_question(genes[0], res)
	elif qkind != "":
		p["question"] = _question(qkind, genes, res)
	return p


static func _header_palette(genes: Array) -> Array:
	if genes.size() == 1:
		return genes[0].alleles.duplicate()
	var out = []
	for a in genes[0].alleles:
		for b in genes[1].alleles:
			out.append(a + b)
	return out


static func _question(kind: String, genes: Array, res: Dictionary) -> Dictionary:
	var g = genes[0]
	var rec = g.phenotype_of(g.alleles[1] + g.alleles[1]) if genes.size() == 1 else ""
	match kind:
		"pheno_ratio":
			var names = []
			for ph in res.phenotypes:
				names.append(ph.key.to_lower())
			return _mc("What is the expected phenotype ratio?", res.phenotypic_ratio, RATIO_POOL,
				"Count boxes by appearance: %s (%s)." % [res.phenotypic_ratio, PoolStringArray(names).join(" : ")])
		"geno_ratio":
			var gnames = []
			for gt in res.genotypes:
				gnames.append(gt.key)
			return _mc("What is the expected genotype ratio?", res.genotypic_ratio, RATIO_POOL,
				"Count boxes by genotype: %s (%s)." % [res.genotypic_ratio, PoolStringArray(gnames).join(" : ")])
		"pct_recessive":
			var pct = Cross.probability_of_phenotype(res, rec) * 100.0
			return _mc("What percentage of offspring are expected to be %s?" % rec.to_lower(), UI_pct(pct), PCT_POOL,
				"%s needs two recessive alleles (%s). %d of %d boxes = %s." % [rec, g.alleles[1] + g.alleles[1], int(round(pct * res.total / 100.0)), res.total, UI_pct(pct)])
		"frac_het":
			var het = 0
			for gt in res.genotypes:
				if g.zygosity(gt.key) == "heterozygous":
					het = gt.count
			return _mc("What fraction of offspring are heterozygous?", Cross.fraction(het, res.total), FRAC_POOL,
				"Heterozygous means two different alleles. %d of %d boxes = %s." % [het, res.total, Cross.fraction(het, res.total)])
	return {}


static func _parents_question(g, res: Dictionary) -> Dictionary:
	var desc = []
	for ph in res.phenotypes:
		desc.append("%s %s" % [ph.fraction, ph.key.to_lower()])
	var D = g.alleles[0]
	var r = g.alleles[1]
	var options = ["%s%s × %s%s" % [D, r, D, r], "%s%s × %s%s" % [D, r, r, r], "%s%s × %s%s" % [D, D, r, r], "%s%s × %s%s" % [r, r, r, r]]
	var answer = "%s × %s" % [res.parent1.genotype, res.parent2.genotype]
	var explain = ""
	match res.phenotypic_ratio:
		"3:1":
			explain = "A 3 : 1 ratio only comes from two heterozygous parents."
		"1:1":
			explain = "Half recessive means one parent always gives %s and the other gives %s half the time: %s%s × %s%s (a test cross)." % [r, r, D, r, r, r]
		_:
			if res.phenotypes[0].key == g.phenotype_of(D + D):
				explain = "All offspring dominant AND all heterozygous: one parent gives only %s, the other only %s." % [D, r]
			else:
				explain = "All recessive: both parents can only give %s, so both are %s%s." % [r, r, r]
	var q = "The offspring are: %s. The offspring genotypes are: %s. Which parents produced them?" % [
		PoolStringArray(desc).join(", "), _geno_list(res)]
	return _mc(q, answer, options, explain)


static func _geno_list(res: Dictionary) -> String:
	var out = []
	for gt in res.genotypes:
		out.append("%s %s" % [gt.fraction, gt.key])
	return PoolStringArray(out).join(", ")


static func _mc(q: String, answer: String, pool: Array, explain: String) -> Dictionary:
	var choices = [answer]
	for c in pool:
		if choices.size() >= 4:
			break
		if not choices.has(c):
			choices.append(c)
	choices.sort()
	return {"q": q, "choices": choices, "answer": choices.find(answer), "explain": explain}


static func UI_pct(v: float) -> String:
	if abs(v - round(v)) < 0.001:
		return "%d%%" % int(round(v))
	return "%.2f%%" % v
