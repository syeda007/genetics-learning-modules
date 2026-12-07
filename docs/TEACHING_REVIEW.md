# Teaching review: does each part help students learn?

Written 2026-12-06, in the role of an MSc genetics lecturer reviewing the app for postgraduate students who are new to genetics.
The question asked of every screen was: **what does the student learn here that they could not learn faster another way?**
Anything that only added clicks, reading or admin was cut or merged.

## 1. What was there, and the verdict

| Part | Verdict | Why | Change |
|---|---|---|---|
| Specimen bench (3D plant, 7 traits, alleles) | **Keep** | Links genotype to a visible phenotype. Shows the key distinction: pod traits belong to the mother, seed traits to the next generation. | When a pod opens, its peas are now shown large in the card (tap one to see its genotype). The card also shows the ratio expected when the plant pollinates itself. |
| Cross laboratory (6 steps with "Next") | **Replace** | The causal chain (alleles → gametes → square → ratio → offspring) was split over 6 screens, so students never saw cause and effect together. Changing a parent meant starting again. | New **Cross bench**: the whole chain on one screen. Change any allele and everything updates at once. Old screen kept in `genetics-lab/archive/cross_lab/`. |
| Ratios shown only as "3:1" | **Expand** | Exams ask for fractions, percentages and probabilities, and for the product rule. A ratio alone does not teach these. | Genotype and phenotype tables (boxes, fraction, %). The product rule is worked out with the cross's own numbers. For dihybrids, each phenotype is shown as the product of two single-gene probabilities (3/4 × 3/4 = 9/16). |
| Gamete probabilities | **Add** | Students often treat the Punnett square as a drawing, not a probability table. | Each gamete header shows its probability (1/2, 1/4). Tapping a box shows "1/2 × 1/2 = 1/4" and how many boxes share that genotype. |
| Random offspring vs expected | **Expand into a test** | Seeing that 16 offspring rarely give exactly 12:4 is valuable. Without a test, students cannot say how big a difference is "too big". | χ² goodness-of-fit test (χ², degrees of freedom, p, a plain verdict) on 16, 100 or 1000 offspring. It warns when the sample is too small for the test. |
| Mendel's own counts | **Add** | Real data make the theory credible and give practice with χ² on real numbers. | "Mendel's data" button for every F1 × F1 cross. It uses his 1866 F2 counts for all 7 traits and the 315 : 108 : 101 : 32 dihybrid count. |
| Fill in the square yourself | **Keep, and hide the answers while working** | Building the square is the skill being assessed. Showing the answers beside it defeats the exercise. | "Fill it in myself" on the Cross bench. The ratios panel stays hidden until the square is correct or the student taps Show answers. |
| Name entry and experience form | **Remove from the path** | Pure admin, with no learning value. | "Practice & quiz" opens the hub directly, and a game is created automatically. The name, experience and new-game flow can still be reached from the hub ("New game or player"). |
| Pre-quiz and quiz (5 attempts) | **Keep** | The pre-quiz gives a baseline and the quiz measures gain. Explanations after each answer teach. | None. |
| Garden game (4 categories) | **Keep** | The only place students meet incomplete dominance, codominance, lethal alleles and mutation, and they discover them by breeding. | Learning outcomes are now listed in the hub. |
| Punnett training (6 modules) | **Keep** | Graded practice with feedback. | Moved under "Practice & quiz". |
| Reading-only lessons | Already removed | The user asked for interaction instead. Lessons are in `genetics-lab/archive/lessons/`. | None. |

## 2. Navigation

| Before | After |
|---|---|
| Home menu with 4 items. The game needed name → experience → pre-quiz → hub before any play. The cross lab needed 6 "Next" taps. | Home menu with 3 items: **Pea plant**, **Cross bench**, **Practice & quiz**. Each is at most one tap from home, and the Cross bench needs no "Next" taps at all. |

## 3. Learning outcomes

After using the app, a student should be able to do the following.

| # | Outcome | Where it is practised |
|---|---|---|
| 1 | Tell genotype from phenotype, dominant from recessive, and homozygous from heterozygous, for the 7 traits Mendel studied | Pea plant |
| 2 | Explain why pod colour and shape follow the mother plant, while seed shape and colour belong to the offspring | Pea plant (open a pod) |
| 3 | List the gametes of any one- or two-gene genotype, with their probabilities | Cross bench (gamete headers) |
| 4 | Build and fill a 2 × 2 and a 4 × 4 Punnett square | Cross bench ("Fill it in myself"), Punnett training |
| 5 | Give genotype and phenotype results as a ratio, a fraction and a percentage (3:1, 1:2:1, 1:1, 9:3:3:1) | Cross bench (Ratios & probability), quiz |
| 6 | Use the product rule for independent genes, e.g. P(round, green) = 3/4 × 1/4 = 3/16 | Cross bench (product rule box), quiz |
| 7 | Explain why real counts differ from expected ones, and test the fit with χ² (df = classes − 1, p ≥ 0.05 means the data fit) | Cross bench (Offspring & χ²) |
| 8 | Judge Mendel's 1866 data with the same test | Cross bench ("Mendel's data") |
| 9 | Recognise incomplete dominance, codominance, a lethal allele (2:1) and a new mutation from breeding results | Practice & quiz → garden game |
| 10 | Predict what offspring will look like from what the parents look like, and follow a family over generations (pure lines → F1 all alike → F2 3:1) | Cross bench → Grow plants |

## 4. Known limits

- The χ² test is shown for teaching. It does not check the "expected count ≥ 5" rule beyond a warning when the sample is small.
- In the garden game, starch grains and the DNA marker are labelled models. The pea's real *R* gene does cause starch differences, but the app's picture is simplified.
- Usability has not been tested with students yet, and nothing has been tested on the Raspberry Pi.

## 5. Second review: one story instead of scattered facts (2026-12-07)

The user found the Cross bench hard to follow. Its information was spread over two views, two tabs, pop-ups and a hidden toggle. What was missing was a reason to look, and a next step after looking. The bench now follows **Predict → Observe → Explain**:

| Step | What the student does | Why it helps learning |
|---|---|---|
| 1 Predict | Guesses the ratio before any answer is shown, then sees the square and "Chances for one child" | Committing to a guess makes students test their own understanding, so a wrong guess is noticed and remembered |
| 2 Grow | Watches 8 real offspring plants and breeds two of them | The ratio becomes something you see, and chance becomes visible (8 plants rarely give exactly 6 : 2) |
| 3 Explain | Reads why it happened for this cross, tests counts with χ², and gets a "Try next" suggestion | Closes the loop, and leads along Mendel's path without a teacher at the bench |

Each kind of information now lives in one place:
- Ratios and probabilities are in step 1.
- Plants are in step 2.
- Reasons and statistics are in step 3.

New probability content: the sum rule (OR), conditional probability (GIVEN, e.g. 2/3 of tall F2 plants are Tt) and the binomial for a family of 4.
