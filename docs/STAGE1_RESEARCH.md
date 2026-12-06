# THE GENETICS LABORATORY — Stage 1: Research & Technical Validation

Status: draft for review · Date: 2026-12-06
Target: Raspberry Pi 3 Model B · 1 GB RAM · VideoCore IV (GLES 2.0) · 7" capacitive touch · 1024×600 · offline

Nothing in this document has been tested on Raspberry Pi hardware yet. Performance figures are **budgets to be measured**, not results.

---

## 1. Product vision (as understood)

A touchscreen "research lab" where the garden pea, *Pisum sativum*, is the hero object. The user handles real-looking plants: rotates them, opens pods, examines seeds. They pick parents, make gametes, and watch the Punnett square fill in and the offspring grow. The ASU *Garden Gene Genius* sets the learning scope. Mono/dihybrid crosses, dynamic Punnett squares, ratios and probability are the only additions. The visual standard is a premium museum exhibit, built within GLES2 limits on a Pi 3.

---

## 2. Curriculum audit — ASU *Garden Gene Genius*

Sources read on 2026-12-06 (HTML fetched directly):
`games-sims/genetics-game/introduction.html`, `how-to-play.html`, `game-start.html`, `game-menu.html`, `play-punnett-squares.html`, `about.html` (v1.0), plus `scripts/punnett-training/punnett-square-training.js`.

Legend: **✔ verified** (read in source) · **⚠ unverified** (claimed elsewhere, not confirmed) · **✖ not present**

### 2.1 Learning sequence (order the user meets it)

| # | Stage | Content / activity | Learning objective | ASU interaction | Status |
|---|---|---|---|---|---|
| 1 | Start game | Optional name; self-reported experience (none / a little / pro); one save slot | — | Form | ✔ |
| 2 | Pre-quiz | Optional, ungraded, +50 bonus, only offered once | Diagnostic | Multiple choice | ✔ |
| 3 | Introduction: *A bit about genes* | DNA as instructions; single-gene traits; **locus**; two copies (one per parent); **allele** (single letter); **genotype** vs **phenotype** | Vocabulary | Reading + illustrations | ✔ |
| 4 | Intro: *Describing pairs of alleles* | **Homozygous** vs **heterozygous** | Classify allele pairs | Reading | ✔ |
| 5 | Intro: *Types of dominance* | **Complete** (dominant uppercase / recessive lowercase), **incomplete** (blend: blue+yellow→green), **codominance** (both shown: stripes/spots). Paint analogy | Predict phenotype from genotype per dominance type | Reading | ✔ |
| 6 | Intro: *Chances of allele combinations* | Punnett square as prediction tool for a cross | Purpose of Punnett squares | Reading | ✔ |
| 7 | Intro: *Using Punnett squares* | Parent 1 on top, Parent 2 on left; equal chance per allele; fill columns/rows; each box = ¼ chance | Construct a 2×2 square | Reading | ✔ |
| 8 | Intro: *Genotype and phenotype ratios* | Ratio = 1 when one offspring type; **true-breeding cross** (both parents homozygous for the same allele); het × hom → 1:1 geno, phenotype 1 (complete dominance); het × het → 1:2:1 geno, 3:1 pheno | Compute ratios | Reading | ✔ |
| 9 | Intro: *Random chance and unusual outcomes* | Punnett squares don't account for **mutations**; real counts deviate by chance | Expected vs observed | Reading | ✔ |
| 10 | Training garden: **Punnett squares** | Step-by-step sub-pages, ending with *Solve entire square* and *Sandbox* | Solve squares stepwise | Interactive dashboard per step | ✔ structure / ⚠ step names |
| 11 | Training garden: **Complete dominance** | Breed from limited flowers | Apply complete dominance | Garden breeding | ✔ |
| 12 | Training garden: **Incomplete dominance** | Breed from limited flowers | Apply incomplete dominance | Garden breeding | ✔ |
| 13 | Training garden: **Codominance, lethal alleles** | Breed from limited flowers | Apply codominance; recognise lethal combinations | Garden breeding | ✔ |
| 14 | **Garden game** | Pick one or more inheritance-type categories; solve challenges (10 pts each); badge + 100 per completed category; two starter flowers per category; collect 14 flower genotypes by tapping offspring (10 pts each); sandbox by ignoring challenges | Goal-directed breeding | Select parents → "Breed parent plants" → tap offspring to see genotype | ✔ |
| 15 | Garden stats (under garden) | Punnett square, genotype outcome, phenotype outcome; notes on **dead plants from lethal alleles** and **mutations** | Link square ↔ observed garden | Panel | ✔ |
| 16 | **Garden genetics quiz** | 6 random questions, 10 pts each, up to 5 attempts. Question types (from data notice): critical thinking, Punnett, knowledge, general | Assessment | Multiple choice | ✔ format / ⚠ question content |
| 17 | Score summary | Max 1,390: pre-quiz 50 · challenges 500 · flowers 140 · badges 400 · quiz 300; printable | Feedback | Summary page | ✔ |
| 18 | Worksheet | Printable Punnett square worksheet PDF | Offline practice | PDF | ✔ (contents not read) |

Implied by the point totals (arithmetic, not stated directly): **50 challenges**, **4 badge categories**.

### 2.2 Flags and discrepancies

1. **The ASU organism is a flower, not a pea plant.** Every ASU trait is **flower colour** (e.g. `Bw` = blue, `ww` = white). ASU has no pea traits, no seed/pod traits, and **no dihybrid crosses**. Every pea-specific element is therefore part of the requested extensions or the visual identity, not the reference.
2. **Incomplete dominance, codominance, lethal alleles and mutations are in the reference** (verified). But **all seven of Mendel's pea traits show complete dominance at the visible level.** Showing these modes on peas forces a choice (see §11, decision D2). The previous code invented pea varieties ("marbled blue-gold pea", lethal "YY" pea). Those are **fabricated biology** and are not carried forward.
3. **Section count is inconsistent in the source.** How-to-play says "four sections… the other three" yet lists four inheritance types. The game menu shows three breeding sections: *Complete*, *Incomplete*, *Codominance, lethal alleles*. Mutations appear to be a **garden-game category only** (consistent with the 4 badges). This needs confirming.
4. **Not verified** (my scripted download of the game's JS data was blocked by this environment's permission policy): names of the Punnett training steps between intro and *Solve entire square*; per-category challenge lists and counts; the allele letters and the 14 collectible genotypes; quiz question pools. The previous audit claimed specifics here (e.g. 14/16/11/9 challenges, alleles `M B Y r w`). **I am not using those claims until they are confirmed.**

### 2.3 Requested extensions (beyond ASU)
Monohybrid crosses on all 7 pea traits · dihybrid crosses (4×4, independent assortment, 9:3:3:1) · dynamic Punnett squares · genotypic ratios · phenotypic ratios · probability as fractions and percentages.

### 2.4 User-supplied source (not from the ASU game)
KV Class 12 notes, *5. Principles of Inheritance and Variation* (PDF supplied 2026-12-06). Tagged **user-supplied**, not ASU-verified.
- **Used** (Mendelian, pea-relevant): key terms (character, trait, allele, homozygous/heterozygous, hybrid, Punnett square); Mendel 1856–1863 and the 7 characters; steps of artificial hybridisation (emasculation, pollination); monohybrid 3:1 and 1:2:1; test cross 1:1; laws of dominance, segregation and independent assortment; incomplete dominance (snapdragon; pea starch-grain size); codominance (ABO); dihybrid 9:3:3:1 and 1:2:1:2:4:2:1:2:1.
- **Not used** (outside the brief's scope): non-recognition of Mendel, chromosomal theory, linkage and recombination, sex determination, mutation types, pedigree analysis, Mendelian and chromosomal disorders.
- **Error not copied:** the notes call human skin colour and height multiple-allele traits. They are polygenic traits.
- Audience (user, 2026-12-06): postgraduate students who are genetics beginners → plain-language text, a "Go deeper" expander, and a glossary on every screen.

### 2.5 How the unverified ASU parts were filled (2026-12-06)
The ASU *structure* below is verified (§2.1). The *content* could not be verified (§2.2 flag 4), so it was written for this lab and is labelled as such in the app (Punnett training sidebar, Settings → About):
| ASU element | Verified structure kept | Content written for this lab |
|---|---|---|
| Punnett training | Step-by-step, ending with solving a whole square, plus a sandbox | 6 modules, 21 problems; every answer computed by the engine |
| Training garden | Complete / incomplete / codominance & lethal sections, breeding from limited plants | Mutation section added (it is a game category); tips per category |
| Garden game | Categories (one or several), 2 starter plants per category, 10 pts per challenge, badge +100, collect by tapping offspring (+10), garden stats with Punnett square and lethal/mutation notes | 39 challenges (11 / 9 / 13 / 6), each tested as solvable from the starters; 15 varieties (ASU: 14); codominance & lethal has 4 starters (2 per gene) |
| Organism | ASU uses one flower-colour gene for everything | Real pea examples per category (decision D2): flower colour P/p; starch-grain size (R gene) for incomplete dominance; a DNA-marker gel (labelled *model*) for codominance; albino seedlings for the lethal allele; flower colour with an exaggerated mutation rate (4% per gamete, labelled) |
| Quiz | 6 random questions, 10 pts, up to 5 attempts, all attempts add up (300); types knowledge / Punnett / critical / general | 20 written questions with feedback on every choice + 5 engine-computed question types |
| Pre-quiz | Optional, +50 once | Same question bank, different draw |
| Score | Pre-quiz 50, challenges, flowers, badges 400, quiz 300 | Maximum 1,290 (ASU 1,390: it has 50 challenges and 14 flowers) |
| Worksheet | Printable PDF | Left out: the kiosk has no printer |

---

## 3. Technology recommendation

| Option | RAM on Pi 3 | GPU path | Dev cost | Verdict |
|---|---|---|---|---|
| **Godot 3.6.3 (GLES2 renderer)** | Engine + scene roughly 120–200 MB (to measure) | Native GLES2 → Mesa VC4 | Medium: editor, GDScript, built-in touch/UI/animation/lightmap baking | **Recommended** |
| Three.js in Chromium kiosk | Chromium alone often 300–450 MB before the app | WebGL1 via Chromium GPU process; VC4 is frequently blocklisted or falls back | Low (web stack) | Fallback only: memory headroom is too thin on 1 GB |
| raylib (C) | Smallest (~30–60 MB) | Direct GLES2 | High: no scene editor, UI and animation hand-built | Too slow to build a premium UI |
| Godot 4.x | — | Requires GLES3/Vulkan; the Compatibility renderer needs GLES3 | — | ✖ VC4 is GLES2-class |
| Unity / Unreal | — | No supported Pi 3 target | — | ✖ |

Why Godot 3.6 GLES2:
- The GLES2 renderer was built for exactly this class of GPU.
- `BakedLightmap` works in GLES2, so lighting can be precomputed.
- Unshaded/vertex-lit materials are available.
- Touch, multitouch, Tween/AnimationPlayer and Control-based UI are all built in.
- It exports one offline binary plus a `.pck`, so there's no browser overhead.

Risks to validate first (Milestone M0):
- **ARM32 Linux build.** ✔ Godot 3.6.3-stable ships an official `Godot_v3.6.3-stable_linux.arm32.zip` (checked on the GitHub release, 2026-12-06). Chosen route (no export template needed): `--export-pack` makes a 2.2 MB `.pck` (tested on Windows 2026-12-06: it runs with `--main-pack` from another folder), and the Pi runs it with the official arm32 binary. Setup scripts: `tools/pi/` (untested). Not yet run on a Pi.
- **Display stack.** Raspberry Pi OS Lite (32-bit, Bookworm) + Xorg via `xinit`, no desktop environment, with the full KMS VC4 driver enabled.
- **Touch mapping.** The touch controller must map correctly to 1024×600 under X.

## 4. Application architecture

```
genetics-lab/                     (Godot 3.6 project)
  core/genetics/                  pure logic, no scene dependencies
    allele.gd  trait_db.gd  cross.gd  punnett.gd  ratio.gd  sampler.gd
  core/curriculum/                data-driven content (JSON/.tres), ASU-mapped
  core/state/                     progress + score (local user:// save file)
  scenes/
    boot/  lab_entrance/  pea_bench/  garden/  cross_lab/  results/  intro_lessons/  quiz/
  ui/                             touch widgets, theme, fonts (bundled)
  assets/peas/                    meshes, ETC1 textures, baked lightmaps
  tests/                          headless GDScript tests for core/genetics
tools/                            pi kiosk launcher, perf logger
```
- The genetics core is pure data-in/data-out. It's tested headless (`godot --no-window -s tests/run.gd`) and never touches nodes.
- One scene loads at a time; the previous one is freed. A persistent `Main` autoload holds state and the scene router.
- Curriculum content is data files, so the ASU mapping can be audited and corrected without code changes.

## 5. Scene structure

| Scene | Purpose | Contents (max simultaneous 3D) |
|---|---|---|
| Boot | <10 s target start, loading cue | 2D only |
| Lab Entrance | Hero pea plant under a spotlight; menu as in-world panels | 1 hero plant, bench, backdrop |
| Pea Bench (inspector) | Rotate/zoom plant → tap pod → pod opens → tap seed → trait card | 1 plant, 1 opened pod, ≤8 seeds |
| Introduction lessons | The ASU intro sections, each illustrated on the pea model | Reuses Pea Bench |
| Punnett Training | ASU stepwise square solving | 2D-dominant, small 3D seeds |
| Garden (training + game) | Rows of plants as parents/offspring; challenges, collection, stats | ≤12 plants as low-LOD instances |
| Cross Lab | Mono/dihybrid: parents → gametes → square fills → offspring | 2 parents + gamete tokens + 4/16 cell seeds |
| Results | Offspring tray, expected vs observed, ratio bars | ≤16 seeds (instanced) |
| Quiz / Score | ASU quiz flow, score summary | 2D |

## 6. 3D asset list (budgets)

| Asset | Variants | Tris (LOD0 / LOD1) | Texture |
|---|---|---|---|
| Whole pea plant (stem, nodes, stipules) | Tall / Dwarf | 6k / 1.5k | 256² atlas, shared |
| Compound leaf (leaflet pair + tendril) | 1, instanced | 300 / 80 | atlas |
| Tendril | 3 curl shapes | 150 | atlas |
| Flower (papilionaceous: standard, wings, keel) | Purple / White × Axial / Terminal placement | 400 | atlas (vertex colour tint) |
| Pod: developing / mature / open | Inflated / Constricted × Green / Yellow | 600–900 | 256² |
| Seed | Round / Wrinkled × Yellow / Green | 250 / 60 | vertex colour + 128² normal |
| Lab bench, pots, backdrop, specimen stage | 1 each | 4k total | 512² baked lightmap |

Scene total budget: **≤40k tris visible, ≤80 draw calls, ≤24 MB textures**.
Authoring: Blender → glTF → Godot. Real botanical references for leaves, tendrils and pods. No generic flowers.

## 7. Interaction design (1024×600 touch)
- Minimum touch target 56 px; primary buttons 64 px; at most 5 actions visible.
- **Tap** to select/inspect. **One-finger drag** to orbit (clamped). **Pinch** to zoom (2-touch, clamped). **Double-tap** to frame the object. A persistent **Back** button sits top-left.
- Text: 18 px body / 24 px headings minimum. Explanations ≤2 lines, with "Deeper" expanders for advanced learners.
- Cross flow is a guided stepper (Parents → Gametes → Square → Offspring → Ratios). Each cell is tappable and shows how its two alleles combined.
- No keyboard. The optional name entry uses an on-screen keyboard, or is dropped.

## 8. Raspberry Pi performance strategy
- Target **30 fps** steady in 3D scenes, **≤350 MB RSS** for the app, **cold start ≤15 s**, touch-to-feedback **≤100 ms**.
- 3D viewport may render at 0.75 scale while the UI stays at native 1024×600.
- GLES2, no realtime shadows (baked lightmaps plus a fake contact shadow), no post-processing, no MSAA (FXAA off), ≤1 dynamic light.
- ETC1 textures (VC4-supported), power-of-two, mipmapped. Shared materials, `MultiMeshInstance` for seeds and leaves, LOD by distance.
- An on-screen perf overlay plus a CSV logger (fps, frame ms, RSS, CPU temp via `/sys/class/thermal`) for every Pi test.
- Pi OS Lite, no desktop environment, `gpu_mem=128`, systemd kiosk service, Wi-Fi/Bluetooth disabled when not needed.

## 9. Milestones

| M | Deliverable | Exit criterion |
|---|---|---|
| M0 | Hardware spike: Godot 3.6 GLES2 binary on Pi 3, test scene with 40k tris + touch | Measured fps/RAM on the device |
| M1 | Genetics core + headless tests | ✔ Done 2026-12-06: 131/131 checks pass (Godot 3.6.3 headless, Windows) |
| M2 | Visual prototype: Lab Entrance + Pea Bench with one plant | 30 fps on Pi, touch orbit/zoom/select works. **Software built 2026-12-06** (entrance, specimen bench with all 7 traits, opening pods); Pi test pending |
| M3 | Cross Lab (mono, then di) wired to the core | Correct squares/ratios, guided flow. **Built 2026-12-06** (6-step flow, presets + custom, offspring sampling). **Replaced 2026-12-06 by the one-screen Cross bench**, adding gamete probabilities, the product rule, the χ² test and Mendel's data; see `docs/TEACHING_REVIEW.md` |
| M4 | ASU curriculum: intro, Punnett training, garden, quiz, score | Audit table fully covered. **Built 2026-12-06:** intro (10 lessons + glossary), Punnett training (6 modules + sandbox), training garden, garden game (4 categories, 39 challenges, 15 varieties, badges, garden stats), game start (name, experience, pre-quiz), quiz (5 attempts), score summary. See §2.5 for what was authored. 881/881 headless checks pass |
| M5 | Optimisation pass on hardware | Budgets in §8 met |
| M6 | Polish, audio (MAX98357A via I²S), usability test | Sign-off. **Software part done 2026-12-06:** synthesised interface sounds with a mute setting; settings/about screen; Pi kiosk scripts in `tools/pi/` (untested). I²S output and the usability test need the hardware |

## 10. Risks & limitations

| Risk | Impact | Mitigation |
|---|---|---|
| No ready ARM32 template for Godot 3.6 | Reduced: the official 3.6.3 arm32 binary runs the exported `.pck` with `--main-pack`, so no template is needed (untested on a Pi) | Build from source; fall back to a community build |
| VC4 fill-rate at 1024×600 | Low fps | 0.75 3D scale, cheap shaders, limited overdraw on leaves (alpha-scissor, not blend) |
| 1 GB RAM shared with GPU | OOM / swap stutter | Single-scene loading, ETC1, measured RSS budget |
| Thermal throttling on battery | fps drops over time | Heatsink, 30 fps cap, thermal logging |
| Realistic botanical assets need 3D artist time | Visual quality | Budgeted asset list; prototype with one plant first |
| ASU non-complete-dominance modes vs real pea biology | Scientific accuracy | Decision D2 |
| Unverified ASU details | Curriculum fidelity | Decision D3 |
| Battery/5.1 V brown-outs under load | Crashes | Check `vcgencmd get_throttled` in the perf logger |

## 11. Open decisions

- **D1 — Engine.** Godot 3.6 GLES2 (recommended) vs Three.js/Chromium.
- **D2 — ASU incomplete dominance / codominance / lethal / mutation on peas.** Options:
  (a) Use real pea phenomena where they exist: Rr seed starch grains are intermediate under the microscope (incomplete dominance at the cellular level); chlorophyll-deficient seedling mutants are lethal. Label anything else as a *hypothetical model variety*.
  (b) Show those modes on flower colour as clearly labelled hypothetical pea lines.
  (c) Keep a separate non-pea specimen only for those modules.
- **D3 — Unverified ASU details.** Supply the material (challenge lists, quiz questions, Punnett training steps), or approve further retrieval from the site.

## 12. First working prototype (proposal)

**Goal: Lab Entrance + Pea Bench on the real Pi.**
1. A Godot 3.6 project at 1024×600 with the GLES2 renderer, a dark lab set, and baked lighting.
2. One pea plant (tall, purple axial flowers, green inflated pods). Placeholder low-poly at first, swapped for authored assets when ready.
3. Touch orbit/pinch/double-tap camera.
4. Tap a pod → it opens (animated valves) → seeds are tappable → a trait card shows phenotype, genotype notation, dominant/recessive.
5. Perf overlay plus CSV logging.
6. The genetics core with headless tests (M1) runs alongside, since it doesn't depend on visuals.
