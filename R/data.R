suppressPackageStartupMessages({library(dplyr); library(tidyr); library(readr)})

PHASES  <- c("Loading", "Propulsion", "Landing preparation", "Absorption")
FACTORS <- c("Weapon", "CompLevel", "Sex")

# One row per lunge. Columns are named <Joint>_<Plane>_Ph<1-4>_<NetChange|PeakVel>.
read_lunges <- function(kinematics, demographics) {
  d <- read_csv(kinematics, show_col_types = FALSE)
  hand <- read_csv(demographics, show_col_types = FALSE)
  prepare_lunges(d, hand)
}

prepare_lunges <- function(d, hand) {
  if (anyDuplicated(hand$SubjectID)) stop("A subject appears twice in the demographics file")
  if (anyDuplicated(d[c("SubjectID", "LungeNum")])) stop("A lunge appears twice in the kinematics file")
  if (any(d$QC_Flag == "Excluded", na.rm = TRUE)) stop("Excluded trials are still in the input")
  d <- d %>% left_join(hand %>% transmute(SubjectID, Hand = toupper(substr(trimws(FencingHand), 1, 1))),
                       by = "SubjectID")
  if (!all(d$Hand %in% c("L", "R"))) stop("Fencing hand is missing or unreadable for some subjects")
  events_ok <- with(d, 0 < E1_pct & E1_pct < E2_pct & E2_pct < E3_pct & E3_pct < 100)
  if (!all(events_ok)) stop(sum(!events_ok), " lunges have events out of order")
  d %>% mirror_left_handers() %>%
    mutate(across(all_of(c("SubjectID", FACTORS)), factor),
           Lunge = factor(paste(SubjectID, LungeNum, sep = "_")))
}

# Left handed fencers lean the other way in lab coordinates. Flipping the sign
# makes positive lateral bend mean "toward the weapon side" for everyone.
mirror_left_handers <- function(d) {
  cols <- grep("^Trunk_LatBend_", names(d), value = TRUE)
  d %>% mutate(across(all_of(cols), ~ if_else(Hand == "L", -.x, .x)))
}

to_long <- function(d) {
  cols <- grep("_Ph[1-4]_(NetChange|PeakVel)$", names(d), value = TRUE)
  d %>% select(SubjectID, Lunge, all_of(FACTORS), all_of(cols)) %>%
    pivot_longer(all_of(cols), names_to = c("Joint", "Phase", "Outcome"),
                 names_pattern = "^(.*)_Ph([1-4])_(.*)$", values_to = "Value") %>%
    filter(!is.na(Value)) %>%
    mutate(Phase = factor(PHASES[as.integer(Phase)], levels = PHASES))
}

phase_durations <- function(d) {
  d %>% transmute(SubjectID, Weapon, `1` = E1_pct, `2` = E2_pct - E1_pct,
                  `3` = E3_pct - E2_pct, `4` = 100 - E3_pct) %>%
    pivot_longer(`1`:`4`, names_to = "Phase", values_to = "Value") %>%
    mutate(Phase = factor(PHASES[as.integer(Phase)], levels = PHASES))
}

# Average each person over their lunges first, so someone with seven lunges does
# not count more than someone with two.
subject_summary <- function(long, ...) {
  long %>% group_by(..., SubjectID) %>% summarise(m = mean(Value), .groups = "drop") %>%
    group_by(...) %>% summarise(n_subjects = n(), mean = mean(m), sd = sd(m), .groups = "drop")
}
