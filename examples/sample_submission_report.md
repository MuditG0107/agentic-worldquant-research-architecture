# Sample Async Submission Review Report (Synthetic Example)

> [!NOTE]
> **Synthetic Demonstration Only**: This document is a 100% synthetic example mirroring the structure of the asynchronous post-submission review report. The expression (`-(close / sma(close, 20) - 1)`), metrics, identifiers, and diagnostics table below are illustrative textbook placeholders and do **not** represent any real strategy, dataset, or live result from the private workspace.

---

## Strategy `SYNTH-EX-001` (SYNTHETIC ILLUSTRATIVE SUBMISSION)

- **Submitted At**: `2025-01-15T14:30:00Z`
- **Market Region / Universe / Delay**: `SYNTH_REGION / SYNTH_EQUITY_UNIVERSE / Delay 1`
- **Operating Mode / Data Category / Tier**: `STANDARD / price_volume (synthetic) / STANDARD`
- **Illustrative Backtest Metrics**: `Sharpe 1.42 | Fitness 0.91 | Return 8.2% | Turnover 18.4% | Efficiency 0.67 | Drawdown 6.9%`

### Signal Expression

```text
-(close / sma(close, 20) - 1)
```

*(Toy textbook mean-reversion variant: negating the 20-day price deviation from its simple moving average to go long recent pullbacks and short recent spikes.)*

### Backtest Configuration

```json
{
  "instrument_type": "EQUITY",
  "market_region": "SYNTH_REGION",
  "asset_universe": "SYNTH_EQUITY_UNIVERSE",
  "delay": 1,
  "decay": 4,
  "neutralization_mode": "SECTOR",
  "max_position_weight": 0.05
}
```

### Submitted Strategy Rationale

Equities that diverge sharply above or below their 20-day moving average frequently experience short-horizon mean reversion as temporary liquidity imbalances unwind. Negating the normalized distance from the 20-day simple moving average creates a sector-neutral relative value signal favoring recently oversold stocks over recently overextended peers.

---

## Multi-Tier Explanations

### 1. Everyday Analogy (Beginner-Friendly)

Imagine a group of runners who normally jog at the same steady pace. If one runner suddenly sprints far ahead of their usual speed, they are likely to slow down soon to catch their breath—while a runner who fell slightly behind is likely to speed up to rejoin the pack. This strategy gently favors the stocks that dipped below their recent average and trims exposure to the ones that jumped ahead too fast.

### 2. Cause-and-Effect Intuition (General Audience)

For every stock, the system compares today's closing price with its average closing price over the past 20 trading days. When a stock falls below its recent average, it receives a higher score; when it surges above, it receives a lower score. Comparing peers within the same sector and capping individual stock weights keeps the portfolio balanced rather than concentrated in a single industry or company.

### 3. Algorithmic & Engineering View (CS / Software)

1. Compute the rolling 20-day simple moving average `sma(close, 20)` over a lagged daily equity price matrix (`delay = 1` to eliminate look-ahead bias).
2. Normalize price deviation into a dimensionless ratio: `raw = -(close / sma(close, 20) - 1)`.
3. Apply linear temporal decay smoothing (`decay = 4`) to dampen day-to-day churn and keep turnover controlled.
4. Cross-sectionally demean weights within each `SECTOR` bucket so net sector exposure sums to zero.
5. Clip individual portfolio weights at `max_position_weight = 0.05` (5%) to bound idiosyncratic concentration risk.

### 4. Quantitative Finance Rationale & Glossary

The signal captures a classic short-term cross-sectional mean-reversion effect driven by transient order-flow shocks and liquidity-provision compensation. Expressing the deviation as a dimensionless ratio ensures scale invariance across high- and low-priced equities. Sector neutralization removes broad industry drift, leaving intra-sector reversal exposure tempered by linear decay smoothing.

- **Simple Moving Average (`sma(close, 20)`)**: Unweighted arithmetic mean of closing prices over the trailing 20 trading sessions, acting as a local equilibrium reference.
- **Delay (`delay = 1`)**: Execution lag ensuring signals formed after market close are traded no earlier than the next eligible session, preventing look-ahead bias.
- **Decay Smoothing (`decay = 4`)**: Linearly weighted rolling average applied to target signal weights to reduce unnecessary rebalancing and transaction costs.
- **Sector Neutralization**: Cross-sectional demeaning within each sector group so long and short exposures offset at the sector level.
- **Turnover**: Average daily fraction of the portfolio traded; lower turnover reduces execution drag and slippage sensitivity.
- **Efficiency Ratio**: Synthetic composite indicator comparing annualized return against portfolio turnover to highlight return-vs-churn bottlenecks.
- **Sharpe Ratio**: Annualized excess return divided by annualized return volatility, measuring risk-adjusted performance.
- **Composite Fitness**: Risk-adjusted quality metric balancing Sharpe ratio, returns, and turnover efficiency.
- **Max Drawdown**: Largest peak-to-trough percentage decline observed over the backtest horizon.

---

## Async Validation & Queue Diagnostics Snapshot

| Check Name | Status | Measured Value | Threshold |
| --- | --- | --- | --- |
| `RISK_ADJUSTED_RETURN` | `PASS` | `1.42` | `>= 1.20 (synthetic)` |
| `TURNOVER_RANGE` | `PASS` | `18.4%` | `1% - 50% (synthetic)` |
| `POSITION_CONCENTRATION` | `PASS` | `4.8%` | `<= 5.0% (synthetic)` |
| `SUB_UNIVERSE_STABILITY` | `PASS` | `1.15` | `>= 0.80 (synthetic)` |
| `SELF_CORRELATION` | `PASS` | `0.21` | `<= 0.70 (synthetic)` |
| `PRODUCTION_CORRELATION` | `PASS` | `0.34` | `<= 0.70 (synthetic)` |

- **Submission & Queue Drain State (Synthetic)**: `SUBMITTED (live_flag=true)` — `1 / 3` standard slots used today, `0` pending items in `deferred_submission_queue`.
- **Lineage & Target Tier**: Root fresh-exploration candidate (`target_tier = STANDARD`, `parent_run_id = null`, `source_paper_slug = null`).
