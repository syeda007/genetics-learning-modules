# Breeding in the garden: a cross produces a garden of N random offspring.
# The Punnett square (expected result) and the random garden (observed result) are both
# returned, so the garden stats can compare them, as in the ASU garden.
extends Reference

const Cross = preload("res://core/genetics/cross.gd")
const GG = preload("res://core/garden/garden_genes.gd")


static func breed(gene, g1: String, g2: String, n: int, rng_seed: int, mutation_rate: float = 0.0) -> Dictionary:
	var res = Cross.cross([gene], g1, g2)
	if not res.ok:
		return {"ok": false, "error": res.error}
	var p1 = res.parent1.genotype
	var p2 = res.parent2.genotype
	var predicted = []
	for g in res.genotypes:
		predicted.append(g.key)
	var rng = RandomNumberGenerator.new()
	rng.seed = rng_seed
	var offspring = []
	var dom = gene.alleles[0]
	var rec = gene.alleles[1]
	for _i in n:
		var i1 = rng.randi_range(0, 1)
		var i2 = rng.randi_range(0, 1)
		var a1 = p1[i1]
		var a2 = p2[i2]
		var mutated = false
		if mutation_rate > 0.0:
			if a1 == rec and rng.randf() < mutation_rate:
				a1 = dom
				mutated = true
			if a2 == rec and rng.randf() < mutation_rate:
				a2 = dom
				mutated = true
		var geno = gene.normalize(a1, a2)
		offspring.append({
			"genotype": geno,
			"phenotype": gene.phenotype_of(geno),
			"lethal": gene.is_lethal(geno),
			"mutated": mutated,
			"predicted": predicted.has(geno),
			"key": GG.make_key(gene.key, geno),
			"p1_index": i1, "p2_index": i2,      # which of each parent's two alleles was passed on
			"from_p1": a1, "from_p2": a2,        # the allele received (after any mutation)
		})
	return {"ok": true, "result": res, "offspring": offspring, "gene": gene}


# Observed phenotype counts in the garden.
static func observed(garden: Dictionary) -> Dictionary:
	var out = {}
	for o in garden.offspring:
		out[o.phenotype] = out.get(o.phenotype, 0) + 1
	return out
