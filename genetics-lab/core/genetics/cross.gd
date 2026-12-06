# Mendelian cross engine: gametes, Punnett squares, genotype/phenotype tallies,
# ratios, fractions, percentages and random-sample simulation.
#
# Works for any number of independently assorting genes (1 = monohybrid, 2 = dihybrid).
# Convention (as in the ASU reference): Parent 1's gametes go across the top (columns),
# Parent 2's gametes down the left side (rows).
#
# Errors are returned, not raised: every public result has "ok" and, if false, "error".
extends Reference


# --- parent parsing ---------------------------------------------------------

# parent may be a Dictionary {gene_key: "Rr"} or a concatenated String "RrYy" in gene order.
static func parse_parent(genes: Array, parent) -> Dictionary:
	var raw := {}
	if typeof(parent) == TYPE_STRING:
		if parent.length() != genes.size() * 2:
			return {"ok": false, "error": "Genotype '%s' needs %d letters" % [parent, genes.size() * 2]}
		for i in genes.size():
			raw[genes[i].key] = parent.substr(i * 2, 2)
	elif typeof(parent) == TYPE_DICTIONARY:
		raw = parent
	else:
		return {"ok": false, "error": "Parent must be a String or Dictionary"}

	var keys := []
	var by_gene := {}
	for g in genes:
		if keys.has(g.key):
			return {"ok": false, "error": "Trait '%s' is listed twice" % g.name}
		keys.append(g.key)
		if not raw.has(g.key):
			return {"ok": false, "error": "Missing genotype for %s" % g.name}
		var n: String = g.normalize_genotype(raw[g.key])
		if n == "":
			return {"ok": false, "error": "'%s' is not a valid %s genotype (alleles: %s)" % [
				raw[g.key], g.name.to_lower(), PoolStringArray(g.alleles).join(", ")]}
		by_gene[g.key] = n
	return {"ok": true, "by_gene": by_gene, "genotype": _concat(genes, by_gene)}


# --- gametes ----------------------------------------------------------------

# Every gamete in FOIL order, duplicates kept (each equally likely): RrYy -> RY, Ry, rY, ry.
# Each gamete is an Array with one allele per gene.
static func gametes(genes: Array, by_gene: Dictionary) -> Array:
	var result := [[]]
	for g in genes:
		var geno: String = by_gene[g.key]
		var nxt := []
		for partial in result:
			for allele in [geno[0], geno[1]]:
				var p: Array = partial.duplicate()
				p.append(allele)
				nxt.append(p)
		result = nxt
	return result


# Distinct gametes with their probability, e.g. RRYy -> RY 1/2, Ry 1/2.
static func gamete_summary(genes: Array, by_gene: Dictionary) -> Array:
	var all := gametes(genes, by_gene)
	var counts := {}
	var order := []
	for gam in all:
		var label := gamete_label(gam)
		if not counts.has(label):
			counts[label] = 0
			order.append(label)
		counts[label] += 1
	var out := []
	for label in order:
		out.append(_share(label, counts[label], all.size()))
	return out


static func gamete_label(gamete: Array) -> String:
	return PoolStringArray(gamete).join("")


# --- the cross --------------------------------------------------------------

static func cross(genes: Array, parent1, parent2) -> Dictionary:
	if genes.empty():
		return {"ok": false, "error": "Choose at least one trait"}
	var p1 := parse_parent(genes, parent1)
	if not p1.ok:
		return {"ok": false, "error": "Parent 1: " + p1.error}
	var p2 := parse_parent(genes, parent2)
	if not p2.ok:
		return {"ok": false, "error": "Parent 2: " + p2.error}

	var top := gametes(genes, p1.by_gene)
	var side := gametes(genes, p2.by_gene)
	var total := top.size() * side.size()

	var grid := []
	var geno_counts := {}
	var pheno_counts := {}
	var lethal_count := 0
	for r in side.size():
		var row := []
		for c in top.size():
			var cell := _make_cell(genes, top[c], side[r])
			cell["row"] = r
			cell["col"] = c
			cell["fraction"] = "1/%d" % total
			cell["percent"] = 100.0 / total
			row.append(cell)
			geno_counts[cell.genotype] = geno_counts.get(cell.genotype, 0) + 1
			pheno_counts[cell.phenotype] = pheno_counts.get(cell.phenotype, 0) + 1
			if cell.lethal:
				lethal_count += 1
		grid.append(row)

	var geno_order := _combine(genes, "genotype")
	var pheno_order := _combine(genes, "phenotype")
	var genotypes := []
	for g in geno_order:
		if geno_counts.has(g.key):
			var s := _share(g.key, geno_counts[g.key], total)
			s["parts"] = g.parts
			s["phenotype"] = _phenotype_label(genes, g.parts)
			genotypes.append(s)
	var phenotypes := []
	var viable_phenotypes := []
	for p in pheno_order:
		if pheno_counts.has(p.key):
			phenotypes.append(_share(p.key, pheno_counts[p.key], total))

	var result := {
		"ok": true,
		"genes": genes,
		"traits": _keys(genes),
		"kind": "monohybrid" if genes.size() == 1 else ("dihybrid" if genes.size() == 2 else "%d-gene" % genes.size()),
		"parent1": _parent_info(genes, p1, top),
		"parent2": _parent_info(genes, p2, side),
		"top_gametes": _labels(top),
		"side_gametes": _labels(side),
		"grid": grid,
		"total": total,
		"genotypes": genotypes,
		"phenotypes": phenotypes,
		"genotypic_ratio": ratio_of(genotypes),
		"phenotypic_ratio": ratio_of(phenotypes),
		"lethal_count": lethal_count,
	}
	# With lethal genotypes, offspring that survive have a different ratio (e.g. 2:1).
	if lethal_count > 0:
		var viable_total := total - lethal_count
		var viable_counts := {}
		for row in grid:
			for cell in row:
				if not cell.lethal:
					viable_counts[cell.phenotype] = viable_counts.get(cell.phenotype, 0) + 1
		for p in pheno_order:
			if viable_counts.has(p.key):
				viable_phenotypes.append(_share(p.key, viable_counts[p.key], viable_total))
		result["viable_total"] = viable_total
		result["viable_phenotypes"] = viable_phenotypes
		result["viable_phenotypic_ratio"] = ratio_of(viable_phenotypes)
	return result


# Probability that one offspring of the cross has the given phenotype label (0..1).
static func probability_of_phenotype(result: Dictionary, phenotype: String) -> float:
	for p in result.phenotypes:
		if p.key == phenotype:
			return float(p.count) / result.total
	return 0.0


# --- random sampling ("Random chance and unusual outcomes") -----------------

# Draw n offspring at random. Each Punnett cell is equally likely, so a uniform pick of a
# cell is an exact model of independent segregation and assortment.
static func simulate(result: Dictionary, n: int, rng_seed: int = -1) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	if rng_seed >= 0:
		rng.seed = rng_seed
	else:
		rng.randomize()
	var cells := []
	for row in result.grid:
		for cell in row:
			cells.append(cell)
	var pheno := {}
	var geno := {}
	var lethal := 0
	var samples := []
	for _i in n:
		var cell: Dictionary = cells[rng.randi_range(0, cells.size() - 1)]
		samples.append(cell)
		pheno[cell.phenotype] = pheno.get(cell.phenotype, 0) + 1
		geno[cell.genotype] = geno.get(cell.genotype, 0) + 1
		if cell.lethal:
			lethal += 1
	var comparison := []
	for p in result.phenotypes:
		var observed: int = pheno.get(p.key, 0)
		comparison.append({
			"phenotype": p.key,
			"expected_percent": p.percent,
			"expected_count": n * p.percent / 100.0,
			"observed_count": observed,
			"observed_percent": 100.0 * observed / n if n > 0 else 0.0,
		})
	return {"n": n, "samples": samples, "phenotype_counts": pheno,
		"genotype_counts": geno, "lethal": lethal, "comparison": comparison}


# --- ratio / fraction helpers -----------------------------------------------

static func gcd(a: int, b: int) -> int:
	a = int(abs(a))
	b = int(abs(b))
	while b != 0:
		var t := b
		b = a % b
		a = t
	return a if a != 0 else 1


# "9:3:3:1" from [{count: 9}, {count: 3}, ...] (zero counts omitted, reduced by gcd).
static func ratio_of(shares: Array) -> String:
	var counts := []
	for s in shares:
		if s.count > 0:
			counts.append(s.count)
	if counts.empty():
		return "0"
	var d: int = counts[0]
	for c in counts:
		d = gcd(d, c)
	var parts := PoolStringArray()
	for c in counts:
		parts.append(str(c / d))
	return parts.join(":")


static func fraction(num: int, den: int) -> String:
	var d := gcd(num, den)
	return "%d/%d" % [num / d, den / d]


# --- internals --------------------------------------------------------------

static func _share(key: String, count: int, total: int) -> Dictionary:
	return {"key": key, "count": count, "total": total,
		"fraction": fraction(count, total), "percent": 100.0 * count / total}


static func _make_cell(genes: Array, top_gamete: Array, side_gamete: Array) -> Dictionary:
	var parts := []
	var phenos := []
	var lethal := false
	for i in genes.size():
		var g = genes[i]
		var geno: String = g.normalize(top_gamete[i], side_gamete[i])
		parts.append(geno)
		phenos.append(g.phenotype_of(geno))
		if g.is_lethal(geno):
			lethal = true
	return {
		"top_gamete": gamete_label(top_gamete),
		"side_gamete": gamete_label(side_gamete),
		"parts": parts,
		"genotype": PoolStringArray(parts).join(""),
		"phenotypes": phenos,
		"phenotype": PoolStringArray(phenos).join(", "),
		"lethal": lethal,
	}


static func _phenotype_label(genes: Array, parts: Array) -> String:
	var phenos := PoolStringArray()
	for i in genes.size():
		phenos.append(genes[i].phenotype_of(parts[i]))
	return phenos.join(", ")


# Cartesian product of each gene's canonical genotype (or phenotype) order.
static func _combine(genes: Array, what: String) -> Array:
	var combos := [{"key": "", "parts": []}]
	for g in genes:
		var options: Array = g.genotype_order() if what == "genotype" else g.phenotype_order
		var nxt := []
		for c in combos:
			for o in options:
				var parts: Array = c.parts.duplicate()
				parts.append(o)
				var sep := "" if what == "genotype" else ", "
				nxt.append({"key": PoolStringArray(parts).join(sep), "parts": parts})
		combos = nxt
	return combos


static func _parent_info(genes: Array, parsed: Dictionary, gams: Array) -> Dictionary:
	var phenos := PoolStringArray()
	var zyg := []
	for g in genes:
		phenos.append(g.phenotype_of(parsed.by_gene[g.key]))
		zyg.append(g.zygosity(parsed.by_gene[g.key]))
	return {"genotype": parsed.genotype, "by_gene": parsed.by_gene,
		"phenotype": phenos.join(", "), "zygosity": zyg,
		"gametes": _labels(gams), "gamete_summary": gamete_summary(genes, parsed.by_gene)}


static func _concat(genes: Array, by_gene: Dictionary) -> String:
	var s := ""
	for g in genes:
		s += by_gene[g.key]
	return s


static func _labels(gams: Array) -> Array:
	var out := []
	for gam in gams:
		out.append(gamete_label(gam))
	return out


static func _keys(genes: Array) -> Array:
	var out := []
	for g in genes:
		out.append(g.key)
	return out
