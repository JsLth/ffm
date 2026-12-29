test_that("regex_match works", {
  string <- "a b c"
  m1 <- regex_match(string, "(a) (b) (c)", i = 1)
  m2 <- regex_match(string, "(a) (b) (c)", i = 2)
  m3 <- regex_match(string, "(a) (b) (c)", i = 3)
  m5 <- regex_match(string, "(a) (b) (c)", i = 5)
  expect_equal(m1, "a b c")
  expect_equal(m2, "a")
  expect_equal(m3, "b")
  expect_equal(m5, NA_character_)
})


test_that("flexible dataframes work", {
  skip_if_not_installed("tibble")
  expect_s3_class(as_df(data.frame()), "tbl_df")

  with_mocked_bindings(
    expect_failure(expect_s3_class(as_df(data.frame()), "tbl_df")),
    loadable = function(...) FALSE
  )
})


test_that("utils work", {
  expect_equal(unbox(list()), list())
  expect_equal(unbox(list(1)), 1)
  expect_equal(unbox(list(1, 2)), list(1, 2))

  expect_equal(list() %__% 1, 1)
  expect_equal(list(1) %__% 1, list(1))
  expect_equal(NA %|||% 1, 1)
  expect_equal(NULL %|||% 1, 1)
  expect_equal(2 %|||% 1, 2)
})