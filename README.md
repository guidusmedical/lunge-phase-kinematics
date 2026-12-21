# Lunge phase kinematics: mixed models for motion capture

R code that asks whether fencers with different weapons, competition levels or sex move differently in each phase of a lunge, using joint angles and velocities from motion capture.

It comes from a team study whose manuscript is under review. **No participant data and no study results are here.** Every table and figure comes from made-up fencers.

## The statistical problem

Each person lunges several times, each lunge has four phases, and eleven joint motions are measured in every phase. Three things go wrong with a simple approach:

1. **Repeated lunges are not independent.** Five lunges from one person are not five people. The model has a random intercept for each subject and each lunge.
2. **Separate models per phase cannot show that an effect differs by phase.** "Significant in propulsion, not in landing" is not a test of the difference. One model holds all four phases and tests the factor by phase interaction directly.
3. **Hundreds of comparisons will produce some false positives.** Results pass through a gate: the interaction must survive correction across joints, then the phase must survive correction across phases, and only then are pairs of groups compared.

Phases also differ widely in scale, so each has its own between-person and residual variance.

## Does it find what is there?

The example data have one effect planted: saber fencers extend the back knee less during propulsion.

![Angle change by phase, example data](results/example/angle_change.png)

The pipeline finds it, in the right joint and phase and for both comparisons with saber. The planted difference is 20 degrees. With 12 people per weapon the estimates are 14.8 and 15.9 degrees, with standard errors of 3.8.

It also flags one difference that was not planted, in trunk velocity by sex. I left it in. A 5% false discovery rate means some findings will be wrong, and a pipeline cannot tell you which.

## A detail that matters

Left handed fencers lean the opposite way in lab coordinates. Averaged as is, left and right handers partly cancel in lateral trunk bend. The code flips the sign for left handers so positive always means "toward the weapon side", and stops if anyone's fencing hand is missing.

## Run it

R 4.3 or later with dplyr, tidyr, readr, nlme, emmeans, ggplot2 and testthat.

```bash
Rscript tests/testthat.R          # 17 checks
Rscript scripts/run_analysis.R    # example data, writes results/example
Rscript scripts/run_analysis.R lunges.csv demographics.csv results/local
```

```
R/data.R      read, check, mirror left handers, reshape, per-person averages
R/models.R    mixed models, interaction tests, correction and gate, sensitivity refits
tests/        planted effect recovered, null joint stays closed, hand worked corrections
```

## Limits

* Events that mark the phases are taken as given. Finding them in the raw motion capture is a separate step that is not in this repository.
* Fencers are not randomly assigned to weapons, so differences between weapons are associations.
* With few people in a group, a phase with no difference found may still have one.

## How this was built

This is the phase analysis from the study, reorganized with an AI coding assistant from one script into tested functions. On the real data the reorganized code gave the same p values as the original script for all 66 interaction tests and all 264 phase tests.

MIT License.
