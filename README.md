# Individual Differences in Degree of Discounting

This study examined whether the adjusting-amount procedure and the Monetary Choice Questionnaire assess the same underlying construct when measuring how people discount delayed monetary gains.

Wan, H., Myerson, J., & Green, L. (2023). [Individual differences in degree of discounting: Do different procedures and measures assess the same construct?](https://doi.org/10.1016/j.beproc.2023.104864) *Behavioural Processes, 208*, 104864.

[Figures](Figures/) · [Presentations](Presentation/)

## Analysis

The [R script](Analysis/Analysis.R) examines magnitude effects, correlations within and between procedures, and differences in discounting estimates. It uses nonlinear least squares to estimate individual adjusting-amount discount rates.

Data are available from the authors on request. Save `AdjAmt_MCQ.csv` in `Analysis/` and install `dplyr`, `tidyr`, `minpack.lm`, `glmmTMB`, and `emmeans`. Run this command from the project folder.

```sh
Rscript Analysis/Analysis.R
```

[Data preparation](Analysis/DataTrim.R) · [Functions](Analysis/Function.R) · [R package versions](renv.lock)

The [MIT license](LICENSE) applies to the code.
