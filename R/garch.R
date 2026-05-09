#' GARCH forecasting wrapper returning a forecast object
#'
#' Similar spirit to forecast::thetaf(), but using rugarch models.
#'
#' @param y numeric vector or ts
#' @param h forecast horizon
#' @param model mean model ("sGARCH", "eGARCH", "gjrGARCH", ...)
#' @param armaOrder ARMA order for the conditional mean
#' @param garchOrder GARCH order
#' @param distribution.model conditional distribution
#' @param level confidence level(s)
#' @param ... Additional parameters passed to \code{rugarch::ugarchfit}
#'
#' @return object of class forecast
#'
#' @export
#'
#' @examples
#'
#' y <- fpp2::goog200
#' fit <- xgarchf(y, h = 20, model = "eGARCH")
#' plot(fit)
#'
xgarchf <- function(
    y,
    h = 10L,
    model = c("eGARCH", "sGARCH", "gjrGARCH", "apARCH", "iGARCH"),
    armaOrder = c(1, 1),
    garchOrder = c(1, 1),
    distribution.model = c("norm", "std", "ged"),
    level = c(80, 95),
    ...
) {

  if (!requireNamespace("rugarch", quietly = TRUE)) {
    stop("Package 'rugarch' is required.")
  }

  if (!requireNamespace("forecast", quietly = TRUE)) {
    stop("Package 'forecast' is required.")
  }

  model <- match.arg(model)
  distribution.model <- match.arg(distribution.model)

  x <- y

  tspx <- tsp(x)

  y <- as.numeric(y)

  freq_x <- frequency(x)

  start_preds <- tspx + 1/freq_x

  spec <- rugarch::ugarchspec(
    variance.model = list(
      model = model,
      garchOrder = garchOrder
    ),
    mean.model = list(
      armaOrder = armaOrder,
      include.mean = TRUE
    ),
    distribution.model = distribution.model
  )

  fit <- rugarch::ugarchfit(
    spec = spec,
    data = y,
    solver = "hybrid",
    ...
  )

  fc <- rugarch::ugarchforecast(
    fitORspec = fit,
    n.ahead = h
  )

  mean_fc <- as.numeric(rugarch::fitted(fc))
  sigma_fc <- as.numeric(rugarch::sigma(fc))

  zvals <- stats::qnorm(0.5 + level / 200)

  lower <- upper <- matrix(NA_real_, nrow = h, ncol = length(level))

  for (i in seq_along(level)) {
    lower[, i] <- mean_fc - zvals[i] * sigma_fc
    upper[, i] <- mean_fc + zvals[i] * sigma_fc
  }

  colnames(lower) <- paste0(level, "%")
  colnames(upper) <- paste0(level, "%")

  out <- list(
    method = paste(model, "via rugarch"),
    model = fit,
    mean = ts(mean_fc, start=start_preds,
              frequency=freq_x),
    lower = ts(lower, start=start_preds,
               frequency=freq_x),
    upper = ts(upper, start=start_preds,
               frequency=freq_x),
    level = level,
    x = x,
    residuals = as.numeric(rugarch::residuals(fit)),
    fitted = as.numeric(rugarch::fitted(fit))
  )

  class(out) <- "forecast"

  return(out)
}
