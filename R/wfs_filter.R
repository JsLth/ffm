#' WFS filters
#' @description
#' Utility functions to construct XML or CQL queries. These functions are the
#' backend of the \code{filter} argument in the filter capabilities of all
#' \code{ffm} functions that interact with a WFS (e.g., \code{\link{bkg_admin}},
#' \code{\link{bkg_clc}} or \code{bkb_geonames}).
#'
#' @param ... Used to construct filters. Dot arguments accept an R-like
#' syntax that is converted to CQL or XML queries internally. These queries
#' basically consist of a property name on the left, an aribtrary vector on the
#' right, and an operator that links both sides. If multiple queries are provided,
#' they will be chained with \code{AND}. For a list of supported operators, see
#' section 'Operators'.
#' @param filter A character string containing a valid CQL or XML filter. This
#' string is appended to the query constructed through \code{...}. Use this
#' argument to construct more complex filters. Defaults to \code{NULL}.
#' @param bbox An sf geometry or a boundary box vector of the format
#' \code{c(xmin, ymin, xmax, ymax)}. Used as a geometric filter to include
#' only those geometries that relate to \code{bbox} according to the predicate
#' specified in \code{predicate}. If an sf geometry is provided, coordinates
#' are automatically transformed to ESPG:25832 (the default CRS), otherwise
#' they are expected to be in EPSG:25832.
#' @param poly An sf geometry. Used as a geometric filter to include
#' only those geometries that relate to \code{poly} according to the predicate
#' specified in \code{predicate}. Coordinates are automatically transformed to
#' ESPG:25832 (the default CRS).
#' @param predicate A spatial predicate that is used to relate the output
#' geometries with the object specified in \code{bbox} or \code{poly}. For
#' example, if \code{predicate = "within"}, and \code{bbox} is specified,
#' returns only those geometries that lie within \code{bbox}. Can be one of
#' \code{"equals"}, \code{"disjoint"}, \code{"intersects"}, \code{"touches"},
#' \code{"crosses"}, \code{"within"}, \code{"contains"}, \code{"overlaps"},
#' \code{"relate"}, \code{"dwithin"}, or \code{"beyond"}. Defaults to
#' \code{"intersects"}.
#' @param geom_property Name of the geometry property included in the WFS.
#' In most cases, this is \code{"geom"}, but there are some exceptions.
#' @param default_crs A WFS defines a default CRS in which coordinates for
#' spatial filtering have to be provided. For BKG services, this is usually
#' EPSG:25832. All sf objects provided through \code{bbox} or \code{poly} are first
#' transformed to this CRS before creating the query.
#' @param lang Query language to use for constructing the query. One of
#' \code{"cql"} and \code{"xml"}. By default, almost all \code{ffm} functions
#' use CQL because it is simpler and less prone to errors. However, CQL is
#' limited in terms of query size. Especially when providing a \code{poly},
#' URLs can become so long that the WFS server will decline them. XML can be a
#' valid alternative to construct large queries. Additionally, some services
#' like the one used by \code{\link{bkg_geonames}} only support XML. If
#' \code{NULL}, defaults to \code{getOption("ffm_query_language")}.
#'
#' @section Operators: 
#' The following operators and their respective equivalents in CQL and
#' XML are supported:
#'
#' \tabular{lll}{
#'  \strong{R} \tab \strong{CQL} \tab \strong{XML}\cr
#'  \code{==} \tab \code{=} \tab \code{PropertyIsEqualTo}\cr
#'  \code{!=} \tab \code{<>} \tab \code{PropertyIsNotEqualTo}\cr
#'  \code{<} \tab \code{<} \tab \code{PropertyIsLessThan}\cr
#'  \code{>} \tab \code{>} \tab \code{PropertyIsGreaterThan}\cr
#'  \code{>=} \tab \code{>=} \tab \code{PropertyIsGreaterThanOrEqualTo}\cr
#'  \code{<=} \tab \code{<=} \tab \code{PropertyIsLessThanOrEqualTo}\cr
#'  \code{\%LIKE\%} \tab \code{LIKE} \tab \code{PropertyIsLike}\cr
#'  \code{\%ILIKE\%} \tab \code{ILIKE} \tab\cr
#'  \code{\%in\%} \tab \code{IN} \tab \code{PropertyIsEqualTo} and \code{Or}\cr
#'  \code{is.na()} \tab \code{IS NULL} \tab \code{PropertyIsNull}\cr
#'  \code{!} \tab \code{NOT} \tab \code{Not}\cr
#'  \code{&} \tab \code{AND} \tab \code{And}\cr
#'  \code{|} \tab \code{OR} \tab \code{Or}
#' }
#' 
#' Queries using \code{%LIKE%} or \code{%ILIKE%} can use \code{*} or \code{%}
#' as wildcards. For example, \code{"*burg"} would match various cities ending
#' in "burg".
#' 
#' In CQL, the order of operations can be controlled using parantheses. In XML,
#' parantheses work, but have no practical effect.
#' 
#' Note that comparisons never match missing values, so \code{!(col == "a")} does
#' not return rows where \code{col} is \code{NA}. Add \code{| is.na(col)} to do
#' that.
#'
#' To construct more complex queries, you can use the \code{filter} argument
#' to pass raw CQL or XML directly. Also note that you can switch between
#' CQL and XML queries using \code{options(ffm_query_language = "xml")}.
#' See also \code{\link{wfs_filter}}.
#' 
#' @details
#' Queries passed to \code{...} can be combined using \code{&} and \code{|},
#' grouped with parentheses and negated with \code{!}. Use \code{is.na(col)}
#' to test for NULL values. Multiple queries are joined with AND. Note that
#' comparisons never match NULL values, so \code{!(col == "a")} does not
#' return rows where \code{col} is NULL. Add \code{| is.na(col)} for that.
#'
#' @returns A CQL query or an XML query depending on the \code{lang} argument.
#'
#' @export
#'
#' @examples
#' # CQL and XML support mostly the same things.
#' wfs_filter(ags %LIKE% "05*", lang = "cql")
#' wfs_filter(ags %LIKE% "05*", lang = "xml")
#'
#' bbox <- c(xmin = 5, ymin = 50, xmax = 7, ymax = 52)
#' wfs_filter(bbox = bbox, lang = "cql", default_crs = 4326)
#' wfs_filter(bbox = bbox, lang = "xml", default_crs = 4326)
#'
#' # Using `filter`, more complex queries can be built.
#' wfs_filter(ars %LIKE% "*0", filter = "regierungs IS NOT NULL")
#'
#' # Negation, NULL tests and logical operators are supported.
#' wfs_filter(!(gen %LIKE% "Xanten"), !is.na(kreis))
#' wfs_filter((sn_l == 5 | sn_l == 6) & is.na(kreis))
#' 
#' # In CQL, the order of operations can be specified using parantheses.
#' wfs_filter((ags %LIKE% "05*" | ags %LIKE% "06*") & is.na(kreis), lang = "cql")
#'
#' wfs_filter(
#'   filter = "<fes:Not>
#'     <fes:PropertyIsNull>
#'       <fes:ValueReference>aussprache</fes:ValueReference>
#'     </fes:PropertyIsNull>
#'   </fes:Not>",
#'   lang = "xml"
#' )
wfs_filter <- function(...,
                       filter = NULL,
                       bbox = NULL,
                       poly = NULL,
                       predicate = "intersects",
                       geom_property = "geom",
                       default_crs = 25832,
                       lang = NULL) {
  lang <- lang %||%
    get_lang_from_filter(filter) %||%
    default_query_lang()
  rlang::arg_match(lang, c("xml", "cql"))
  check_filter(filter, lang = lang)

  filter_fun <- switch(lang, cql = cql_filter, xml = xml_filter)
  filter_fun(
    ...,
    filter = filter,
    bbox = bbox,
    poly = poly,
    predicate = predicate,
    geom_property = geom_property,
    default_crs = default_crs
  )
}


parse_quo <- function(quo) {
  parse_filter_expr(rlang::quo_get_expr(quo), rlang::quo_get_env(quo))
}


parse_filter_expr <- function(expr, env) {
  if (rlang::is_call(expr, "(", n = 1)) {
    return(list(type = "paren", x = parse_filter_expr(expr[[2]], env)))
  }

  if (rlang::is_call(expr, "!", n = 1)) {
    return(list(type = "not", x = parse_filter_expr(expr[[2]], env)))
  }

  if (rlang::is_call(expr, c("&", "|"), n = 2)) {
    return(list(
      type = if (rlang::call_name(expr) == "&") "and" else "or",
      x = parse_filter_expr(expr[[2]], env),
      y = parse_filter_expr(expr[[3]], env)
    ))
  }

  if (rlang::is_call(expr, "is.na")) {
    if (length(expr) != 2 || !rlang::is_symbol(expr[[2]])) {
      cli::cli_abort(paste(
        "`is.na()` in filter queries must be called on the name of a",
        "single column in the output."
      ))
    }
    return(list(type = "null", lhs = rlang::as_label(expr[[2]])))
  }

  c(list(type = "cmp", expr = expr), parse_pseudo_query(expr, env))
}


parse_pseudo_query <- function(expr, env) {
  if (!rlang::is_call(expr, n = 2)) {
    cli::cli_abort(c(
      "Invalid filter query provided.",
      "i" = paste(
        "A filter query must contain a property name of the left, a",
        "supported operator in the middle and a vector on the right."
      )
    ))
  }

  if (!rlang::is_symbol(expr[[2]])) {
    cli::cli_abort(paste(
      "The left-hand side of queries passed to `...` must be",
      "the name of a single column in the output."
    ))
  }

  operator <- rlang::as_label(expr[[1]])
  lhs <- rlang::as_label(expr[[2]])
  rhs <- rlang::eval_bare(expr[[3]], env = env)

  list(lhs = lhs, rhs = rhs, operator = operator)
}


default_query_lang <- function() {
  getOption("ffm_query_language", "cql")
}


is_wfs_filter <- function(x) {
  inherits(x, c("cql_filter", "xml_filter"))
}


get_lang_from_filter <- function(filter) {
  if (is.null(filter)) {
    return(NULL)
  }

  cls <- class(filter)
  if (is_wfs_filter(filter)) {
    return(strsplit(cls, "_")[[1]][1])
  }

  if (is.character(filter)) {
    # XML queries always have to start with a pointy bracket
    if (startsWith(trimws(filter), "<")) {
      "xml"
    } else {
      "cql"
    }
  }
}


check_filter <- function(filter, lang) {
  if (is.null(filter)) return()
  if (!is_string(filter) && !is_wfs_filter(filter)) {
    cli::cli_abort(paste(
      "Argument `filter` is expected to be a single character",
      "string or a query created by `wfs_filter()`."
    ))
  }

  filter_lang <- get_lang_from_filter(filter)
  if (!is.null(filter_lang) && !identical(filter_lang, lang)) {
    cli::cli_abort(c(
      "Argument `filter` is a filter of type {filter_lang}.",
      "i" = "Expected a filter of type {lang}."
    ))
  }
}


prepare_poly <- function(poly) {
  # Drop Z dimension and repair geometries
  poly <- sf::st_make_valid(sf::st_zm(poly))

  if (any(sf::st_is_empty(poly))) {
    cli::cli_abort("At least one geometry in `poly` is empty.")
  }

  sf::st_union(poly)
}