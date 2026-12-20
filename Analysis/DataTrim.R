# Data Preparation -----------------------------------------------------------

data_file <- Sys.getenv("ADJAMTMCQ_DATA", file.path(analysis_dir, "AdjAmt_MCQ.csv"))
if (!file.exists(data_file)) {
  stop("Request AdjAmt_MCQ.csv from the authors and save it in Analysis/.")
}
dat <- read.csv(data_file, fileEncoding = "UTF-8-BOM")

task <- c("provider", "id", "procedure", "amt", "iv", "value")
stopifnot(
  all(c(task, "age", "sex", "edu", "eth", "race") %in% names(dat)),
  nrow(dat) == 15720, !anyNA(dat[task]),
  !anyDuplicated(dat[c("id", "procedure", "amt", "iv")]),
  all(dat$procedure %in% c("aa", "mcq")), all(dat$amt %in% 1:3)
)

participants <- distinct(dat, id, provider, age, sex, edu, eth, race)
stopifnot(
  nrow(participants) == 393, !anyDuplicated(participants$id),
  sum(participants$provider == "Prolific") == 150,
  sum(participants$provider == "MTurk") == 243
)

# Adjusting-Amount Procedure -------------------------------------------------

adj <- dat |>
  filter(procedure == "aa") |>
  mutate(amount = factor(amt, 1:3, c("$30", "$80", "$500")))
delays <- c(7, 30, 90, 180)
stopifnot(
  all(table(adj$id) == 13), n_distinct(adj$id) == 393,
  all(adj$iv %in% delays | (adj$amt == 3 & adj$iv == 730)),
  all(adj$value > 0 & adj$value < 1)
)

adj_group <- adj |>
  group_by(provider, amount, delay = iv) |>
  summarise(value = median(value), .groups = "drop")

adj_id <- adj |>
  filter(iv %in% delays) |>
  group_by(provider, id, amt, amount) |>
  summarise(auc = auc(iv, value), log_k = adj_log_k(iv, value), .groups = "drop")

# Monetary Choice Questionnaire ----------------------------------------------

mcq <- dat |>
  filter(procedure == "mcq") |>
  mutate(amount = factor(amt, 1:3, c("$25-$35", "$50-$60", "$75-$85")))
item_k <- c(.00016, .0004, .001, .0025, .006, .016, .041, .1, .25)
stopifnot(
  all(table(mcq$id) == 27), n_distinct(mcq$id) == 393,
  all(mcq$iv %in% item_k), all(mcq$value %in% 0:1)
)

mcq_group <- mcq |>
  group_by(provider, amount, k = iv) |>
  summarise(prop = mean(value), .groups = "drop")

mcq_id <- mcq |>
  group_by(provider, id, amt, amount) |>
  summarise(delayed = sum(value), prop = mean(value),
            log_k = mcq_log_k(iv, value), .groups = "drop")

# Common Reward Amounts ------------------------------------------------------

# Match $30 with $25-$35 and $80 with $75-$85.
common <- inner_join(
  adj_id |> filter(amt %in% c(1, 2)) |>
    transmute(provider, id, amount = as.character(amount), auc, AdjAmt = log_k),
  mcq_id |> filter(amt %in% c(1, 3)) |>
    transmute(provider, id, amount = ifelse(amt == 1, "$30", "$80"), prop, MCQ = log_k),
  by = c("provider", "id", "amount"), relationship = "one-to-one"
)
stopifnot(
  nrow(adj_id) == 1179, nrow(mcq_id) == 1179, nrow(common) == 786,
  all(is.finite(adj_id$log_k)), all(is.finite(mcq_id$log_k)),
  all(adj_id$auc > 0 & adj_id$auc < 1)
)
