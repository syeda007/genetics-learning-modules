# The Genetics Laboratory

An interactive Mendelian genetics lab built around Mendel's garden pea (*Pisum sativum*).
Target: Raspberry Pi 3 Model B, 7" 1024×600 touchscreen, offline. Engine: **Godot 3.6.3, GLES2 renderer**.

**Try it in a browser:** https://syeda007.github.io/genetics-learning-modules/ (web build on the `gh-pages` branch; best on a laptop or desktop with Chrome, Edge or Firefox).

> **Status (2026-12-06):** all planned software modules are built and run on Windows. **Nothing has been run on a Raspberry Pi yet.** All performance figures below come from a Windows laptop and only check scene complexity (draw calls, vertices). Frame rate, RAM, touch, sound and temperature must be measured on the Pi; see [tools/pi/README.md](tools/pi/README.md).

## Run it

1. Get Godot **3.6.3** (standard, not Mono) from the official release page. In this workspace it is already in `.tools/godot/`.
2. Open `genetics-lab/project.godot` in the Godot editor and press Play, or run:
   ```
   .tools/godot/Godot_v3.6.3-stable_win64.exe --path genetics-lab
   ```
   The mouse stands in for touch: drag to rotate, scroll to zoom, click to tap.

### Tests
```
.tools/godot/Godot_v3.6.3-stable_win64.exe --no-window --path genetics-lab -s res://tests/run_tests.gd
```
Expected output: `940 passed, 0 failed`. The tests cover:
- the genetics engine (monohybrid, dihybrid, trihybrid, incomplete dominance, codominance, lethal alleles, simulation)
- the garden genes and breeding, including the mutation rate
- that every garden variety can be bred from the starter plants
- that every challenge can be solved and is not trivially met
- that quiz answers match the engine, and every training problem
- scoring and the save file
- the χ² test (against known values) and Mendel's 1866 counts (each fits its ratio)
- that every screen script compiles

### Export (for the Pi)
```
.tools/godot/Godot_v3.6.3-stable_win64.exe --no-window --path genetics-lab --export-pack "Linux/X11" export/genetics-lab.pck
```
This makes a 2.2 MB pack. It was checked on Windows by running it with `--main-pack` from another folder. Setting up the Pi: [tools/pi/README.md](tools/pi/README.md).

### Developer options
Put these after `--`:

| Option | Effect |
|---|---|
| `--screen=garden` | Open a screen directly: `entrance`, `inspector`, `monohybrid`, `dihybrid`, `cross_bench`, `punnett_training`, `garden`, `game_start`, `game_hub`, `quiz`, `score`, `settings` |
| `--params={"preset":4,"step":3}` | Parameters for that screen (JSON; each screen's file lists its own) |
| `--calls=[["_breed"],["_select",0]]` | Call screen methods one after another (tests button flows without touching). `["main","click",x,y]` sends a real mouse click through the input system |
| `--perf` | Show fps / ms / memory / draw calls / vertices and log them to `user://perf_log.csv`. CPU temperature is included on the Pi. |
| `--shot=out.png --frames=60` | Save a screenshot after N frames, then quit |
| `--nosave` | Never write the save or settings files |
| `--demo-progress` | Load a sample game in progress (implies `--nosave`) |

The performance overlay can also be switched on in **Settings**.

## What's in it

| Screen | What the learner does |
|---|---|
| **Entrance** | A 3D pea plant as the hero object (tap it to inspect). Menu with 4 items: Pea plant / Monohybrid cross / Dihybrid cross / Practice & quiz, plus Glossary and Settings. The reading-only lessons were removed at the user's request (kept in `archive/lessons/`); the glossary is on every screen. |
| **Specimen bench** | Set the plant's genotype for all 7 of Mendel's characters and watch the plant change. Open a pod: its peas appear large in the card, next to the ratio expected from self-pollination. Tap a pea to see its genotype and where each allele came from. |
| **Monohybrid cross** | Choose one of the 7 characteristics (animated cards), then 4 locked steps: Parents, F1, F2, Probability. **Parents:** a carousel (swipe or arrows) of the two pure parents, e.g. TT and tt. Only the part of the plant that shows the characteristic is shown (seed, flower, pod or whole plant), with allele balls above it (filled = dominant, ring = recessive; teal = seed parent, amber = pollen parent) and a box below. A Genotype / Phenotype switch shows one view at a time everywhere. **Each cross:** gametes form, pollen travels, a large Punnett square draws itself in the middle and fills box by box. It then explains itself in steps (gametes, fertilisation, genotypes, phenotypes) before the 4 children grow. **F1:** all Tt. **F2:** 1 TT : 2 Tt : 1 tt, 3 : 1. **Probability:** explained on the square, not quizzed: each box 1/4, the sum rule, a chance among only some plants (2/3), and Mendel's counts. |
| **Dihybrid cross** | The same flow for two characteristics (tap two cards), built on the monohybrid screen (`screens/dihybrid.gd` extends `screens/monohybrid.gd`). P: RRYY × rryy. Each cross has a 4 × 4 Punnett square. **F1:** all RrYy (a dihybrid), both dominant traits show. **F2:** independent assortment (4 kinds of gamete, 1/4 each), 16 boxes, 9 genotypes (1:2:1:2:4:2:1:2:1), 9 : 3 : 3 : 1 with recombinants, and each gene alone still 3 : 1. The 4 F2 children are one of each kind of plant. **Probability:** the product rule (3/4 × 3/4 = 9/16, 1/4 × 1/4 = 1/16, 3/4 × 1/4 = 3/16, 1/2 × 1/2 = 1/4) and Mendel's 315 : 108 : 101 : 32. |
| **Cross bench** | (No longer on the home menu; the file is kept.) One experiment told in 3 steps (tabs in the top bar, never a wizard). The left panel always shows the set-up: 1 or 2 traits, each parent chosen by how it looks ("Tall / Tt"), and classic crosses. **1 Predict:** the student first guesses the result (e.g. 3 : 1 or all alike); then the Punnett square appears, with the chance of every gamete (tap a box to see the product rule), next to "Chances for one child": each look as a fraction, % and bar, plus four probability questions worked out for this cross: AND (product rule), OR (sum rule), GIVEN (e.g. a tall F2 plant is Tt with chance 2/3) and OUT OF 4 (binomial). "Build it myself" hides the answers until the student's square is right. **2 Grow:** the parents and 8 offspring grow as 3D plants (fresh random offspring each time); tap two children and cross them for the next generation, labelled F1, F2, F3 when the first parents were pure lines. **3 Explain:** why it happened, in plain words built from this cross, and a "Try next" suggestion that leads along Mendel's path (pure lines → F1 → F2 → test cross → two traits → Mendel's data). Real counts (the 8 grown, 100, 1000 or Mendel's 1866 data) are compared with the expectation by a χ² test. |
| **Punnett square training** | 6 modules (set up the square, fill the boxes, ratios and percentages, find the parents, solve the whole square, two traits) plus a sandbox. Tap a box, then tap an answer. Checking marks each box right or wrong. |
| **Training garden** | Breed any two plants of a category and look at a garden of 8 offspring in 3D. No points. |
| **Garden game** | Choose one or more categories: complete dominance, incomplete dominance, codominance & lethal alleles, mutations. Start with starter plants, solve 39 challenges, collect 15 varieties and earn 4 badges. *Stats* compares the garden with its Punnett square. |
| **Practice & quiz (hub)** | Opens straight away; a saved game is created automatically. Links Punnett training, the training garden, the garden game, the pre-quiz and quiz, and the score, and lists the learning outcomes. Name, experience and new game are optional, under "New game or player". One saved game per device. |
| **Quiz / pre-quiz** | 6 questions, with feedback on every answer choice. Some questions are computed by the engine. The quiz allows 5 attempts, and, as in ASU, every attempt adds to the score. |
| **Score summary** | Score breakdown, badges, collection and quiz attempts. |
| **Settings & about** | Sound, performance display, reset the saved game, sources, credits and what is real vs. a model. |

## Project layout
```
genetics-lab/
  core/genetics/   gene.gd, pea_traits.gd, cross.gd, stats.gd  genetics engine and χ² test (tested)
  core/garden/     garden_genes.gd, garden_sim.gd, challenges.gd   garden game logic (tested)
  core/quiz/       quiz_bank.gd                                 questions (tested)
  core/training/   punnett_problems.gd                          training problems (tested)
  content/         mendel_data.gd                               Mendel's 1866 F2 counts (tested)
  tests/           run_tests.gd                                 headless test runner
  content/         glossary.gd                                  learner-facing text
  app/             main.gd (router, perf, screenshots), ui.gd (theme), assets.gd (materials),
                   progress.gd (save + score), sound.gd (synthesised sounds)
  scene/           pea_plant.gd, pea_pod.gd, specimens.gd (seedlings, gel lanes, microscope
                   views, tray), mesh_builder.gd, lab_set.gd, orbit_camera.gd, touch_surface.gd
  screens/         entrance, inspector, monohybrid, dihybrid, cross_bench, punnett_training, garden,
                   game_start, game_hub, quiz, score, settings (+ screen_base)
  ui/              allele_ball, punnett_stage, ratio_bar, punnett_grid, editable_punnett, gamete_view, trait_icon, keyboard, gradient_bg
  assets/fonts/    Fira Sans (SIL Open Font License, OFL.txt included)
  export_presets.cfg
tools/pi/          Pi kiosk setup (untested until the hardware arrives)
docs/STAGE1_RESEARCH.md   curriculum audit, technology choice, budgets, risks
docs/TEACHING_REVIEW.md   what each screen teaches, what was cut, learning outcomes
```

## Design decisions
- **Look.** A brighter dark theme (user choice, 2026-12-06): deep teal-green gradient, glassy panels with a lit top edge and soft shadow, mint and amber accents, buttons that bounce when pressed, and panels that fade in. Godot was kept instead of three.js, because a browser on a 1 GB Pi 3 leaves too little memory.
- **Alleles are always traceable.** Parent 1's alleles are teal and Parent 2's are amber everywhere. In the garden, each parent's two alleles are shown as chips, and tapping an offspring highlights the allele each parent passed on. On the specimen bench, a tapped pea shows what came from the pollen and what came from the egg cell.
- **Procedural botanical meshes.** No Blender was available, and generating the plant in code gives exact control over triangle counts. Anatomy: zig-zag stem; large stipules; compound leaves with leaflet pairs and coiling tendrils; papilionaceous flowers (standard, wings, keel); pods with two valves; round seeds and dented wrinkled seeds with a hilum. Organs are drawn about 1.7× life size so they stay legible on a 7" screen.
- **How traits show on the plant.** Tall and dwarf plants have the same number of nodes; dwarf plants have shorter internodes. Axial plants carry flowers in the leaf axils; terminal plants bunch them at the stem tip. Pod colour and shape follow the mother plant. Seed shape and colour belong to the next generation, so they are sampled from the plant crossed with itself.
- **The garden game uses real pea examples, labelled.** ASU uses one flower-colour gene for every category, but pea flower colour only shows complete dominance. Each category therefore uses an example that genuinely shows its pattern, and the screen says which are real and which are models:
  - flower colour P/p (real, complete dominance)
  - starch-grain size from the R gene, seen down a microscope (real, incomplete dominance)
  - a DNA marker seen as gel bands (a teaching model of real codominant markers)
  - albino seedlings, cc (real kind of recessive lethal)
  - flower colour with mutation (real gene; the mutation rate is greatly exaggerated)
- **Authored content is labelled as such.** ASU's game structure was verified: categories, starter plants, 10 points per challenge, 100-point badges, collection, 6-question quiz with 5 attempts that all count (300 points), and the 50-point pre-quiz. Its actual challenges, quiz questions and Punnett training steps could not be verified, so the ones here were written for this lab. Because this lab has 39 challenges and 15 varieties (ASU: 50 and 14), the maximum score is 1,290 instead of ASU's 1,390.
- **GLES2 budget.** One directional light plus ambient, vertex shading, no shadows, no post-processing, no textures, and no sound files (sounds are synthesised at start-up). Materials and seed meshes are shared. Only one screen is loaded at a time.
- **Safe saving.** The save is written to a temporary file and then renamed, so a power cut cannot leave a half-written save.

## Measured scene cost (Windows, Intel UHD 620; not a Pi measurement)
| Screen | Draw calls | Vertices/frame |
|---|---|---|
| Entrance | 17 | 28.7k |
| Specimen bench, pod open | 20–21 | 31–33k |
| Cross bench (2D only: no 3D scene; its many 2D pea icons are not counted here and are unmeasured on a Pi) | 0 (3D) | 0 (3D) |
| Cross bench, Grow plants view (2 parents + 8 offspring plants) | 61 | 110k (heaviest screen; must be checked on the Pi) |
| Garden: 8 flowering plants | 12 | 67.2k |
| Garden: seeds + microscope views | 19 | 21.1k |
| Garden: seedlings + gel lanes | 19 | 8.4k |
| Garden: seedlings | 11 | 8.1k |
| 2D screens (training, quiz, hub, score) | ≤ 5 | < 2k |

## Not done yet
- **Everything on the Raspberry Pi.** That means installation, the display mode, touch, I²S sound, frame rate, RAM and temperature. The scripts are ready in `tools/pi/` but untested. This waits for the hardware.
- ASU's printable worksheet was left out: the kiosk has no printer.
