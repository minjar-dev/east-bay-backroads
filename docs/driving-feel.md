# Driving feel — East Bay Backroads

*Summary of the Driving Physics Design discussion. The [handling spec](handling-spec.md) carries the numerical targets. Those values are starting points for playtesting.*

## What makes another run worth it

The car should be easy to point down the road and demanding to drive quickly. James likes the light, loose steering and freedom to recover in GTA V. Add enough mass that a direction change takes commitment, and enough acceleration that the driver has to think about how much throttle the tires can take.

The Karin Sultan RS Classic is the clearest reference. Its acceleration is tempting precisely because using all of it can upset the car. The interesting part of a corner is the fine line between the nose washing wide and the rear stepping out. A skilled driver should be able to work along that line for several corners in a row.

The first car is a fictional late-’90s Japanese turbo coupe. The working benchmark is 1,325 kg, 360 hp and rear-biased AWD with a 40/60 torque split. A slightly heavy nose makes entry speed matter. Boost makes exit timing matter. AWD gives the driver a chance to pull out of a slide if they leave enough grip to steer.

## What “nuance” means on McEwen

Small differences in speed, road shape and input timing should produce differences the driver can feel, explain and repeat.

| Moment | What the driver should feel |
| --- | --- |
| Braking downhill | The nose settles and the rear gets lighter. Carry too much speed and the front tires run out of grip. Adding more steering can still leave the car wide. |
| Turning in | The car answers promptly, then its mass takes a moment to follow. Easing off the throttle or trailing the brake into the bend can help it rotate. |
| Balancing mid-corner | Steering, braking and acceleration share the available grip. A small lift, a steady partial throttle and a sudden stab of power should each change the line. |
| Climbing out | As boost arrives, unwind the wheel and feed in power. Depending on balance, flooring it early can push the front wide or break the rear loose. |
| Linking bends | The first corner leaves the suspension loaded. The timing of the transition changes how readily the car turns into the second. |
| Crossing a crest | The tires unload and the car briefly feels light. Takeoff speed and attitude largely determine the landing. Allow only small corrections in the air. |
| Dropping two wheels onto gravel | The loose side gives up grip first. The driver should feel which side left the pavement and have a chance to ease the car back. |

## Freedom, consequence and mastery

**Grip and drifting belong on the same continuum.** A clean line, a little rotation on entry and a sustained slide should all be possible with the same controls. The car, its setup and the driver's intent determine how often it slides. Power, a lift, a flick, trail braking or the handbrake can start the rotation. The driver owns the catch.

**Give warning and leave room to recover.** Grip should taper past its peak. Keep enough sideways grip to catch a moderate slide with countersteer and throttle. Holding opposite lock too long risks a snap the other way. A badly misjudged entry can still end in a spin. The consequence is immediate and understandable, and a quick restart invites another attempt.

**Power is a tradeoff.** On a narrow road a driver who can use all the power in a modest car may beat a much faster car on paper. James's extreme example was a 1,500 hp build that should be almost impossible to control here. That is a principle for future tuning, not a planned prototype car.

## Simple controls, deep feedback

- Steering should be quick in hairpins, precise at speed and still have enough range to catch the rear. Let a controller driver meter throttle and a keyboard driver hold partial power.
- Offer automatic shifting and a simple sequential manual for choosing when power arrives. Clutch management and mechanical penalties are low priorities.
- Start by feeling the tires with traction control off. Evaluate low adjustable traction control, ABS and light countersteer help against that baseline. Preserve the ability to provoke a slide or make a mistake.
- Let the driver hear tire scrub before the breakaway. Engine load, boost and shifts explain acceleration. Wind, gravel and suspension sounds give speed and surface cues without requiring a dashboard glance.
- Keep the chase view steady enough to judge the exit while showing pitch, roll and yaw. On these roads, 60 mph should feel exciting, 80 intense, 100 dangerous and 120 exceptionally demanding.

## A repeatable feel check

Choose one uphill McEwen bend. Use the same car, approach speed, gear, braking point and turn-in each time. Pick a fence post beyond the exit as a speed comparison point.

1. Hold back on power until the wheel is straight. Expect a tidy line with speed left on the table.
2. Squeeze the throttle as the steering unwinds. Look for the strongest clean acceleration past the post.
3. Go to full throttle early. Listen for scrub and watch which end loses grip. A correction or lift should cost time or road width.

Repeat until the differences are predictable. Then deliberately carry excess entry speed, catch a moderate slide and link the next two corners. Ask the driver what changed before showing any numbers. If they can predict the outcome and improve on purpose, the car is teaching them.

## Scope of the fantasy

Solo cruising at dusk, high-speed escapes through traffic, linked drifts and tuning for a personal best all appealed in the discussion. The proof of concept concentrates on what one empty road can deliver today. Cruise the Strait, push on the climb, pick a corner to improve and restart. The strongest test is whether that stays enjoyable for half an hour without a score.

A short 60–90 second stretch with three memorable corners was suggested for focused testing. The full route remains the project goal. Timers, ghosts, deeper tuning, traffic and a larger open world can be considered separately once the drive itself holds up.
