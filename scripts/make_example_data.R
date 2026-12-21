# Made-up fencers. Means and spreads are round numbers chosen here, not taken
# from any participant. One effect is planted: saber fencers extend the back knee
# 20 degrees less during propulsion. Every other weapon difference is noise.
set.seed(11)
dir.create("data/example", showWarnings = FALSE, recursive = TRUE)
n <- 36; lunges <- 5
people <- data.frame(SubjectID = sprintf("EX%02d", 1:n), Weapon = rep(c("Epee", "Foil", "Saber"), each = n / 3),
                     Sex = rep(c("F", "M"), n / 2), CompLevel = rep(c("National", "International", "National"), n / 3),
                     FencingHand = ifelse(1:n %% 6 == 0, "Left", "Right"))
write.csv(people[c("SubjectID", "FencingHand")], "data/example/demographics.csv", row.names = FALSE)

d <- people[rep(1:n, each = lunges), c("SubjectID", "Weapon", "Sex", "CompLevel")]
d$LungeNum <- rep(1:lunges, n)
d$E1_pct <- round(25 + rnorm(nrow(d), 0, 3), 1); d$E2_pct <- round(55 + rnorm(nrow(d), 0, 3), 1)
d$E3_pct <- round(72 + rnorm(nrow(d), 0, 3), 1); d$QC_Flag <- "OK"
centre <- list(FrontKnee_Flex = c(15, -50, 25, 45), BackKnee_Flex = c(5, -40, -5, 5), Trunk_LatBend = c(5, 5, 5, 5))
left <- people$FencingHand[match(d$SubjectID, people$SubjectID)] == "Left"
for (joint in names(centre)) for (ph in 1:4) {
  spread <- c(6, 10, 6, 8)[ph]
  person <- rnorm(n, 0, spread)[match(d$SubjectID, people$SubjectID)]
  x <- centre[[joint]][ph] + person + rnorm(nrow(d), 0, spread / 2)
  if (joint == "BackKnee_Flex" && ph == 2) x <- x + 20 * (d$Weapon == "Saber")
  v <- sign(centre[[joint]][ph]) * (100 + 4 * abs(x)) + rnorm(nrow(d), 0, 25)
  if (joint == "Trunk_LatBend") { x[left] <- -x[left]; v[left] <- -v[left] }
  d[[paste0(joint, "_Ph", ph, "_NetChange")]] <- round(x, 2)
  d[[paste0(joint, "_Ph", ph, "_PeakVel")]] <- round(v, 1)
}
write.csv(d, "data/example/lunges.csv", row.names = FALSE)
cat("Wrote", nrow(d), "made-up lunges from", n, "made-up fencers\n")
