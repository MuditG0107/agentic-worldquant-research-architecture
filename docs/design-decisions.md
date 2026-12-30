# Architecture Design Decisions (ADRs)

This document captures the core engineering trade-offs behind the hybrid quantitative research architecture.

## ADR-001: Hybrid Multi-Agent Decomposition, Model Tiering & Zero-Token Deterministic Workers

- **Context**: A monolithic prompt managing literature triage, drafting, syntax validation, simulation polling, and reflection suffers from severe context dilution, tool-call timeouts, high token cost, and inconsistent safety enforcement.
- **Decision**: Combine a **Main Coordinator** (fast 1-turn drafting and routing) with four narrow LLM subagent roles, route conditional post-batch reflection to a **lightweight, fast model tier**, and offload all mechanical or long-running tasks (queue draining, paper triage, static auditing, concurrent backtest polling, diagnostics reporting) to **zero-token deterministic workers** with silenced transport logs.
- **Trade-Offs**:
  - *Pros*: Sharp reduction in token spend, sub-100ms deterministic pre-flight enforcement, avoidance of orchestration MCP timeouts during long backtests, and cleaner failure isolation.
  - *Cons*: More explicit orchestration wiring and typed contract maintenance ([`../schemas/handoff_contracts.py`](../schemas/handoff_contracts.py)).

## ADR-002: Curated Documentation-Grounded Selective Paper Filtering & 24-Hour Operator Caching

- **Context**: Feeding full research PDFs into generation prompts wastes context on proofs and off-topic sections while encouraging hallucinated datafields. Repeatedly querying static operator catalogs wastes latency and API budget.
- **Decision**: Apply zero-token section extraction and weighted keyword triage before conditional LLM distillation grounded in a scoped Gemini Notebook MCP (with local fallback) and live data-category verification. Cache the operator registry locally for 24 hours so static pre-flight validation runs offline in milliseconds.
- **Trade-Offs**:
  - *Pros*: High signal-to-noise hypothesis cards with traceable page citations, zero LLM spend on off-topic papers, and fast deterministic syntax checks.
  - *Cons*: Conservative keyword filters can occasionally skip subtle papers using non-standard terminology, and newly introduced platform operators wait up to 24 hours unless the cache refreshes.

## ADR-003: Local SQLite State Store for Deduplication, Bandit Feedback, Mode Routing & Upfront Queue Draining

- **Context**: Iterative research requires transactional persistence for deduplication, UCB1 bandit reward updates, dynamic mode selection, daily submission caps, and deferred queue management without operating external database servers.
- **Decision**: Centralize state in a single local SQLite database ([`../schemas/state_schema.sql`](../schemas/state_schema.sql)) enforcing unique canonical `expression_hash` constraints, an `exploration_arms` UCB1 table, a `strategy_submissions` ledger, and a priority-ordered `deferred_submission_queue` drained automatically at the start of every run before fresh synthesis begins.
- **Trade-Offs**:
  - *Pros*: Zero deployment overhead, strong ACID guarantees for quota caps and deduplication, portable backups, and zero-token SQL diagnostics.
  - *Cons*: Designed for single-node research workflows; distributed multi-host clusters would eventually require a client-server datastore.

## ADR-004: Simplicity, Anti-Stacking & Composite Fitness-First Guardrails

- **Context**: Over-parameterized multi-dataset expressions often inflate in-sample metrics while collapsing out-of-sample, and aggressive turnover smoothing can erase sparse event or fundamental signals.
- **Decision**: Enforce mode-separated discipline and simplicity tiers: prioritize clean single-source signals, cap multi-source blends to preserve out-of-sample generalization, restrict lookback windows to canonical horizons, apply conviction/tail transforms broadly to improve composite fitness efficiency, and gate turnover-smoothing operators strictly to high-turnover signals.
- **Trade-Offs**:
  - *Pros*: Higher interpretability, stronger out-of-sample resilience, and cleaner attribution during near-miss iteration.
  - *Cons*: Deliberately excludes deeply stacked hybrid signals that might occasionally score higher in-sample.

## ADR-005: Async Multi-Tier Reporting & Circuit-Breaker Unattended Execution

- **Context**: Unattended loops risk runaway quota burn during API outages, while generating verbose narrative reports for every rejected experiment wastes budget without aiding review.
- **Decision**: Gate unattended CLI execution behind circuit breakers (consecutive transport/rate-limit failure cutoff, simulation quota buffer, daily submission cap stop, and a dry-run safety lock). Generate progressive 4-tier self-review reports asynchronously and exclusively for confirmed live submissions, while computing operational scorecards straight from SQLite.
- **Trade-Offs**:
  - *Pros*: Safe overnight bounded operation paired with an auditable, multi-audience archive of live strategies at minimal token cost.
  - *Cons*: Non-submitted experiments rely on compact structured logs and anti-pattern bullets rather than full narrative write-ups.

---

## Key Failure Modes Mitigated

| Failure Mode | Mitigation Mechanism |
| --- | --- |
| **Hallucinated datafields or operators** | Live catalog discovery paired with sub-100ms static validation against a 24-hour operator cache and verified feature dimensionality rules |
| **Duplicate backtests wasting API quota** | Canonical whitespace-normalized expression + sorted config JSON hashed into a `UNIQUE` SQLite constraint across `experiment_runs` and `strategy_submissions` |
| **MCP tool timeout & verbose polling bloat** | Long-running batch simulation offloaded to a background deterministic concurrent worker with silenced transport logs and incremental chunk persistence |
| **Mixed-universe container OOM failures** | Adaptive chunk sizing using single-item chunks for mixed or global batches and multi-item chunks only for homogeneous single-source batches |
| **Unattended runaway loops on API outages** | Circuit breakers halting after consecutive transport/rate-limit errors, simulation quota buffer breaches, or daily submission caps, plus a dry-run safety lock |
| **Context bloat over long runs** | Word-capped paper snippets, `<40`-line signal cards, conditional lightweight-tier reflection, and strict line budgets (`<150` lines) on playbook/anti-pattern files |
| **Transient timeouts corrupting bandit stats** | Polling timeouts logged as `UNRESOLVED_TIMEOUT` and excluded from `exploration_arms` pull counts and mean rewards |
| **Diversity bans stalling winning hypotheses** | 50/50 split between near-miss hill-climbing and fresh exploration; saturation bans apply strictly to the fresh-exploration half |
| **Overfitting via stacking or over-smoothing** | Single-source priority, capped multi-source blends, canonical lookbacks, and turnover-gated smoothing transforms reserved for high-turnover signals |
| **Exceeding daily submission quotas** | Hard per-tier daily caps enforced before submission; qualifying overflow persists in `deferred_submission_queue` and drains upfront when slots reopen |
| **Infinite critique-repair loops** | Single bounded repair pass on pre-flight rejection before dropping non-compliant candidates |
