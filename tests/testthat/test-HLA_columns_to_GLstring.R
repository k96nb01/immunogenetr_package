library(testthat)
library(dplyr)

test_that("HLA_columns_to_GLstring correctly converts HLA columns into a GL String", {
  typing_table <- data.frame(
    patient = c("patient1", "patient2", "patient3"),
    mA1cd = c("A*01:01", "A*02:01", "A*03:01"),
    mA2cd = c("A*11:01", "blank", "A*26:01"),
    mB1cd = c("B*07:02", "B*08:01", "B*15:01"),
    mB2cd = c("B*44:02", "B*40:01", "-"),
    mC1cd = c("C*03:04", "C*04:01", "C*05:01"),
    mC2cd = c("C*07:01", "C*07:02", "C*08:01"),
    stringsAsFactors = FALSE
  )

  result <- HLA_columns_to_GLstring(
    typing_table,
    HLA_typing_columns = c("mA1cd", "mA2cd", "mB1cd", "mB2cd", "mC1cd", "mC2cd"),
    prefix_to_remove = "m",
    suffix_to_remove = "cd"
  )

  expect_equal(length(result), 3)
  expect_true("HLA-A*01:01+HLA-A*11:01^HLA-B*07:02+HLA-B*44:02^HLA-C*03:04+HLA-C*07:01" %in% result)
  expect_true("HLA-A*02:01^HLA-B*08:01+HLA-B*40:01^HLA-C*04:01+HLA-C*07:02" %in% result)
  expect_true("HLA-A*03:01+HLA-A*26:01^HLA-B*15:01^HLA-C*05:01+HLA-C*08:01" %in% result)

  test_1 <- HLA_columns_to_GLstring(HLA_typing_1, c(A1:DPB1_2))
  result_1 <- c("HLA-A*24:02+HLA-A*29:02^HLA-C*07:04+HLA-C*16:01^HLA-B*44:02+HLA-B*44:03^HLA-DRB5*01:01+HLA-DRB5*01:01^HLA-DRB1*15:01+HLA-DRB1*15:01^HLA-DQA1*01:02+HLA-DQA1*01:02^HLA-DQB1*06:02+HLA-DQB1*06:02^HLA-DPA1*01:03+HLA-DPA1*01:03^HLA-DPB1*03:01+HLA-DPB1*04:01", "HLA-A*02:01+HLA-A*11:05^HLA-C*07:01+HLA-C*07:02^HLA-B*07:02+HLA-B*08:01^HLA-DRB3*01:01^HLA-DRB4*01:03^HLA-DRB1*03:01+HLA-DRB1*04:01^HLA-DQA1*03:03+HLA-DQA1*05:01^HLA-DQB1*02:01+HLA-DQB1*03:01^HLA-DPA1*01:03+HLA-DPA1*01:03^HLA-DPB1*04:01+HLA-DPB1*04:01", "HLA-A*02:01+HLA-A*26:18^HLA-C*02:02+HLA-C*03:04^HLA-B*27:05+HLA-B*54:01^HLA-DRB3*02:02^HLA-DRB4*01:03^HLA-DRB1*04:04+HLA-DRB1*14:54^HLA-DQA1*01:04+HLA-DQA1*03:01^HLA-DQB1*03:02+HLA-DQB1*05:02^HLA-DPA1*01:03+HLA-DPA1*02:02^HLA-DPB1*02:01+HLA-DPB1*05:01", "HLA-A*29:02+HLA-A*30:02^HLA-C*06:02+HLA-C*07:01^HLA-B*08:01+HLA-B*13:02^HLA-DRB4*01:03+HLA-DRB4*01:03^HLA-DRB1*04:01+HLA-DRB1*07:01^HLA-DQA1*02:01+HLA-DQA1*03:01^HLA-DQB1*02:02+HLA-DQB1*03:02^HLA-DPA1*01:03+HLA-DPA1*02:01^HLA-DPB1*01:01+HLA-DPB1*16:01", "HLA-A*02:05+HLA-A*24:02^HLA-C*07:18+HLA-C*12:03^HLA-B*35:03+HLA-B*58:01^HLA-DRB3*02:02+HLA-DRB3*02:02^HLA-DRB1*03:01+HLA-DRB1*14:54^HLA-DQA1*01:04+HLA-DQA1*05:01^HLA-DQB1*02:01+HLA-DQB1*05:03^HLA-DPA1*01:03+HLA-DPA1*02:01^HLA-DPB1*10:01+HLA-DPB1*124:01", "HLA-A*01:01+HLA-A*24:02^HLA-C*07:01+HLA-C*14:02^HLA-B*49:01+HLA-B*51:01^HLA-DRB3*03:01^HLA-DRB1*08:01+HLA-DRB1*13:02^HLA-DQA1*01:02+HLA-DQA1*04:01^HLA-DQB1*04:02+HLA-DQB1*06:04^HLA-DPA1*01:03+HLA-DPA1*01:04^HLA-DPB1*04:01+HLA-DPB1*15:01", "HLA-A*03:01+HLA-A*03:01^HLA-C*03:03+HLA-C*16:01^HLA-B*15:01+HLA-B*51:01^HLA-DRB4*01:01^HLA-DRB1*01:01+HLA-DRB1*07:01^HLA-DQA1*01:01+HLA-DQA1*02:01^HLA-DQB1*02:02+HLA-DQB1*05:01^HLA-DPA1*01:03+HLA-DPA1*01:03^HLA-DPB1*04:01+HLA-DPB1*04:01", "HLA-A*01:01+HLA-A*32:01^HLA-C*06:02+HLA-C*07:02^HLA-B*08:01+HLA-B*37:01^HLA-DRB3*02:02^HLA-DRB5*01:01^HLA-DRB1*03:01+HLA-DRB1*15:01^HLA-DQA1*01:02+HLA-DQA1*05:01^HLA-DQB1*02:01+HLA-DQB1*06:02^HLA-DPA1*01:03+HLA-DPA1*02:01^HLA-DPB1*04:01+HLA-DPB1*14:01", "HLA-A*03:01+HLA-A*30:01^HLA-C*07:02+HLA-C*12:03^HLA-B*07:02+HLA-B*38:01^HLA-DRB3*01:01^HLA-DRB5*01:01^HLA-DRB1*03:01+HLA-DRB1*15:01^HLA-DQA1*01:02+HLA-DQA1*05:01^HLA-DQB1*02:01+HLA-DQB1*06:02^HLA-DPA1*01:03+HLA-DPA1*01:03^HLA-DPB1*04:01+HLA-DPB1*04:01", "HLA-A*02:05+HLA-A*11:01^HLA-C*07:18+HLA-C*16:02^HLA-B*51:01+HLA-B*58:01^HLA-DRB3*03:01^HLA-DRB5*01:01^HLA-DRB1*13:02+HLA-DRB1*15:01^HLA-DQA1*01:02+HLA-DQA1*01:03^HLA-DQB1*06:01+HLA-DQB1*06:09^HLA-DPA1*01:03+HLA-DPA1*01:03^HLA-DPB1*02:01+HLA-DPB1*104:01")
  expect_equal(test_1, result_1)

  test_LIS <- HLA_columns_to_GLstring(HLA_typing_LIS, c(mA1Cd.recipient:mDPB12cd.recipient), prefix_to_remove = "m", suffix_to_remove = "cd.recipient")
  result_LIS <- c("HLA-A*24:02+HLA-A*02:01^HLA-B*40:02+HLA-B*40:01^HLA-C*03:04^HLA-DRB1*10:01+HLA-DRB1*15:01^HLA-DRB5*01:01^HLA-DQA1*01:05+HLA-DQA1*01:02^HLA-DQB1*05:01+HLA-DQB1*06:02^HLA-DPA1*01:03^HLA-DPB1*02:01+HLA-DPB1*04:01", "HLA-A*03:01+HLA-A*74:01^HLA-B*53:01+HLA-B*57:03^HLA-C*04:01+HLA-C*07:01^HLA-DRB1*11:01+HLA-DRB1*16:02^HLA-DRB3*02:02^HLA-DRB5*02:21^HLA-DQA1*01:02+HLA-DQA1*05:05^HLA-DQB1*03:19+HLA-DQB1*05:02^HLA-DPA1*02:01+HLA-DPA1*02:02^HLA-DPB1*01:01", "HLA-A*11:01+HLA-A*32:01^HLA-B*52:01^HLA-C*12:02^HLA-DRB1*15:02^HLA-DRB5*01:02^HLA-DQA1*01:03^HLA-DQB1*06:01^HLA-DPA1*01:03+HLA-DPA1*02:07^HLA-DPB1*02:01+HLA-DPB1*04:01", "HLA-A*03:01+HLA-A*30:02^HLA-B*14:02^HLA-C*08:02^HLA-DRB1*01:02+HLA-DRB1*13:02^HLA-DRB3*03:01^HLA-DQA1*01:01+HLA-DQA1*01:02^HLA-DQB1*05:01+HLA-DQB1*06:09^HLA-DPA1*02:01^HLA-DPB1*05:01+HLA-DPB1*17:01", "HLA-A*01:01+HLA-A*24:02^HLA-B*07:02^HLA-C*07:02^HLA-DRB1*01:01+HLA-DRB1*15:01^HLA-DRB5*01:01^HLA-DQA1*01:01+HLA-DQA1*01:02^HLA-DQB1*05:01+HLA-DQB1*06:02^HLA-DPA1*01:03+HLA-DPA1*02:01^HLA-DPB1*04:01+HLA-DPB1*11:01", "HLA-A*02:01+HLA-A*30:02^HLA-B*39:11+HLA-B*41:01^HLA-C*07:02+HLA-C*17:01^HLA-DRB1*03:01+HLA-DRB1*04:05^HLA-DRB3*02:02^HLA-DRB4*01:03^HLA-DQA1*05:01+HLA-DQA1*03:03^HLA-DQB1*02:01+HLA-DQB1*02:02^HLA-DPA1*01:03^HLA-DPB1*02:01+HLA-DPB1*04:01", "HLA-A*02:17+HLA-A*32:01^HLA-B*40:02^HLA-C*02:02+HLA-C*03:05^HLA-DRB1*04:11+HLA-DRB1*13:01^HLA-DRB3*02:02^HLA-DRB4*01:03^HLA-DQA1*03:01+HLA-DQA1*01:03^HLA-DQB1*03:02+HLA-DQB1*06:03^HLA-DPA1*01:03^HLA-DPB1*04:02", "HLA-A*11:01+HLA-A*23:01^HLA-B*15:17+HLA-B*44:03^HLA-C*07:01+HLA-C*16:01^HLA-DRB1*07:01^HLA-DRB4*01:01+HLA-DRB4*01:03^HLA-DQA1*02:01^HLA-DQB1*02:02^HLA-DPA1*01:03+HLA-DPA1*02:01^HLA-DPB1*04:01+HLA-DPB1*11:01", "HLA-A*03:01+HLA-A*68:02^HLA-B*08:01+HLA-B*15:03^HLA-C*02:10+HLA-C*03:04^HLA-DRB1*13:04+HLA-DRB1*07:01^HLA-DRB3*02:02^HLA-DRB4*01:03^HLA-DQA1*02:01+HLA-DQA1*05:05^HLA-DQB1*02:02+HLA-DQB1*03:19^HLA-DPA1*01:03+HLA-DPA1*02:02^HLA-DPB1*01:01+HLA-DPB1*02:01", "HLA-A*01:01+HLA-A*02:01^HLA-B*08:01+HLA-B*07:02^HLA-C*07:01+HLA-C*05:01^HLA-DRB1*03:01+HLA-DRB1*04:01^HLA-DRB3*01:01^HLA-DRB4*01:03^HLA-DQA1*05:01+HLA-DQA1*03:03^HLA-DQB1*02:01+HLA-DQB1*03:01^HLA-DPA1*01:03^HLA-DPB1*04:01+HLA-DPB1*06:01")
  expect_equal(test_LIS, result_LIS)

  # Haplotype_frequencies contains cells holding a "/" allele ambiguity (e.g.
  # "DRB4*01:03:01:01/DRB4*01:03:01:03"). Under the default
  # take_first_allele = TRUE the first allele is retained, as pinned in
  # result_freq below.
  test_freq <- HLA_columns_to_GLstring(Haplotype_frequencies, c("HLA-A":"HLA-DPB1"))
  result_freq <- c("HLA-A*24:02:01:01^HLA-C*03:04:01:01^HLA-B*40:01:02^HLA-DRB1*08:01:01^HLA-DQA1*04:01:01^HLA-DQB1*04:02:01^HLA-DPA1*01:03:01:04^HLA-DPB1*04:01:01:01", "HLA-A*03:01:01:05^HLA-C*06:02:01:01^HLA-B*47:01:01:03^HLA-DRB4*01:01:01:01^HLA-DRB1*07:01:01:01^HLA-DQA1*02:01:01:01^HLA-DQB1*02:02:01:01^HLA-DPA1*01:03:01:03^HLA-DPB1*06:01:01", "HLA-A*02:01:01:01^HLA-C*05:01:01:02^HLA-B*44:02:01:01^HLA-DRB3*01:01:02:01^HLA-DRB1*03:01:01:01^HLA-DQA1*05:01:01:02^HLA-DQB1*02:01:01^HLA-DPA1*01:03:01:01^HLA-DPB1*02:01:02", "HLA-A*32:01:01^HLA-C*02:02:02:01^HLA-B*40:02:01^HLA-DRB3*02:02:01:02^HLA-DRB1*11:01:01:01^HLA-DQA1*05:05:01:01^HLA-DQB1*03:01:01:03^HLA-DPA1*01:03:01:01^HLA-DPB1*02:01:02", "HLA-A*02:01:01:01^HLA-C*05:01:01:02^HLA-B*44:02:01:01^HLA-DRB5*01:01:01^HLA-DRB1*15:01:01:01^HLA-DQA1*01:02:01:01^HLA-DQB1*06:02:01^HLA-DPA1*01:03:01:02^HLA-DPB1*04:01:01:01", "HLA-A*02:01:01:01^HLA-C*05:01:01:02^HLA-B*44:02:01:01^HLA-DRB4*01:03:01:01^HLA-DRB1*04:01:01:01^HLA-DQA1*03:03:01:01^HLA-DQB1*03:01:01:01^HLA-DPA1*01:03:01:05^HLA-DPB1*04:02:01:02", "HLA-A*02:06:01:01^HLA-C*08:01:01^HLA-B*40:06:01:01^HLA-DRB4*01:03:02^HLA-DRB1*09:01:02^HLA-DQA1*03:02^HLA-DQB1*03:03:02:02^HLA-DPA1*02:01:01:02^HLA-DPB1*09:01:01", "HLA-A*24:02:01:01^HLA-C*07:02:01:01^HLA-B*39:05:01^HLA-DRB5*02:02^HLA-DRB1*16:02:01:02^HLA-DQA1*05:05:01:05^HLA-DQB1*03:01:01:01^HLA-DPA1*01:03:01:05^HLA-DPB1*04:02:01:02", "HLA-A*02:01:01:01^HLA-C*02:02:02:01^HLA-B*40:02:01^HLA-DRB3*02:02:01:02^HLA-DRB1*13:01:01:01^HLA-DQA1*01:03:01:02^HLA-DQB1*06:03:01^HLA-DPA1*01:03:01:01^HLA-DPB1*02:01:02", "HLA-A*24:02:01:01^HLA-C*07:04:01:01^HLA-B*44:02:01:03^HLA-DRB3*02:02:01:02^HLA-DRB1*11:01:01:01^HLA-DQA1*05:05:01:01^HLA-DQB1*03:01:01:03^HLA-DPA1*01:03:01:01^HLA-DPB1*02:01:02")
  expect_equal(test_freq, result_freq)


  test_separate_DRB_no_prefixes <- tibble(
    patient = c("patient1", "patient2", "patient3"),
    DRB3_1  = c("03:01", NA, "03:03"),
    DRB4_1  = c(NA, "04:02", NA),
    DRB5_1  = c(NA, NA, "05:03")
  )
  result_separate_no_prefixes <- test_separate_DRB_no_prefixes |>
    mutate(GL = HLA_columns_to_GLstring(pick(everything()), HLA_typing_columns = DRB3_1:DRB5_1)) |>
    pull(GL)
  expect_equal(
    result_separate_no_prefixes,
    c("HLA-DRB3*03:01", "HLA-DRB4*04:02", "HLA-DRB3*03:03^HLA-DRB5*05:03")
  )

  test_separate_DRB_numeric_only <- tibble(
    patient = c("patient1", "patient2", "patient3"),
    DRB3_1  = c("3*03:01", NA, "3*03:03"),
    DRB4_1  = c(NA, "4*04:02", NA),
    DRB5_1  = c(NA, NA, "5*05:03")
  )
  result_separate_numeric_only <- test_separate_DRB_numeric_only |>
    mutate(GL = HLA_columns_to_GLstring(pick(everything()), HLA_typing_columns = DRB3_1:DRB5_1)) |>
    pull(GL)
  expect_equal(
    result_separate_numeric_only,
    c("HLA-DRB3*03:01", "HLA-DRB4*04:02", "HLA-DRB3*03:03^HLA-DRB5*05:03")
  )

  test_separate_DRB_full_prefix <- tibble(
    patient = c("patient1", "patient2", "patient3"),
    DRB3_1  = c("DRB3*03:01", NA, "DRB3*03:03"),
    DRB4_1  = c(NA, "DRB4*04:02", NA),
    DRB5_1  = c(NA, NA, "DRB5*05:03")
  )
  result_separate_full_prefix <- test_separate_DRB_full_prefix |>
    mutate(GL = HLA_columns_to_GLstring(pick(everything()), HLA_typing_columns = DRB3_1:DRB5_1)) |>
    pull(GL)
  expect_equal(
    result_separate_full_prefix,
    c("HLA-DRB3*03:01", "HLA-DRB4*04:02", "HLA-DRB3*03:03^HLA-DRB5*05:03")
  )

  test_mixed_DRB_with_prefixes <- tibble(
    patient = c("patient1", "patient2", "patient3"),
    DRB345_1 = c("DRB3*01:01", "DRB4*04:01", "DRB5*05:01"),
    DRB345_2 = c("DRB4*01:01", "DRB5*04:01", "DRB5*05:02")
  )
  result_mixed_with_prefixes <- test_mixed_DRB_with_prefixes |>
    mutate(GL = HLA_columns_to_GLstring(pick(everything()), HLA_typing_columns = DRB345_1:DRB345_2)) |>
    pull(GL)
  expect_equal(
    result_mixed_with_prefixes,
    c(
      "HLA-DRB3*01:01^HLA-DRB4*01:01", "HLA-DRB4*04:01^HLA-DRB5*04:01",
      "HLA-DRB5*05:01+HLA-DRB5*05:02"
    )
  )

  test_mixed_DRB_no_prefixes <- tibble(
    patient = c("patient1", "patient2", "patient3"),
    DRB345_1 = c("3*01:01", "4*04:01", "5*05:01")
  )
  result_mixed_no_prefixes <- test_mixed_DRB_no_prefixes |>
    mutate(GL = HLA_columns_to_GLstring(pick(everything()), HLA_typing_columns = DRB345_1)) |>
    pull(GL)
  expect_equal(
    result_mixed_no_prefixes,
    c("HLA-DRB3*01:01", "HLA-DRB4*04:01", "HLA-DRB5*05:01")
  )

  test_sero <- tibble(
    patient = c("patient1", "patient2", "patient3"),
    A_1 = c("2", "3", "68"),
    A_2 = c("", "1", "69"),
    DR_1 = c("7", 4, "9"),
    DR_2 = c("6", "4", NA),
    DRw_1 = c(NA, NA, "52"),
    DRw_2 = c("51", "52", "53")
  )

  test_sero_code <- test_sero |> HLA_columns_to_GLstring(HLA_typing_columns = A_1:DRw_2)
  test_sero_result <- c("HLA-A2^HLA-DR7+HLA-DR6^HLA-DR51", "HLA-A3+HLA-A1^HLA-DR4+HLA-DR4^HLA-DR52", "HLA-A68+HLA-A69^HLA-DR9^HLA-DR52+HLA-DR53")
  expect_equal(test_sero_code, test_sero_result)
})

test_that("HLA_columns_to_GLstring errors on unparseable column names", {
  # Column name "XYZ_1" doesn't match any known HLA locus pattern,
  # so the function should error with a message about unparseable columns.
  bad_columns <- data.frame(
    XYZ_1 = c("01:01", "02:01"),
    XYZ_2 = c("03:01", "04:01"),
    stringsAsFactors = FALSE
  )

  expect_error(
    HLA_columns_to_GLstring(bad_columns, HLA_typing_columns = everything()),
    "could not be parsed"
  )
})

# Regression test for a bug reported by Hilary Mehler (PIRCHE) in 2026-04:
# low-resolution molecular alleles of the form <Locus>*<2-digit-field> —
# e.g. "A*01" or "B*07" — were being classified as serologic (because the
# molecular detector only checked for ':' and '^0', not for '*') and
# emitted as "HLA-A01" / "HLA-B07". Hilary's workaround was to append
# ":99" before the call and strip it off afterwards.
#
# Keep an explicit test so future refactors of the molecular-vs-serologic
# classifier don't silently reintroduce the bug.
test_that("HLA_columns_to_GLstring treats low-resolution molecular input as molecular", {
  # Mixed low-res (no colon) and high-res molecular in the same row.
  low_res_mix <- data.frame(
    patient = "p1",
    A1 = "A*01",     A2 = "A*24:03",
    B1 = "B*07",     B2 = "B*08:01",
    C1 = "C*03:03",  C2 = "C*07",
    stringsAsFactors = FALSE
  )
  expect_equal(
    HLA_columns_to_GLstring(low_res_mix, HLA_typing_columns = c(A1, A2, B1, B2, C1, C2)),
    "HLA-A*01+HLA-A*24:03^HLA-B*07+HLA-B*08:01^HLA-C*03:03+HLA-C*07"
  )

  # All-low-res row (the smallest reproducer from the bug report).
  all_low_res <- data.frame(A1 = "A*01", A2 = "A*02", stringsAsFactors = FALSE)
  expect_equal(
    HLA_columns_to_GLstring(all_low_res, HLA_typing_columns = c(A1, A2)),
    "HLA-A*01+HLA-A*02"
  )

  # Serologic input (no '*') must still be classified as serologic.
  sero <- data.frame(A1 = "1", A2 = "2", stringsAsFactors = FALSE)
  expect_equal(
    HLA_columns_to_GLstring(sero, HLA_typing_columns = c(A1, A2)),
    "HLA-A1+HLA-A2"
  )
})

test_that("HLA_columns_to_GLstring errors when the tidyselect matches zero columns", {
  # A selection that resolves to no columns must fail loudly instead of
  # returning an empty or degenerate GL String.
  df <- data.frame(A1 = "01:01", A2 = "02:01", stringsAsFactors = FALSE)
  expect_error(
    HLA_columns_to_GLstring(df, HLA_typing_columns = starts_with("zzz")),
    "did not select any columns"
  )
})

test_that("HLA_columns_to_GLstring rejects invalid nomenclature values", {
  # Both forms of the nomenclature argument must reject values other than
  # "mol"/"ser" rather than silently falling back to auto-detection.
  df <- data.frame(A1 = "01:01", A2 = "02:01", stringsAsFactors = FALSE)
  # Scalar form is validated by match.arg.
  expect_error(
    HLA_columns_to_GLstring(df, HLA_typing_columns = c(A1, A2), nomenclature = "bogus"),
    "should be one of"
  )
  # Named-vector form has its own validation message.
  expect_error(
    HLA_columns_to_GLstring(df, HLA_typing_columns = c(A1, A2), nomenclature = c("HLA-A" = "bogus")),
    "values must be"
  )
})

test_that("take_first_allele = FALSE rejects multi-allele cells", {
  # One allele per cell is the function's contract; the strict mode catches a
  # GL String landing in a typing column instead of truncating it to its
  # first allele. Haplotype_frequencies carries real "/"-ambiguity cells, so
  # it doubles as the malformed-input fixture.
  expect_error(
    HLA_columns_to_GLstring(Haplotype_frequencies, c("HLA-A":"HLA-DPB1"), take_first_allele = FALSE),
    "GL String delimiters"
  )
  df <- data.frame(A1 = "01:01+02:01", A2 = "02:01", stringsAsFactors = FALSE)
  expect_error(
    HLA_columns_to_GLstring(df, HLA_typing_columns = c(A1, A2), take_first_allele = FALSE),
    "GL String delimiters"
  )
  # The same frame passes under the default, reduced to the first allele.
  expect_equal(
    HLA_columns_to_GLstring(df, HLA_typing_columns = c(A1, A2)),
    "HLA-A*01:01+HLA-A*02:01"
  )
})

test_that("take_first_allele = keep retains slash allele ambiguity", {
  df <- data.frame(
    DRB345_1 = c(
      "DRB4*01:03:01:01/DRB4*01:03:01:03",
      "4*01:03/4*01:04",
      NA
    ),
    A1 = c("01:01/01:02N", "02:01", NA),
    stringsAsFactors = FALSE
  )

  expect_equal(
    HLA_columns_to_GLstring(
      df,
      HLA_typing_columns = c(DRB345_1, A1),
      take_first_allele = "keep"
    ),
    c(
      "HLA-DRB4*01:03:01:01/HLA-DRB4*01:03:01:03^HLA-A*01:01/HLA-A*01:02N",
      "HLA-DRB4*01:03/HLA-DRB4*01:04^HLA-A*02:01",
      "HLA-AXX"
    )
  )

  # The packaged data includes wild-caught slash ambiguity and exercises a
  # vector containing ordinary cells, ambiguous cells, and missing values.
  kept <- HLA_columns_to_GLstring(
    Haplotype_frequencies,
    c("HLA-A":"HLA-DPB1"),
    take_first_allele = "keep"
  )
  expect_true(any(grepl("HLA-DRB4\\*01:03:01:01/HLA-DRB4\\*01:03:01:03", kept)))

  for (delimiter in c("^", "|", "+", "~", "?")) {
    expect_error(
      HLA_columns_to_GLstring(
        data.frame(A1 = paste0("01:01", delimiter, "02:01")),
        A1,
        take_first_allele = "keep"
      ),
      "other than.*[/]"
    )
  }

  expect_equal(
    HLA_columns_to_GLstring(
      data.frame(Cw1 = "Cw7/Cw17"),
      Cw1,
      take_first_allele = "keep"
    ),
    "HLA-Cw7/HLA-Cw17"
  )
  expect_equal(
    HLA_columns_to_GLstring(
      data.frame(Cw1 = "Cw*07:01/C*17:01"),
      Cw1,
      nomenclature = "mol",
      take_first_allele = "keep"
    ),
    "HLA-C*07:01/HLA-C*17:01"
  )
  expect_equal(
    HLA_columns_to_GLstring(
      data.frame(Cw1 = "Cw7/C*17:01"),
      Cw1,
      take_first_allele = "keep"
    ),
    "HLA-Cw7/HLA-C*17:01"
  )
  expect_equal(
    HLA_columns_to_GLstring(
      data.frame(A1 = c(2, NA)),
      A1,
      take_first_allele = "keep"
    ),
    c("HLA-A2", "HLA-AXX")
  )
  expect_error(
    HLA_columns_to_GLstring(
      data.frame(DRB345_1 = "DRB3*01:01/DRB4*01:03"),
      DRB345_1,
      take_first_allele = "keep"
    ),
    "different HLA loci"
  )
  expect_error(
    HLA_columns_to_GLstring(
      data.frame(DR1 = "DR51/DR52"),
      DR1,
      nomenclature = "mol",
      take_first_allele = "keep"
    ),
    "different HLA loci"
  )
  expect_error(
    HLA_columns_to_GLstring(
      data.frame(A1 = "A*01:01/B*07:02"),
      A1,
      take_first_allele = "keep"
    ),
    "different HLA loci"
  )
  for (nomenclature in list(NULL, "mol", "ser")) {
    expect_error(
      HLA_columns_to_GLstring(
        data.frame(A1 = "A*01:01/MICA*008:01"),
        A1,
        nomenclature = nomenclature,
        take_first_allele = "keep"
      ),
      "unrecognized HLA locus.*MICA"
    )
  }
  for (value in c("MICA*008:01", "DRB9*01:01", "FOO*01:01")) {
    expect_equal(
      HLA_columns_to_GLstring(
        data.frame(A1 = value),
        A1,
        take_first_allele = "keep"
      ),
      HLA_columns_to_GLstring(
        data.frame(A1 = value),
        A1,
        take_first_allele = TRUE
      )
    )
  }
  expect_equal(
    HLA_columns_to_GLstring(
      data.frame(A1 = "B7/B8"),
      A1,
      take_first_allele = "keep"
    ),
    "HLA-B7/HLA-B8"
  )
  expect_equal(
    HLA_columns_to_GLstring(
      data.frame(A1 = "Bw4/Bw6"),
      A1,
      nomenclature = "mol",
      take_first_allele = "keep"
    ),
    "HLA-Bw4/HLA-Bw6"
  )
  expect_equal(
    HLA_columns_to_GLstring(
      data.frame(A1 = "B*07:02/B*08:01"),
      A1,
      nomenclature = c("HLA-B" = "ser"),
      take_first_allele = "keep"
    ),
    "HLA-B07:02/HLA-B08:01"
  )
  expect_equal(
    HLA_columns_to_GLstring(
      data.frame(A1 = "B7/B8"),
      A1,
      nomenclature = c("HLA-B" = "mol"),
      take_first_allele = "keep"
    ),
    "HLA-B*7/HLA-B*8"
  )
  expect_equal(
    HLA_columns_to_GLstring(
      data.frame(A1 = "B*07:02/B*08:01"),
      A1,
      nomenclature = c("HLA-A" = "ser"),
      take_first_allele = "keep"
    ),
    "HLA-B*07:02/HLA-B*08:01"
  )
  expect_equal(
    HLA_columns_to_GLstring(
      data.frame(A1 = "Cw7/Cw17"),
      A1,
      nomenclature = c("HLA-A" = "mol"),
      take_first_allele = "keep"
    ),
    "HLA-Cw7/HLA-Cw17"
  )
  expect_equal(
    HLA_columns_to_GLstring(
      data.frame(DR1 = "DR52/DRB3*01:01"),
      DR1,
      nomenclature = c("HLA-DRB1" = "mol"),
      take_first_allele = "keep"
    ),
    "HLA-DR52/HLA-DRB3*01:01"
  )
  expect_equal(
    HLA_columns_to_GLstring(
      data.frame(A1 = c(
        "DQA*01:01/DQA1*02:01",
        "DPA*01:03/DPA1*02:01",
        "DPB*04:01/DPB1*05:01"
      )),
      A1,
      nomenclature = c(
        "HLA-DQA1" = "ser",
        "HLA-DPA1" = "ser",
        "HLA-DPB1" = "ser"
      ),
      take_first_allele = "keep"
    ),
    c(
      "HLA-DQA01:01/HLA-DQA02:01",
      "HLA-DPA01:03/HLA-DPA02:01",
      "HLA-DPB04:01/HLA-DPB05:01"
    )
  )
  expect_equal(
    HLA_columns_to_GLstring(
      data.frame(DRB345_1 = c(
        "DRB3*52/DRB3*01:01",
        "DRB4*53/DRB4*01:03",
        "DRB5*51/DRB5*01:01",
        "3*52/3*01:01"
      )),
      DRB345_1,
      nomenclature = "mol",
      take_first_allele = "keep"
    ),
    c(
      "HLA-DRB3*52/HLA-DRB3*01:01",
      "HLA-DRB4*53/HLA-DRB4*01:03",
      "HLA-DRB5*51/HLA-DRB5*01:01",
      "HLA-DRB3*52/HLA-DRB3*01:01"
    )
  )
  expect_equal(
    HLA_columns_to_GLstring(
      data.frame(A1 = "B7/B8"),
      A1,
      nomenclature = "ser",
      take_first_allele = "keep"
    ),
    "HLA-B7/HLA-B8"
  )
  expect_error(
    HLA_columns_to_GLstring(
      data.frame(DR1 = "DR51/DR52"),
      DR1,
      take_first_allele = "keep"
    ),
    "different HLA loci"
  )
  expect_error(
    HLA_columns_to_GLstring(
      data.frame(DRB345_1 = "DR51/DR52"),
      DRB345_1,
      take_first_allele = "keep"
    ),
    "different HLA loci"
  )
  expect_error(
    HLA_columns_to_GLstring(
      data.frame(DR1 = "A51/DRB5*01:01"),
      DR1,
      take_first_allele = "keep"
    ),
    "different HLA loci"
  )
  expect_error(
    HLA_columns_to_GLstring(
      data.frame(DR1 = "A51/DRB5*01:01"),
      DR1,
      nomenclature = "mol",
      take_first_allele = "keep"
    ),
    "different HLA loci"
  )
  expect_equal(
    HLA_columns_to_GLstring(
      data.frame(DRB345_1 = c(
        "DR51/DRB5*01:01",
        "DR52/DRB3*01:01",
        "DR53/DRB4*01:03"
      )),
      DRB345_1,
      take_first_allele = "keep"
    ),
    c(
      "HLA-DR51/HLA-DRB5*01:01",
      "HLA-DR52/HLA-DRB3*01:01",
      "HLA-DR53/HLA-DRB4*01:03"
    )
  )
  expect_equal(
    HLA_columns_to_GLstring(
      data.frame(
        DR1 = "DR52/DRB3*01:01",
        DRB3_1 = "DRB3*02:02"
      ),
      everything(),
      take_first_allele = "keep"
    ),
    "HLA-DR52/HLA-DRB3*01:01+HLA-DRB3*02:02"
  )
  ordinary_dr <- data.frame(
    DR1 = "7",
    DR2 = "6",
    DR3 = "51",
    DR4 = "52"
  )
  expect_equal(
    HLA_columns_to_GLstring(
      ordinary_dr,
      everything(),
      take_first_allele = "keep"
    ),
    HLA_columns_to_GLstring(
      ordinary_dr,
      everything(),
      take_first_allele = TRUE
    )
  )
  expect_equal(
    HLA_columns_to_GLstring(
      data.frame(DRB1_1 = "52"),
      DRB1_1,
      nomenclature = "mol",
      take_first_allele = TRUE
    ),
    "HLA-DRB1*52"
  )
  expect_equal(
    HLA_columns_to_GLstring(
      data.frame(DR1 = "52"),
      DR1,
      nomenclature = "mol",
      take_first_allele = "keep"
    ),
    "HLA-DRB3*XX"
  )
  expect_equal(
    HLA_columns_to_GLstring(
      data.frame(DRB1_1 = "52"),
      DRB1_1,
      nomenclature = "mol",
      take_first_allele = "keep"
    ),
    "HLA-DRB1*52"
  )
  expect_equal(
    HLA_columns_to_GLstring(
      data.frame(A1 = c("", "01:01")),
      A1,
      take_first_allele = "keep"
    ),
    c("HLA-AXX", "HLA-A*01:01")
  )
  for (value in c("/01:01", "01:01/", "01:01//02:01")) {
    expect_error(
      HLA_columns_to_GLstring(
        data.frame(A1 = value),
        A1,
        take_first_allele = "keep"
      ),
      "empty alternative"
    )
  }
  expect_error(
    HLA_columns_to_GLstring(
      data.frame(A1 = "01:01"),
      A1,
      take_first_allele = "other"
    ),
    "keep"
  )
})

test_that("take_first_allele = keep matches the default without ambiguity", {
  expect_identical(
    HLA_columns_to_GLstring(HLA_typing_1, A1:DPB1_2, take_first_allele = "keep"),
    HLA_columns_to_GLstring(HLA_typing_1, A1:DPB1_2)
  )
  expect_identical(
    HLA_columns_to_GLstring(
      HLA_typing_1,
      A1:DPB1_2,
      nomenclature = "ser",
      take_first_allele = "keep"
    ),
    HLA_columns_to_GLstring(HLA_typing_1, A1:DPB1_2, nomenclature = "ser")
  )
})

test_that("take_first_allele = keep only changes rows with ambiguity", {
  typing <- dplyr::select(Haplotype_frequencies, "HLA-A":"HLA-DPB1")
  has_slash <- apply(typing, 1, \(x) any(grepl("/", x, fixed = TRUE)))
  kept <- HLA_columns_to_GLstring(
    Haplotype_frequencies,
    c("HLA-A":"HLA-DPB1"),
    take_first_allele = "keep"
  )
  first <- HLA_columns_to_GLstring(
    Haplotype_frequencies,
    c("HLA-A":"HLA-DPB1")
  )

  expect_true(any(has_slash))
  expect_identical(kept[!has_slash], first[!has_slash])
  expect_true(all(kept[has_slash] != first[has_slash]))
  expect_identical(gsub("/[^+^]*", "", kept), first)
})

test_that("take_first_allele = keep normalizes every alternative", {
  df <- data.frame(
    A1 = c("A*01:01 / A*01:02", "HLA-A*01:01/A*01:02", "a*01:01/a*01:02"),
    A2 = "A*02:01/A*02:05/A*02:06"
  )
  expect_equal(
    HLA_columns_to_GLstring(df, A1:A2, take_first_allele = "keep"),
    rep("HLA-A*01:01/HLA-A*01:02+HLA-A*02:01/HLA-A*02:05/HLA-A*02:06", 3)
  )
})

test_that("take_first_allele = keep works on grouped data frames", {
  df <- dplyr::group_by(
    data.frame(id = 1:2, A1 = c("A*01:01/A*01:02", "A*02:01"), A2 = "A*03:01"),
    id
  )
  expect_equal(
    HLA_columns_to_GLstring(df, A1:A2, take_first_allele = "keep"),
    c("HLA-A*01:01/HLA-A*01:02+HLA-A*03:01", "HLA-A*02:01+HLA-A*03:01")
  )
})

test_that("mixed-locus ambiguity reports its row and column", {
  df <- data.frame(A1 = c("A*01:01/A*01:02", "A*02:01/B*07:02"))
  expect_error(
    HLA_columns_to_GLstring(df, A1, take_first_allele = "keep"),
    "A\\*02:01/B\\*07:02.*row 2.*column.*A1.*different HLA loci"
  )
})

test_that("slash-containing missing placeholders are not ambiguity lists", {
  df <- data.frame(A1 = "N/A", A2 = "N/A")
  expect_identical(
    HLA_columns_to_GLstring(df, A1:A2, take_first_allele = "keep"),
    HLA_columns_to_GLstring(df, A1:A2)
  )
  expect_identical(
    HLA_columns_to_GLstring(data.frame(A1 = "blank/blank"), A1, take_first_allele = "keep"),
    HLA_columns_to_GLstring(data.frame(A1 = "blank/blank"), A1)
  )
})

test_that("ordinary empty cells remain aligned when another cell is ambiguous", {
  df <- data.frame(A1 = c("", "A*01:01/A*01:02"))
  expect_equal(
    HLA_columns_to_GLstring(df, A1, take_first_allele = "keep"),
    c("HLA-AXX", "HLA-A*01:01/HLA-A*01:02")
  )
})

test_that("ordinary invalid cells retain default nomenclature signals", {
  for (value in c("A*XX", "foo:bar", "ABC*")) {
    df <- data.frame(A1 = c(value, "A*01:01/A*01:02"))
    kept <- HLA_columns_to_GLstring(df, A1, take_first_allele = "keep")
    first <- HLA_columns_to_GLstring(df[1, , drop = FALSE], A1)
    expect_identical(kept[1], first)
  }
})

test_that("keep does not broaden default parsing of column names", {
  expect_equal(
    HLA_columns_to_GLstring(data.frame(DQA_1 = "7"), DQA_1, take_first_allele = "keep"),
    "HLA-DQ7"
  )
  for (column in c("DPA_1", "DPB_1", "DP_1")) {
    df <- stats::setNames(data.frame("4"), column)
    expect_error(
      HLA_columns_to_GLstring(df, everything(), take_first_allele = "keep"),
      "could not be parsed"
    )
  }
})

test_that("keep accepts every established explicit-locus spelling", {
  cases <- list(
    list("DRB1_1", "1*15:01/1*15:02", "HLA-DRB1*15:01/HLA-DRB1*15:02"),
    list("C1", "Cw7/*17", "HLA-Cw7/HLA-Cw17"),
    list("DQ1", "DQw7/DQ8", "HLA-DQ7/HLA-DQ8"),
    list("DR1", "DRw52/DR52", "HLA-DR52/HLA-DR52"),
    list("DPB1_1", "DP4/DPB1*04:01", "HLA-DPB1*4/HLA-DPB1*04:01"),
    list("DPB1_1", "DPw4/DPB1*04:01", "HLA-DPB1*4/HLA-DPB1*04:01")
  )

  for (case in cases) {
    df <- stats::setNames(data.frame(case[[2]]), case[[1]])
    expect_equal(
      HLA_columns_to_GLstring(df, everything(), take_first_allele = "keep"),
      case[[3]]
    )
  }
})

test_that("keep rejects loci that only share a valid prefix", {
  for (locus in c("ABC", "BOGUS", "CROCK", "DROLL")) {
    value <- paste0("A*01:01/", locus, "*01:01")
    expect_error(
      HLA_columns_to_GLstring(data.frame(A1 = value), A1, take_first_allele = "keep"),
      "unrecognized HLA locus"
    )
  }
})

test_that("keep never silently drops an invalid alternative", {
  for (value in c(
    "A*01:01/NNNN",
    "NNNN/A*01:01",
    "A*01:01/blank",
    "A*01:XX/A*02:01"
  )) {
    expect_error(
      HLA_columns_to_GLstring(data.frame(A1 = value), A1, take_first_allele = "keep"),
      "invalid alternative"
    )
  }
})

test_that("keep reports the original row and column for validation errors", {
  for (value in c("A*01:01/NNNN", "NNNN/NNNN", "A*01:01/")) {
    df <- data.frame(A1 = c("A*01:01/A*01:02", NA), A2 = c(value, value))
    expect_error(
      HLA_columns_to_GLstring(df, A1:A2, take_first_allele = "keep"),
      "row 1, column .A2"
    )
  }
  expect_error(
    HLA_columns_to_GLstring(
      data.frame(A1 = c("A*01:01", "A*01:01/NNNN")),
      A1,
      take_first_allele = "keep"
    ),
    "row 2, column .A1"
  )
  for (value in c("A*01::02/A*02:01", "A*01:01:01:01:99/A*02:01")) {
    df <- data.frame(A1 = "A*01:01/A*01:02", A2 = c("A*02:01", value))
    err <- expect_error(
      HLA_columns_to_GLstring(df, A1:A2, take_first_allele = "keep"),
      "row 2, column .A2"
    )
    expect_match(conditionMessage(err), "invalid alternative")
  }
})

test_that("a named false take_first_allele still rejects ambiguity", {
  expect_error(
    HLA_columns_to_GLstring(
      data.frame(A1 = "A*01:01/A*02:01"), A1, take_first_allele = c(strict = FALSE)
    ),
    "GL String delimiters"
  )
})

test_that("keep ignores whitespace at ambiguity separators when detecting nomenclature", {
  expect_identical(
    HLA_columns_to_GLstring(
      data.frame(
        A1 = c("01/02", " 01 / 02 ", "01/\u00a002"),
        C1 = c("Cw7/*17", "Cw7/ *17", "Cw7/HLA-*17")
      ),
      A1:C1, take_first_allele = "keep"
    ),
    rep("HLA-A*01/HLA-A*02^HLA-Cw7/HLA-Cw17", 3)
  )
})

test_that("keep auto-detects ambiguity using the resolved locus", {
  for (col in c("DQA1_1", "DPA1_1", "DPB1_1")) {
    df <- setNames(data.frame(value = "Cw7/Cw17"), col)
    expect_identical(
      HLA_columns_to_GLstring(df, everything(), take_first_allele = "keep"),
      "HLA-Cw7/HLA-Cw17"
    )
  }
  expect_identical(
    HLA_columns_to_GLstring(data.frame(A1 = "DQA7/DQA8"), A1, take_first_allele = "keep"),
    "HLA-DQA1*7/HLA-DQA1*8"
  )
  df <- data.frame(Bw1 = "B*07:02/B*08:01", B1 = "Bw4/Bw6")
  for (override in list(NULL, "mol", c("HLA-A" = "ser"))) {
    expect_identical(
      HLA_columns_to_GLstring(df, Bw1:B1, nomenclature = override, take_first_allele = "keep"),
      "HLA-B*07:02/HLA-B*08:01^HLA-Bw4/HLA-Bw6"
    )
  }
})

test_that("keep rejects ambiguous field-level shorthand", {
  for (value in c("A*02:01/05", "A*02:01/5", "02:01/05", "02:01/5", "05/02:01")) {
    expect_error(
      HLA_columns_to_GLstring(data.frame(A1 = value), A1, take_first_allele = "keep"),
      "unsupported allele shorthand"
    )
  }
  for (value in c("02:01/05N", "05q/02:01", "02:01/05P", "02:01/05G")) {
    df <- data.frame(A1 = c("01/02", value))
    expect_error(
      HLA_columns_to_GLstring(df, A1, take_first_allele = "keep"),
      "row 2, column .A1.*unsupported allele shorthand"
    )
  }
  expect_error(
    HLA_columns_to_GLstring(
      data.frame(A1 = "A*02:01/02:05"), A1, take_first_allele = "keep"
    ),
    "each alternative with its locus"
  )
  expect_equal(
    HLA_columns_to_GLstring(
      data.frame(A1 = c("02:01/02:05", "01/02", NA), A2 = "A*03:01"),
      A1:A2,
      take_first_allele = "keep"
    ),
    c(
      "HLA-A*02:01/HLA-A*02:05+HLA-A*03:01",
      "HLA-A*01/HLA-A*02+HLA-A*03:01",
      "HLA-A*03:01"
    )
  )
  expect_identical(
    HLA_columns_to_GLstring(
      data.frame(A1 = c("02:01N/02:05Q", "01N/02Q", "A*02:01/A*05N")),
      A1, take_first_allele = "keep"
    ),
    c("HLA-A*02:01N/HLA-A*02:05Q", "HLA-A*01N/HLA-A*02Q", "HLA-A*02:01/HLA-A*05N")
  )
})

test_that("keep uses the same named nomenclature keys for lists and single cells", {
  for (locus in c("DQA", "DPA", "DPB")) {
    gene <- paste0(locus, "1")
    df <- setNames(
      data.frame(
        list = paste0(gene, "*01:01/", gene, "*01:02"),
        single = paste0(gene, "*05:01")
      ),
      paste0(gene, c("_1", "_2"))
    )
    expect_equal(
      HLA_columns_to_GLstring(
        df, everything(),
        nomenclature = setNames("ser", paste0("HLA-", locus)),
        take_first_allele = "keep"
      ),
      HLA_columns_to_GLstring(df, everything(), take_first_allele = "keep")
    )
    expect_equal(
      HLA_columns_to_GLstring(
        df, everything(),
        nomenclature = setNames("ser", paste0("HLA-", gene)),
        take_first_allele = "keep"
      ),
      paste0("HLA-", locus, "01:01/HLA-", locus, "01:02+HLA-", locus, "05:01")
    )
  }
})

test_that("keep errors when a DR51/52/53 alternative is forced to molecular", {
  for (i in seq_along(c("DR51", "DR52", "DR53"))) {
    broad <- c("DR51", "DR52", "DR53")[i]
    locus <- c("DRB5", "DRB3", "DRB4")[i]
    df <- data.frame(DRB345_1 = paste0(broad, "/", locus, "*01:01"))
    for (override in list("mol", setNames("mol", paste0("HLA-", locus)))) {
      err <- expect_error(
        HLA_columns_to_GLstring(
          df, DRB345_1, nomenclature = override, take_first_allele = "keep"
        ),
        "row 1, column .DRB345_1"
      )
      expect_match(conditionMessage(err), "nomenclature.*unset")
    }
    expect_equal(
      HLA_columns_to_GLstring(df, DRB345_1, take_first_allele = "keep"),
      paste0("HLA-", broad, "/HLA-", locus, "*01:01")
    )
  }
  expect_error(
    HLA_columns_to_GLstring(
      data.frame(DR1 = "DR52/DR52"), DR1,
      nomenclature = "mol", take_first_allele = "keep"
    ),
    "no molecular allele equivalent"
  )
})

test_that("keep resolves bare DR broad specificities in the grouped DRB345 column", {
  df <- data.frame(DRB345_1 = c("52/52", "DR52/52"))
  expect_identical(
    HLA_columns_to_GLstring(df, DRB345_1, take_first_allele = "keep"),
    rep("HLA-DR52/HLA-DR52", 2)
  )
  for (override in list("mol", c("HLA-DRB3" = "mol"))) {
    expect_error(
      HLA_columns_to_GLstring(
        df, DRB345_1, nomenclature = override, take_first_allele = "keep"
      ),
      "row 1, column .DRB345_1.*no molecular allele equivalent"
    )
  }
  expect_identical(
    HLA_columns_to_GLstring(
      data.frame(DRB1_1 = "52/52"), DRB1_1, nomenclature = "mol", take_first_allele = "keep"
    ),
    "HLA-DRB1*52/HLA-DRB1*52"
  )
})

test_that("keep requires a specific locus for alleles in a grouped DRB345 column", {
  expect_error(
    HLA_columns_to_GLstring(
      data.frame(DRB345_1 = "DRB345*01:01/DRB345*01:02"),
      DRB345_1, take_first_allele = "keep"
    ),
    "row 1, column .DRB345_1.*unrecognized HLA locus"
  )
  expect_error(
    HLA_columns_to_GLstring(
      data.frame(DRB345_1 = "01:01/01:02"), DRB345_1, take_first_allele = "keep"
    ),
    "row 1, column .DRB345_1.*specific HLA locus"
  )
})

test_that("a retained DR broad specificity groups with its single-cell counterpart", {
  df <- data.frame(
    DR1 = c("DR52", "DR52/DR52", "DR51", "DR52", "DR52"),
    DR2 = c("DR52/DR52", "DR52", "DR52/DR52", "DR51", "DR52/DRB3*01:01")
  )
  expect_equal(
    HLA_columns_to_GLstring(df, DR1:DR2, take_first_allele = "keep"),
    c(
      "HLA-DR52+HLA-DR52/HLA-DR52",
      "HLA-DR52/HLA-DR52+HLA-DR52",
      "HLA-DR51^HLA-DR52/HLA-DR52",
      "HLA-DR52+HLA-DR51",
      "HLA-DR52+HLA-DR52/HLA-DRB3*01:01"
    )
  )
  expect_identical(
    HLA_columns_to_GLstring(
      data.frame(
        DR1 = c("DR52", "DR51", "DR52"),
        DRB3_1 = c("DRB3*01:01/DRB3*01:02", "DRB3*01:01/DRB3*01:02", "DRB3*01:01")
      ),
      DR1:DRB3_1, take_first_allele = "keep"
    ),
    c(
      "HLA-DR52+HLA-DRB3*01:01/HLA-DRB3*01:02",
      "HLA-DR51^HLA-DRB3*01:01/HLA-DRB3*01:02",
      "HLA-DR52^HLA-DRB3*01:01"
    )
  )
})

test_that("keep never emits an XX placeholder inside an ambiguity list", {
  out <- HLA_columns_to_GLstring(
    data.frame(DRB345_1 = "DR52/DRB3*01:01", DRB1_1 = "DRB1*04:01"),
    DRB345_1:DRB1_1,
    take_first_allele = "keep"
  )
  expect_false(grepl("*XX", out, fixed = TRUE))
  expect_match(out, "HLA-DR52/HLA-DRB3\\*01:01", fixed = FALSE)

  duplicates <- HLA_columns_to_GLstring(
    data.frame(
      DR1 = c("DR52/DR52", "DR52/DRB3*01:01"),
      DRB1_1 = "DRB1*04:01"
    ),
    DR1:DRB1_1,
    take_first_allele = "keep"
  )
  expect_length(duplicates, 2L)
  expect_equal(
    duplicates,
    c(
      "HLA-DR52/HLA-DR52^HLA-DRB1*04:01",
      "HLA-DR52/HLA-DRB3*01:01^HLA-DRB1*04:01"
    )
  )
})

test_that("keep preserves duplicate alternatives by design", {
  expect_equal(
    HLA_columns_to_GLstring(
      data.frame(A1 = "A*01:01/A*01:01"),
      A1,
      take_first_allele = "keep"
    ),
    "HLA-A*01:01/HLA-A*01:01"
  )
})

test_that("HLA_columns_to_GLstring does not pick up grouping variables", {
  df <- tibble::tibble(
    patient = c("p1", "p2"),
    A1 = c("HLA-A*01:01", "HLA-A*03:01"),
    A2 = c("HLA-A*02:01", "HLA-A*24:02")
  )
  expect_equal(
    HLA_columns_to_GLstring(dplyr::group_by(df, patient), c(A1, A2)),
    c("HLA-A*01:01+HLA-A*02:01", "HLA-A*03:01+HLA-A*24:02")
  )
})
