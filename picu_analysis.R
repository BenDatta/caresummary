# PICU Fluid Overload Analysis

# ---- Setup ----
library(tidyverse)
setwd("~/Downloads")
picu_raw <- read_csv("final output 1.csv")

# ---- Phase 1: Prepare data and flag thresholds ----
edema_levels <- c("none", "mild", "moderate", "severe")

picu_df <- picu_raw %>%
  rename(
    edema         = edema_flag,
    fluid_balance = net_fluid_balance_ml_kg_24h,
    lower_bound   = fluid_balance_sens_low_ml_kg_24h,
    upper_bound   = fluid_balance_sens_high_ml_kg_24h
  ) %>%
  mutate(
    edema_ord = factor(edema, levels = edema_levels, ordered = TRUE),
    edema_num = as.numeric(edema_ord),
    crosses_40_across_bounds = (lower_bound < 40 & upper_bound >= 40) |
      (lower_bound <= 40 & upper_bound > 40),
    baseline_above_40 = fluid_balance >= 40,
    any_bound_above_40 = upper_bound >= 40,
    crosses_zero_across_bounds = (lower_bound < 0 & upper_bound > 0)
  )

picu_df %>%
  select(patient_id, edema, lower_bound, fluid_balance, upper_bound, crosses_40_across_bounds) %>%
  print()

# ---- Phase 2: Compare Spearman and Kendall across bounds ----
tibble(
  bound = c("low", "base", "high"),
  x = list(picu_df$lower_bound, picu_df$fluid_balance, picu_df$upper_bound)
) %>%
  rowwise() %>%
  mutate(
    spearman = suppressWarnings(cor(x, picu_df$edema_num, method = "spearman")),
    kendall  = suppressWarnings(cor(x, picu_df$edema_num, method = "kendall")),
    n_ge_40  = sum(x >= 40)
  ) %>%
  select(-x) %>%
  print()

# ---- Phase 3: Follow-up status ----
picu_df %>%
  mutate(followup = if_else(crosses_40_across_bounds, "Closer follow-up", "Check status")) %>%
  select(patient_id, edema, lower_bound, fluid_balance, upper_bound, followup) %>%
  print()

# ---- Phase 4: Plot fluid balance by edema ----
ggplot(picu_df, aes(edema_ord, fluid_balance, color = crosses_40_across_bounds)) +
  geom_hline(yintercept = c(0, 40), linetype = c("dashed", "solid"), color = c("grey50", "red")) +
  geom_errorbar(aes(ymin = lower_bound, ymax = upper_bound), width = 0.15) +
  geom_point(size = 3) +
  geom_text(aes(label = patient_id), hjust = -0.2, show.legend = FALSE) +
  labs(subtitle = "n = 6; rank check only, non-causal", y = "mL/kg/24h", x = "Edema",
       color = "Crosses 40") +
  theme_minimal()
