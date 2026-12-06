# Mendel's own F2 counts (Mendel 1866, "Versuche über Pflanzen-Hybriden"; English translation
# "Experiments in Plant Hybridization"). F2 = offspring of self-pollinated F1 hybrids, the
# same as crossing two heterozygotes. Counts are in the order dominant, recessive.
# The seed-coat colour count stands for flower colour (purple flowers go with grey-brown seed
# coats, white flowers with white seed coats: one gene, A).
extends Reference

const MONO = {
	"seed_shape": {"counts": [5474, 1850], "note": "round : wrinkled seeds"},
	"seed_colour": {"counts": [6022, 2001], "note": "yellow : green seeds"},
	"flower_colour": {"counts": [705, 224], "note": "coloured : white (seed coats / flowers)"},
	"pod_shape": {"counts": [882, 299], "note": "inflated : constricted pods"},
	"pod_colour": {"counts": [428, 152], "note": "green : yellow pods"},
	"flower_position": {"counts": [651, 207], "note": "axial : terminal flowers"},
	"stem_length": {"counts": [787, 277], "note": "tall : dwarf plants"},
}

# Dihybrid F2 (RrYy selfed): round yellow, round green, wrinkled yellow, wrinkled green.
const DIHYBRID = {"traits": ["seed_shape", "seed_colour"], "counts": [315, 108, 101, 32],
	"note": "round yellow : round green : wrinkled yellow : wrinkled green"}


# Mendel's counts for this cross, in the order of result.phenotypes, or [] if none.
static func counts_for(result: Dictionary) -> Array:
	var keys = []
	for g in result.genes:
		keys.append(g.key)
	var het = true
	for g in result.genes:
		var a = result.parent1.by_gene[g.key]
		var b = result.parent2.by_gene[g.key]
		if a[0] == a[1] or b[0] == b[1]:
			het = false
	if not het:
		return []
	if keys.size() == 1 and MONO.has(keys[0]):
		return MONO[keys[0]].counts
	if keys.size() == 2 and keys.has("seed_shape") and keys.has("seed_colour"):
		# result.phenotypes order follows gene order; map Mendel's order onto it
		var m = {"Round, Yellow": 315, "Round, Green": 108, "Wrinkled, Yellow": 101, "Wrinkled, Green": 32,
			"Yellow, Round": 315, "Green, Round": 108, "Yellow, Wrinkled": 101, "Green, Wrinkled": 32}
		var out = []
		for p in result.phenotypes:
			out.append(m.get(p.key, 0))
		return out
	return []


static func note_for(result: Dictionary) -> String:
	if result.genes.size() == 2:
		return DIHYBRID.note
	return MONO[result.genes[0].key].note
