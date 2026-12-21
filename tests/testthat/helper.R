root <- normalizePath(file.path("..", "..")); source(file.path(root, "R/data.R")); source(file.path(root, "R/models.R"))
lunges_csv <- readr::read_csv(file.path(root, "data/example/lunges.csv"), show_col_types = FALSE)
hand_csv <- readr::read_csv(file.path(root, "data/example/demographics.csv"), show_col_types = FALSE)
