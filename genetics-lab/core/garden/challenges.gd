# Garden game challenges. ASU's structure is verified (10 points per challenge, a badge
# for finishing a category, challenges checked after each breeding). The individual
# challenges below were written for this lab, because ASU's challenge list could not be
# verified. Each is checked against the Punnett square (expected) and/or the random
# garden (observed), as stated in its text.
extends Reference

const CHALLENGES = [
	# --- complete dominance (pea flower colour P/p)
	{"id": "c1", "cat": "complete", "gene": "flower", "text": "Grow a garden where every flower is purple.", "hint": "Use at least one PP parent."},
	{"id": "c2", "cat": "complete", "gene": "flower", "text": "Grow a plant with white flowers.", "hint": "White needs two p alleles (pp)."},
	{"id": "c3", "cat": "complete", "gene": "flower", "text": "Make a true-breeding cross for purple flowers.", "hint": "Both parents must be homozygous for P."},
	{"id": "c4", "cat": "complete", "gene": "flower", "text": "Make a true-breeding cross for white flowers.", "hint": "Both parents must be pp."},
	{"id": "c5", "cat": "complete", "gene": "flower", "text": "Choose parents whose offspring are ALL heterozygous (Pp).", "hint": "Each parent must give a different allele every time."},
	{"id": "c6", "cat": "complete", "gene": "flower", "text": "Get an expected phenotype ratio of 3 purple : 1 white.", "hint": "Cross two heterozygous plants."},
	{"id": "c7", "cat": "complete", "gene": "flower", "text": "Get an expected genotype ratio of 1 PP : 2 Pp : 1 pp.", "hint": "Same parents as a 3 : 1 cross."},
	{"id": "c8", "cat": "complete", "gene": "flower", "text": "Get an expected 50% purple and 50% white.", "hint": "One parent heterozygous, one homozygous recessive."},
	{"id": "c9", "cat": "complete", "gene": "flower", "text": "Get an expected genotype ratio of 1 PP : 1 Pp.", "hint": "One parent PP, the other Pp."},
	{"id": "c10", "cat": "complete", "gene": "flower", "text": "Cross two purple parents and grow at least one white plant.", "hint": "Both purple parents must carry a hidden p."},
	{"id": "c11", "cat": "complete", "gene": "flower", "text": "Test cross: cross a purple plant with a white plant and grow a white plant, proving the purple parent was hiding a p.", "hint": "Only a Pp parent can give white offspring with pp."},
	# --- incomplete dominance (starch grains, pea R gene)
	{"id": "i1", "cat": "incomplete", "gene": "starch", "text": "Grow a seed with intermediate starch grains.", "hint": "Intermediate means one R and one r."},
	{"id": "i2", "cat": "incomplete", "gene": "starch", "text": "Make every seed have intermediate starch grains.", "hint": "Cross the two homozygous types."},
	{"id": "i3", "cat": "incomplete", "gene": "starch", "text": "Make a true-breeding cross for large starch grains.", "hint": "Both parents RR."},
	{"id": "i4", "cat": "incomplete", "gene": "starch", "text": "Make a true-breeding cross for small starch grains.", "hint": "Both parents rr."},
	{"id": "i5", "cat": "incomplete", "gene": "starch", "text": "Get an expected ratio of 1 large : 2 intermediate : 1 small.", "hint": "Cross two heterozygous plants."},
	{"id": "i6", "cat": "incomplete", "gene": "starch", "text": "Get an expected 50% large and 50% intermediate grains.", "hint": "RR × Rr."},
	{"id": "i7", "cat": "incomplete", "gene": "starch", "text": "Get an expected 50% intermediate and 50% small grains.", "hint": "Rr × rr."},
	{"id": "i8", "cat": "incomplete", "gene": "starch", "text": "Find a cross where seeds LOOK 3 round : 1 wrinkled, but the starch grains are 1 : 2 : 1.", "hint": "Round hides r, but the microscope does not. Try Rr × Rr."},
	{"id": "i9", "cat": "incomplete", "gene": "starch", "text": "Grow round seeds with two different starch-grain sizes in the same garden.", "hint": "RR and Rr are both round."},
	# --- codominance (DNA marker, model)
	{"id": "d1", "cat": "codominance", "gene": "marker", "text": "Grow a plant that shows BOTH marker bands.", "hint": "Both bands means S and L together."},
	{"id": "d2", "cat": "codominance", "gene": "marker", "text": "Make every plant show both bands.", "hint": "SS × LL."},
	{"id": "d3", "cat": "codominance", "gene": "marker", "text": "Make a true-breeding cross for the short band.", "hint": "Both parents SS."},
	{"id": "d4", "cat": "codominance", "gene": "marker", "text": "Make a true-breeding cross for the long band.", "hint": "Both parents LL."},
	{"id": "d5", "cat": "codominance", "gene": "marker", "text": "Get an expected ratio of 1 short : 2 both : 1 long.", "hint": "SL × SL."},
	{"id": "d6", "cat": "codominance", "gene": "marker", "text": "Get an expected 50% short band and 50% both bands.", "hint": "SS × SL."},
	{"id": "d7", "cat": "codominance", "gene": "marker", "text": "Get an expected 50% both bands and 50% long band.", "hint": "SL × LL."},
	# --- lethal allele (albino seedlings)
	{"id": "l1", "cat": "codominance", "gene": "seedling", "text": "Grow an albino seedling (it will die).", "hint": "Albino needs cc: cross two carriers (Cc)."},
	{"id": "l2", "cat": "codominance", "gene": "seedling", "text": "Get an expected 1 in 4 albino seedlings.", "hint": "Cc × Cc."},
	{"id": "l3", "cat": "codominance", "gene": "seedling", "text": "Make a cross where albino seedlings can never appear, but carriers (Cc) can.", "hint": "One parent CC, one Cc."},
	{"id": "l4", "cat": "codominance", "gene": "seedling", "text": "Make a true-breeding cross for green seedlings.", "hint": "Both parents CC."},
	{"id": "l5", "cat": "codominance", "gene": "seedling", "text": "Among SURVIVING seedlings, get an expected 2 carriers : 1 non-carrier.", "hint": "Cc × Cc: the cc quarter dies, leaving CC : Cc = 1 : 2."},
	{"id": "l6", "cat": "codominance", "gene": "seedling", "text": "Grow a garden where every seedling survives but at least one is a carrier.", "hint": "Avoid two carriers as parents."},
	# --- mutations
	{"id": "m1", "cat": "mutation", "gene": "mflower", "text": "Cross two white plants (pp × pp) and find a purple mutant.", "hint": "Keep breeding: mutations are random and rare."},
	{"id": "m2", "cat": "mutation", "gene": "mflower", "text": "Grow a plant whose genotype the Punnett square did NOT predict.", "hint": "Only a mutation can do this."},
	{"id": "m3", "cat": "mutation", "gene": "mflower", "text": "Collect a purple plant, then cross it with a white plant.", "hint": "Tap a purple mutant in your garden to collect it."},
	{"id": "m4", "cat": "mutation", "gene": "mflower", "text": "Get an expected 3 purple : 1 white.", "hint": "Cross two Pp plants."},
	{"id": "m5", "cat": "mutation", "gene": "mflower", "text": "Get a white plant from two purple parents.", "hint": "Both parents must be Pp."},
	{"id": "m6", "cat": "mutation", "gene": "mflower", "text": "Make a true-breeding purple cross (PP × PP).", "hint": "Get PP from Pp × Pp, collect it, then cross two PP."},
]


static func by_id(id: String) -> Dictionary:
	for c in CHALLENGES:
		if c.id == id:
			return c
	return {}


static func in_categories(cats: Array) -> Array:
	var out = []
	for c in CHALLENGES:
		if cats.has(c.cat):
			out.append(c)
	return out


static func count_in(cat: String) -> int:
	var n = 0
	for c in CHALLENGES:
		if c.cat == cat:
			n += 1
	return n


# ctx: {gene_key, p1, p2 (normalised genotypes), result (Cross.cross), offspring (garden)}
static func check(ch: Dictionary, ctx: Dictionary) -> bool:
	if ctx.gene_key != ch.gene:
		return false
	var p1: String = ctx.p1
	var p2: String = ctx.p2
	var ep = _exp_pheno(ctx.result)
	var eg = _exp_geno(ctx.result)
	match ch.id:
		"c1":
			return _all_garden(ctx, "Purple")
		"c2":
			return _garden_has(ctx, "White")
		"c3":
			return p1 == "PP" and p2 == "PP"
		"c4":
			return p1 == "pp" and p2 == "pp"
		"c5":
			return eg.size() == 1 and eg.has("Pp")
		"c6", "m4":
			return _pct(ep, "Purple") == 75.0 and _pct(ep, "White") == 25.0
		"c7":
			return _pct(eg, "PP") == 25.0 and _pct(eg, "Pp") == 50.0 and _pct(eg, "pp") == 25.0
		"c8":
			return _pct(ep, "Purple") == 50.0 and _pct(ep, "White") == 50.0
		"c9":
			return _pct(eg, "PP") == 50.0 and _pct(eg, "Pp") == 50.0
		"c10", "m5":
			return p1 != "pp" and p2 != "pp" and _garden_has(ctx, "White")
		"c11":
			return ((p1 == "pp") != (p2 == "pp")) and _garden_has(ctx, "White")
		"i1":
			return _garden_has(ctx, "Intermediate grains")
		"i2":
			return eg.size() == 1 and eg.has("Rr")
		"i3":
			return p1 == "RR" and p2 == "RR"
		"i4":
			return p1 == "rr" and p2 == "rr"
		"i5", "i8":
			return _pct(eg, "RR") == 25.0 and _pct(eg, "Rr") == 50.0 and _pct(eg, "rr") == 25.0
		"i6":
			return _pct(ep, "Large grains") == 50.0 and _pct(ep, "Intermediate grains") == 50.0
		"i7":
			return _pct(ep, "Intermediate grains") == 50.0 and _pct(ep, "Small grains") == 50.0
		"i9":
			return _garden_has(ctx, "Large grains") and _garden_has(ctx, "Intermediate grains")
		"d1":
			return _garden_has(ctx, "Both bands")
		"d2":
			return eg.size() == 1 and eg.has("SL")
		"d3":
			return p1 == "SS" and p2 == "SS"
		"d4":
			return p1 == "LL" and p2 == "LL"
		"d5":
			return _pct(ep, "Short band") == 25.0 and _pct(ep, "Both bands") == 50.0 and _pct(ep, "Long band") == 25.0
		"d6":
			return _pct(ep, "Short band") == 50.0 and _pct(ep, "Both bands") == 50.0
		"d7":
			return _pct(ep, "Both bands") == 50.0 and _pct(ep, "Long band") == 50.0
		"l1":
			return _garden_has(ctx, "Albino (dies)")
		"l2":
			return _pct(ep, "Albino (dies)") == 25.0
		"l3":
			return not eg.has("cc") and eg.has("Cc")
		"l4":
			return p1 == "CC" and p2 == "CC"
		"l5":
			return eg.get("CC", 0) > 0 and eg.get("Cc", 0) == 2 * eg.get("CC", 0)
		"l6":
			var any_carrier = false
			for o in ctx.offspring:
				if o.lethal:
					return false
				if o.genotype == "Cc":
					any_carrier = true
			return any_carrier
		"m1":
			return p1 == "pp" and p2 == "pp" and _garden_has(ctx, "Purple")
		"m2":
			for o in ctx.offspring:
				if not o.predicted:
					return true
			return false
		"m3":
			return (p1 == "pp") != (p2 == "pp")
		"m6":
			return p1 == "PP" and p2 == "PP"
	return false


static func _exp_pheno(res: Dictionary) -> Dictionary:
	var d = {}
	for p in res.phenotypes:
		d[p.key] = p.percent
	return d


static func _exp_geno(res: Dictionary) -> Dictionary:
	var d = {}
	for g in res.genotypes:
		d[g.key] = g.count
	return d


static func _pct(d: Dictionary, k: String) -> float:
	if not d.has(k):
		return 0.0
	var total = 0.0
	for v in d.values():
		total += v
	# values may be counts (genotypes) or percents (phenotypes); normalise either way
	return 100.0 * d[k] / total


static func _garden_has(ctx: Dictionary, ph: String) -> bool:
	for o in ctx.offspring:
		if o.phenotype == ph:
			return true
	return false


static func _all_garden(ctx: Dictionary, ph: String) -> bool:
	if ctx.offspring.empty():
		return false
	for o in ctx.offspring:
		if o.phenotype != ph:
			return false
	return true
