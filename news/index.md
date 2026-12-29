# Changelog

## ffm 0.2.0

- New query operators supported:
  - [`is.na()`](https://rdrr.io/r/base/NA.html) (CQL: `IS NULL`, XML:
    `<fes:PropertyIsNull>`)
  - `!` (CQL: `NOT`, XML: `Not`)
  - `&` (CQL: `AND`, XML: `And`)
  - `|` (CQL: `OR`, XML: `Or`)
  - `()` (only useful for order operations in CQL)
- `%LIKE%` and `%ILIKE%` now support `*` as a wildcard operator. `%` is
  always converted to `*` internally to prevent encoding issues.
- `%ILIKE%` is now supported on XML using `matchCase='false'`.
- `%in%` now works on length-1 vectors in CQL.
- [`wfs_filter()`](https://jslth.github.io/ffm/reference/wfs_filter.md)
  now detects the language of filter inputs automatically.
- Added pre-checks to polygon filters and increased GML version of input
  polygons to prevent cryptic errors downstream.
- XML filters can now be provided using `filter`. Previously, XML
  filters were stacked in
  [`wfs_filter()`](https://jslth.github.io/ffm/reference/wfs_filter.md)
  corrupting them in the final query.
- HTML errors are now correctly wrapped. They can occur when a query
  cannot be processed.

## ffm 0.1.3

- always wrap values in brackets when CQL operator ‘IN’ is used.
- abort when scalar CQL operators (e.g., ==, \<, LIKE) are used with
  non-scalar vectors

## ffm 0.1.2

CRAN release: 2026-01-30

- fix bug where wfs_filter() would be not be able to adjust to provided
  filters that were created by itself
- small adjustments to documentation
- add URLs to DESCRIPTION
- change maintainer email

## ffm 0.1.1

CRAN release: 2025-11-09

- Initial CRAN submission.
