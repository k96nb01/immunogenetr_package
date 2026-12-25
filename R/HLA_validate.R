#' @title HLA_validate
#'
#' @description Returns only HLA alleles in valid nomenclature, either serologic or molecular.
#' Simple numbers, such as "2" or "27" will be returned as-is. Suffixes that are not
#' WHO-recognized suffixes (L, S, C, A, Q, N) or G or P group designations will be removed.
#' For example "novel" at the end of the allele will be removed, while "n" at the end of the
#' allele will be retained. Other values, such as "blank" or "-" will be converted to NA values.
#' This function is helpful for cleaning up the typing of an entire table of HLA values.
#'
#' Each value is expected to hold a single allele. If a value contains GL String
#' delimiters ("^", "|", "+", "~", "/" or "?"), only the first allele is retained
#' (the historical behavior, controlled by `take_first_allele`); set
#' `take_first_allele = FALSE` to treat such values as malformed input and get
#' an error instead. Setting `take_first_allele = "keep"` cleans every member
#' of a `/`-delimited allele-ambiguity list and retains the list. Surrounding
#' whitespace is ignored. A list with an invalid member, including an empty
#' molecular field or more than four fields, raises an error.
#'
#'
#' @param data A string containing an HLA allele.
#' @param take_first_allele A logical value or `"keep"`. If TRUE (the
#' default), a value containing GL String delimiters is silently reduced to its
#' first allele. If FALSE, such values raise an error. If `"keep"`, every
#' member of a `/`-delimited allele-ambiguity list is cleaned and retained;
#' invalid alternatives and other GL String delimiters raise an error.
#'
#' @return A string with a valid HLA allele or NA if no valid allele was present.
#'
#' @examples
#' HLA_validate("HLA-A2")
#' HLA_validate("A*02:01:01:01N")
#' HLA_validate("A*02:01:01N")
#' HLA_validate("HLA-DRB1*02:03novel")
#' HLA_validate("HLA-DQB1*03:01v")
#' HLA_validate("HLA-DRB1*02:03P")
#' HLA_validate("HLA-DPB1*04:01:01G")
#' HLA_validate("2")
#' HLA_validate(2)
#' HLA_validate("B27")
#' HLA_validate("A*010101")
#' HLA_validate("-")
#' HLA_validate("blank")
#'
#' # The HLA_typing_LIS dataset contains a table with HLA typing spread across multiple columns:
#' print(HLA_typing_LIS)
#'
#' # Cleaning up the entire table. Note that blank values will be converted to "NA".
#' library(dplyr)
#' HLA_typing_LIS |> mutate(
#'   across(
#'     mA1Cd.recipient:mDPB12cd.recipient,
#'     HLA_validate
#'   )
#' )
#' @export
#'
#' @importFrom cli cli_abort
#' @importFrom stringr str_detect
#' @importFrom stringr str_extract

HLA_validate <- function(data, take_first_allele = TRUE) {
  keep_ambiguity <- is.character(take_first_allele) &&
    length(take_first_allele) == 1L &&
    !is.na(take_first_allele) &&
    take_first_allele == "keep"
  if (!keep_ambiguity &&
      !(is.logical(take_first_allele) &&
        length(take_first_allele) == 1L &&
        !is.na(take_first_allele))) {
    cli_abort("{.arg take_first_allele} must be {.val TRUE}, {.val FALSE}, or {.val keep}.")
  }

  data_chr <- as.character(data)

  # The function cleans one allele per value: str_extract below keeps only the
  # first allele of a multi-allele value. take_first_allele = TRUE preserves
  # that historical behavior; FALSE turns it into an error for callers that
  # want malformed input caught rather than truncated.
  if (!keep_ambiguity && !take_first_allele) {
    gl_input <- !is.na(data_chr) & str_detect(data_chr, "[\\^\\|\\+\\~/\\?]")
    if (any(gl_input)) {
      cli_abort("{sum(gl_input)} value{?s} passed to {.fn HLA_validate} contain{?s/} GL String delimiters (e.g. {.val {data_chr[gl_input][1]}}), but each value must hold a single allele when {.arg take_first_allele} is FALSE. Use the GL String functions (e.g. {.fn GLstring_expand_longer}) to work with multi-allele values.")
    }
  }

  allele_pattern <- "(HLA-)?([:alnum:]*)(\\*)?[:digit:]{1,}:?[:digit:]*:?[:digit:]*:?[:digit:]*([GPLSCAQNgplscaqn](?!.))*"

  if (!keep_ambiguity) {
    return(as.character(str_extract(data_chr, allele_pattern)))
  }

  other_gl_input <- !is.na(data_chr) & str_detect(data_chr, "[\\^\\|\\+\\~\\?]")
  # Supply the original vector index so table callers can report its location.
  if (any(other_gl_input)) {
    cli_abort(
      "{sum(other_gl_input)} value{?s} passed to {.fn HLA_validate} contain{?s/} GL String delimiters other than {.val /} (e.g. {.val {data_chr[other_gl_input][1]}}). Only allele ambiguity separated by {.val /} can be retained when {.arg take_first_allele} is {.val keep}.",
      class = "hla_keep_validation_error",
      input_index = which(other_gl_input)[1L]
    )
  }

  # Avoid splitting or applying stricter allele syntax to ordinary values.
  slash_cells <- which(!is.na(data_chr) & grepl("/", data_chr, fixed = TRUE))
  if (length(slash_cells) == 0L) {
    return(as.character(str_extract(data_chr, allele_pattern)))
  }

  slash_values <- trimws(data_chr[slash_cells], whitespace = "[\\h\\v]")
  malformed_slash <- startsWith(slash_values, "/") |
    endsWith(slash_values, "/") | grepl("//", slash_values, fixed = TRUE)
  if (any(malformed_slash)) {
    bad_cell <- slash_cells[which(malformed_slash)[1L]]
    cli_abort(
      "Allele-ambiguity value {.val {data_chr[bad_cell]}} contains an empty alternative. Every allele separated by {.val /} must be non-empty.",
      class = "hla_keep_validation_error",
      input_index = bad_cell
    )
  }

  parts <- strsplit(slash_values, "/", fixed = TRUE)
  part_count <- lengths(parts)
  list_idx <- rep.int(seq_along(slash_values), part_count)
  part_raw <- trimws(unlist(parts, use.names = FALSE), whitespace = "[\\h\\v]")

  # Match a complete member with up to four nonempty fields. A recognized
  # suffix is retained; an alphabetic annotation such as "novel" is cleaned.
  # Before an asterisk, a locus can be a name with optional trailing digits,
  # a single-digit shorthand such as "3", or empty for forms such as "*17".
  # Anchoring both ends prevents extraction from hiding malformed fields or
  # another allele within the same member.
  retained_pattern <- paste0(
    "^(?:HLA-)?(?:(?:[[:alpha:]]+[[:digit:]]*|[[:digit:]])?\\*|[[:alpha:]]*)",
    "[[:digit:]]+",
    "(?::[[:digit:]]+){0,3}(?:[GPLSCAQNgplscaqn]$|(?=[[:space:]]*[[:alpha:]]+$|$))"
  )
  part_name <- sub("^HLA-", "HLA-", part_raw, ignore.case = TRUE)
  part_valid <- str_extract(part_name, retained_pattern)

  valid_count <- tabulate(list_idx[!is.na(part_valid)], nbins = length(slash_values))
  missing_part <- tolower(part_raw) %in% c("blank", "-", "na")
  missing_count <- tabulate(list_idx[missing_part], nbins = length(slash_values))
  missing_slash <- grepl("^n[\\h\\v]*/[\\h\\v]*a$", slash_values, ignore.case = TRUE, perl = TRUE) |
    missing_count == part_count
  partially_valid <- valid_count > 0L & valid_count < part_count
  if (any(partially_valid)) {
    bad_cell <- slash_cells[which(partially_valid)[1L]]
    cli_abort(
      "Allele-ambiguity value {.val {data_chr[bad_cell]}} contains an invalid alternative. Every allele separated by {.val /} must be valid when {.arg take_first_allele} is {.val keep}.",
      class = "hla_keep_validation_error",
      input_index = bad_cell
    )
  }
  wholly_invalid <- valid_count == 0L & !missing_slash
  if (any(wholly_invalid)) {
    bad_cell <- slash_cells[which(wholly_invalid)[1L]]
    cli_abort(
      "Allele-ambiguity value {.val {data_chr[bad_cell]}} contains no valid alternatives. Every allele separated by {.val /} must be valid when {.arg take_first_allele} is {.val keep}.",
      class = "hla_keep_validation_error",
      input_index = bad_cell
    )
  }

  # Recognized all-missing slash values (for example "N/A" or "blank/blank")
  # are placeholders, not ambiguity lists. Preserve the historical NA result.
  out <- rep(NA_character_, length(data_chr))
  out[-slash_cells] <- str_extract(data_chr[-slash_cells], allele_pattern)
  valid_lists <- which(valid_count == part_count)
  if (length(valid_lists) > 0L) {
    keep_part <- list_idx %in% valid_lists
    out[slash_cells[valid_lists]] <- unname(tapply(
      part_valid[keep_part],
      list_idx[keep_part],
      paste,
      collapse = "/"
    ))
  }
  out
}
