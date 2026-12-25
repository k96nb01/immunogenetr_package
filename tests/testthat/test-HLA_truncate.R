library(testthat)
library(dplyr)
library(stringr)

test_that("HLA_truncate correctly truncates HLA alleles", {
  allele_4_field <- "HLA-A*01:01:01:02N"
  allele_3_field <- "HLA-B*07:02:01"
  allele_2_field <- "HLA-C*06:02"
  allele_g_group <- "HLA-DRB1*04:01:01G"

  expect_equal(HLA_truncate(allele_4_field), "HLA-A*01:01N")
  expect_equal(HLA_truncate(allele_3_field, fields = 3), "HLA-B*07:02:01")
  expect_equal(HLA_truncate(allele_2_field, fields = 1), "HLA-C*06")
  expect_equal(HLA_truncate(allele_g_group, keep_G_P_group = TRUE), "HLA-DRB1*04:01G")
  expect_equal(HLA_truncate(allele_4_field, keep_suffix = FALSE), "HLA-A*01:01")
  expect_equal(HLA_truncate(allele_4_field, fields = 1, keep_suffix = FALSE), "HLA-A*01")

  gl_string <- "HLA-A*02:01:01:01+HLA-A*68:01:01^HLA-B*07:02+HLA-B*44:02:01^HLA-DRB1*04:01:01+HLA-DRB1*13:01"
  expected_truncated <- "HLA-A*02:01+HLA-A*68:01^HLA-B*07:02+HLA-B*44:02^HLA-DRB1*04:01+HLA-DRB1*13:01"
  expect_equal(HLA_truncate(gl_string), expected_truncated)

  GL_string_duplicates <- "HLA-A*02:01:03/HLA-A*02:01:06"
  expect_equal(HLA_truncate(GL_string_duplicates, remove_duplicates = FALSE), "HLA-A*02:01/HLA-A*02:01")
  expect_equal(HLA_truncate(GL_string_duplicates, remove_duplicates = TRUE), "HLA-A*02:01")
})

test_that("HLA_truncate is vectorized and propagates NA", {
  expect_equal(
    HLA_truncate(c("HLA-A*01:01:01:01", NA, "HLA-B*07:02:01")),
    c("HLA-A*01:01", NA, "HLA-B*07:02")
  )
  expect_equal(HLA_truncate(NA), NA_character_)
})

test_that("HLA_truncate passes through serologic values and preserves lowercase suffixes", {
  # Serologic names have no fields to truncate and must survive unchanged.
  expect_equal(HLA_truncate("B27"), "B27")
  # HLA_validate emits lowercase suffixes; keep_suffix must retain them as-is.
  expect_equal(HLA_truncate("HLA-A*01:01:01:02n"), "HLA-A*01:01n")
  # The G group letter is dropped unless keep_G_P_group = TRUE (the truncated
  # name no longer designates the G group's allele set).
  expect_equal(HLA_truncate("HLA-DRB1*04:01:01G"), "HLA-DRB1*04:01")
})

test_that("HLA_truncate round-trips the ~ and | delimiters and deduplicates gene copies", {
  expect_equal(
    HLA_truncate("HLA-A*01:01:01~HLA-B*08:01:01"),
    "HLA-A*01:01~HLA-B*08:01"
  )
  expect_equal(
    HLA_truncate("HLA-A*01:01:01+HLA-A*02:01:01|HLA-A*01:01:01+HLA-A*03:01:01"),
    "HLA-A*01:01+HLA-A*02:01|HLA-A*01:01+HLA-A*03:01"
  )
  # remove_duplicates operates at every level of the GL String hierarchy,
  # including gene copies: a genotype heterozygous only at the third field
  # collapses to a single copy — the package's homozygous representation,
  # which the matching functions re-expand per homozygous_count.
  expect_equal(
    HLA_truncate("HLA-A*02:01:01+HLA-A*02:01:02", remove_duplicates = TRUE),
    "HLA-A*02:01"
  )
})

test_that("HLA_truncate protect_suffix keeps expression variants at full resolution (#53)", {
  genotype <- "HLA-A*01:04:01:01N+HLA-A*24:02:01:01"
  # Default is unchanged: the null allele is truncated with the rest.
  expect_equal(HLA_truncate(genotype), "HLA-A*01:04N+HLA-A*24:02")
  expect_equal(HLA_truncate(genotype, protect_suffix = character(0)), "HLA-A*01:04N+HLA-A*24:02")
  # Protected: the null keeps its reported name, the other allele is truncated.
  expect_equal(HLA_truncate(genotype, protect_suffix = "N"), "HLA-A*01:04:01:01N+HLA-A*24:02")
  # Protection overrides keep_suffix = FALSE and fields for the protected allele only.
  expect_equal(
    HLA_truncate(genotype, keep_suffix = FALSE, protect_suffix = "N"),
    "HLA-A*01:04:01:01N+HLA-A*24:02"
  )
  expect_equal(
    HLA_truncate(genotype, fields = 1, protect_suffix = "N"),
    "HLA-A*01:04:01:01N+HLA-A*24"
  )
  expect_equal(
    HLA_truncate(genotype, fields = 3, protect_suffix = "N"),
    "HLA-A*01:04:01:01N+HLA-A*24:02:01"
  )
  # Alleles with no HLA- prefix, and already short suffixed names, pass through as given.
  expect_equal(HLA_truncate("A*01:04:01:01N+A*24:02:01:01", protect_suffix = "N"), "A*01:04:01:01N+A*24:02")
  expect_equal(HLA_truncate("HLA-A*01:04N", protect_suffix = "N"), "HLA-A*01:04N")
})

test_that("HLA_truncate protect_suffix protects only the listed suffixes (#53)", {
  variants <- c(
    "HLA-A*01:04:01:01N", "HLA-A*24:02:01:02L", "HLA-B*44:02:01:02S",
    "HLA-A*24:09N", "HLA-C*04:09:01:01N", "HLA-A*32:11Q"
  )
  all_six <- c("N", "L", "S", "C", "A", "Q")
  expect_equal(HLA_truncate(variants, fields = 1, protect_suffix = all_six), variants)
  # Each of the six letters is recognised on its own.
  for (s in all_six) {
    allele <- paste0("HLA-A*01:01:01:01", s)
    expect_equal(HLA_truncate(allele, protect_suffix = s), allele)
    expect_equal(HLA_truncate(allele, protect_suffix = setdiff(all_six, s)), paste0("HLA-A*01:01", s))
  }
  # Protecting only N leaves the L allele subject to truncation.
  expect_equal(
    HLA_truncate("HLA-A*01:04:01:01N+HLA-A*24:02:01:02L", protect_suffix = "N"),
    "HLA-A*01:04:01:01N+HLA-A*24:02L"
  )
  # Lowercase suffixes (passed through by HLA_validate) are protected too.
  expect_equal(HLA_truncate("HLA-A*01:01:01:02n", protect_suffix = "N"), "HLA-A*01:01:01:02n")
  # G and P group names carry no expression suffix and are unaffected.
  expect_equal(HLA_truncate("HLA-DRB1*04:01:01G", protect_suffix = all_six), "HLA-DRB1*04:01")
  expect_equal(
    HLA_truncate("HLA-DRB1*04:01:01G", keep_G_P_group = TRUE, protect_suffix = all_six),
    "HLA-DRB1*04:01G"
  )
})

test_that("HLA_truncate protect_suffix works across every GL String delimiter (#53)", {
  expect_equal(
    HLA_truncate("HLA-A*01:04:01:01N+HLA-A*24:02:01:01^HLA-B*07:02:01:01+HLA-B*08:01:01", protect_suffix = "N"),
    "HLA-A*01:04:01:01N+HLA-A*24:02^HLA-B*07:02+HLA-B*08:01"
  )
  expect_equal(
    HLA_truncate("HLA-A*01:04:01:01N+HLA-A*02:01:01|HLA-A*01:01:01+HLA-A*03:01:01", protect_suffix = "N"),
    "HLA-A*01:04:01:01N+HLA-A*02:01|HLA-A*01:01+HLA-A*03:01"
  )
  expect_equal(
    HLA_truncate("HLA-A*01:04:01:01N~HLA-B*08:01:01", protect_suffix = "N"),
    "HLA-A*01:04:01:01N~HLA-B*08:01"
  )
  expect_equal(
    HLA_truncate("HLA-A*01:04:01:01N/HLA-A*01:04:01:03", protect_suffix = "N"),
    "HLA-A*01:04:01:01N/HLA-A*01:04"
  )
  expect_equal(
    HLA_truncate("HLA-A*01:04:01:01N?HLA-A*02:01:01:01", protect_suffix = "N"),
    "HLA-A*01:04:01:01N?HLA-A*02:01"
  )
})

test_that("HLA_truncate protect_suffix interacts with remove_duplicates as documented (#53)", {
  # Distinct full-length nulls do not collapse once protected...
  expect_equal(
    HLA_truncate("HLA-A*01:04:01:01N/HLA-A*01:04:01:02N", remove_duplicates = TRUE, protect_suffix = "N"),
    "HLA-A*01:04:01:01N/HLA-A*01:04:01:02N"
  )
  # ...but identical ones still do, and unprotected alleles still collapse.
  expect_equal(
    HLA_truncate("HLA-A*01:04:01:01N/HLA-A*01:04:01:01N/HLA-A*02:01:01/HLA-A*02:01:02",
                 remove_duplicates = TRUE, protect_suffix = "N"),
    "HLA-A*01:04:01:01N/HLA-A*02:01"
  )
  # Without protection the nulls collapse as before.
  expect_equal(
    HLA_truncate("HLA-A*01:04:01:01N/HLA-A*01:04:01:02N", remove_duplicates = TRUE),
    "HLA-A*01:04N"
  )
})

test_that("HLA_truncate protect_suffix handles serologic values, vectors and NA (#53)", {
  expect_equal(HLA_truncate("B27", protect_suffix = "N"), "B27")
  expect_equal(HLA_truncate("HLA-Cw7+HLA-DR52", protect_suffix = "N"), "HLA-Cw7+HLA-DR52")
  expect_equal(
    HLA_truncate(c("HLA-A*01:04:01:01N", NA, "HLA-B*07:02:01", "B27"), protect_suffix = "N"),
    c("HLA-A*01:04:01:01N", NA, "HLA-B*07:02", "B27")
  )
  expect_equal(HLA_truncate(NA, protect_suffix = "N"), NA_character_)
  expect_equal(HLA_truncate(NA_character_, protect_suffix = "N"), NA_character_)
})

test_that("HLA_truncate rejects invalid protect_suffix values (#53)", {
  x <- "HLA-A*01:04:01:01N"
  expect_error(HLA_truncate(x, protect_suffix = "G"), "protect_suffix")
  expect_error(HLA_truncate(x, protect_suffix = "n"), "protect_suffix")
  expect_error(HLA_truncate(x, protect_suffix = NA_character_), "protect_suffix")
  expect_error(HLA_truncate(x, protect_suffix = TRUE), "protect_suffix")
  expect_error(HLA_truncate(x, protect_suffix = NULL), "protect_suffix")
})
