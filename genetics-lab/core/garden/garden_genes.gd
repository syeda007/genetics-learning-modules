# Genes used by the training garden and garden game, grouped into the four ASU
# inheritance categories (verified from the ASU how-to-play and game-menu pages):
#   complete dominance · incomplete dominance · codominance & lethal alleles · mutations
#
# ASU uses one flower-colour gene for everything. Pea flower colour only shows complete
# dominance, so each category uses a pea example that genuinely shows that pattern:
#   flower    Pea flower colour P/p (real, complete dominance)
#   starch    Starch-grain size controlled by the pea R gene (real: RR large, Rr intermediate,
#             rr small grains; the same gene that makes seeds round or wrinkled)
#   marker    A codominant DNA marker seen as bands on a gel (a MODEL of real codominant
#             markers used in pea genetics; labelled as a model in the app)
#   seedling  Chlorophyll-deficient (albino) seedlings: a real type of recessive lethal
#             mutation in plants; cc seedlings die when the seed's food runs out
#   mflower   Flower colour with rare spontaneous mutation (rate exaggerated for play)
extends Reference

const Gene = preload("res://core/genetics/gene.gd")

const CATEGORIES = ["complete", "incomplete", "codominance", "mutation"]

const CATEGORY_INFO = {
	"complete": {
		"name": "Complete dominance", "genes": ["flower"],
		"starters": ["flower:PP", "flower:pp"],
		"about": "One allele (dominant) completely hides the other. Pea flower colour: P (purple) is dominant over p (white).",
	},
	"incomplete": {
		"name": "Incomplete dominance", "genes": ["starch"],
		"starters": ["starch:RR", "starch:rr"],
		"about": "The heterozygote is in between. Look at the starch grains inside pea seeds under a microscope: RR large, Rr intermediate, rr small.",
	},
	"codominance": {
		"name": "Codominance & lethal alleles", "genes": ["marker", "seedling"],
		"starters": ["marker:SS", "marker:LL", "seedling:CC", "seedling:Cc"],
		"about": "Codominance: both alleles show, like a DNA marker where a heterozygote has BOTH bands. Lethal allele: albino (cc) seedlings cannot make chlorophyll and die.",
	},
	"mutation": {
		"name": "Mutations", "genes": ["mflower"],
		"starters": ["mflower:pp", "mflower:Pp"],
		"about": "A mutation is a rare, random change in DNA. Here a white allele (p) sometimes mutates into a working purple allele (P). The rate is made much higher than in nature so you can see it.",
	},
}

# Chance per gamete that a p allele mutates to P in the mutation category.
# Real mutation rates are far lower (often around 1 in 100,000 per gene or less).
const MUTATION_RATE = 0.04

const DEFS = {
	"flower": {"key": "flower", "name": "Flower colour", "alleles": ["P", "p"],
		"dominant_phenotype": "Purple", "recessive_phenotype": "White",
		"info": {"display": "plant", "category": "complete", "real": true}},
	"starch": {"key": "starch", "name": "Starch grains", "alleles": ["R", "r"],
		"dominance": "incomplete",
		"phenotypes": {"RR": "Large grains", "Rr": "Intermediate grains", "rr": "Small grains"},
		"phenotype_order": ["Large grains", "Intermediate grains", "Small grains"],
		"info": {"display": "seed", "category": "incomplete", "real": true}},
	"marker": {"key": "marker", "name": "DNA marker (model)", "alleles": ["S", "L"],
		"dominance": "codominant",
		"phenotypes": {"SS": "Short band", "SL": "Both bands", "LL": "Long band"},
		"phenotype_order": ["Short band", "Both bands", "Long band"],
		"info": {"display": "gel", "category": "codominance", "real": false}},
	"seedling": {"key": "seedling", "name": "Seedling colour", "alleles": ["C", "c"],
		"dominant_phenotype": "Green", "recessive_phenotype": "Albino (dies)",
		"lethal": ["cc"],
		"info": {"display": "seedling", "category": "codominance", "real": true}},
	"mflower": {"key": "mflower", "name": "Flower colour", "alleles": ["P", "p"],
		"dominant_phenotype": "Purple", "recessive_phenotype": "White",
		"info": {"display": "plant", "category": "mutation", "real": true}},
}


static func gene(key: String) -> Reference:
	assert(DEFS.has(key), "Unknown garden gene " + key)
	return Gene.new(DEFS[key])


static func category_of_gene(gene_key: String) -> String:
	return DEFS[gene_key].info.category


static func split_key(k: String) -> Array:
	return Array(k.split(":"))


static func make_key(gene_key: String, genotype: String) -> String:
	return gene_key + ":" + genotype


# Every collectable variety (gene:genotype), in display order.
static func all_varieties() -> Array:
	var out = []
	for cat in CATEGORIES:
		for gk in CATEGORY_INFO[cat].genes:
			var g = gene(gk)
			for geno in g.genotype_order():
				out.append(make_key(gk, geno))
	return out


static func can_be_parent(k: String) -> bool:
	var p = split_key(k)
	return not gene(p[0]).is_lethal(p[1])
