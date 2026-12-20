# Adjusting-Amount Procedure --------------------------------------------------

fit_control <- nls.lm.control(maxiter = 1024, maxfev = 5000)

# Area under the curve for the four common delays
auc <- function(delay, value) {
  i <- order(delay)
  x <- delay[i] / 180
  y <- value[i]
  sum(diff(x) * (y[-1] + y[-length(y)]) / 2)
}

# Simple hyperbola for individual subjective values
adj_log_k <- function(delay, value) {
  fit <- nlsLM(log(value) ~ -log(1 + exp(log_k) * delay),
               start = list(log_k = -4), control = fit_control)
  stopifnot(fit$convInfo$isConv)
  coef(fit)[["log_k"]]
}

# Hyperboloid for median subjective values
adj_curve <- function(delay, value) {
  nlsLM(value ~ 1 / (1 + exp(log_k) * delay)^s,
        start = list(log_k = -4, s = 1), control = fit_control)
}

# Monetary Choice Questionnaire ----------------------------------------------

# Log of the geometric mean of the most consistent k values
mcq_log_k <- function(k, choice) {
  consistency <- vapply(k, function(rate) {
    sum((choice == 0 & k <= rate) | (choice == 1 & k >= rate))
  }, numeric(1))
  mean(log(k[consistency == max(consistency)]))
}

# Logistic curve for the proportion of delayed choices
mcq_curve <- function(k, prop) {
  nlsLM(prop ~ plogis((log(k) - midpoint) * slope),
        start = list(midpoint = -4, slope = 1), control = fit_control)
}

# Model Summaries -----------------------------------------------------------

r_squared <- function(fit) {
  stopifnot(fit$convInfo$isConv)
  y <- fitted(fit) + residuals(fit)
  1 - deviance(fit) / sum((y - mean(y))^2)
}

linear_trend <- function(fit) {
  stopifnot(fit$fit$convergence == 0, isTRUE(fit$sdr$pdHess))
  means <- emmeans(fit, ~ amount)
  as.data.frame(contrast(means, list(linear = c(-1, 0, 1))))
}

# Correlations across reward amounts
amount_cor <- function(data, measure) {
  scores <- data |>
    select(provider, id, amt, score = {{ measure }}) |>
    pivot_wider(names_from = amt, names_prefix = "a", values_from = score)
  scores |>
    group_by(provider) |>
    summarise(r12 = cor(a1, a2), r13 = cor(a1, a3), r23 = cor(a2, a3))
}
