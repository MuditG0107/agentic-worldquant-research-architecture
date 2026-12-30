from datetime import datetime
from typing import Literal

from pydantic import BaseModel, ConfigDict, Field

OperatingMode = Literal["HYBRID", "STANDARD", "CONSTRAINED", "RESEARCH_ONLY"]
SubmissionTier = Literal["STANDARD", "CONSTRAINED"]


class StrictContract(BaseModel):
    model_config = ConfigDict(extra="forbid")


class RunModeState(StrictContract):
    operating_mode: OperatingMode
    recommended_arm_id: str | None = None
    active_near_miss_ids: list[int] = Field(default_factory=list)
    exhausted_features: list[str] = Field(default_factory=list)
    explore_only_bans: list[str] = Field(default_factory=list)


class PaperExtract(StrictContract):
    paper_slug: str
    source_pages: list[int]
    hypothesis_summary: str
    abstract_formula: str
    target_data_category: str
    expected_horizon: str
    test_inverse_sign: bool = True
    feasibility_status: Literal["UNTESTED", "TESTED", "PROMISING", "EXHAUSTED", "REJECTED"]


class SimulationConfig(StrictContract):
    instrument_type: Literal["EQUITY"] = "EQUITY"
    market_region: str
    asset_universe: str
    delay: int = Field(ge=0)
    decay: int = Field(ge=0)
    neutralization_mode: str
    max_position_weight: float = Field(gt=0.0, le=1.0)


class CandidateSpec(StrictContract):
    expression: str
    expression_hash: str
    hypothesis: str
    data_source: str
    transform_family: str
    strategy_archetype: str
    target_tier: SubmissionTier = "STANDARD"
    config: SimulationConfig
    parent_run_id: int | None = None
    source_paper_slug: str | None = None


class AuditDecision(StrictContract):
    expression_hash: str
    verdict: Literal["APPROVE", "REJECT"]
    failed_rules: list[str] = Field(default_factory=list)
    remediation_hint: str | None = None


class ValidationCheck(StrictContract):
    name: str
    status: Literal["PASS", "FAIL", "PENDING", "WARNING"]
    measured_value: float | None = None
    threshold: float | None = None


class BacktestEvaluation(StrictContract):
    run_id: int
    strategy_id: str | None = None
    expression_hash: str
    status: Literal["COMPLETE", "WARNING", "ERROR", "TIMEOUT"]
    sharpe_ratio: float | None = None
    composite_fitness: float | None = None
    turnover: float | None = None
    annual_return: float | None = None
    max_drawdown: float | None = None
    production_correlation: float | None = None
    self_correlation: float | None = None
    checks: list[ValidationCheck] = Field(default_factory=list)
    reward_score: float = Field(ge=0.0, le=1.0)
    outcome_bucket: Literal["SUBMITTABLE", "NEAR_MISS", "GRAVEYARD", "UNRESOLVED_TIMEOUT"]


class SubmissionReportSummary(StrictContract):
    strategy_id: str
    submitted_at: datetime
    market_region: str
    asset_universe: str
    expression: str
    config: SimulationConfig
    sharpe_ratio: float
    composite_fitness: float
    turnover: float
    annual_return: float
    max_drawdown: float
    tier_1_intuitive: str
    tier_2_accessible: str
    tier_3_engineering: str
    tier_4_quantitative_glossary: str
