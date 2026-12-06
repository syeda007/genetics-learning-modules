# One gene (locus) with its alleles and how genotype maps to phenotype.
# Pure data/logic: no scene or node dependencies, so it can be unit-tested headless.
extends Reference

const COMPLETE := "complete"
const INCOMPLETE := "incomplete"
const CODOMINANT := "codominant"

var key: String = ""
var name: String = ""
# Ordered alleles. For complete dominance alleles[0] is dominant, alleles[1] recessive.
# The order is also the writing convention (dominant / first-listed allele written first).
var alleles: Array = []
var allele_labels: Dictionary = {}     # allele -> description, e.g. "R" -> "round"
var dominance: String = COMPLETE
var phenotypes: Dictionary = {}        # normalised genotype -> phenotype label
var phenotype_order: Array = []        # canonical display order of phenotype labels
var lethal: Array = []                 # normalised genotypes that do not survive
var info: Dictionary = {}              # extra, non-logic content (gene names, notes)


func _init(def: Dictionary) -> void:
	key = def.key
	name = def.get("name", def.key)
	alleles = def.alleles
	allele_labels = def.get("allele_labels", {})
	dominance = def.get("dominance", COMPLETE)
	lethal = def.get("lethal", [])
	info = def.get("info", {})
	if def.has("phenotypes"):
		phenotypes = def.phenotypes
		phenotype_order = def.get("phenotype_order", _unique_values_in_genotype_order())
	else:
		assert(dominance == COMPLETE and alleles.size() == 2,
			"Gene %s: phenotypes map is required unless it is a 2-allele complete-dominance gene" % key)
		var d: String = alleles[0]
		var r: String = alleles[1]
		var dom_label: String = def.dominant_phenotype
		var rec_label: String = def.recessive_phenotype
		phenotypes = {d + d: dom_label, d + r: dom_label, r + r: rec_label}
		phenotype_order = [dom_label, rec_label]


func is_allele(a: String) -> bool:
	return alleles.has(a)


# Order two alleles by the gene's allele order (so "rR" -> "Rr"). Returns "" if invalid.
func normalize(a1: String, a2: String) -> String:
	var i1 := alleles.find(a1)
	var i2 := alleles.find(a2)
	if i1 < 0 or i2 < 0:
		return ""
	return a1 + a2 if i1 <= i2 else a2 + a1


func normalize_genotype(g: String) -> String:
	if g.length() != 2:
		return ""
	return normalize(g[0], g[1])


func is_valid_genotype(g: String) -> bool:
	return normalize_genotype(g) != ""


func phenotype_of(g: String) -> String:
	var n := normalize_genotype(g)
	assert(n != "", "Invalid genotype %s for gene %s" % [g, key])
	return phenotypes[n]


func is_lethal(g: String) -> bool:
	return lethal.has(normalize_genotype(g))


func is_homozygous(g: String) -> bool:
	return g[0] == g[1]


# "homozygous dominant" / "homozygous recessive" / "heterozygous" for complete dominance;
# "homozygous" / "heterozygous" otherwise (dominant/recessive have no meaning there).
func zygosity(g: String) -> String:
	var n := normalize_genotype(g)
	if n[0] != n[1]:
		return "heterozygous"
	if dominance != COMPLETE:
		return "homozygous"
	return "homozygous dominant" if n[0] == alleles[0] else "homozygous recessive"


# All genotypes in canonical order, e.g. ["RR", "Rr", "rr"].
func genotype_order() -> Array:
	var out := []
	for i in alleles.size():
		for j in range(i, alleles.size()):
			out.append(alleles[i] + alleles[j])
	return out


func _unique_values_in_genotype_order() -> Array:
	var out := []
	for g in genotype_order():
		if phenotypes.has(g) and not out.has(phenotypes[g]):
			out.append(phenotypes[g])
	return out
