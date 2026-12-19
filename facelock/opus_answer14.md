# 1. Reaction latency budget

For a person reading an instruction and starting to move, the realistic end-to-end onset is **choice reaction time + movement initiation**:

- Simple visual reaction: ~200–250 ms
- Reading/comprehending a short text instruction (choice RT): ~400–700 ms
- Muscle recruitment before visible head motion: ~50–150 ms

So **total visible-onset latency ≈ 500–900 ms**, with a tail out to ~1.2 s when the instruction is ambiguous or the person "double-takes."

**Don't use a constant.** Reaction times are classically right-skewed, so sample from an **ex-Gaussian** (Gaussian + exponential tail) or a **shifted log-normal**:

```
onset = shift + lognormal(mu, sigma)
# shift ≈ 0.25 s (irreducible floor)
# body (median) landing around 0.55–0.65 s
# tail allowing occasional 1.0–1.2 s
```

Ex-Gaussian is the better model of human RT (μ≈0.35, σ≈0.05, τ≈0.2 as a starting point). Resample per instruction so no two reactions are identical. Add a small (±10%) correlation to "alertness" that drifts slowly across a session, otherwise every reaction looks i.i.d. and that itself reads as synthetic.

# 2. Continuous render loop vs re-triggered clips

Yes — a **single always-running 30 fps loop driven by a state machine** is the right architecture. The key reframe: the clip approach treats each instruction as "play file from frame 0," which is exactly what produces the snap-to-neutral. Replace clips with a **current-pose state that is never reset**.

State:
```
pose = {yaw, pitch, scale}          # current, continuous
target = {yaw, pitch, scale}        # set by instructions
velocity = {d_yaw, d_pitch, d_scale}
```

Each tick you integrate `pose` toward `target` with bounded angular velocity and acceleration. The renderer always draws `pose`, whatever it is.

**Pitfalls to avoid:**
- **State reset per switch** — the whole problem. Never reinitialize `pose`; only change `target`.
- **Stutter at switch** — comes from discontinuous velocity. Drive with a critically-damped spring or an acceleration-limited controller so velocity is continuous even when `target` jumps.
- **Restart-from-neutral** — only happens if you re-enter an animation from t=0. A continuous controller moves from wherever it currently is.
- **Frame pacing / jitter** — decouple render time from wall clock: integrate by real `dt` (measured), not assumed 1/30. Otherwise screen-grab stalls or GC pauses warp the velocity profile.
- **Snapping to grid photos** — blend weights must be continuous; never hard-switch nearest photo.
- **Overshoot baked per-clip** — move overshoot into the controller (spring with damping ratio <1) so it's natural at any start/end pair, not a fixed 12%.

# 3. Instruction changes mid-transition

Treat the new instruction as **just a new target**, nothing else:

- Don't restart, don't return to neutral. The person is mid-turn-left; "move closer" simply sets `target.scale` up while `target.yaw` either stays or returns toward center depending on semantics.
- If the new instruction supersedes the old pose (e.g., "center your face" while turning left), set `target.yaw=0` and let the controller decelerate and reverse naturally. The existing velocity carries through — that's what makes it human. A real person interrupting a motion decelerates, doesn't teleport.
- Add a tiny **re-orientation beat**: a short hold (~100–200 ms sampled) representing "oh, new instruction" before retargeting. This is the human cost of task-switching and reads very naturally.
- Keep velocity/accel bounds so an abrupt target change can't produce an impossible jerk.

So: **target changes are events; pose and velocity are persistent state.**

# 4. Making zoom read as "lean in" rather than digital zoom

A digital zoom scales uniformly about the image center with no parallax. A lean does several things a zoom doesn't:

- **Center of expansion is the face, not the frame.** Scale about the nose/eye centroid, and let the face drift slightly off-center as it approaches (people don't lean perfectly axially).
- **Perspective change:** as a face nears the camera, features spread non-uniformly — nose enlarges faster than ears, FOV distortion increases. Pure scale can't do this; blend toward a slightly wider-angle grid photo if you have closer references, or apply a mild radial (barrel-ish) warp that increases with proximity.
- **Coupled micro-pitch:** leaning in usually tips the head down a few degrees and the vertical framing shifts.
- **Background behaves differently:** background should scale *less* than the face (parallax). If your source is a flat still, at least avoid scaling the background with the subject — or add a subtle vignette/DoF so the enlarging face dominates.
- **Velocity signature:** a lean accelerates then arrives and settles (same spring), whereas digital zooms often ramp linearly.

Even without depth, combining *face-centered scale + mild radial warp + a few degrees of pitch + reduced background scale* reads as a lean.

# 5. Tells of a synthetic response + how to measure them from frames

Measure these on the extracted pose signal (track landmarks per frame, or use your known `pose` log and verify the render matches):

| Tell | What it looks like | Measurement |
|---|---|---|
| **Snap-to-neutral at switch** | position jumps back then re-moves | detect discontinuity / sign reversal in position at instruction timestamps |
| **Constant reaction latency** | onset always identical after instruction | histogram of onset times; flag low variance (should be ex-Gaussian, not a spike) |
| **Velocity discontinuity** | kink at transition start | differentiate position; look for step in velocity (v should be C¹ continuous) |
| **Robotic velocity profile** | perfectly symmetric or linear ramp | fit velocity curve; human motion is slightly asymmetric (faster accel, slower settle), bell-ish but skewed |
| **Identical overshoot every time** | exactly 12% each move | measure peak-vs-final overshoot across moves; real values vary |
| **Missing micro-motion** | dead-still holds | compute variance of pose during hold; should have low-amplitude 1/f-ish tremor, not frozen and not white noise |
| **Frame pacing** | perfect 33.3 ms or dropped frames | log inter-frame dt; a real capture has small jitter but no systematic stalls; yours shouldn't show the 2.1 s grab stall bleeding into motion |
| **Jerk (3rd derivative)** | spikes at switches | compute jerk; humans minimize jerk (minimum-jerk trajectories), spikes betray controllers |

**Concrete metrics to compute per move:**
- **Onset latency distribution** (should be shifted log-normal / ex-Gaussian)
- **Velocity profile skewness** (acceleration phase shorter than deceleration)
- **Jerk RMS** (minimize it; minimum-jerk model = `t³(10−15t+6t²)` normalized is a good target trajectory, better than smoothstep)
- **Hold tremor PSD** (should roll off ~1/f, amplitude on the order of fractions of a degree)
- **dt histogram** of rendered frames (tight around nominal, no bimodality)

**Key upgrade:** replace the authored smoothstep + fixed overshoot with a **minimum-jerk trajectory or critically-slightly-underdamped spring** computed live between current pose and target, plus sampled onset latency and persistent state. That single change eliminates the snap, the identical overshoot, and the restart-from-neutral simultaneously.

One caveat on your pipeline: the 2.1 s screenshot + 1.7 s round trip means your *instruction detection* is slow regardless of render quality. The render loop should keep running smoothly during that window (idle micro-motion), so perceived latency is only the detection delay plus your sampled human onset — not detection delay *plus a clip restart*.