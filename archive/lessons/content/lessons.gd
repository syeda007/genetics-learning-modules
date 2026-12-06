# Lesson content. Order follows the ASU "Garden Gene Genius" introduction (A bit about
# genes -> pairs of alleles -> types of dominance -> chances -> Punnett squares -> ratios ->
# random chance -> summary), with Mendel's pea material from the user-supplied KV Class 12
# notes (Mendel's experiments, making a cross, test cross, Mendel's laws).
# source: "ASU" = verified ASU intro text; "PDF" = user-supplied notes; "ext" = requested extension.
extends Reference

const LESSONS = [
	{
		"title": "Meet Mendel's pea", "source": "PDF", "visual": "mendel",
		"body": "Gregor Mendel, the 'father of genetics', crossed garden pea plants ([i]Pisum sativum[/i]) for 7 years (1856–1863).\n\nHe chose peas because they have clear [b]contrasting traits[/b], they are easy to grow, and their flowers normally pollinate themselves, so he could keep [b]true-breeding[/b] lines. He studied [b]seven characters[/b], each with two forms: one dominant, one recessive.",
		"deeper": "A [b]character[/b] is a heritable feature (seed shape). A [b]trait[/b] is one form of it (round or wrinkled). Mendel counted thousands of plants, which let him see the ratios that others had missed.",
		"try": {"label": "Inspect a pea plant", "screen": "inspector", "params": {}},
	},
	{
		"title": "Genes and alleles", "source": "ASU", "visual": "alleles",
		"body": "DNA is the instruction manual for building an organism. A [b]gene[/b] is the part of the DNA that controls one character. Each gene sits at a fixed place called its [b]locus[/b].\n\nMost cells carry [b]two copies[/b] of each gene: one from each parent. Different versions of a gene are called [b]alleles[/b]. Each allele is written as a single letter.",
		"deeper": "In this lab every character is controlled by a single gene. Many real characters (like human eye colour) involve several genes.",
	},
	{
		"title": "Genotype and phenotype", "source": "ASU", "visual": "genotype",
		"body": "The pair of alleles an individual carries is its [b]genotype[/b] (think gen-otype = gen-etics). The trait you can see is its [b]phenotype[/b] (think ph-enotype = ph-ysical).\n\nIf the two alleles are the same (TT or tt) the pair is [b]homozygous[/b]. If they are different (Tt) it is [b]heterozygous[/b].\n\nTap the genotypes below and watch the plant.",
		"deeper": "Notice that TT and Tt plants look the same. Two plants can share a phenotype but have different genotypes. Only breeding (for example a test cross) can tell them apart.",
		"try": {"label": "Change genotypes on a real plant", "screen": "inspector", "params": {}},
	},
	{
		"title": "Types of dominance", "source": "ASU", "visual": "dominance",
		"body": "[b]Complete dominance:[/b] the dominant allele completely hides the recessive one. All seven of Mendel's pea characters work this way.\n\n[b]Incomplete dominance:[/b] the heterozygote is in between the two parents.\n\n[b]Codominance:[/b] both alleles show at the same time, side by side.",
		"deeper": "Dominance depends on what you measure. Rr pea seeds [b]look[/b] round (complete dominance), but under a microscope their starch grains are [b]intermediate[/b] in size between RR and rr seeds (incomplete dominance). Lethal alleles: some mutations stop seedlings making chlorophyll; seedlings with two copies die when the food stored in the seed runs out.",
	},
	{
		"title": "Making a cross", "source": "PDF", "visual": "cross_steps",
		"body": "Pea flowers usually pollinate themselves. To cross two chosen plants, Mendel:\n\n[b]1.[/b] chose two parents with contrasting traits;\n[b]2.[/b] removed the anthers from a young flower of one parent ([b]emasculation[/b]);\n[b]3.[/b] brushed pollen from the other parent onto its stigma ([b]pollination[/b]) and covered the flower;\n[b]4.[/b] collected the seeds and grew them.",
		"deeper": "The plant that receives the pollen is the seed (female) parent; the plant that gives pollen is the pollen (male) parent. The first offspring are the [b]F1[/b] generation; crossing F1 plants gives the [b]F2[/b].",
		"try": {"label": "Make Mendel's first cross", "screen": "cross_lab", "params": {"preset": 0, "step": 1}},
	},
	{
		"title": "Punnett squares", "source": "ASU", "visual": "punnett",
		"body": "A [b]Punnett square[/b] shows every way the parents' alleles can combine. Parent 1's alleles go along the [b]top[/b] (one per column); Parent 2's go down the [b]left side[/b] (one per row). Each allele is equally likely to be passed on. Fill each box with one letter from its column and one from its row.",
		"deeper": "Each of the four boxes has a 1 in 4 chance (25%). Write the dominant (capital) letter first: Tt, never tT.",
	},
	{
		"title": "Genotype and phenotype ratios", "source": "ASU", "visual": "ratios",
		"body": "Count the boxes to get [b]ratios[/b]. The [b]genotypic ratio[/b] counts allele pairs; the [b]phenotypic ratio[/b] counts visible traits.\n\nIf both parents are homozygous for the same allele, every offspring is the same: a [b]true-breeding cross[/b], ratio 1. Two heterozygous parents give the most variety: 1 : 2 : 1 genotypes and, with complete dominance, 3 : 1 phenotypes.",
		"deeper": "A [b]test cross[/b] crosses a dominant-looking plant with a homozygous recessive one. If ANY recessive offspring appear (about 1 : 1), the parent must have been heterozygous.",
		"try": {"label": "Cross the F1 hybrids", "screen": "cross_lab", "params": {"preset": 1, "step": 1}},
	},
	{
		"title": "Mendel's three laws", "source": "PDF", "visual": "laws",
		"body": "[b]1. Law of dominance:[/b] characters are controlled by paired factors (genes); in a heterozygote one allele dominates the other.\n\n[b]2. Law of segregation:[/b] the two alleles separate when gametes form, so each gamete carries only one.\n\n[b]3. Law of independent assortment:[/b] alleles of different genes are sorted into gametes independently, so new combinations appear.",
		"deeper": "Independent assortment is why a dihybrid cross RrYy × RrYy gives 9 : 3 : 3 : 1. That is simply (3 : 1) × (3 : 1). It holds for genes that are inherited independently, like the seed-shape and seed-colour genes Mendel used.",
		"try": {"label": "Try the dihybrid cross", "screen": "cross_lab", "params": {"preset": 4, "step": 1}},
	},
	{
		"title": "Random chance", "source": "ASU", "visual": "chance",
		"body": "A Punnett square gives the [b]expected[/b] chances. Real offspring get their alleles by chance, so the numbers you actually [b]observe[/b] can differ, especially in small samples.\n\nGrow a small and a large group below. The bigger the group, the closer it usually gets to 75% : 25%.",
		"deeper": "A Punnett square shows every possible outcome except one: it cannot predict [b]mutations[/b], which are rare, sudden changes in DNA.",
	},
	{
		"title": "Summary", "source": "ASU", "visual": "summary",
		"body": "",
		"deeper": "",
		"try": {"label": "Go to the cross laboratory", "screen": "cross_lab", "params": {}},
	},
]

const SUMMARY = [
	"Alleles are versions of the same gene, written as single letters.",
	"Two alleles make the genotype (e.g. Tt); the trait you see is the phenotype (e.g. tall).",
	"Same alleles = homozygous (TT, tt). Different alleles = heterozygous (Tt).",
	"Complete dominance: the dominant allele hides the recessive one.",
	"Incomplete dominance: the heterozygote is in between. Codominance: both show.",
	"A Punnett square predicts offspring: Parent 1 on top, Parent 2 on the left.",
	"Each box of a 2 × 2 square is a 1/4 chance; of a 4 × 4 square, 1/16.",
	"The boxes give genotype and phenotype ratios, e.g. 1 : 2 : 1 and 3 : 1.",
	"A true-breeding cross: both parents homozygous for the same allele.",
	"Real results vary by chance around the expected ratio.",
]
