# Driving physics research (Perplexity via James, Dec 30, 2026)
Target: GTA V feel + more realism/challenge, tight touge. Problem stated: too heavy, traction unforgiving, wants grip-drift spectrum.
## Core
- Slip angle curve shape = grip-to-drift feel. Friction circle/combined slip gives power oversteer + trail braking.
- Weight transfer; sims ~400Hz, target fixed 240Hz+. Raycast suspension box is right architecture.
- "Heavy" often = excess yaw inertia (slow to rotate, slow to stop).
## GTA V traction model
fTractionCurveMax peak ~1.6-2.65; fTractionCurveMin sliding ~1.45-2.5; small Max/Min gap (2.18 vs 1.86 stock) = catchable slides. fTractionCurveLateral shapes peak slip angle; higher = forgiving, lower = responsive.
## Tuning prescriptions
- Sliding grip 85-95% of peak (narrow drop-off).
- Peak grip at 8-12 deg slip (wide peak).
- Reduce yaw inertia / centralize mass.
- Speed-scaled steering lock; counter-steer stays free.
- Self-aligning torque toward travel direction.
- Soften throttle-to-torque; light TC fading as drift commits.
## Assist layer (intention interpretation, no auto counter-steer)
Yaw damping scaled by drift angle; slip-angle soft cap past 35-40 deg; gamepad low-angle grip bias; handbrake drift initiation.
## Touge design
Camber/crown modeled; surface grip variation 0.7-0.95 (patch/leaves/damp/dust); crest/compression load changes; hairpin low-speed rotation 20-40mph; forgiving physics + real hazards.
## Debug
Plot slip vs lateral force per axle; tune front/rear separately (rear peak slip > front = mild understeer stability); test gamepad+keyboard; one parameter at a time, log yaw/slip.
## Relation to current build
Traction-spectrum slice already implements progressive post-peak curve + recovery fixtures; validate sliding/peak ratio vs 85-95% and peak slip vs 8-12deg. Burnout/longitudinal slip still queued. Physics rate and yaw inertia to audit vs prescriptions.
