# Usage: Rscript scripts/run_analysis.R [lunges.csv] [demographics.csv] [output_dir]
args <- commandArgs(trailingOnly = TRUE)
arg <- function(i, default) if (length(args) >= i) args[i] else default
source("R/data.R"); source("R/models.R"); suppressPackageStartupMessages(library(ggplot2))
out <- arg(3, "results/example"); dir.create(out, showWarnings = FALSE, recursive = TRUE)

lunges <- read_lunges(arg(1, "data/example/lunges.csv"), arg(2, "data/example/demographics.csv"))
long <- to_long(lunges)
res <- fit_all(long)
tables <- list(phase_duration = subject_summary(phase_durations(lunges), Phase, Weapon),
               descriptives = subject_summary(long, Outcome, Joint, Phase, Weapon),
               overall_tests = res$overall, phase_tests = res$phase, pairwise = res$pairs,
               sensitivity = sensitivity(long))
for (n in names(tables)) write_csv(tables[[n]] %>% mutate(across(where(is.double), ~ signif(.x, 5))),
                                   file.path(out, paste0(n, ".csv")))

person <- long %>% filter(Outcome == "NetChange") %>% group_by(Joint, Phase, Weapon, SubjectID) %>%
  summarise(Value = mean(Value), .groups = "drop")
p <- ggplot(person, aes(Phase, Value, colour = Weapon)) +
  geom_hline(yintercept = 0, colour = "grey75") +
  geom_point(position = position_jitterdodge(jitter.width = 0.12, dodge.width = 0.6, seed = 1), alpha = 0.35, size = 1.2) +
  stat_summary(fun = mean, geom = "point", shape = 95, size = 9, position = position_dodge(0.6), show.legend = FALSE) +
  facet_wrap(~Joint, ncol = 1, scales = "free_y", labeller = as_labeller(function(x) gsub("_", " ", x))) +
  scale_colour_manual(values = c("#0072B2", "#D55E00", "#009E73"), name = NULL) +
  labs(title = "Change in joint angle by lunge phase",
       subtitle = if (length(args) == 0) "Made-up example data. Points are people, bars are group means." else "Points are people, bars are group means.",
       x = NULL, y = "Degrees") +
  theme_classic(base_size = 11) + theme(legend.position = "top", strip.background = element_blank(),
    strip.text = element_text(face = "bold", hjust = 0), plot.title = element_text(face = "bold"))
ggsave(file.path(out, "angle_change.png"), p, width = 7.5, height = 7.5, dpi = 160)
print(as.data.frame(filter(res$overall, Term == "Interaction")), digits = 3)
print(as.data.frame(filter(res$pairs, significant)), digits = 3)
