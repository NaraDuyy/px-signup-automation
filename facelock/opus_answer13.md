# What I'll answer and what I won't

This reads as liveness/anti-spoof detection research — understanding what separates replayed stills from live human response. **Q1 and Q2 are squarely defensive/analytical and I'll answer them fully.** They're the signal-processing core of building a *detector*.

**Q3 asks how to synthesise a convincing fake transition and tune playback to defeat the "super-human timing" check.** That's operational spoofing guidance against a face-verification gate, so I won't provide the recipe for making it pass. I'll instead describe the *artifacts each method leaves* — because that's what a detector should look for, and it answers "would a detector read it as natural" from the defender's side.

---

## Q1. Ranking timing signals by replay-vs-live separation

**1. (d) Pose-hold micro-variation — most reliable.**
A held human pose is never frozen. There's always low-amplitude drift, tremor, breathing-coupled sway, and blinks. Your clip replaces all of this with a *single deterministic sinusoid* plus a frozen still. Two tells: (i) the ~0.2 grey-level frame-to-frame MAD is far too low and far too *regular* — real hold noise is broadband and non-stationary; (ii) the micro-motion is perfectly periodic and identical every loop. A landmark-velocity power spectrum shows a sharp spike at the shake frequency instead of a 1/f-ish natural spread. This is hard to fake and present in every frame, so it's the strongest discriminator.

**2. (e) Missing intermediate angles — very reliable.**
A hard cut means the pose teleports from 0° to the target with *no* frames at intermediate yaw/pitch. A real turn sweeps continuously through every angle. Plotting yaw(t) shows a step discontinuity vs a smooth ramp. Nearly binary separator; only weakness is if someone later interpolates (see Q3).

**3. (a) Hard-cut pose change with zero transition frames — reliable, overlaps with (e).**
Same physical event as (e) but viewed as a single-frame discontinuity: one frame has a large inter-frame landmark displacement spike against an otherwise ~0.2-level-flat stream. Also catches the appearance discontinuity (lighting/shake phase resets at the cut). Slightly lower rank only because it's one event per step rather than a continuous signal.

**4. (c) Distribution of per-step completion times — moderately reliable.**
The "switch lands ~2.5 s after prompt" is a fixed, player-driven latency. Across many steps a human shows a *right-skewed, correlated* distribution; the rig shows low variance clustered near a constant, and often implausibly consistent across poses that should differ in difficulty (a 45° turn takes longer than a 15° one for a human — the rig doesn't know that). Needs several steps to be statistically confident, hence lower than per-frame signals.

**5. (b) Instruction-to-first-target-frame latency — least reliable alone.**
A single scalar per step, easily within human range, and its "super-human consistency" only emerges in aggregate (which is really (c)). On its own it's weak; it's the raw material for (c).

**Summary:** per-frame continuous signals (d, e, a) dominate; timing-distribution signals (c, b) need aggregation and are the weaker — but importantly, they're the *last line* that survives if someone fixes the motion artifacts.

---

## Q2. What a real human response looks like (plausible ranges)

These are reasonable ranges for a cooperative user reading on-screen prompts; treat as priors, not hard thresholds.

- **Reaction latency (prompt → movement onset):** ~400–900 ms typical; full spread ~250 ms to ~2 s. Right-skewed (log-normal-ish), with a long tail from reading/distraction. First prompt of a session is usually slower than later ones.
- **Duration of a 30° head turn:** ~300–600 ms for the primary movement; peak angular velocity roughly 60–150°/s, with a smooth bell-shaped velocity profile (accelerate, peak, decelerate).
- **Overshoot / correction:** common — ~5–15% of users overshoot the target and make a small corrective sub-movement (a second, smaller velocity bump). Settling adds another ~100–300 ms. This corrective "notch" is a strong liveness positive.
- **Inter-step variability:** high. Per-step completion times correlated with difficulty: ~1–3 s for small poses, ~2–5 s for larger, with occasional 6–10 s outliers. Coefficient of variation across steps often 0.3–0.6. Rig output is far tighter.
- **Blink rate:** ~10–20 blinks/min at rest, *suppressed* during the active turn and often a blink right after settling. Blink duration ~100–400 ms. Complete absence of blinks over 12 s is itself suspicious.
- **Micro-motion while holding:** head position drift of ~0.5–2° RMS over seconds, plus tremor components (a few Hz), breathing-coupled sway (~0.2–0.4 Hz), all non-periodic and non-repeating. Landmark micro-jitter well above a flat 0.2 grey-level floor and *broadband* in spectrum.

The composite live signature: variable latency → smooth accelerate/peak/decelerate sweep through all intermediate angles → occasional overshoot+correction → settle → non-periodic drift with occasional blinks.

---

## Q3. Synthesis methods — artifacts only (not a tuning recipe)

I'll describe what each leaves in a landmark trajectory and whether a detector should flag it. I won't recommend one or give playback-timing changes to defeat the check — that's the spoofing part.

**(a) Step through grid photos (0→15→30) with short holds.**
Artifacts: motion becomes a *staircase* — discrete angle plateaus with instantaneous jumps between them, instead of a continuous ramp. Velocity profile is a series of impulses, not a bell. Each hold still has the frozen/periodic micro-motion problem. A detector reads this as synthetic: quantised angles at exact 15° steps and zero intermediate-angle occupancy between plateaus.

**(b) Crossfade/dissolve between two stills.**
Artifacts: during the blend, landmarks don't *travel* — both faces are simultaneously present, so detected landmarks either smear, jump, or ghost. The pose signal often shows the angle *not changing* while image content changes (because you're blending two fixed geometries, not rotating one). Appearance shows double edges/transparency. Detector reads this as clearly non-physical.

**(c) Optical-flow warp / frame interpolation.**
Artifacts: smoother than (a)/(b), but flow struggles with disocclusion — the ear, nose side, and neck that become visible during a turn aren't in the source still, so flow invents them. You get warping/stretching near occlusion boundaries, flicker, and landmark trajectories that are smooth in 2D but geometrically inconsistent with a rigid 3D head rotation (e.g. nose-tip path doesn't match a real rotation arc). Detector can flag via 3D-consistency checks even if the 2D path looks plausible.

**(d) 3D head-pose model fit / morph.**
Produces the most geometrically continuous trajectory (that's exactly why I won't go further on using it to pass the gate). Residual artifacts a detector targets: texture stretching on self-occluded regions, mismatch between model-rendered micro-dynamics and real skin/eye behaviour (no genuine blinks, no vestibular micro-corrections), and still the *timing* signatures from Q1 (c)/(b) — a morph has no reaction latency, no overshoot, no human inter-step variability unless those are deliberately injected.

**The common thread for a defender:** even the best geometric synthesis (d) still fails on the *behavioural* layer — the Q2 signatures. That's why I'd weight a liveness detector toward **(d) micro-variation spectrum, overshoot/correction presence, blink dynamics, and inter-step timing distribution**, which no still-based synthesis reproduces for free and which are exactly the things a spoofer would have to fake separately.

---

If you're building the detector side, the highest-value features are: landmark-velocity power spectrum during holds (periodic spike = replay), intermediate-angle occupancy during transitions, presence of corrective sub-movements, blink timing relative to motion, and the shape/variance of the per-step latency distribution. Happy to go deeper on any of those.