test_that("only left handers are mirrored, and only in lateral bend", {
  d <- prepare_lunges(lunges_csv, hand_csv); left <- d$Hand == "L"
  expect_gt(sum(left), 0)
  expect_equal(d$Trunk_LatBend_Ph1_NetChange[left], -lunges_csv$Trunk_LatBend_Ph1_NetChange[left])
  expect_equal(d$Trunk_LatBend_Ph1_NetChange[!left], lunges_csv$Trunk_LatBend_Ph1_NetChange[!left])
  expect_equal(d$FrontKnee_Flex_Ph1_NetChange, lunges_csv$FrontKnee_Flex_Ph1_NetChange)
})
test_that("phase durations add to 100 percent", {
  s <- phase_durations(prepare_lunges(lunges_csv, hand_csv)) |> dplyr::mutate(row = (dplyr::row_number() - 1) %/% 4) |>
    dplyr::group_by(row) |> dplyr::summarise(total = sum(Value))
  expect_equal(s$total, rep(100, nrow(lunges_csv)))
})
test_that("bad input stops the run", {
  expect_error(prepare_lunges(lunges_csv, hand_csv[-1, ]), "hand is missing")
  expect_error(prepare_lunges(rbind(lunges_csv, lunges_csv[1, ]), hand_csv), "appears twice")
  bad <- lunges_csv; bad$E2_pct[1] <- 5; expect_error(prepare_lunges(bad, hand_csv), "out of order")
  bad <- lunges_csv; bad$QC_Flag[1] <- "Excluded"; expect_error(prepare_lunges(bad, hand_csv), "Excluded")
})
test_that("people count equally however many lunges they have", {
  d <- tibble::tibble(SubjectID = c("a", "a", "a", "b"), Value = c(0, 0, 0, 10))
  expect_equal(subject_summary(d)$mean, 5)
})
