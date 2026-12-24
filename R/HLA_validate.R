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
#' of a `/`-delimited allele-ambiguity list and retains the list. A partially
#' valid list raises an error rather than silently dropping an alternative.
#'
#'
#' @param data A string containing an HLA allele.
#' @param take_first_allele A logical value or `"keep"`. If TRUE (the
#' default), a value containing GL String delimiters is silently reduced to its
#' first allele. If FALSE, such values raise an error. If `"keep"`, every
#' member of a `/`-delimited allele-ambiguity list is cleaned and retained;
#' other GL String delimiters and partially valid lists raise an error.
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
  if (identical(take_first_allele, FALSE)) {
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

  slash_input <- !is.na(data_chr) & grepl("/", data_chr, fixed = TRUE)
  malformed_slash <- slash_input &
    (startsWith(data_chr, "/") | endsWith(data_chr, "/") | grepl("//", data_chr, fixed = TRUE))
  if (any(malformed_slash)) {
    cli_abort(
      "Allele-ambiguity value {.val {data_chr[malformed_slash][1]}} contains an empty alternative. Every allele separated by {.val /} must be non-empty.",
      class = "hla_keep_validation_error",
      input_index = which(malformed_slash)[1L]
    )
  }

  # The common no-ambiguity path stays identical to the historical vectorised
  # extraction and avoids allocating a list for every value.
  if (!any(slash_input)) {
    return(as.character(str_extract(data_chr, allele_pattern)))
  }

  parts <- strsplit(data_chr, "/", fixed = TRUE)
  part_count <- lengths(parts)
  cell_idx <- rep.int(seq_along(data_chr), part_count)
  part_raw <- unlist(parts, use.names = FALSE)
  part_valid <- as.character(str_extract(part_raw, allele_pattern))

  # A dangling colon is the known failure shape for malformed molecular fields
  # (issue #65). Keep mode rejects it so that bug cannot insert a malformed
  # member into a list; single-value behavior remains for the separate issue.
  part_valid[!is.na(part_valid) & endsWith(part_valid, ":")] <- NA_character_

  valid_count <- tabulate(cell_idx[!is.na(part_valid)], nbins = length(data_chr))
  missing_part <- tolower(trimws(part_raw)) %in% c("blank", "-", "na")
  missing_count <- tabulate(cell_idx[missing_part], nbins = length(data_chr))
  missing_slash <- slash_input &
    (tolower(trimws(data_chr)) == "n/a" | missing_count == part_count)
  partially_valid <- slash_input & valid_count > 0L & valid_count < part_count
  if (any(partially_valid)) {
    cli_abort(
      "Allele-ambiguity value {.val {data_chr[partially_valid][1]}} contains an invalid alternative. Every allele separated by {.val /} must be valid when {.arg take_first_allele} is {.val keep}.",
      class = "hla_keep_validation_error",
      input_index = which(partially_valid)[1L]
    )
  }
  wholly_invalid <- slash_input & valid_count == 0L & !missing_slash
  if (any(wholly_invalid)) {
    cli_abort(
      "Allele-ambiguity value {.val {data_chr[wholly_invalid][1]}} contains no valid alternatives. Every allele separated by {.val /} must be valid when {.arg take_first_allele} is {.val keep}.",
      class = "hla_keep_validation_error",
      input_index = which(wholly_invalid)[1L]
    )
  }

  # Recognized all-missing slash values (for example "N/A" or "blank/blank")
  # are placeholders, not ambiguity lists. Preserve the historical NA result.
  out <- as.character(str_extract(data_chr, allele_pattern))
  valid_cells <- which(slash_input & valid_count == part_count)
  if (length(valid_cells) > 0L) {
    keep_part <- cell_idx %in% valid_cells
    out[valid_cells] <- unname(tapply(
      part_valid[keep_part],
      cell_idx[keep_part],
      paste,
      collapse = "/"
    ))
  }
  out
}
