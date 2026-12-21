suppressPackageStartupMessages({library(nlme); library(emmeans)})

# One model per joint, outcome and factor, with all four phases together:
#   Value ~ Factor * Phase
#   random intercept for each subject within each phase, own variance per phase
#   random intercept for each lunge, linking the four phases of one lunge
#   own residual variance per phase, because the phases differ widely in scale
# Fitting each phase separately cannot ask whether weapons differ by phase.
fit_factor_phase <- function(d, f) {
  d <- droplevels(as.data.frame(d))
  m <- lme(as.formula(paste("Value ~", f, "* Phase")), data = d,
           random = list(SubjectID = pdDiag(~ 0 + Phase), Lunge = ~ 1),
           weights = varIdent(form = ~ 1 | Phase), method = "REML",
           control = lmeControl(opt = "optim", maxIter = 500, msMaxIter = 500))
  list(model = m, data = d, factor = f)
}

tests_overall <- function(fit) {
  as.data.frame(joint_tests(fit$model, data = fit$data, mode = "containment")) %>%
    transmute(Term = ifelse(`model term` == fit$factor, "Main",
                            ifelse(`model term` == "Phase", "Phase", "Interaction")),
              F = F.ratio, df1, df2, p = p.value)
}

tests_by_phase <- function(fit) {
  as.data.frame(joint_tests(fit$model, by = "Phase", data = fit$data, mode = "containment")) %>%
    filter(`model term` == fit$factor) %>%
    transmute(Phase = as.character(Phase), F = F.ratio, df1, df2, p = p.value)
}

pairs_by_phase <- function(fit) {
  emm <- emmeans(fit$model, as.formula(paste("~", fit$factor, "| Phase")), data = fit$data, mode = "containment")
  as.data.frame(pairs(emm, adjust = "tukey")) %>%
    transmute(Phase = as.character(Phase), Contrast = as.character(contrast), Estimate = estimate, SE, p_tukey = p.value)
}

fit_all <- function(long, factors = FACTORS) {
  jobs <- tidyr::crossing(distinct(long, Outcome, Joint), Factor = factors)
  parts <- lapply(seq_len(nrow(jobs)), function(i) {
    j <- jobs[i, ]
    fit <- tryCatch(fit_factor_phase(filter(long, Outcome == j$Outcome, Joint == j$Joint), j$Factor),
                    error = function(e) stop("Model failed for ", paste(j, collapse = " "), ": ", conditionMessage(e)))
    list(overall = bind_cols(j, tests_overall(fit)), phase = bind_cols(j, tests_by_phase(fit)),
         pairs = bind_cols(j, pairs_by_phase(fit)))
  })
  gatekeep(bind_rows(lapply(parts, `[[`, "overall")), bind_rows(lapply(parts, `[[`, "phase")),
           bind_rows(lapply(parts, `[[`, "pairs")))
}

# Benjamini-Hochberg across joints for the interaction, then across the four
# phases within a joint. A pairwise difference is only reported when the
# interaction and that phase's own test both survive.
gatekeep <- function(overall, phase, pairs, alpha = 0.05) {
  overall <- overall %>% group_by(Outcome, Factor, Term) %>% mutate(p_BH = p.adjust(p, "BH")) %>% ungroup()
  gate <- overall %>% filter(Term == "Interaction") %>% select(Outcome, Joint, Factor, p_interaction_BH = p_BH)
  key <- c("Outcome", "Joint", "Factor")
  phase <- phase %>% group_by(Outcome, Joint, Factor) %>% mutate(p_BH = p.adjust(p, "BH")) %>% ungroup() %>%
    left_join(gate, by = key) %>% mutate(open = p_interaction_BH < alpha & p_BH < alpha)
  pairs <- pairs %>% left_join(select(phase, all_of(key), Phase, open), by = c(key, "Phase")) %>%
    mutate(significant = open & p_tukey < alpha)
  list(overall = overall, phase = phase, pairs = pairs)
}

# Refit without extreme residuals and report whether the conclusion moves.
sensitivity <- function(long, factor = "Weapon", cutoff = 3) {
  groups <- distinct(long, Outcome, Joint)
  bind_rows(lapply(seq_len(nrow(groups)), function(i) {
    fit <- fit_factor_phase(filter(long, Outcome == groups$Outcome[i], Joint == groups$Joint[i]), factor)
    extreme <- abs(resid(fit$model, type = "normalized")) > cutoff
    p <- function(f) with(tests_overall(f), p[Term == "Interaction"])
    refit <- if (any(extreme)) fit_factor_phase(fit$data[!extreme, ], factor) else fit
    bind_cols(groups[i, ], tibble(removed = sum(extreme), p = p(fit), p_without_extremes = p(refit)))
  })) %>% group_by(Outcome) %>%
    mutate(p_BH = p.adjust(p, "BH"), p_BH_without_extremes = p.adjust(p_without_extremes, "BH"),
           conclusion_changed = (p_BH < 0.05) != (p_BH_without_extremes < 0.05)) %>% ungroup()
}
