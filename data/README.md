# Data

`example/` holds made-up fencers written by `scripts/make_example_data.R`. No participant data, and no numbers taken from participants, are in this repository.

The analysis expects two files:

* `lunges.csv`, one row per lunge: `SubjectID`, `Weapon`, `Sex`, `CompLevel`, `LungeNum`, `QC_Flag`, the three events that split the lunge into phases (`E1_pct`, `E2_pct`, `E3_pct`, as percent of the lunge), and columns named `<Joint>_<Plane>_Ph<1-4>_<NetChange|PeakVel>` in degrees and degrees per second.
* `demographics.csv`: `SubjectID` and `FencingHand`.
