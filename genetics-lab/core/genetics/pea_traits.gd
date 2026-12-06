# Mendel's seven contrasting characters of the garden pea (Pisum sativum).
# All seven show complete dominance at the visible (phenotype) level.
#
# Teaching notation: one distinct letter per trait so a dihybrid genotype is unambiguous
# (e.g. RrYy). These are classroom symbols. The historical/molecular locus names differ
# and are kept separately in info.locus for the "Deeper" explanations.
# Locus names follow Reid & Ross (2011), "Mendel's genes: toward a full molecular
# characterization", Genetics 189:3-10. Only loci whose molecular identity that review
# reports as established are given a gene product.
extends Reference

const Gene = preload("res://core/genetics/gene.gd")

const ORDER := [
	"seed_shape", "seed_colour", "flower_colour", "pod_shape",
	"pod_colour", "flower_position", "stem_length",
]

const DEFS := {
	"seed_shape": {
		"key": "seed_shape", "name": "Seed shape", "alleles": ["R", "r"],
		"allele_labels": {"R": "round", "r": "wrinkled"},
		"dominant_phenotype": "Round", "recessive_phenotype": "Wrinkled",
		"info": {"organ": "seed", "locus": "R",
			"product": "Starch-branching enzyme I (SBEI)"},
	},
	"seed_colour": {
		"key": "seed_colour", "name": "Seed colour", "alleles": ["Y", "y"],
		"allele_labels": {"Y": "yellow", "y": "green"},
		"dominant_phenotype": "Yellow", "recessive_phenotype": "Green",
		"info": {"organ": "seed", "locus": "I",
			"product": "Stay-green (SGR) protein, chlorophyll breakdown"},
	},
	"flower_colour": {
		"key": "flower_colour", "name": "Flower colour", "alleles": ["P", "p"],
		"allele_labels": {"P": "purple", "p": "white"},
		"dominant_phenotype": "Purple", "recessive_phenotype": "White",
		"info": {"organ": "flower", "locus": "A",
			"product": "bHLH transcription factor (anthocyanin pathway)"},
	},
	"pod_shape": {
		"key": "pod_shape", "name": "Pod shape", "alleles": ["I", "i"],
		"allele_labels": {"I": "inflated", "i": "constricted"},
		"dominant_phenotype": "Inflated", "recessive_phenotype": "Constricted",
		"info": {"organ": "pod", "locus": "V or P (which one Mendel used is uncertain)"},
	},
	"pod_colour": {
		"key": "pod_colour", "name": "Pod colour", "alleles": ["G", "g"],
		"allele_labels": {"G": "green", "g": "yellow"},
		"dominant_phenotype": "Green", "recessive_phenotype": "Yellow",
		"info": {"organ": "pod", "locus": "Gp"},
	},
	"flower_position": {
		"key": "flower_position", "name": "Flower position", "alleles": ["A", "a"],
		"allele_labels": {"A": "axial", "a": "terminal"},
		"dominant_phenotype": "Axial", "recessive_phenotype": "Terminal",
		"info": {"organ": "plant", "locus": "Fa"},
	},
	"stem_length": {
		"key": "stem_length", "name": "Stem length", "alleles": ["T", "t"],
		"allele_labels": {"T": "tall", "t": "dwarf"},
		"dominant_phenotype": "Tall", "recessive_phenotype": "Dwarf",
		"info": {"organ": "plant", "locus": "Le",
			"product": "Gibberellin 3-oxidase (GA biosynthesis)"},
	},
}

static func gene(key: String) -> Reference:
	assert(DEFS.has(key), "Unknown pea trait: %s" % key)
	return Gene.new(DEFS[key])

static func genes(keys: Array) -> Array:
	var out := []
	for k in keys:
		out.append(gene(k))
	return out

static func all_genes() -> Array:
	return genes(ORDER)
