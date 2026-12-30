# Agentic Quantitative Research Architecture

> [!IMPORTANT]
> **Privacy & Intellectual Property Notice**: This repository is a sanitized public-facing architectural case study. Implementation code, agent prompts, skill instructions, credentials, live datasets, private research archives, and production trading strategies remain strictly private to protect proprietary workflows and comply with platform terms of service. All schemas and examples provided here are genericized or synthetic.

## Problem Statement

Systematic equity research loops struggle to scale when handled by either a single monolithic LLM prompt or an unguided script:

- **Context bloat & hallucination**: Reading full academic PDFs, verbose polling logs, or unbounded experiment histories degrades reasoning quality and causes models to invent unsupported datafields or operators.
- **Wasted compute & duplicate tests**: Without canonical deduplication and deterministic pre-flight validation, research cycles burn API quota on malformed or previously tested expressions.
- **Brittle exploration & overfitting**: Purely greedy iteration gets stuck in local optima, stacking unrelated data sources degrades out-of-sample generalization, and unguided search neglects promising near-miss hypotheses failing a single constraint.
- **Opaque automated outputs**: Submitting candidate signals without structured, multi-level documentation makes downstream review, auditing, and iterative learning difficult.

## System Overview

This architecture implements a **hybrid multi-agent, model-tiered, deterministic-worker pipeline** orchestrated through **Antigravity**. Responsibilities are partitioned cleanly so LLM tokens are spent strictly on high-leverage reasoning while mechanical reliability runs at zero token cost:

- **Dual Triggers & Always-On Guardrails**: Supports both an interactive single-command chat trigger and an unattended bounded CLI loop protected by circuit breakers (consecutive transport/rate-limit failure cutoff, simulation quota buffer, daily submission cap stop, and a dry-run safety lock). Always-on guardrails enforce verified live features only, mode-separated tier rules, simplicity and anti-stacking caps, composite fitness-first design, economic rationale requirements, and API/submission safety gates.
- **Main Coordinator + 4 Specialized Subagent Roles (Model-Tiered)**: The **Main Coordinator** orchestrates stages and performs fast 1-turn batch drafting. Dedicated subagents cover **Literature Distillation**, **Hypothesis Synthesis**, **Read-Only Semantic Pre-Flight Critique**, and **Conditional Post-Batch Reflection** (routed to a lightweight, fast model tier).
- **5 Zero-Token Deterministic Workers**: Handle **Upfront Queue Draining**, **Academic Preprint Fetching & Paper Triage**, **Static Pre-Flight Auditing** (sub-100ms validation plus compact diversity and seed inspection), **Concurrent Backtest Execution** (serialized dispatch lock, adaptive chunking, incremental SQLite logging, threshold-gated compliance verification, and daily-cap gated submission/overflow queuing), and **Async Diagnostics Building**.
- **Dual MCP Boundaries**: A **Quantitative Backtesting Platform MCP** exposes live catalog discovery, bandit scheduling, simulation, compliance checks, gated submission, and bounded persistence. A **Gemini Notebook (NotebookLM) MCP** serves curated documentation queries with a compact local reference fallback.
- **Compounding Storage Layer**: Combines a local **SQLite state store** (4 generic tables), **line-budgeted Markdown memory** (under 150 lines each for playbook and anti-patterns, plus a live-only 4-tier review archive and active theme brief), a structured **research store** (raw PDFs, capped snippets, signal cards, lifecycle index, rejection log), and a **24-hour local operator cache**.

## High-Level System Architecture

```mermaid
flowchart TB
    subgraph Triggers["Triggers"]
        T1["Interactive Single-Command Chat Trigger"]
        T2["Unattended Bounded CLI Loop (Circuit Breakers)"]
    end

    subgraph Guardrails["Always-On Guardrails"]
        G1["Verified Features, Mode Separation, Simplicity, Fitness-First & Safety Gates"]
    end

    subgraph Agents["Coordinator & 4 LLM Subagent Roles"]
        Coord["Main Coordinator (Orchestration & Fast 1-Turn Drafting)"]
        Synth["Signal Synthesizer"]
        Critic["Semantic Pre-Flight Critic (Read-Only)"]
        Refl["Post-Batch Reflector (Lightweight Fast Tier)"]
        Distill["Literature Distiller"]
    end

    subgraph Workers["5 Zero-Token Deterministic Workers"]
        W1["Upfront Queue Drainer"]
        W2["Preprint Fetcher & Paper Triage Worker"]
        W3["Static Pre-Flight Auditor & Diversity Inspector"]
        W4["Concurrent Backtest Executor & Compliance Gate"]
        W5["Async Diagnostics & Scorecard Builder"]
    end

    subgraph MCP["Dual MCP Boundaries"]
        M1["Quantitative Backtesting Platform MCP"]
        M2["Gemini Notebook (NotebookLM) MCP"]
    end

    subgraph Storage["Compounding Storage"]
        DB["SQLite State Store (experiment_runs, exploration_arms, strategy_submissions, deferred_submission_queue)"]
        MD["Line-Budgeted Markdown Memory (Playbook, Anti-Patterns, Theme Brief, Live Review Archive)"]
        RS["Research Store (PDFs, Capped Snippets, Signal Cards, Lifecycle Index, Rejection Log)"]
        Cache["24-Hour Local Operator Cache"]
    end

    T1 --> Coord
    T2 --> Coord
    G1 -.-> Coord
    G1 -.-> Synth
    G1 -.-> Critic
    G1 -.-> Refl
    G1 -.-> Distill

    Coord --> W1
    Coord --> W2
    Coord --> Distill
    Coord --> Synth
    Coord --> W3
    Coord --> Critic
    Coord --> W4
    Coord --> Refl
    Coord --> W5

    W2 --> RS
    Distill --> RS
    Distill -.->|"Curated docs query"| M2
    Distill -->|"Category check"| M1

    W1 <-->|"Re-verify & submit"| M1
    W1 <--> DB
    W3 --> DB
    W3 --> Cache
    W4 <-->|"Rate-paced sim & checks"| M1
    W4 --> DB
    W5 --> DB

    Coord <--> M1
    Coord -.-> M2
    Refl --> DB
    Refl -->|"Update bounded summaries"| MD
    M1 --> DB
    M1 --> Cache
    M1 --> MD
```

## End-to-End 5-Stage Pipeline

```mermaid
flowchart LR
    S1["Stage 1: Triggers, Session Readiness & Queue Auto-Drain"] --> S2["Stage 2: Zero-Token Paper Triage & Selective Distillation"]
    S2 --> S3["Stage 3: Mode-Aware Discovery, Bandit Scheduling & Drafting"]
    S3 --> S4["Stage 4: Zero-Token Pre-Flight Audit & Concurrent Batch Run"]
    S4 --> S5["Stage 5: 4-Tier Live Docs, Lightweight Reflection & Reporting"]
```

1. **Stage 1 — Triggers, Session Readiness & Queue Auto-Drain**: Verifies session readiness and open daily quotas, then immediately drains eligible priority-ranked entries from `deferred_submission_queue` into newly reopened tier slots before generating new experiments.
2. **Stage 2 — Zero-Token Paper Triage & Selective Distillation**: Optionally fetches new academic preprints, scores sections deterministically (auto-rejecting off-topic PDFs at zero token cost), slices word-capped page-tagged snippets, and conditionally invokes the Literature Distiller to emit compact abstract signal cards with inverse-sign testing notes.
3. **Stage 3 — Mode-Aware Discovery, Bandit Scheduling & Drafting**: Routes into `HYBRID`, `STANDARD`, `CONSTRAINED`, or `RESEARCH_ONLY` mode based on open daily slots; fetches compact diversity guidance, active near-miss seeds, exhausted features, and UCB1 arm recommendations; and drafts a diversified batch in one fast turn balancing simplicity and fitness-first design.
4. **Stage 4 — Zero-Token Pre-Flight Audit & Concurrent Batch Run**: Validates syntax, cached operators, verified features, canonical lookbacks, duplicates, and mode caps in under 100ms, then executes approved candidates through a transport-locked concurrent runner with adaptive chunking, incremental SQLite logging, threshold-gated compliance verification, and daily-cap gated submission or overflow queuing.
5. **Stage 5 — 4-Tier Live Docs, Lightweight Reflection & Reporting**: Generates progressive 4-tier explanations exclusively for confirmed live submissions, updates tested paper-card lifecycle statuses, conditionally triggers the lightweight Post-Batch Reflector to compress bounded Markdown memory, and prints a compact diagnostics scorecard.

## Documentation & Artifact Map

| Path | Description |
| --- | --- |
| [`docs/agent-topology.md`](docs/agent-topology.md) | Triggers, guardrails, 5-stage breakdown, LLM subagent roles vs. deterministic workers, handoff contracts, and loop/conflict controls |
| [`docs/mcp-integration.md`](docs/mcp-integration.md) | Conceptual MCP boundaries, 24h operator cache, worker offloading rationale, and selective paper filtering flow |
| [`docs/design-decisions.md`](docs/design-decisions.md) | Architecture Decision Records (ADRs) including model tiering, simplicity/fitness-first guardrails, and failure modes mitigated |
| [`schemas/state_schema.sql`](schemas/state_schema.sql) | Sanitized SQLite DDL defining state tracking, bandit statistics, submissions, and deferred queuing |
| [`schemas/handoff_contracts.py`](schemas/handoff_contracts.py) | Minimal Pydantic v2 models specifying strict stage-to-stage interfaces and `RunModeState` |
| [`examples/sample_submission_report.md`](examples/sample_submission_report.md) | Clearly labeled synthetic example of the 4-tier async submission review report and diagnostics snapshot |
