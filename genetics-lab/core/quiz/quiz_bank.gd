# Quiz and pre-quiz questions. ASU's quiz structure is verified (6 questions, 10 points
# each, up to 5 attempts); ASU's actual questions could not be verified, so every
# question here was written for this lab. Computed questions take their answers from
# the genetics engine, so the answer key cannot drift from the Punnett squares.
#
# Question: {id, type, q, choices[4], answer (index), why[4] (feedback per choice)}
extends Reference

const Cross = preload("res://core/genetics/cross.gd")
const Pea = preload("res://core/genetics/pea_traits.gd")

const TYPES = {
	"knowledge": "Key idea",
	"punnett": "Punnett square",
	"critical": "Think it through",
	"general": "Genetics in general",
}

const STATIC = [
	{"id": "k1", "type": "knowledge", "q": "What is an allele?",
		"choices": ["A different version of the same gene", "A whole chromosome", "A type of cell", "The trait you can see"],
		"answer": 0,
		"why": ["Correct. A gene for flower colour has two versions in peas: P (purple) and p (white).",
			"A chromosome holds many genes. An allele is one version of one gene.",
			"Cells contain genes, but an allele is a version of a gene, not a cell.",
			"The trait you can see is the phenotype."]},
	{"id": "k2", "type": "knowledge", "q": "A pea plant has the genotype Tt. What does 'heterozygous' mean here?",
		"choices": ["Its two alleles are the same", "Its two alleles are different", "It has no alleles for height", "It can only make T gametes"],
		"answer": 1,
		"why": ["Two identical alleles (TT or tt) is homozygous.",
			"Correct. 'Hetero' means different: one T and one t.",
			"Every pea plant has two alleles for each gene.",
			"A Tt plant makes T gametes and t gametes in equal numbers."]},
	{"id": "k3", "type": "knowledge", "q": "Which word describes what an organism looks like?",
		"choices": ["Genotype", "Allele", "Phenotype", "Gamete"],
		"answer": 2,
		"why": ["The genotype is the pair of alleles (for example Rr), not the look.",
			"An allele is one version of a gene.",
			"Correct. Phenotype is the visible (or measurable) trait, like round seeds.",
			"A gamete is a sex cell (pollen or egg cell)."]},
	{"id": "k4", "type": "knowledge", "q": "How many alleles for each gene does a single gamete (pollen or egg cell) carry?",
		"choices": ["None", "One", "Two", "Four"],
		"answer": 1,
		"why": ["Gametes do carry alleles; that is how genes reach the next generation.",
			"Correct. The two alleles separate when gametes form (law of segregation), so each gamete gets one.",
			"Two alleles is what the parent plant has; the gamete gets only one of them.",
			"Four would be far too many. One per gene."]},
	{"id": "k5", "type": "knowledge", "q": "In incomplete dominance, what does the heterozygote look like?",
		"choices": ["Exactly like the dominant parent", "Exactly like the recessive parent", "In between the two homozygotes", "Showing both forms side by side"],
		"answer": 2,
		"why": ["That is complete dominance.",
			"A recessive form only shows when two recessive alleles are present.",
			"Correct. Example: pea starch grains. RR large, Rr intermediate, rr small.",
			"Both forms showing together is codominance."]},
	{"id": "k6", "type": "knowledge", "q": "In codominance, what does the heterozygote show?",
		"choices": ["Only the dominant form", "A blend of the two forms", "Both forms fully, at the same time", "Neither form"],
		"answer": 2,
		"why": ["That is complete dominance.",
			"A blend is incomplete dominance.",
			"Correct. Example: a DNA marker where the heterozygote has both bands on a gel.",
			"In codominance both alleles are expressed."]},
	{"id": "k7", "type": "knowledge", "q": "Mendel's law of independent assortment says that...",
		"choices": ["The two alleles of a gene separate into different gametes", "Alleles of different genes are sorted into gametes independently", "Dominant alleles are more common", "Genes never change"],
		"answer": 1,
		"why": ["That is the law of segregation.",
			"Correct. Seed shape alleles do not affect which seed colour allele a gamete gets. That is why RrYy makes four gamete types equally.",
			"Dominance says nothing about how common an allele is.",
			"Genes can change; that is a mutation."]},
	{"id": "k8", "type": "knowledge", "q": "Mendel's law of dominance says that in a heterozygote...",
		"choices": ["Both alleles disappear", "One allele can hide the other", "The plant cannot reproduce", "The alleles join into one"],
		"answer": 1,
		"why": ["Both alleles are still there and are passed on.",
			"Correct. In Rr peas the R allele hides r, so the seed is round.",
			"Heterozygotes reproduce normally.",
			"Alleles stay separate; that is why recessive traits can reappear."]},
	{"id": "k9", "type": "knowledge", "q": "What is a 'true-breeding' plant?",
		"choices": ["A plant that always produces offspring like itself when self-pollinated", "A plant with the dominant phenotype", "Any heterozygous plant", "A plant that has mutated"],
		"answer": 0,
		"why": ["Correct. True-breeding plants are homozygous, so all their gametes carry the same allele.",
			"A dominant-looking plant may be heterozygous and give some recessive offspring.",
			"A heterozygote (like Pp) does not breed true: its offspring vary.",
			"A mutation is a change in DNA, not the meaning of true-breeding."]},
	{"id": "k10", "type": "knowledge", "q": "Why did Mendel choose garden peas?",
		"choices": ["They grow in the dark", "They have clear either-or traits and he could control pollination", "They have only one gene", "They cannot self-pollinate"],
		"answer": 1,
		"why": ["Peas need light like other green plants.",
			"Correct. Traits like round vs wrinkled are easy to score, and he could self-pollinate or cross-pollinate by hand.",
			"Peas have tens of thousands of genes; Mendel studied seven traits.",
			"Peas normally self-pollinate, which helped Mendel get true-breeding lines."]},
	{"id": "c1", "type": "critical", "q": "Two purple-flowered pea plants produce a white-flowered offspring. What must be true?",
		"choices": ["Both parents are PP", "Both parents are Pp", "One parent is pp", "A mistake was made"],
		"answer": 1,
		"why": ["PP × PP can only give PP offspring, which are purple.",
			"Correct. White is pp, so each parent gave a p. Purple parents carrying p must be Pp.",
			"A pp parent would have white flowers, but both parents are purple.",
			"No mistake: hidden recessive alleles reappear like this."]},
	{"id": "c2", "type": "critical", "q": "You want to know if a tall pea plant is TT or Tt. Which plant should you cross it with?",
		"choices": ["Another tall plant", "A dwarf plant (tt)", "A TT plant", "No cross can tell"],
		"answer": 1,
		"why": ["Crossing two tall plants can hide the answer.",
			"Correct. This is a test cross. If any dwarf offspring appear, the tall plant must be Tt.",
			"With a TT partner every offspring is tall, whatever the plant is.",
			"A test cross with tt tells you."]},
	{"id": "c3", "type": "critical", "q": "A Cc × Cc cross gives albino (cc) seedlings that die. Among the seedlings that SURVIVE, what fraction are carriers (Cc)?",
		"choices": ["1/4", "1/2", "2/3", "3/4"],
		"answer": 2,
		"why": ["1/4 is the fraction of ALL seedlings that are albino.",
			"1/2 is the fraction of all seedlings that are Cc, before the albinos die.",
			"Correct. Survivors are CC : Cc = 1 : 2, so 2 of every 3 survivors are carriers.",
			"3/4 is the fraction that survive, not the fraction of survivors that are carriers."]},
	{"id": "c4", "type": "critical", "q": "A pp × pp cross gives a purple-flowered plant. What is the most likely explanation?",
		"choices": ["Purple is recessive", "A mutation changed a p allele into P", "Both parents were Pp", "Gametes carry two alleles"],
		"answer": 1,
		"why": ["Purple is dominant in peas.",
			"Correct. The Punnett square predicts only pp; a new P allele must have appeared by mutation.",
			"Pp parents would have purple flowers, not white.",
			"Gametes carry one allele per gene."]},
	{"id": "c5", "type": "critical", "q": "You grow 8 seeds from an Rr × Rr cross and get 8 round, 0 wrinkled. Was the 3 : 1 prediction wrong?",
		"choices": ["Yes, the prediction failed", "No, small samples often differ from the expected ratio", "Yes, so the parents must be RR", "No, because wrinkled is dominant"],
		"answer": 1,
		"why": ["A ratio is a probability, not a promise for a small sample.",
			"Correct. The chance of 8 round in a row is (3/4)^8, about 10%. Bigger samples get closer to 3 : 1.",
			"This result is unlikely but quite possible with Rr parents.",
			"Round is dominant over wrinkled."]},
	{"id": "c6", "type": "critical", "q": "Seeds from an Rr × Rr cross look 3 round : 1 wrinkled, but under a microscope the starch grains are 1 large : 2 intermediate : 1 small. Why?",
		"choices": ["The microscope is wrong", "The same gene can be dominant for one trait and incomplete for another", "There are two different genes", "Mutation"],
		"answer": 1,
		"why": ["Both observations are real.",
			"Correct. For seed shape R hides r, but grain size shows the heterozygote in between. Dominance depends on which trait you look at.",
			"It is one gene: R, the starch-branching enzyme gene.",
			"No mutation is needed to explain this."]},
	{"id": "g1", "type": "general", "q": "Who is known as the father of genetics?",
		"choices": ["Charles Darwin", "Gregor Mendel", "Louis Pasteur", "Rosalind Franklin"],
		"answer": 1,
		"why": ["Darwin developed the theory of evolution by natural selection.",
			"Correct. Gregor Mendel published his pea experiments in 1866.",
			"Pasteur worked on microbes and vaccines.",
			"Franklin's X-ray images helped reveal the structure of DNA."]},
	{"id": "g2", "type": "general", "q": "What is a mutation?",
		"choices": ["A change in the DNA sequence", "Any cross between two plants", "A dominant allele", "A Punnett square"],
		"answer": 0,
		"why": ["Correct. Mutations are rare, random changes in DNA. They create new alleles.",
			"A cross is breeding two parents.",
			"Dominance describes how alleles interact, not how they arise.",
			"A Punnett square is a tool for predicting crosses."]},
	{"id": "g3", "type": "general", "q": "What is a lethal allele?",
		"choices": ["An allele that causes death when present in the right combination", "An allele that only exists in animals", "Any recessive allele", "A dominant allele for size"],
		"answer": 0,
		"why": ["Correct. Example: albino seedlings (cc) cannot make chlorophyll and die.",
			"Lethal alleles exist in plants, animals and other organisms.",
			"Most recessive alleles are harmless, like p for white flowers.",
			"Lethality is about survival, not size."]},
	{"id": "g4", "type": "general", "q": "Where are genes found?",
		"choices": ["In DNA, on chromosomes", "Only in seeds", "In the soil", "Only in flowers"],
		"answer": 0,
		"why": ["Correct. Genes are stretches of DNA carried on chromosomes in nearly every cell.",
			"Every living cell of the plant carries its genes, not just seeds.",
			"Soil does not carry the plant's genes.",
			"Leaf, root and stem cells carry genes too."]},
]


# ----------------------------------------------------------------------------- computed

# Generated questions; answers always come from Cross.cross.
static func _computed(rng: RandomNumberGenerator) -> Array:
	var out = []
	var traits = Pea.ORDER
	var t = traits[rng.randi_range(0, traits.size() - 1)]
	var g = Pea.gene(t)
	var D = g.alleles[0]
	var r = g.alleles[1]
	var dom = g.phenotype_of(D + D)
	var rec = g.phenotype_of(r + r)

	# 1. phenotype percentage of a monohybrid cross
	var crosses = [[D + r, D + r], [D + r, r + r], [D + D, r + r], [D + D, D + r]]
	var pick = crosses[rng.randi_range(0, crosses.size() - 1)]
	var res = Cross.cross([g], pick[0], pick[1])
	var pct = Cross.probability_of_phenotype(res, rec) * 100.0
	out.append(_numeric("p_pct", "punnett",
		"In peas, %s (%s) is dominant over %s (%s). What percentage of offspring from %s × %s are expected to be %s?" % [dom.to_lower(), D, rec.to_lower(), r, pick[0], pick[1], rec.to_lower()],
		pct, [0.0, 25.0, 50.0, 75.0, 100.0], "%",
		"Draw the Punnett square for %s × %s. %s needs %s%s; count those boxes out of 4." % [pick[0], pick[1], rec, r, r]))

	# 2. genotypic ratio
	res = Cross.cross([g], D + r, D + r)
	out.append(_choice("p_gratio", "punnett",
		"What is the expected GENOTYPE ratio of %s × %s?" % [D + r, D + r],
		res.genotypic_ratio, ["1:2:1", "3:1", "1:1", "9:3:3:1"],
		"Genotypes: 1 %s : 2 %s : 1 %s. The phenotype ratio is 3 : 1 because %s hides %s." % [D + D, D + r, r + r, D, r]))

	# 3. dihybrid fraction
	var di = Cross.cross(Pea.genes(["seed_shape", "seed_colour"]), "RrYy", "RrYy")
	var wanted = [["Round", "Yellow"], ["Round", "Green"], ["Wrinkled", "Yellow"], ["Wrinkled", "Green"]]
	var w = wanted[rng.randi_range(0, 3)]
	var f = Cross.probability_of_phenotype(di, w[0] + ", " + w[1])
	out.append(_choice("p_di", "punnett",
		"RrYy × RrYy (seed shape and seed colour). What fraction of seeds are expected to be %s and %s?" % [w[0].to_lower(), w[1].to_lower()],
		Cross.fraction(int(round(f * 16)), 16), ["9/16", "3/16", "1/16", "1/4"],
		"Multiply the two single-gene chances: %s × %s. Out of 16 boxes, count the %s %s ones." % [
			"3/4" if w[0] == "Round" else "1/4", "3/4" if w[1] == "Yellow" else "1/4", w[0].to_lower(), w[1].to_lower()]))

	# 4. missing parent
	var t2 = traits[rng.randi_range(0, traits.size() - 1)]
	var g2 = Pea.gene(t2)
	var D2 = g2.alleles[0]
	var r2 = g2.alleles[1]
	var dom2 = g2.phenotype_of(D2 + D2).to_lower()
	var rec2 = g2.phenotype_of(r2 + r2).to_lower()
	out.append(_choice("p_parent", "critical",
		"%s %s pea plant crossed with a %s plant (%s) gives about half %s and half %s offspring. What is the genotype of the %s parent?" % [
			"An" if "aeiou".find(dom2[0]) >= 0 else "A", dom2, rec2, r2 + r2, dom2, rec2, dom2],
		D2 + r2, [D2 + D2, D2 + r2, r2 + r2, D2],
		"Half the offspring are %s (%s), so the %s parent must give %s half the time: it is %s." % [rec2, r2 + r2, dom2, r2, D2 + r2]))

	# 5. gamete count
	var gk = ["Rr", "RrYy", "RRYy", "RrYyTt"][rng.randi_range(0, 3)]
	var keys = ["seed_shape", "seed_colour", "stem_length"].slice(0, gk.length() / 2 - 1)
	var gp = Cross.parse_parent(Pea.genes(keys), gk)
	var ng = Cross.gamete_summary(Pea.genes(keys), gp.by_gene).size()
	out.append(_numeric("p_gam", "punnett",
		"How many DIFFERENT types of gamete can a %s plant make?" % gk,
		float(ng), [1.0, 2.0, 4.0, 8.0, 16.0], "",
		"Each heterozygous gene doubles the number of gamete types; a homozygous gene adds nothing. %s has %d heterozygous gene(s)." % [gk, int(round(log(ng) / log(2)))]))
	return out


static func _numeric(id, type, q, value: float, pool: Array, unit: String, explain: String) -> Dictionary:
	var opts = [value]
	for v in pool:
		if opts.size() >= 4:
			break
		if v != value:
			opts.append(v)
	var labels = []
	for v in opts:
		labels.append(_fmt(v) + unit)
	return _choice(id, type, q, labels[0], labels, explain)


static func _fmt(v: float) -> String:
	if v == int(v):
		return str(int(v))
	return str(v)


static func _choice(id, type, q, answer: String, pool: Array, explain: String) -> Dictionary:
	var choices = [answer]
	for c in pool:
		if choices.size() >= 4:
			break
		if not choices.has(c):
			choices.append(c)
	var why = []
	for c in choices:
		if c == answer:
			why.append("Correct. " + explain)
		else:
			why.append("Not quite. " + explain)
	return {"id": id, "type": type, "q": q, "choices": choices, "answer": 0, "why": why, "computed": true}


# ----------------------------------------------------------------------------- draw

# Draw n questions mixing static and computed ones, with choices shuffled.
static func draw(n: int, rng_seed: int) -> Array:
	var rng = RandomNumberGenerator.new()
	rng.seed = rng_seed
	var pool = STATIC.duplicate(true)
	var comp = _computed(rng)
	_shuffle(pool, rng)
	_shuffle(comp, rng)
	var n_comp = int(min(comp.size(), max(2, n / 3)))
	var picked = comp.slice(0, n_comp - 1) if n_comp > 0 else []
	for q in pool:
		if picked.size() >= n:
			break
		picked.append(q)
	_shuffle(picked, rng)
	var out = []
	for q in picked:
		out.append(_shuffle_choices(q, rng))
	return out


static func all_questions(rng_seed: int) -> Array:
	var rng = RandomNumberGenerator.new()
	rng.seed = rng_seed
	return STATIC.duplicate(true) + _computed(rng)


static func _shuffle(a: Array, rng: RandomNumberGenerator) -> void:
	for i in range(a.size() - 1, 0, -1):
		var j = rng.randi_range(0, i)
		var tmp = a[i]
		a[i] = a[j]
		a[j] = tmp


static func _shuffle_choices(q: Dictionary, rng: RandomNumberGenerator) -> Dictionary:
	var idx = range(q.choices.size())
	_shuffle(idx, rng)
	var c = []
	var w = []
	var ans = 0
	for k in idx.size():
		c.append(q.choices[idx[k]])
		w.append(q.why[idx[k]])
		if idx[k] == q.answer:
			ans = k
	var out = q.duplicate(true)
	out.choices = c
	out.why = w
	out.answer = ans
	return out
