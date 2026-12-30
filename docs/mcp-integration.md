# MCP Integration & Selective Paper Filtering

The orchestration layer isolates external knowledge and execution surfaces behind two **Model Context Protocol (MCP)** boundaries while offloading long-running batch execution and static validation to local deterministic zero-token workers. No endpoints, credentials, session mechanics, or raw server configurations appear in this document.

## Dual MCP Boundary Overview

| Boundary | Primary Role | Access Profile | Caching & Fallback Strategy |
| --- | --- | --- | --- |
| **Quantitative Backtesting Platform MCP** | Session/mode readiness, live catalog and operator discovery, deduplication, bandit scheduling, simulation, compliance checking, gated submission, queue draining, and memory/report persistence | Mixed (strictly separated read-only vs. side-effecting capability groups) | 24-hour local operator cache; serialized dispatch lock; adaptive rate-limit backoff; bounded polling with timeout isolation |
| **Gemini Notebook (NotebookLM) MCP** | Grounded queries against a single curated documentation notebook covering platform rules, universe behavior, and modeling constraints | Read-only, sequential, bounded queries | Compact local reference digest; live platform catalog remains authoritative for exact identifiers |

---

## Quantitative Backtesting Platform MCP

Exposed capabilities are grouped into six logical boundaries:

1. **Session & Mode Readiness (Read-Only)**: Reports runtime health, remaining daily simulation and submission capacity, and the recommended operating mode (`HYBRID`, `STANDARD`, `CONSTRAINED`, or `RESEARCH_ONLY`).
2. **Catalog, Coverage & Cached Operator Discovery (Read-Only)**: Retrieves datasets ranked by coverage, verified feature identifiers with dimensionality metadata, and valid operator signatures backed by a **24-hour local operator cache**.
3. **Deduplication & UCB1 Bandit Scheduling (Read-Only)**: Checks canonical SHA-256 expression/config hashes against SQLite history, surfaces top UCB1 exploration arms, and returns bounded learning summaries.
4. **Rate-Paced Simulation & Threshold-Gated Compliance Verification (Side-Effecting)**: Serializes simulation submission through a transport-level dispatch lock, applies adaptive backoff on rate-limit responses, enforces bounded polling, logs results incrementally to `experiment_runs`, updates `exploration_arms` only on resolved runs, and restricts full correlation/compliance verification to candidates passing baseline thresholds.
5. **Mode-Aware Gated Submission & Deferred Queue Lifecycle (Side-Effecting)**: Enforces per-tier daily caps and zero-duplicate checks prior to submission, queues qualifying overflow into `deferred_submission_queue` with priority ranking, exposes queue inspection, and supports upfront draining when slots reopen.
6. **Budgeted Memory & Live-Only Report Persistence (Side-Effecting)**: Writes compressed Markdown playbook/anti-pattern updates under hard line limits and appends structured 4-tier review entries exclusively for confirmed live submissions.

### Why Long-Running Execution Runs in Local Workers

Routine pre-flight validation and multi-candidate batch simulation run in **local deterministic zero-token workers** rather than long-lived MCP tool calls:

- **Timeout Avoidance**: Long-running simulations and multi-chunk polls exceed typical interactive MCP tool-call timeouts; local workers execute asynchronously and persist each completed chunk immediately to SQLite.
- **Zero Context Noise**: Silencing verbose transport and polling logs inside the worker keeps LLM context clean and reserves tokens solely for hypothesis synthesis and conditional reflection.
- **Transport Safety**: A shared dispatch lock ensures concurrent polling threads never violate outbound submission pacing.
- **Least-Privilege Separation**: Read-only auditing and synthesis roles cannot trigger simulations or submissions directly.

---

## Gemini Notebook (NotebookLM) MCP

Curated reference documentation is hosted in a single scoped Gemini Notebook accessed over MCP rather than pasted into agent prompts:

- **Single-Scope Querying**: Requests target only the curated reference notebook to prevent cross-topic retrieval drift.
- **Sequential & Bounded Execution**: Queries run sequentially with explicit timeouts to respect rate limits and avoid concurrent resource exhaustion.
- **Distilled Local Fallback**: A concise local reference digest supplies core syntax and rule invariants when the remote notebook is offline or unnecessary. Live platform catalog discovery remains authoritative for exact field identifiers and operator signatures.

---

## Selective Research-Paper Filtering Flow

Academic PDFs often span 30–60 pages filled with proofs, appendices, or macro-economic analysis unsuitable for cross-sectional equity expressions. The ingestion pipeline filters literature deterministically and grounds feasibility checks against curated documentation before allocating LLM tokens:

```mermaid
flowchart LR
    Fetch["Optional Preprint Fetcher"] --> RawPDF["Raw Research PDF"]
    RawPDF --> Extract["Deterministic Section Extractor"]
    Extract --> Score["Keyword Relevance Scorer"]
    Score -->|"Below threshold"| RejectLog["Structured Rejection Log"]
    Score -->|"Above threshold"| Snippet["Word-Capped, Page-Tagged Snippet"]
    Snippet --> Distiller["Literature Distiller"]
    Notebook["Gemini Notebook MCP (Curated Docs)"] -.->|"Feasibility check"| Distiller
    Catalog["Platform MCP (Live Category Check)"] -.->|"Data availability"| Distiller
    Distiller -->|"Infeasible"| RejectLog
    Distiller -->|"Feasible"| Card["Abstract Signal Card (<40 lines, +1/-1 note)"]
    Card --> Index["Lifecycle Index (PENDING_DISTILL -> UNTESTED -> TESTED/PROMISING/EXHAUSTED)"]
```

### Filtering Steps

1. **Optional Preprint Fetch**: Periodically pulls recent quantitative equity research PDFs into the local raw archive.
2. **Structural Extraction & Relevance Triage**: Strips bibliographies and long appendices, tags surviving sections with page numbers, and scores cross-sectional equity relevance against out-of-scope negative terms. Off-topic papers auto-log to the rejection archive at zero LLM token cost.
3. **Word-Capped Snippets**: Retaining only the abstract and top-scoring sections within a hard word budget prevents context bloat during distillation.
4. **Documentation-Grounded Feasibility Check**: The Literature Distiller checks conceptual platform feasibility through the Gemini Notebook MCP (with local fallback) and live data-category discovery.
5. **Abstract Signal Card & Lifecycle Tracking**: Feasible papers yield concise cards using semantic placeholders (never guessed live field IDs), exact source page citations, suggested neutralization, and a `+1 / -1` sign-flip note. A JSON index tracks each card through `PENDING_DISTILL`, `UNTESTED`, `TESTED`, `PROMISING`, `EXHAUSTED`, and `REJECTED` states.
