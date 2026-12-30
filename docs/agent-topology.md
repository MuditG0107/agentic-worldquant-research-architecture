# Agent & Worker Topology

The architecture separates **semantic reasoning** (Main Coordinator plus 4 specialized LLM subagent roles) from **mechanical execution** (5 deterministic zero-token pipeline workers). All handoffs obey strict Pydantic v2 contracts ([`../schemas/handoff_contracts.py`](../schemas/handoff_contracts.py)) and persist durably in local SQLite ([`../schemas/state_schema.sql`](../schemas/state_schema.sql)).

## Triggers & Always-On Guardrails

- **Interactive Single-Command Chat Trigger**: Executes Stages 1 through 5 end-to-end on demand inside the active **Antigravity** session.
- **Unattended Bounded CLI Loop**: Repeats bounded research cycles with sleep intervals and hard **circuit breakers**—halting automatically on consecutive transport or rate-limit failures, when remaining daily simulation quota approaches a safety buffer, or when daily submission caps are reached. A dry-run safety lock prevents unintended live submissions unless explicitly overridden.
- **Always-On Guardrails**: Applied unconditionally to the Coordinator and every subagent role:
  - Verified live datafields and dimensionality compatibility only.
  - Mode-separated complexity rules distinguishing constrained-tier signals from standard-tier signals.
  - Simplicity and anti-stacking discipline favoring single-source signals and capping multi-source blends for out-of-sample durability.
  - Composite fitness-first signal design with turnover-smoothing transforms restricted strictly to high-turnover signals.
  - Concise economic hypothesis required per candidate; arbitrary noise injection prohibited.
  - Strict API pacing, daily tier caps, full compliance verification, and canonical deduplication prior to submission.

## Stage & Component Matrix

| Stage | Logical Stage | LLM Subagent Roles | Deterministic Zero-Token Workers | Primary Contract / State |
| --- | --- | --- | --- | --- |
| 1 | Triggers, Session Readiness & Queue Auto-Drain | Main Coordinator (readiness routing) | Upfront Queue Drainer | `deferred_submission_queue`, `strategy_submissions` |
| 2 | Zero-Token Paper Triage & Selective Distillation | Literature Distiller (conditional) | Preprint Fetcher & Paper Triage Worker | `PaperExtract` |
| 3 | Mode-Aware Discovery, Bandit Scheduling & Drafting | Main Coordinator (1-turn draft) / Signal Synthesizer | Diversity & Near-Miss Inspector (inside Auditor) | `RunModeState`, `CandidateSpec` |
| 4 | Zero-Token Pre-Flight Audit & Concurrent Batch Run | Semantic Pre-Flight Critic (edge cases, read-only) | Static Pre-Flight Auditor & Concurrent Backtest Executor | `AuditDecision`, `BacktestEvaluation` |
| 5 | 4-Tier Live Docs, Lightweight Reflection & Reporting | Post-Batch Reflector (lightweight fast tier, conditional) | Async Diagnostics & Scorecard Builder | `SubmissionReportSummary`, bounded Markdown memory |

---

## Stage 1 — Triggers, Session Readiness & Queue Auto-Drain

- **Purpose**: Confirm runtime health and immediately convert previously queued qualifying strategies into live submissions whenever daily tier slots reopen.
- **Roles**:
  - *Main Coordinator*: Checks session readiness, remaining simulation capacity, and open per-tier submission quotas.
  - *Deterministic Upfront Queue Drainer*: Reads `deferred_submission_queue` in priority order, re-verifies each queued strategy live against current platform compliance checks, and submits eligible entries into open daily slots.
- **Inputs / Outputs**:
  - Input: Trigger context + `deferred_submission_queue` rows.
  - Output: Updated queue/submission records in `strategy_submissions` plus identifiers of newly drained live submissions handed off to Stage 5 for 4-tier documentation.
- **Loop & Conflict Controls**:
  - Queued strategies are never finalized or tagged on the remote platform until their daily tier slot actually opens.
  - Draining executes upfront before generating fresh candidates so newly reopened capacity is utilized first.

## Stage 2 — Zero-Token Paper Triage & Selective Distillation

- **Purpose**: Convert raw academic or quantitative research PDFs into compact, platform-feasible hypothesis cards without loading full PDFs into LLM context.
- **Roles**:
  - *Deterministic Preprint Fetcher & Paper Triage Worker*: Optionally pulls recent quantitative equity preprints, extracts structured sections with page tags, scores cross-sectional equity relevance (penalizing macro-only, fixed-income, or purely theoretical proofs), auto-rejects off-topic PDFs, and writes word-capped snippets.
  - *LLM Role — Literature Distiller*: Invoked only when pending snippets exist. Reads exclusively the capped snippet, verifies feasibility via the Gemini Notebook MCP (or compact local reference) plus live data-category discovery, and writes either a compact signal card (under 40 lines) or a rejection log entry.
- **Inputs / Outputs**:
  - Input: Raw PDFs + curated documentation boundary.
  - Output: `PaperExtract` records containing abstract semantic placeholders (never concrete live field IDs), exact source page citations, target data category, expected horizon, and a sign-flip testing flag (`+1` and `-1`).
- **Loop & Conflict Controls**:
  - Skipped immediately when no pending snippets exist.
  - Lifecycle statuses transition strictly (`PENDING_DISTILL` to `UNTESTED`, then `TESTED`, `PROMISING`, `EXHAUSTED`, or `REJECTED`).

## Stage 3 — Mode-Aware Discovery, Bandit Scheduling & Drafting

- **Purpose**: Select the active operating mode and draft a diversified, simplicity-disciplined candidate batch grounded in live catalog metadata and empirical feedback.
- **Roles**:
  - *Deterministic Diversity & Near-Miss Inspector*: Emits a compact `RunModeState` summary listing active near-miss parent IDs, exhausted features flagged for automatic rotation, and exploration-only saturation bans.
  - *Main Coordinator / Signal Synthesizer*: Requests a UCB1 bandit arm recommendation, executes live catalog/feature discovery sorted by coverage, pulls optional untested `PaperExtract` cards, and drafts a compact batch in one fast turn.
- **Operating-Mode Routing (`RunModeState.operating_mode`)**:
  - `HYBRID`: Both standard and constrained submission slots open; splits batch across standard and constrained theme targets.
  - `STANDARD`: Constrained slot filled; ignores constrained theme limits and explores the full live dataset catalog.
  - `CONSTRAINED`: Standard slots filled; enforces single-source, low-complexity caps on active theme datasets.
  - `RESEARCH_ONLY`: All daily submission slots filled; continues simulating, learning, and queuing qualifying overflow.
- **Loop & Conflict Controls**:
  - **50/50 Exploration Split**: Half of each batch hill-climbs active near-miss seeds (changing one motivated lever tied to the failing check), while half explores fresh data sources across multiple distinct archetypes.
  - **Non-blocking Diversity Policy**: Saturation bans apply only to the fresh-exploration half so promising near-miss lineages are never interrupted.
  - **Automatic Feature Rotation**: Repeatedly weak features are rotated out of fresh exploration.
  - **Simplicity & Fitness-First Balance**: Prioritizes single-source signals, caps multi-source blends to reduce overfitting, applies conviction/tail transforms broadly, and gates turnover-smoothing operators strictly to high-turnover signals.

## Stage 4 — Zero-Token Pre-Flight Audit & Concurrent Batch Run

- **Purpose**: Reject defective or duplicated candidates in milliseconds and run approved backtests reliably without polluting LLM context with polling noise.
- **Roles**:
  - *Deterministic Static Pre-Flight Auditor*: Validates balanced syntax, operators (via a 24-hour local operator cache), verified feature IDs and dimensionality wrapping (e.g., aggregating vector fields before matrix operators), canonical lookback windows, canonical SHA-256 deduplication against SQLite, mode-aware caps, archetype concentration limits, and exhausted-feature rotation in under 100ms.
  - *LLM Role — Semantic Pre-Flight Critic (Read-Only)*: Reserved for complex semantic edge cases (economic plausibility and subtle anti-pattern review); routine loops use the deterministic auditor alone.
  - *Deterministic Concurrent Backtest Executor & Compliance Gate*: Serializes simulation dispatch through a transport-level lock, polls chunks concurrently with silenced transport logs, persists every completed chunk immediately to `experiment_runs`, triggers full correlation/compliance verification **only** on candidates clearing baseline thresholds, updates `exploration_arms`, and executes gated submission with automatic overflow deferral into `deferred_submission_queue`.
- **Inputs / Outputs**:
  - Input: `CandidateSpec` batch + 24-hour operator cache + verified feature snapshot.
  - Output: `AuditDecision` verdicts, `BacktestEvaluation` rows, updated `exploration_arms`, live `strategy_submissions`, or queued overflow items.
- **Loop & Conflict Controls**:
  - **Bounded Repair Cap**: Rejected candidates receive at most one fast repair pass back to Stage 3 before dropping.
  - **Adaptive Chunk Sizing**: Uses single-item chunks for mixed or global batches to prevent container out-of-memory failures, reserving multi-item chunks for homogeneous single-source batches.
  - **Timeout Isolation**: Polling timeouts record as `UNRESOLVED_TIMEOUT` and never update or penalize `exploration_arms`.
  - **Strict Read-Only Critic**: Auditing roles have zero access to simulation or submission actions.

## Stage 5 — 4-Tier Live Documentation, Lightweight Reflection & Reporting

- **Purpose**: Archive human-readable explanations for live submissions, compress empirical lessons into bounded memory, and emit a concise operational scorecard.
- **Roles**:
  - *Main Coordinator*: Calls persistence tools strictly for newly confirmed live submissions (from Stage 1 queue drain or Stage 4 batch run) to generate `SubmissionReportSummary` entries spanning four progressive explanation tiers (everyday analogy, cause-and-effect intuition, engineering view, and quantitative rationale with glossary).
  - *LLM Role — Post-Batch Reflector (Lightweight Fast Tier)*: Triggered **conditionally**—only on live submissions, notable breakthroughs, or periodic simulation milestones. Classifies outcomes (`SUBMITTABLE`, `NEAR_MISS`, `GRAVEYARD`, `UNRESOLVED_TIMEOUT`), audits `exploration_arms` accounting integrity, and compresses playbook and anti-pattern Markdown files under strict line budgets (under 150 lines each).
  - *Deterministic Async Diagnostics & Scorecard Builder*: Prints a compact scorecard (Sharpe, composite fitness, return, turnover, efficiency ratio, sub-universe stability, concentration, check/submit status, top bandit arms, and daily win-rate trends) straight from SQLite at zero token cost.
- **Loop & Conflict Controls**:
  - **Live-Only Reporting**: Detailed 4-tier docs are never generated for dry-runs, queued items, failed runs, or rejected candidates.
  - **Cost-Controlled Reflection**: Routine low-signal batches bypass LLM reflection completely; when invoked, reflection runs on a lightweight fast model tier.
  - **Hard Memory Caps**: Playbook and anti-pattern documents prune or merge stale observations to stay within strict line limits.
