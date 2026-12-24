#' @title HLA_columns_to_GLstring
#'
#' @description A function to take HLA typing data spread across different columns,
#' as is often found in wild-caught data, and transform it to a GL String. If column names
#' have anything besides the locus name and a number (e.g. "mA1Cd" instead of just "A1"),
#' the function will have trouble determining the locus from the column name. The `prefix_to_remove`
#' and `suffix_to_remove` arguments can be used to clean up the column names. See the example for
#' how these arguments are used.
#'
#' @param data A data frame with each row including an HLA typing result, with
#' individual columns containing a single allele or, when requested, a
#' `/`-delimited allele-ambiguity list (see `take_first_allele`).
#' @param HLA_typing_columns A list of columns containing the HLA alleles. Tidyselect is supported.
#' @param prefix_to_remove An optional string of characters to remove from the
#' locus names. The goal is to get the column names to the locus and a number. For example,
#' columns named "mDRB11Cd" and "mDRB12Cd" should use the `prefix_to_remove` value of "m".
#' @param suffix_to_remove An optional string of characters to remove from the
#' locus names. Using the example above, the `suffix_to_remove` value will be "Cd".
#' @param nomenclature An optional declaration of the output nomenclature, applied
#' per locus. By default (`NULL`) each cell is auto-detected: a value is molecular
#' if it contains a colon, starts with a zero, contains a non-leading asterisk, or
#' sits in a DQA1/DPA1/DPB1 column (a bare leading asterisk such as `"*17"` is
#' not itself a molecular signal). For retained alternatives this locus rule
#' uses each alternative's resolved locus. Supply `"mol"` or `"ser"` to force
#' every selected locus to that nomenclature, or a named vector to set it per locus, e.g.
#' `c("HLA-Cw" = "ser", "HLA-DRB1" = "mol")`. Keys such as `"HLA-C"` and
#' `"HLA-Cw"` are equivalent. Use `"HLA-DQA1"`, `"HLA-DPA1"`, and
#' `"HLA-DPB1"` as keys for those loci. Relabeling is structural only:
#' `"ser"` strips any asterisk and uses the serologic locus name. `"mol"`
#' uses the molecular locus name. No
#' cross-nomenclature allele translation is performed. A retained ambiguity
#' list containing a DR51/52/53 broad specificity raises an error if molecular
#' nomenclature is forced for its resolved locus. Leave `nomenclature` unset
#' for that locus to retain the broad specificity in serologic form.
#' @param take_first_allele A logical value or `"keep"`. If TRUE (the
#' default), a cell containing GL String delimiters (`"^"`, `"|"`, `"+"`,
#' `"~"`, `"/"` or `"?"`) is silently reduced to its first allele. If FALSE,
#' such cells raise an error. If `"keep"`, `/`-delimited allele ambiguity is
#' retained and every allele is trimmed, cleaned and prefixed independently.
#' Invalid alternatives raise an error with the row and column, while duplicate
#' alternatives are preserved. A list mixing bare colon-delimited allele
#' fields with a single field written as digits and an optional allele
#' suffix is rejected as ambiguous shorthand.
#' A grouped DRB345 column requires alternatives that identify a specific
#' locus, such as a DR51/52/53 broad specificity or a written DRB3/4/5 allele.
#' Cells containing any other GL String delimiter still raise an error.
#'
#' @return A list of GL Strings in the order of the original data frame.
#'
#' @examples
#' # The HLA_typing_LIS dataset contains a table as might be found in a clinical laboratory
#' # information system:
#' print(HLA_typing_LIS)
#'
#' # The `HLA_columns_to_GLstring` function can be used to coerce typing spread across
#' # multiple columns into a GL String:
#' library(dplyr)
#' HLA_typing_LIS |>
#'   mutate(
#'     GL_string = HLA_columns_to_GLstring(
#'       pick(everything()),
#'       HLA_typing_columns = mA1Cd.recipient:mDPB12cd.recipient,
#'       prefix_to_remove = "m",
#'       suffix_to_remove = "Cd.recipient"
#'     ),
#'     .after = patient
#'   ) |>
#'   select(patient, GL_string)
#'
#' @export
#'
#' @importFrom dplyr select
#' @importFrom dplyr ungroup
#' @importFrom cli cli_abort
#' @importFrom stringi stri_startswith_fixed stri_endswith_fixed

HLA_columns_to_GLstring <- function(data, HLA_typing_columns, prefix_to_remove = "", suffix_to_remove = "", nomenclature = NULL, take_first_allele = TRUE) {
  # Validate the data frame input up-front.
  check_data_frame(data, "data")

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

  # Resolve the tidyselect argument to a character vector of column names.
  col2mod <- names(select(ungroup(data), {{ HLA_typing_columns }}))

  n_rows <- nrow(data)
  n_cols <- length(col2mod)
  if (n_cols == 0L) {
    cli_abort("{.arg HLA_typing_columns} did not select any columns.")
  }

  # -------------------------------------------------------------------------
  # Iteration 6 rewrite: build the GL Strings with a single vectorised pass
  # over a flattened allele matrix instead of the previous pivot_longer ->
  # 12-stage mutate pipeline -> two summarise/str_flatten joins. Every
  # column-level decision (locus name, serologic map, "always molecular"
  # flag) is computed once per column rather than once per cell.
  # -------------------------------------------------------------------------

  # --- Per-column setup (O(n_cols)) -----------------------------------------

  # Strip the optional user-supplied prefix and suffix from each column name
  # case-insensitively using stringi's fixed-string prefix/suffix matchers.
  # This avoids the regex-escape + stringr round-trip that v1 used.
  trunc_names <- col2mod
  if (nzchar(prefix_to_remove)) {
    starts <- stringi::stri_startswith_fixed(trunc_names, prefix_to_remove, case_insensitive = TRUE)
    trunc_names[starts] <- substr(
      trunc_names[starts],
      nchar(prefix_to_remove) + 1L,
      nchar(trunc_names[starts])
    )
  }
  if (nzchar(suffix_to_remove)) {
    ends <- stringi::stri_endswith_fixed(trunc_names, suffix_to_remove, case_insensitive = TRUE)
    trunc_names[ends] <- substr(
      trunc_names[ends],
      1L,
      nchar(trunc_names[ends]) - nchar(suffix_to_remove)
    )
  }
  # Strip any leading "HLA-" / locus prefix while keeping the locus itself.
  trunc_names <- HLA_prefix_remove(trunc_names, keep_locus = TRUE)
  lower_names <- tolower(trunc_names)

  # One vectorised locus resolver is shared by column names and written allele
  # loci. Keeping these rules in one place prevents retained ambiguity from
  # accepting a different set of spellings than ordinary cells.
  resolve_locus <- function(x) {
    if (length(x) == 0L) {
      return(character())
    }
    x <- tolower(HLA_prefix_remove(x, keep_locus = TRUE))
    out <- rep("unknown", length(x))

    out[startsWith(x, "a")] <- "HLA-A"
    out[startsWith(x, "b")] <- "HLA-B"
    out[startsWith(x, "bw")] <- "HLA-Bw"
    out[startsWith(x, "c")] <- "HLA-C"
    out[startsWith(x, "cw")] <- "HLA-Cw"
    out[startsWith(x, "dr")] <- "HLA-DR"
    out[startsWith(x, "drb1")] <- "HLA-DRB1"
    out[startsWith(x, "drb3")] <- "HLA-DRB3"
    out[startsWith(x, "drb4")] <- "HLA-DRB4"
    out[startsWith(x, "drb5")] <- "HLA-DRB5"
    out[startsWith(x, "drb345")] <- "HLA-DRB345"
    out[startsWith(x, "dq")] <- "HLA-DQ"
    out[startsWith(x, "dqa1")] <- "HLA-DQA1"
    out[startsWith(x, "dqb1")] <- "HLA-DQB1"
    out[startsWith(x, "dpa1")] <- "HLA-DPA1"
    out[startsWith(x, "dpb1")] <- "HLA-DPB1"
    out
  }

  # Written allele loci use a finite set of accepted aliases. Normalize those
  # aliases to spellings understood by the column resolver, then reuse that
  # resolver. The exact match is important: prefix matching alone would
  # incorrectly accept bogus loci such as "ABC" or "DROLL".
  normalize_locus_alias <- function(x) {
    if (length(x) == 0L) {
      return(character())
    }
    x <- tolower(HLA_prefix_remove(x, keep_locus = TRUE))
    aliases <- c(
      "a" = "a", "b" = "b", "bw" = "bw", "c" = "c", "cw" = "cw",
      "dr" = "dr", "drw" = "dr", "drb1" = "drb1",
      "drb3" = "drb3", "drb4" = "drb4", "drb5" = "drb5",
      "1" = "drb1", "3" = "drb3",
      "4" = "drb4", "5" = "drb5",
      "dq" = "dq", "dqw" = "dq", "dqb1" = "dqb1",
      "dqa" = "dqa1", "dqa1" = "dqa1",
      "dp" = "dpb1", "dpw" = "dpb1", "dpb" = "dpb1",
      "dpb1" = "dpb1", "dpa" = "dpa1", "dpa1" = "dpa1"
    )
    unname(aliases[x])
  }

  locus_from_name <- resolve_locus(lower_names)

  # Early error — same message shape the v1 function produced.
  bad_idx <- which(locus_from_name == "unknown")
  if (length(bad_idx) > 0L) {
    cli_abort(
      "The column(s) {.val {col2mod[bad_idx]}} could not be parsed to determine HLA loci."
    )
  }

  # Serologic-name lookup map, keyed by the molecular locus names above.
  serologic_map <- c(
    "HLA-A" = "HLA-A",
    "HLA-B" = "HLA-B",
    "HLA-Bw" = "HLA-Bw",
    "HLA-C" = "HLA-Cw",
    "HLA-Cw" = "HLA-Cw",
    "HLA-DRB1" = "HLA-DR",
    "HLA-DRB345" = "HLA-DR",
    "HLA-DRB3" = "HLA-DR",
    "HLA-DRB4" = "HLA-DR",
    "HLA-DRB5" = "HLA-DR",
    "HLA-DR" = "HLA-DR",
    "HLA-DQB1" = "HLA-DQ",
    "HLA-DQA1" = "HLA-DQA",
    "HLA-DQ" = "HLA-DQ",
    "HLA-DPA1" = "HLA-DPA",
    "HLA-DPB1" = "HLA-DPB"
  )
  serologic_name_col <- serologic_map[locus_from_name]

  # Canonical (nomenclature-independent) locus identity. Collapses serologic
  # locus spellings onto their molecular locus so the two are treated as ONE
  # locus: a "Cw" column and a "C" column - or serologic and molecular values
  # in the same column - group together (never split across "^"), and molecular
  # output always uses the molecular name (Cw -> C). Bw is left as-is (it is an
  # epitope, not a molecular locus). (issue #40 §5.4)
  canonical_locus_map <- c(
    "HLA-Cw" = "HLA-C",
    "HLA-DR" = "HLA-DRB1",
    "HLA-DQ" = "HLA-DQB1"
  )
  to_canonical <- function(x) {
    hit <- unname(canonical_locus_map[x])
    ifelse(is.na(hit), x, hit)
  }

  # Resolve the optional `nomenclature` override into a per-column setting of
  # "mol" / "ser" / NA (= auto-detect). Accepts a scalar (one value for every
  # selected locus) or a named vector. The canonical map normalizes supported
  # aliases before matching the keys to loci. (issue #40 §5.3)
  nomen_col <- rep(NA_character_, n_cols)
  nomenclature_keys <- NULL
  if (!is.null(nomenclature)) {
    if (is.null(names(nomenclature))) {
      # Scalar form: one value applied to every selected locus.
      nomen_col[] <- match.arg(nomenclature, c("mol", "ser"))
    } else {
      # Named-vector form: validate values, normalize keys, map to columns.
      bad_vals <- setdiff(unique(unname(nomenclature)), c("mol", "ser"))
      if (length(bad_vals) > 0L) {
        cli_abort("{.arg nomenclature} values must be {.val mol} or {.val ser}.")
      }
      nomenclature_keys <- to_canonical(names(nomenclature))
      nomen_col <- unname(nomenclature[
        match(to_canonical(locus_from_name), nomenclature_keys)
      ])
    }
  }

  # Columns whose alleles are always molecular regardless of format
  # (DQA1 / DPB1 / DPA1) — matches the original str_detect on column names.
  is_mol_col <- grepl("DQA1|DPB1|DPA1", col2mod)

  # --- Flatten the allele matrix to long per-cell vectors -------------------

  allele_mat <- as.matrix(data[, col2mod, drop = FALSE])
  # Column-major unrolling: cell k has row = ((k - 1) %% n_rows) + 1
  # and col = ((k - 1) %/% n_rows) + 1. We derive the explicit index vectors
  # now so every downstream step stays vectorised.
  raw     <- as.vector(allele_mat)
  row_idx <- rep.int(seq_len(n_rows), n_cols)
  col_idx <- rep(seq_len(n_cols), each = n_rows)

  # In "keep" mode, validate each complete list first. This distinguishes
  # missing placeholders such as "N/A" from genuine ambiguity and prevents an
  # invalid member from being silently dropped. Only genuine lists are then
  # expanded; the common no-slash path does no list allocation here.
  cell_idx <- seq_along(raw)
  ambiguity_member <- rep(FALSE, length(raw))
  validated <- NULL
  if (keep_ambiguity) {
    raw <- as.character(raw)
    validated_cell <- tryCatch(
      HLA_validate(raw, take_first_allele = "keep"),
      hla_keep_validation_error = function(cnd) {
        bad_cell <- cnd$input_index
        cli_abort(
          "Invalid HLA typing value at row {row_idx[bad_cell]}, column {.val {col2mod[col_idx[bad_cell]]}}.",
          parent = cnd
        )
      }
    )
    has_ambiguity <- !is.na(validated_cell) & grepl("/", validated_cell, fixed = TRUE)

    if (any(has_ambiguity)) {
      # Split only real lists. Ordinary values, including empty cells and
      # missing placeholders, keep their original raw nomenclature signals.
      raw_parts <- strsplit(raw[has_ambiguity], "/", fixed = TRUE)
      validated_parts <- strsplit(validated_cell[has_ambiguity], "/", fixed = TRUE)
      part_count <- rep.int(1L, length(raw))
      part_count[has_ambiguity] <- lengths(validated_parts)
      cell_idx <- rep.int(cell_idx, part_count)
      ambiguity_member <- has_ambiguity[cell_idx]
      raw <- raw[cell_idx]
      trimmed_parts <- trimws(unlist(raw_parts, use.names = FALSE), whitespace = "[\\h\\v]")
      raw[ambiguity_member] <- sub("^HLA-", "", trimmed_parts, ignore.case = TRUE)
      validated <- validated_cell[cell_idx]
      validated[ambiguity_member] <- unlist(validated_parts, use.names = FALSE)
      row_idx <- row_idx[cell_idx]
      col_idx <- col_idx[cell_idx]
    } else {
      validated <- validated_cell
    }
  }

  # --- Per-cell transformations --------------------------------------------

  # Keep mode validated before expansion; default/error modes validate here.
  if (is.null(validated)) {
    validated <- HLA_validate(raw, take_first_allele = take_first_allele)
  }

  effective_locus <- locus_from_name[col_idx]
  always_molecular <- is_mol_col[col_idx]
  members <- which(ambiguity_member)
  if (length(members) > 0L) {
    # A written locus takes precedence over the source column in a retained
    # list. Only list members need this lookup. A bare value inherits the
    # column's locus, including a leading "*" with no locus before it.
    stripped <- sub("^HLA-", "", validated[members], ignore.case = TRUE)
    has_star <- grepl("*", stripped, fixed = TRUE)
    explicit_token <- rep(NA_character_, length(members))
    explicit_token[has_star] <- sub("\\*.*$", "", stripped[has_star])
    serologic_token <- !has_star & grepl("^[[:alpha:]]", stripped)
    explicit_token[serologic_token] <- sub("[^[:alpha:]].*$", "", stripped[serologic_token])
    has_explicit_token <- !is.na(explicit_token) & nzchar(explicit_token)

    # A bare single field next to a multi-field allele can be shorthand
    # whether or not validation retained a suffix (02:01/05 or 02:01/05N).
    # Accept complete bare alternatives of the same form (02:01/02:05 or 01/02).
    member_cells <- cell_idx[members]
    explicit_molecular_cells <- unique(member_cells[has_star & has_explicit_token])
    bare_members <- which(!has_explicit_token)
    bare_values <- stripped[bare_members]
    bare_cells <- member_cells[bare_members]
    bare_multifield_cells <- unique(bare_cells[grepl(":", bare_values, fixed = TRUE)])
    bare_single_field <- grepl("^[[:digit:]]+[[:alpha:]]?$", bare_values)
    ambiguous_shorthand <-
      (grepl("^[[:digit:]]", bare_values) & bare_cells %in% explicit_molecular_cells) |
      (bare_single_field & bare_cells %in% bare_multifield_cells)
    if (any(ambiguous_shorthand)) {
      bad_member <- members[bare_members[which(ambiguous_shorthand)[1L]]]
      bad_cell <- cell_idx[bad_member]
      cli_abort("Allele-ambiguity value {.val {as.vector(allele_mat)[bad_cell]}} at row {row_idx[bad_member]}, column {.val {col2mod[col_idx[bad_member]]}} uses unsupported allele shorthand. Write each alternative with its locus and complete allele fields.")
    }

    written_loci <- explicit_token[has_explicit_token]
    normalized_loci <- normalize_locus_alias(written_loci)
    if (anyNA(normalized_loci)) {
      bad_locus <- which(is.na(normalized_loci))[1L]
      bad_member <- members[has_explicit_token][bad_locus]
      bad_cell <- cell_idx[bad_member]
      cli_abort("Allele-ambiguity value {.val {as.vector(allele_mat)[bad_cell]}} at row {row_idx[bad_member]}, column {.val {col2mod[col_idx[bad_member]]}} contains the unrecognized HLA locus {.val {written_loci[bad_locus]}}. Every explicit locus in a retained ambiguity list must be recognized.")
    }

    effective_locus[members[has_explicit_token]] <- resolve_locus(normalized_loci)
    always_molecular[members] <- effective_locus[members] %in% c("HLA-DQA1", "HLA-DPA1", "HLA-DPB1")
  }

  # DEFAULT (auto-detect) classification, decided from the RAW cell value. A
  # cell is molecular if any of these signals are present:
  #
  #   1. contains ':'              — multi-field molecular, e.g. A*01:01 or 01:01
  #   2. starts with '0'          — leading-zero low-res molecular, e.g. 01
  #   3. contains a NON-leading '*' — "<locus>*<fields>" form, e.g. A*01, DRB3*01.
  #                                 Catches low-res molecular like A*01 / B*07 that
  #                                 lack a colon and don't start with 0.
  #   4. DQA1/DPA1/DPB1           — use the column for ordinary cells and the
  #                                 resolved locus for retained alternatives.
  #
  # A BARE LEADING '*' (e.g. "*17") is deliberately NOT a molecular signal: a
  # C-locus allele with no serologic equivalent was historically recorded as
  # "*17" in a Cw column, and is rendered serologically by default (matching
  # pre-1.3.0 behavior). Requiring the '*' to be non-leading keeps the low-res
  # molecular fix while restoring that. (issue #40 §3a)
  has_colon        <- !is.na(raw) & grepl(":", raw, fixed = TRUE)
  has_leading_zero <- !is.na(raw) & startsWith(raw, "0")
  has_inner_star   <- !is.na(raw) & grepl("*", raw, fixed = TRUE) & !startsWith(raw, "*")
  auto_molecular   <- has_colon | has_leading_zero | has_inner_star | always_molecular

  # Apply any caller-declared `nomenclature` override (per column). Bw is an
  # epitope with no molecular form, so it is never molecular regardless of the
  # override or the auto-detect signals. (issue #40 §5.3, §5.5)
  nomen_cell <- nomen_col[col_idx]
  force_ser  <- !is.na(nomen_cell) & nomen_cell == "ser"
  force_mol  <- !is.na(nomen_cell) & nomen_cell == "mol"
  is_bw      <- effective_locus == "HLA-Bw"
  molecular_cell <- auto_molecular
  molecular_cell[force_ser] <- FALSE
  molecular_cell[force_mol] <- TRUE
  molecular_cell[is_bw]     <- FALSE

  allele_clean <- HLA_prefix_remove(validated)

  # Allele-derived DRB3/4/5 hint, preferred over the column-name locus when
  # present: (1) "DRB[345]*" anywhere (e.g. "HLA-DRB3*01:01") -> the digit after
  # "DRB"; (2) a leading "[345]*" -> that digit. (1) wins over (2).
  drb_num_A <- rep("", length(validated))
  mA <- regexpr("DRB[345]", validated, perl = TRUE, ignore.case = TRUE)
  hasA <- mA != -1L & !is.na(mA)
  drb_num_A[hasA] <- substr(validated[hasA], mA[hasA] + 3L, mA[hasA] + 3L)
  drb_num_B <- rep("", length(validated))
  hasB <- !is.na(validated) & grepl("^[345]\\*", validated)
  drb_num_B[hasB] <- substr(validated[hasB], 1L, 1L)
  drb_num <- drb_num_A
  use_B <- drb_num == "" & drb_num_B != ""
  drb_num[use_B] <- drb_num_B[use_B]
  drb_locus_raw <- rep(NA_character_, length(validated))
  drb_locus_raw[drb_num != ""] <- paste0("HLA-DRB", drb_num[drb_num != ""])

  # Effective locus, refined by the allele-derived DRB3/4/5 hint, then
  # mapped to the canonical (nomenclature-independent) locus identity. Grouping
  # and the molecular locus label both use the canonical name, so a locus is
  # never split across "^" and molecular output always uses the molecular name.
  molecular_locus <- ifelse(is.na(drb_locus_raw), effective_locus, drb_locus_raw)
  canonical_locus <- to_canonical(molecular_locus)

  # Within an ambiguity list, DR51/52/53 identify the corresponding secondary
  # DR locus before rendering: DR51 -> DRB5, DR52 -> DRB3, DR53 -> DRB4. This
  # lets the ordinary nomenclature and grouping logic run once on the resolved
  # locus instead of correcting its output afterward.
  secondary_dr_loci <- c("51" = "HLA-DRB5", "52" = "HLA-DRB3", "53" = "HLA-DRB4")
  broad_members <- members[
    effective_locus[members] %in% c("HLA-DR", "HLA-DRB345") &
      allele_clean[members] %in% names(secondary_dr_loci)
  ]
  canonical_locus[broad_members] <- unname(secondary_dr_loci[allele_clean[broad_members]])
  unresolved_members <- members[canonical_locus[members] == "HLA-DRB345"]
  if (length(unresolved_members) > 0L) {
    bad_member <- unresolved_members[1L]
    bad_cell <- cell_idx[bad_member]
    cli_abort("Allele-ambiguity value {.val {as.vector(allele_mat)[bad_cell]}} at row {row_idx[bad_member]}, column {.val {col2mod[col_idx[bad_member]]}} contains an alternative without a specific HLA locus. Write the DRB3, DRB4 or DRB5 locus for that alternative.")
  }

  # Named overrides follow the resolved member locus, not the source column.
  # Scalar overrides were already applied uniformly above. Reset only actual
  # ambiguity members before applying a matching named setting.
  if (!is.null(nomenclature_keys) && any(ambiguity_member)) {
    molecular_cell[ambiguity_member] <- auto_molecular[ambiguity_member]
    resolved_nomenclature <- unname(nomenclature[
      match(canonical_locus, nomenclature_keys)
    ])
    resolved_ser <- ambiguity_member &
      !is.na(resolved_nomenclature) &
      resolved_nomenclature == "ser"
    resolved_mol <- ambiguity_member &
      !is.na(resolved_nomenclature) &
      resolved_nomenclature == "mol"
    molecular_cell[resolved_ser] <- FALSE
    molecular_cell[resolved_mol] <- TRUE
    force_mol[ambiguity_member] <- resolved_mol[ambiguity_member]
  }
  molecular_cell[canonical_locus == "HLA-Bw"] <- FALSE

  # Broad alternatives render serologically once the checks below pass.
  molecular_cell[broad_members] <- FALSE

  # Preserve dev's single-cell DR51/52/53 behavior.
  ordinary_dr_mol <- !ambiguity_member &
    force_mol &
    locus_from_name[col_idx] == "HLA-DR"
  dr_mol <- ordinary_dr_mol
  if (any(dr_mol)) {
    is51 <- dr_mol & !is.na(allele_clean) & allele_clean == "51"
    is52 <- dr_mol & !is.na(allele_clean) & allele_clean == "52"
    is53 <- dr_mol & !is.na(allele_clean) & allele_clean == "53"
    canonical_locus[is51] <- "HLA-DRB5"; allele_clean[is51] <- "XX"
    canonical_locus[is52] <- "HLA-DRB3"; allele_clean[is52] <- "XX"
    canonical_locus[is53] <- "HLA-DRB4"; allele_clean[is53] <- "XX"
  }

  # Slash ambiguity represents alternatives at one allele position, so every
  # member must resolve to one canonical locus. Mixed nomenclature is allowed.
  if (any(ambiguity_member)) {
    loci_per_cell <- tapply(
      canonical_locus[ambiguity_member],
      cell_idx[ambiguity_member],
      function(x) length(unique(x))
    )
    mixed_locus <- loci_per_cell > 1L
    if (any(mixed_locus)) {
      bad_cell <- as.integer(names(mixed_locus)[which(mixed_locus)[1L]])
      bad_row <- ((bad_cell - 1L) %% n_rows) + 1L
      bad_col <- ((bad_cell - 1L) %/% n_rows) + 1L
      cli_abort("Allele-ambiguity value {.val {as.vector(allele_mat)[bad_cell]}} at row {bad_row}, column {.val {col2mod[bad_col]}} contains alternatives from different HLA loci. All alleles separated by {.val /} must belong to the same locus.")
    }

    # A retained broad specificity has no molecular allele-level equivalent.
    forced_broad <- broad_members[force_mol[broad_members]]
    if (length(forced_broad) > 0L) {
      bad_member <- forced_broad[1L]
      bad_cell <- cell_idx[bad_member]
      cli_abort("Allele-ambiguity value {.val {as.vector(allele_mat)[bad_cell]}} at row {row_idx[bad_member]}, column {.val {col2mod[col_idx[bad_member]]}} contains a DR51/52/53 broad specificity with no molecular allele equivalent. Leave {.arg nomenclature} unset for {.val {canonical_locus[bad_member]}} to retain it.")
    }
  }

  # DR51/52/53 SEROLOGIC grouping flag (default rendering): keep serologic DR5x
  # entries in their own group, separate from the other DR antigens, matching
  # historical behavior. (Forced-molecular DR5x are already split by canonical
  # locus above, so this only affects serologic output.)
  DRB345 <- !is.na(allele_clean) &
            startsWith(allele_clean, "5") &
            locus_from_name[col_idx] == "HLA-DR" &
            !ambiguity_member

  # --- XX logic (group by row x canonical_locus) ---------------------------
  # If every allele in a (row, locus) group is NA, emit one "XX" PLACEHOLDER so
  # the locus survives the NA filter; then drop NAs and drop the placeholder XX
  # for any DRB[345] locus (which is optional). A forced DR5x "XX" (a real value
  # set above) is not a placeholder and is therefore kept.
  grp_key        <- paste(row_idx, canonical_locus, sep = "\x01")
  grp_ix         <- match(grp_key, unique(grp_key))
  n_per_grp      <- tabulate(grp_ix)
  n_na_per_grp   <- tabulate(grp_ix[is.na(allele_clean)], nbins = length(n_per_grp))
  all_na_grp     <- n_per_grp == n_na_per_grp
  placeholder_xx <- is.na(allele_clean) & all_na_grp[grp_ix]
  allele_clean[placeholder_xx] <- "XX"

  is_drb345_locus <- grepl("DRB[345]", canonical_locus)
  keep <- !is.na(allele_clean) & !(placeholder_xx & is_drb345_locus)

  # Single serologic DR5x cells in generic DR columns normally share their
  # legacy group. When the same row has a retained list at the
  # corresponding secondary DR locus, join the single cell to that list.
  grouping_locus <- canonical_locus
  secondary_members <- members[canonical_locus[members] %in% secondary_dr_loci]
  if (length(secondary_members) > 0L) {
    single_broad <- which(!ambiguity_member & !molecular_cell &
      effective_locus %in% c("HLA-DR", "HLA-DRB345") &
      allele_clean %in% names(secondary_dr_loci))
    single_locus <- unname(secondary_dr_loci[allele_clean[single_broad]])
    shares_group <- paste(row_idx[single_broad], single_locus, sep = "\x01", recycle0 = TRUE) %in%
      grp_key[secondary_members]
    grouping_locus[single_broad[shares_group]] <- single_locus[shares_group]
    DRB345[single_broad[shares_group]] <- FALSE
  }

  row_idx          <- row_idx[keep]
  cell_idx         <- cell_idx[keep]
  ambiguity_member  <- ambiguity_member[keep]
  canonical_locus  <- canonical_locus[keep]
  grouping_locus   <- grouping_locus[keep]
  molecular_cell   <- molecular_cell[keep]
  serologic_name_c <- serologic_name_col[col_idx[keep]]
  if (any(ambiguity_member)) {
    serologic_name_c[ambiguity_member] <- unname(
      serologic_map[canonical_locus[ambiguity_member]]
    )
  }
  allele_clean     <- allele_clean[keep]
  DRB345           <- DRB345[keep]

  # --- Build the per-cell final_type string --------------------------------
  # Molecular: "<canonical-locus>*<allele>"; serologic: "<serologic-name><allele>".
  # Prefix every member of a retained ambiguity list rather than only its head.
  final_type <- ifelse(
    molecular_cell,
    paste0(canonical_locus, "*", allele_clean),
    paste0(serologic_name_c, allele_clean)
  )

  # Reassemble alternatives into their original cell after every member has
  # received its own locus and nomenclature treatment.
  if (any(ambiguity_member)) {
    collapsed_cells <- tapply(final_type, cell_idx, paste, collapse = "/")
    unique_cells <- as.integer(names(collapsed_cells))
    final_type <- unname(collapsed_cells)
    first_member <- match(unique_cells, cell_idx)
    row_idx <- row_idx[first_member]
    grouping_locus <- grouping_locus[first_member]
    DRB345 <- DRB345[first_member]
  }

  # --- Two-level collapse: (row, canonical_locus, DRB345) with "+", then row
  # with "^". First-appearance order within each row is preserved by grouping
  # on match() against unique(), mirroring dplyr's .by behaviour.
  key1         <- paste(row_idx, grouping_locus, as.integer(DRB345), sep = "\x01")
  unique_keys  <- unique(key1)
  grp1         <- match(key1, unique_keys)
  # split() groups in ascending grp1 order, which by construction is the
  # first-appearance order of each (row, locus, DRB345) combination.
  final_type_2 <- vapply(
    split(final_type, grp1),
    paste, character(1), collapse = "+"
  )
  row_per_group <- row_idx[match(unique_keys, key1)]

  # Level 2: collapse per row with "^". split() on a numeric vector orders
  # groups by ascending row number, which matches how v1's summarise(.by =
  # row_for_function) produced its output.
  row_groups <- split(final_type_2, row_per_group)
  out <- vapply(row_groups, paste, character(1), collapse = "^")
  # Drop names so the result is a plain character vector, matching v1's
  # pull() output.
  unname(out)
}

globalVariables(c(
  "truncated_names", "lower_names", "locus_from_name", "DRB_locus",
  "row_for_function", "molecular_locus", "molecular", "serologic_name",
  "final_type", "DRB345", "final_type_2", "GL_string", "DRB_locus_raw"
))
