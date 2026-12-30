CREATE TABLE IF NOT EXISTS experiment_runs (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    expression_hash TEXT NOT NULL UNIQUE,
    expression TEXT NOT NULL,
    config_json TEXT NOT NULL,
    market_region TEXT NOT NULL,
    asset_universe TEXT NOT NULL,
    data_source TEXT NOT NULL,
    transform_family TEXT NOT NULL,
    neutralization_mode TEXT NOT NULL,
    hypothesis TEXT NOT NULL,
    status TEXT NOT NULL,
    sharpe_ratio REAL,
    composite_fitness REAL,
    turnover REAL,
    annual_return REAL,
    max_drawdown REAL,
    return_margin REAL,
    sub_universe_passed INTEGER,
    production_correlation REAL,
    self_correlation REAL,
    validation_checks_json TEXT,
    reward_score REAL,
    outcome_bucket TEXT,
    parent_run_id INTEGER REFERENCES experiment_runs(id),
    created_at TEXT NOT NULL
);

CREATE TABLE IF NOT EXISTS exploration_arms (
    arm_id TEXT PRIMARY KEY,
    market_region TEXT NOT NULL,
    asset_universe TEXT NOT NULL,
    data_source TEXT NOT NULL,
    transform_family TEXT NOT NULL,
    neutralization_mode TEXT NOT NULL,
    pull_count INTEGER NOT NULL DEFAULT 0,
    cumulative_reward REAL NOT NULL DEFAULT 0.0,
    mean_reward REAL NOT NULL DEFAULT 0.0,
    updated_at TEXT NOT NULL
);

CREATE TABLE IF NOT EXISTS strategy_submissions (
    strategy_id TEXT PRIMARY KEY,
    expression_hash TEXT NOT NULL,
    market_region TEXT NOT NULL,
    asset_universe TEXT NOT NULL,
    data_source TEXT NOT NULL,
    submission_tier TEXT NOT NULL DEFAULT 'STANDARD',
    is_dry_run INTEGER NOT NULL DEFAULT 1,
    status TEXT NOT NULL,
    submitted_at TEXT NOT NULL
);

CREATE TABLE IF NOT EXISTS deferred_submission_queue (
    strategy_id TEXT PRIMARY KEY,
    expression_hash TEXT NOT NULL UNIQUE,
    expression TEXT NOT NULL,
    config_json TEXT NOT NULL,
    market_region TEXT NOT NULL,
    asset_universe TEXT NOT NULL,
    data_source TEXT NOT NULL,
    submission_tier TEXT NOT NULL,
    summary_text TEXT NOT NULL,
    sharpe_ratio REAL,
    composite_fitness REAL,
    turnover REAL,
    annual_return REAL,
    max_drawdown REAL,
    return_margin REAL,
    production_correlation REAL,
    self_correlation REAL,
    priority_score REAL NOT NULL DEFAULT 0.0,
    status TEXT NOT NULL DEFAULT 'QUEUED',
    last_error TEXT,
    queued_at TEXT NOT NULL,
    updated_at TEXT NOT NULL
);

CREATE INDEX IF NOT EXISTS idx_experiment_runs_scope
    ON experiment_runs(market_region, asset_universe, data_source);

CREATE INDEX IF NOT EXISTS idx_experiment_runs_status
    ON experiment_runs(status);

CREATE INDEX IF NOT EXISTS idx_experiment_runs_bucket
    ON experiment_runs(outcome_bucket);

CREATE INDEX IF NOT EXISTS idx_strategy_submissions_hash
    ON strategy_submissions(expression_hash);

CREATE INDEX IF NOT EXISTS idx_strategy_submissions_submitted_at
    ON strategy_submissions(submitted_at);

CREATE INDEX IF NOT EXISTS idx_deferred_queue_dispatch
    ON deferred_submission_queue(status, submission_tier, priority_score DESC, queued_at ASC);
