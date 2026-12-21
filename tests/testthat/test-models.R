long <- to_long(prepare_lunges(lunges_csv, hand_csv))
res <- fit_all(dplyr::filter(long, Outcome == "NetChange"), "Weapon")
test_that("the planted effect is found, in the right phase and size", {
  hit <- dplyr::filter(res$pairs, significant)
  expect_equal(unique(hit$Joint), "BackKnee_Flex"); expect_equal(unique(hit$Phase), "Propulsion")
  expect_setequal(hit$Contrast, c("Epee - Saber", "Foil - Saber"))
  expect_true(all(abs(hit$Estimate + 20) < 2 * hit$SE + 4))
})
test_that("a joint with no planted effect stays closed", {
  expect_false(any(dplyr::filter(res$phase, Joint == "FrontKnee_Flex")$open))
})
test_that("the gate needs both the interaction and the phase test", {
  k <- tibble::tibble(Outcome = "o", Joint = c("a", "b"), Factor = "Weapon")
  overall <- dplyr::mutate(k, Term = "Interaction", p = c(0.001, 0.9))
  phase <- tidyr::crossing(k, Phase = c("1", "2")) |> dplyr::mutate(p = c(0.001, 0.8, 0.001, 0.8))
  pairs <- dplyr::mutate(phase, p_tukey = 0.001)
  expect_equal(gatekeep(overall, phase, pairs)$pairs$significant, c(TRUE, FALSE, FALSE, FALSE))
})
test_that("correction is across joints within one outcome and factor", {
  o <- tibble::tibble(Outcome = rep(c("x", "y"), each = 2), Joint = c("a", "b", "a", "b"), Factor = "Sex", Term = "Interaction", p = c(.01, .04, .2, .3))
  ph <- dplyr::mutate(o, Phase = "1"); pr <- dplyr::mutate(ph, p_tukey = 1)
  expect_equal(gatekeep(o, ph, pr)$overall$p_BH, c(.02, .04, .3, .3))
})
