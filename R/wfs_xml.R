xml_filter <- function(...,
                       filter = NULL,
                       bbox = NULL,
                       poly = NULL,
                       predicate = "intersects",
                       geom_property = "geom",
                       default_crs = 25832) {
  rlang::check_dots_unnamed()
  dots <- rlang::enquos(...)

  # if filter is provided as character, try to to convert to xml list first
  if (!is.null(filter) && is.character(filter)) {
    filter <- chr_as_xml(filter)
    filter <- xml2::as_list(filter, ns = xml2::xml_ns(filter))
  }
  filter <- drop_filter_node(filter)

  ops <- do.call(c, lapply(dots, function(q) xml_node(parse_quo(q))))
  geom_filter <- xml_spatial(
    bbox = bbox,
    poly = poly,
    predicate = predicate,
    geom = geom_property,
    default_crs = default_crs
  )

  filter_expr <- c(ops, filter, geom_filter)
  if (length(filter_expr) > 1) {
    filter_expr <- make_node("fes:And", filter_expr)
  }

  filter <- make_node("fes:Filter", filter_expr)
  new_filter(filter, type = "xml")
}


drop_filter_node <- function(x) {
  x <- unclass(x)
  if (length(x) == 1 && is.null(names(x)) && is.list(x[[1]])) {
    x <- x[[1]]
  }
  if (identical(names(x), "fes:Filter")) {
    x <- x[[1]]
  }
  x
}


chr_as_xml <- function(x) {
  x <- sprintf(
    paste(
      '<wfs:GetFeature xmlns:wfs="http://www.opengis.net/wfs/2.0"',
      'xmlns:fes="http://www.opengis.net/fes/2.0">%s</wfs:GetFeature>'
    ),
    x
  )

  xml2::as_xml_document(x)
}


list_as_xml <- function(x, find = NULL) {
  x <- make_node(
    "wfs:GetFeature",
    x,
    attrs = list(
      `xmlns:fes` = "http://www.opengis.net/fes/2.0",
      `xmlns:gml` = "http://www.opengis.net/gml/3.2"
    )
  )
  x <- xml2::as_xml_document(unclass(x))

  if (!is.null(find)) {
    x <- xml2::xml_find_first(x, find)
  }

  x
}


#' @export
format.xml_filter <- function(x, ...) {
  x <- list_as_xml(x, find = ".//fes:Filter")
  as.character(x)
}


#' @export
print.xml_filter <- function(x, ...) {
  cat(format(x, ...), "\n")
  invisible(x)
}


xml_spatial <- function(bbox = NULL,
                        poly = NULL,
                        predicate = "intersects",
                        geom = "geom",
                        default_crs = 25832) {
  if (!is.null(poly)) {
    poly <- prepare_poly(poly)
    poly <- xml_predicate(
      poly,
      predicate = predicate,
      geom = geom,
      default_crs = default_crs
    )
  }

  if (!is.null(bbox)) {
    bbox <- sf::st_as_sfc(sf::st_bbox(bbox)) %except%
      cli::cli_abort("Argument `bbox` is not a valid bbox.")
    bbox <- xml_predicate(
      bbox,
      predicate = predicate,
      geom = geom,
      default_crs = default_crs
    )
  }

  c(poly, bbox)
}


xml_predicate <- function(poly,
                          predicate = "intersects",
                          geom = "geom",
                          default_crs = 25832) {
  if (!is.na(sf::st_crs(poly))) {
    poly <- sf::st_transform(poly, crs = default_crs)
  } else {
    sf::st_crs(poly) <- default_crs
  }

  gml <- st_as_gml(sf::st_geometry(poly))
  make_node(sprintf("fes:%s", to_title(predicate)), list(
    make_node("fes:ValueReference", text = geom),
    gml
  ))
}


st_as_gml <- function(x) {
  tempf <- tempfile(fileext = ".gml")
  on.exit(unlink(c(tempf, sub("gml$", "xsd", tempf), sub("gml$", "gfs", tempf))))
  sf::st_write(
    x,
    tempf,
    driver = "GML",
    dataset_options = "FORMAT=GML3",
    quiet = TRUE
  )
  poly_gml <- xml2::read_xml(tempf)
  ns <- xml2::xml_ns(poly_gml)
  poly_gml <- xml2::xml_find_first(poly_gml, ".//ogr:geometryProperty", ns = ns)
  gml_add_ids(poly_gml, ns)
  xml2::as_list(poly_gml, ns = ns)
}


gml_add_ids <- function(node, ns) {
  types <- c(
    "Point", "LineString", "Curve", "Polygon", "Surface",
    "MultiPoint", "MultiCurve", "MultiSurface", "MultiGeometry"
  )
  cond <- paste(sprintf("local-name() = '%s'", types), collapse = " or ")
  geoms <- xml2::xml_find_all(node, sprintf(".//*[%s]", cond), ns = ns)
  for (i in seq_along(geoms)) {
    xml2::xml_set_attr(geoms[[i]], "gml:id", sprintf("g%d", i), ns = ns)
  }
  invisible(node)
}


xml_node <- function(node) {
  switch(
    node$type,
    cmp = xml_operators(node),
    null = make_node(
      "fes:PropertyIsNull",
      list(make_node("fes:ValueReference", node$lhs))
    ),
    paren = xml_node(node$x),
    not = make_node("fes:Not", xml_node(node$x)),
    and = make_node(
      "fes:And",
      list(xml_node(node$x), xml_node(node$y))
    ),
    or = make_node(
      "fes:Or",
      list(xml_node(node$x), xml_node(node$y))
    )
  )
}


xml_operators <- function(query) {
  rhs <- query$rhs
  lhs <- query$lhs
  operator <- query$operator

  if (!operator %in% names(xml_all_operators)) {
    expr <- rlang::expr_deparse(query$expr)
    cli::cli_abort(c(
      "Operator `{operator}` is not supported in `{expr}`.",
      "i" = "Try one of the following operators: {names(xml_all_operators)}."
    ))
  }

  attrs <- switch(
    operator,
    "%LIKE%" = list(
      wildCard = "*",
      singleChar = "_",
      escapeChar = "\\"
    ),
    "%ILIKE%" = list(
      wildCard = "*",
      singleChar = "_",
      escapeChar = "\\",
      matchCase = "false"
    )
  )

  operator <- do.call(switch, c(list(operator), xml_all_operators))

  # Replace % with * internally, because % can lead to some awkward encoding issues
  if (!is.null(attrs)) {
    rhs <- gsub("%", "*", rhs, fixed = TRUE)
  }

  query <- lapply(rhs, function(x) {
    make_node(
      sprintf("fes:%s", operator),
      xml_filter_single(lhs, x),
      attrs = attrs
    )
  })

  if (length(rhs) > 1) {
    query <- make_node("fes:Or", query)
  } else {
    query <- query[[1]]
  }

  query
}


xml_filter_single <- function(lhs, rhs, link = NULL) {
  filter <- list(
    make_node("fes:ValueReference", lhs),
    make_node("fes:Literal", rhs)
  )

  if (!is.null(link)) {
    filter <- make_node(link, filter)
  }

  filter
}


make_node <- function(name, text = list(), attrs = list()) {
  if (is.null(text)) return()
  text <- if (is.list(text)) text else list(text)
  attributes(text) <- attrs
  node <- list(text)
  names(node) <- name
  list(node)
}


make_wfs_xml <- function(type_name,
                         version = "2.0.0",
                         format = "application/json",
                         epsg = 3035,
                         properties = NULL,
                         filter = NULL,
                         count = NULL,
                         ...) {
  if (!is.null(properties)) {
    properties <- lapply(
      properties,
      function(prop) make_node("wfs:PropertyName", prop)
    )
  }

  if (is.null(unlist(filter))) {
    filter <- NULL
  }

  query <- make_node(
    "wfs:Query",
    list(
      properties,
      filter
    ),
    attrs = list(typeNames = type_name, srsName = epsg)
  )

  attrs <- list(
    service = "WFS",
    version = version,
    outputFormat = format,
    `xmlns:wfs` = "http://www.opengis.net/wfs/2.0",
    `xmlns:fes` = "http://www.opengis.net/fes/2.0",
    `xmlns:gml` = "http://www.opengis.net/gml/3.2",
    `xmlns:xsi` = "http://www.w3.org/2001/XMLSchema-instance",
    ...,
    count = count
  )

  # detect namespace in type name
  if (grepl(":", type_name, fixed = TRUE)) {
    prefix <- strsplit(type_name, ":")[[1]][1]
    extra_ns <- list(paste0("http://www.opengis.net/", prefix))
    names(extra_ns) <- paste0("xmlns:", prefix)

    # only add it if it doesnt exist yet
    if (!names(extra_ns) %in% names(attrs)) {
      attrs <- c(attrs, extra_ns)
    }
  }

  root <- make_node("wfs:GetFeature", query, attrs = attrs)
  xml2::as_xml_document(root)
}


xml_all_operators <- list(
  "==" = "PropertyIsEqualTo",
  "!=" = "PropertyIsNotEqualTo",
  ">" = "PropertyIsGreaterThan",
  "<" = "PropertyIsLessThan",
  ">=" = "PropertyIsGreaterThanOrEqualTo",
  "<=" = "PropertyIsLessThanOrEqualTo",
  "%LIKE%" = "PropertyIsLike",
  "%ILIKE%" = "PropertyIsLike",
  "%in%" = "PropertyIsEqualTo"
)
