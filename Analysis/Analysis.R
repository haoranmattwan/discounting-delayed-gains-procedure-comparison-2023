# Preliminaries --------------------------------------------------------------

library(dplyr)
library(tidyr)
library(minpack.lm)
library(glmmTMB)
library(emmeans)

analysis_dir <- if (file.exists("Analysis/DataTrim.R")) "Analysis" else "."
source(file.path(analysis_dir, "Function.R"))
source(file.path(analysis_dir, "DataTrim.R"))

# Sample Characteristics -----------------------------------------------------

participants |>
  group_by(provider) |>
  summarise(n = n(), mean_age = mean(age, na.rm = TRUE), sd_age = sd(age, na.rm = TRUE),
            min_age = min(age, na.rm = TRUE), max_age = max(age, na.rm = TRUE),
            male_pct = 100 * mean(sex == 0, na.rm = TRUE),
            below_college_pct = 100 * mean(edu == 0, na.rm = TRUE),
            hispanic_pct = 100 * mean(eth == 0, na.rm = TRUE),
            non_white_pct = 100 * mean(race == 0, na.rm = TRUE)) |>
  print(width = Inf)

# Magnitude Effect -----------------------------------------------------------

# Group-level curves
adj_group |>
  group_by(provider, amount) |>
  summarise(R2 = r_squared(adj_curve(delay, value)), .groups = "drop") |>
  print()

mcq_group |>
  group_by(provider, amount) |>
  summarise(R2 = r_squared(mcq_curve(k, prop)), .groups = "drop") |>
  print()

# Adj-Amt: Multilevel beta regression
adj_id |>
  group_by(provider) |>
  group_modify(~ linear_trend(glmmTMB(auc ~ amount + (1 | id),
                                      family = beta_family(), data = .x))) |>
  print()

# MCQ: Multilevel binomial logistic regression
mcq_id |>
  group_by(provider) |>
  group_modify(~ linear_trend(glmmTMB(cbind(delayed, 9 - delayed) ~ amount + (1 | id),
                                      family = binomial(), data = .x))) |>
  print()

# Within-Procedure Correlations ----------------------------------------------

# Across amounts, in ascending order
print(amount_cor(adj_id, auc))
print(amount_cor(adj_id, log_k))
print(amount_cor(mcq_id, prop))
print(amount_cor(mcq_id, log_k))

# Across measures
adj_id |>
  group_by(provider, amount) |>
  summarise(r = cor(auc, log_k), .groups = "drop") |>
  print()

mcq_id |>
  group_by(provider, amount) |>
  summarise(r = cor(prop, log_k), .groups = "drop") |>
  print()

# Between-Procedure Correlations ---------------------------------------------

common |>
  group_by(provider, amount) |>
  summarise(n = n(), r_auc_prop = cor(auc, prop), r_log_k = cor(AdjAmt, MCQ),
            .groups = "drop") |>
  print()

# Comparison of log k --------------------------------------------------------

log_k_data <- common |>
  pivot_longer(c(AdjAmt, MCQ), names_to = "procedure", values_to = "log_k") |>
  mutate(across(c(provider, amount, procedure), factor))

log_k_fit <- aov(log_k ~ provider * amount * procedure, data = log_k_data)
print(summary(log_k_fit))
# Tukey comparisons across the four amount-by-procedure means
print(TukeyHSD(log_k_fit, which = "amount:procedure"))

# Comparison of Choice Patterns ----------------------------------------------

patterns <- inner_join(
  adj_id |> group_by(provider, id) |> summarise(auc = mean(auc), .groups = "drop"),
  mcq_id |> group_by(provider, id) |> summarise(delayed = sum(delayed), .groups = "drop"),
  by = c("provider", "id"), relationship = "one-to-one"
)

patterns |>
  group_by(provider) |>
  summarise(n = n(), low_auc = sum(auc < .125), low_auc_pct = 100 * mean(auc < .125),
            up_to_three = sum(delayed <= 3), up_to_three_pct = 100 * mean(delayed <= 3),
            none = sum(delayed == 0), none_pct = 100 * mean(delayed == 0)) |>
  print(width = Inf)
