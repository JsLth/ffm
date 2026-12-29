old <- options(ffm_query_language = "cql")
on.exit(options(old))

str_count <- function(pattern, text) {
  sum(gregexpr(pattern, text, fixed = TRUE)[[1]] > 0)
}

test_that("filter validation works", {
  expect_error(wfs_filter("a"), "Invalid filter query")
  expect_error(wfs_filter("a" == "test"), "column in the output")
})


test_that("objects do what they should", {
  expect_null(new_filter(NULL))
  expect_output(print(new_filter("test = 'a'")), "test = 'a'", fixed = TRUE)
})


# CQL ----
test_that("cql filters works with vectors", {
  expect_equal(unclass(wfs_filter(test == "a")), "test = 'a'")
  expect_equal(unclass(wfs_filter(test %in% "a")), "test IN ('a')")
  expect_equal(unclass(wfs_filter(test %in% c("a", "b"))), "test IN ('a', 'b')")
  expect_equal(unclass(wfs_filter(test > 1)), "test > 1")
  expect_equal(unclass(wfs_filter(test < 1)), "test < 1")
  expect_equal(unclass(wfs_filter(test >= 2)), "test >= 2")
  expect_equal(unclass(wfs_filter(test <= 2)), "test <= 2")
  expect_equal(unclass(wfs_filter(test %LIKE% "a")), "test LIKE 'a'")
  expect_equal(unclass(wfs_filter(test %ILIKE% "a")), "test ILIKE 'a'")
  expect_error(wfs_filter(test && 1), "not supported")
  expect_error(wfs_filter(test == c("a", "b")), "Non-scalar vectors")
})


test_that("cql filters can do spatial predicates", {
  bbox <- sf::st_bbox(c(xmin = 1, xmax = 2, ymin = 3, ymax = 4))
  fl1 <- wfs_filter(bbox = bbox)
  fl2 <- wfs_filter(poly = sf::st_as_sfc(bbox))
  expect_match(fl1, "1 3, 2 3, 2 4, 1 4, 1 3", fixed = TRUE)
  expect_match(fl2, "1 3, 1 4, 2 4, 2 3, 1 3", fixed = TRUE)

  fl3 <- wfs_filter(bbox = bbox, predicate = "equals")
  expect_match(fl3, "equals(", fixed = TRUE)

  expect_match(
    wfs_filter(bbox = bbox, geom_property = "geometry"),
    "geometry",
    fixed = TRUE
  )

  expect_match(
    wfs_filter(poly = sf::st_set_crs(sf::st_as_sfc(bbox), 3035), default_crs = 4326),
    "-29.08683 12.9936",
    fixed = TRUE
  )

  expect_error(wfs_filter(bbox = c(1,2,3,4)), "not a valid bbox")
})


test_that("cql filters can do multiple filters", {
  bbox <- sf::st_bbox(c(xmin = 1, xmax = 2, ymin = 3, ymax = 4))

  fl1 <- wfs_filter(test == "a", bbox = bbox)
  fl2 <- wfs_filter(test == "a", poly = sf::st_as_sfc(bbox))
  fl3 <- wfs_filter(bbox = bbox, poly = sf::st_as_sfc(bbox))
  expect_match(fl1, "'a' AND intersects", fixed = TRUE)
  expect_match(fl2, "'a' AND intersects", fixed = TRUE)
  expect_match(fl3, "1 3))) AND intersects", fixed = TRUE)
})


# XML ----
old <- options(ffm_query_language = "xml")
on.exit(options(old))

test_that("xml filters works with vectors", {
  fl1 <- wfs_filter(test == "a")
  fl2 <- wfs_filter(test %in% "a")
  fl3 <- wfs_filter(test > 1)
  fl4 <- wfs_filter(test < 1)
  fl5 <- wfs_filter(test >= 2)
  fl6 <- wfs_filter(test <= 2)
  fl7 <- wfs_filter(test %LIKE% "a")
  fl8 <- wfs_filter(test %ILIKE% "a")

  expect_match(format(fl1), "^<fes:Filter>")
  expect_match(format(fl1), "<fes:PropertyIsEqualTo>")
  expect_match(format(fl2), "<fes:PropertyIsEqualTo>")
  expect_match(format(fl3), "<fes:PropertyIsGreaterThan>")
  expect_match(format(fl4), "<fes:PropertyIsLessThan>")
  expect_match(format(fl5), "<fes:PropertyIsGreaterThanOrEqualTo>")
  expect_match(format(fl6), "<fes:PropertyIsLessThanOrEqualTo>")
  expect_match(format(fl7), '<fes:PropertyIsLike wildCard="*" singleChar="_" escapeChar="\\">', fixed = TRUE)
  expect_match(format(fl8), '<fes:PropertyIsLike wildCard="*" singleChar="_" escapeChar="\\" matchCase="false">', fixed = TRUE)

  vec <- c("a", "b")
  fl8 <- wfs_filter(test == vec)

  expect_equal(str_count("PropertyIsEqualTo", format(fl8)), 4)
})


test_that("xml filters can do spatial predicates", {
  bbox <- sf::st_bbox(c(xmin = 1, xmax = 2, ymin = 3, ymax = 4))
  fl1 <- format(wfs_filter(bbox = bbox))
  fl2 <- format(wfs_filter(poly = sf::st_as_sfc(bbox)))
  expect_match(fl1, "<gml:posList>1 3 2 3 2 4 1 4 1 3</gml:posList>", fixed = TRUE)
  expect_match(fl2, "<gml:posList>1 3 1 4 2 4 2 3 1 3</gml:posList>", fixed = TRUE)

  fl3 <- format(wfs_filter(bbox = bbox, predicate = "equals"))
  expect_match(fl3, "<fes:Equals>", fixed = TRUE)

  expect_match(
    format(wfs_filter(bbox = bbox, geom_property = "geometry")),
    "<fes:ValueReference>geometry</fes:ValueReference>",
    fixed = TRUE
  )

  fl4 <- format(wfs_filter(
    poly = sf::st_set_crs(sf::st_as_sfc(bbox), 3035),
    default_crs = 4326
  ))

  # should be compatible with different floating point systems
  expect_match(fl4, "12.99360", fixed = TRUE)
  expect_match(fl4, "-29.08683", fixed = TRUE)

  expect_error(wfs_filter(bbox = c(1,2,3,4)), "not a valid bbox")
})


test_that("xml filters can do multiple filters", {
  bbox <- sf::st_bbox(c(xmin = 1, xmax = 2, ymin = 3, ymax = 4))

  fl1 <- format(wfs_filter(test == "a", bbox = bbox))
  fl2 <- format(wfs_filter(test == "a", poly = sf::st_as_sfc(bbox)))
  fl3 <- format(wfs_filter(bbox = bbox, poly = sf::st_as_sfc(bbox)))
  expect_match(fl1, "<fes:And>", fixed = TRUE)
  expect_match(fl1, "<fes:PropertyIsEqualTo>", fixed = TRUE)
  expect_match(fl1, "<fes:Intersects>", fixed = TRUE)
  expect_match(fl2, "<fes:And>", fixed = TRUE)
  expect_match(fl2, "<fes:PropertyIsEqualTo>", fixed = TRUE)
  expect_match(fl2, "<fes:Intersects>", fixed = TRUE)
  expect_equal(str_count("fes:Intersects", format(fl3)), 4)
})


test_that("xml helpers work", {
  expect_equal(
    format(wfs_filter(filter = "<test>test</test>")),
    "<fes:Filter>\n  <test>test</test>\n</fes:Filter>"
  )

  expect_equal(make_node("a", list()), list(list(a = list())))
  expect_null(make_node("a", NULL))
  fl <- xml_filter_single("a", "b", "c")
  expect_named(fl[[1]], "c")

  xml1 <- make_wfs_xml("test")
  expect_s3_class(xml1, c("xml_document", "xml_node"))
  expect_match(as.character(xml1), "typeNames=\"test\"")

  xml2 <- make_wfs_xml("test", properties = "prop")
  expect_match(as.character(xml2), "<wfs:PropertyName>prop</wfs:PropertyName>")
  expect_no_error(make_wfs_xml("test", filter = list(NULL)))

  xml3 <- make_wfs_xml("prefix:test")
  expect_match(as.character(xml3), "xmlns:prefix")

  fl2 <- wfs_filter(test == "a")
  expect_output(print(fl2), format(fl2))
})


test_that("manual filters work the same as automatic filters", {
  f1 <- wfs_filter(sn_l == "05", lang = "xml")
  f2 <- wfs_filter(filter = wfs_filter(sn_l == "05", lang = "xml"), lang = "xml")
  expect_identical(f1, f2)
})

# Logical operators ----
test_that("cql supports negation, null tests and logic", {
  old <- options(ffm_query_language = "cql")
  on.exit(options(old))
  f <- function(x) unclass(x)
  expect_equal(f(wfs_filter(is.na(a))), "a IS NULL")
  expect_equal(f(wfs_filter(!is.na(a))), "NOT (a IS NULL)")
  expect_equal(f(wfs_filter(!(a %LIKE% "x"))), "NOT (a LIKE 'x')")
  expect_equal(f(wfs_filter(!a %LIKE% "x")), "NOT (a LIKE 'x')")
  expect_equal(f(wfs_filter(a == 1 & b == 2)), "a = 1 AND b = 2")
  expect_equal(f(wfs_filter(a == 1 | b == 2)), "a = 1 OR b = 2")
  expect_equal(
    f(wfs_filter((a == 1 | b == 2) & is.na(c))),
    "(a = 1 OR b = 2) AND c IS NULL"
  )
  expect_equal(f(wfs_filter(!(a == 1 | b == 2))), "NOT (a = 1 OR b = 2)")
  expect_equal(f(wfs_filter(!(a %in% c(1, 2)))), "NOT (a IN (1, 2))")
  expect_equal(
    f(wfs_filter((a == 1 & b == 2) | c == 3)),
    "(a = 1 AND b = 2) OR c = 3"
  )
  expect_equal(
    f(wfs_filter(a == 1 & b == 2 | c == 3)),
    "a = 1 AND b = 2 OR c = 3"
  )
  expect_equal(f(wfs_filter(a == 1 | b == 2, c == 3)), "(a = 1 OR b = 2) AND c = 3")
  expect_equal(
    f(wfs_filter(!(a == 1 & is.na(b)), c == 3)),
    "NOT (a = 1 AND b IS NULL) AND c = 3"
  )
  expect_error(wfs_filter(is.na(a == 1)), "name of a")
  expect_error(wfs_filter(is.na(a, b)), "name of a")
  expect_error(wfs_filter(!(a && 1)), "not supported")
})


test_that("xml supports negation, null tests and logic", {
  fx <- function(...) format(wfs_filter(..., lang = "xml"))
  has <- function(x, ...) {
    for (p in c(...)) expect_match(x, p, fixed = TRUE)
  }

  has(fx(is.na(a)), "<fes:PropertyIsNull>", "<fes:ValueReference>a<")
  has(fx(!is.na(a)), "<fes:Not>", "<fes:PropertyIsNull>")
  has(fx(!(a %LIKE% "x")), "<fes:Not>", "<fes:PropertyIsLike")
  has(fx(a == 1 & b == 2), "<fes:And>", "PropertyIsEqualTo")
  has(fx(a == 1 | b == 2), "<fes:Or>")
  has(
    fx((a == 1 | b == 2) & is.na(c)),
    "<fes:And>", "<fes:Or>", "<fes:PropertyIsNull>"
  )
  has(fx(!(a %in% c(1, 2))), "<fes:Not>", "<fes:Or>")
  expect_error(fx(is.na(a == 1)), "name of a")
  expect_error(fx(!(a && 1)), "not supported")
})


test_that("xml filters of multiple queries are combined with And", {
  x <- format(wfs_filter(!is.na(a), b == 1, lang = "xml"))
  expect_match(x, "<fes:And>", fixed = TRUE)
  expect_match(x, "<fes:Not>", fixed = TRUE)
})


test_that("language detection works", {
  expect_error(
    wfs_filter(
      filter = "<fes:Not>
        <fes:PropertyIsNull>
          <fes:ValueReference>aussprache</fes:ValueReference>
        </fes:PropertyIsNull>
      </fes:Not>",
      lang = "cql"
    ),
    "is a filter of type xml"
  )

  expect_error(
    wfs_filter(filter = "aussprache IS NOT NULL", lang = "xml"),
    "is a filter of type cql"
  )

  expect_error(wfs_filter(filter = 1), "expected to be a single character")
})