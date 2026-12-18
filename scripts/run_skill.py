#!/usr/bin/env python3
"""Python runner and input validator for aut-n8n-make-zapier-orchestration."""

import argparse
import json
import sys
from pathlib import Path
from typing import Any, Dict, List

SKILL_SPEC: Dict[str, Any] = json.loads(r"""{
  "id": "229",
  "slug": "aut-n8n-make-zapier-orchestration",
  "title": "Fault-Tolerant No-Code Workflows in n8n, Make, and Zapier",
  "description": "Architects production-ready no-code and low-code automations in n8n, Make, and Zapier with webhook verification, idempotency keys, exponential backoff retries, and dead-letter alerting.",
  "category": "Workflow Automation & Scripting",
  "language": "en",
  "nd30Compliant": false,
  "inputsRequired": [
    {
      "field": "Target Platform",
      "detail": "n8n (self-hosted or cloud), Make (Integromat), or Zapier, including available plan tier and execution limits."
    },
    {
      "field": "Trigger & Source Systems",
      "detail": "Webhook payload schema, polling interval, or schedule trigger, plus authentication/HMAC signature header details."
    },
    {
      "field": "Destination Actions & Rate Limits",
      "detail": "Target APIs/apps, API quota limits (requests/second), and required field mappings."
    },
    {
      "field": "Failure & Alerting Channel",
      "detail": "Slack, Discord, email, or Notion/Sheet dead-letter log where failed executions must be recorded."
    }
  ],
  "workflowSteps": [
    {
      "stepTitle": "Verify Webhook Authenticity and Schema",
      "actions": [
        "Validate incoming webhook HMAC signatures or bearer tokens in the trigger or first Code/Filter node, returning `401` on mismatch.",
        "Normalize and validate required payload fields early; route malformed payloads to a quarantine log instead of crashing downstream."
      ]
    },
    {
      "stepTitle": "Enforce Idempotency Deduplication",
      "actions": [
        "Extract a unique `event_id` or composite key (`source + record_id + timestamp`) and check a fast store (Redis, n8n Static Data, Data Store, or Airtable/Sheet).",
        "Short-circuit duplicate deliveries with a clean `200 OK` no-op log entry."
      ]
    },
    {
      "stepTitle": "Pace Batches and Configure Retries",
      "actions": [
        "Split large arrays with `Split In Batches` (n8n), `Iterator/Aggregator` (Make), or Looping (Zapier) with explicit sleep/throttle delays.",
        "Enable node-level retries on `429` and `5xx` responses (e.g., 3-5 attempts with exponential backoff and `Retry-After` respect)."
      ]
    },
    {
      "stepTitle": "Wire Error Handler and Dead-Letter Queue",
      "actions": [
        "Attach an n8n `Error Trigger` workflow, Make `Break`/`Resume` error directives, or Zapier Manager error alert.",
        "Persist the failed execution ID, node name, sanitized payload, and error message to a Dead-Letter table or Slack channel for replay."
      ]
    },
    {
      "stepTitle": "Test with Replay Payloads and Document",
      "actions": [
        "Replay sample valid, duplicate, malformed, and rate-limited (`429`) payloads in staging mode.",
        "Export workflow JSON/blueprint and document credential names, trigger URLs, and manual replay steps."
      ]
    }
  ],
  "rules": [
    "Timeout budget: most webhook senders time out in 3-10 seconds; acknowledge receipt early before running multi-step enrichments.",
    "Backoff formula: `wait_seconds = min(max_wait, base * (2 ** attempt) + jitter)`.",
    "Pagination guard: set a hard `max_iterations` cap on any polling or cursor loop to prevent runaway task/operation consumption.",
    "PII hygiene: redact tokens and sensitive fields before posting error payloads to Slack or email."
  ],
  "pitfalls": [
    "Leaving `Continue On Fail` enabled without checking the error branch, causing downstream nodes to run with `undefined` data.",
    "Processing 500 items in parallel without batching, triggering instant `429 Too Many Requests` bans from third-party APIs.",
    "Storing mutable state in n8n workflow static data when running in queue/multi-worker mode instead of an external DB or Redis."
  ],
  "checklist": [
    "Exported workflow blueprint/JSON with clear node naming and grouped sections.",
    "Signature validation + idempotency check preventing duplicate side effects.",
    "Configured retry/backoff settings and rate-limit batch throttling.",
    "Tested Error Workflow / Dead-Letter Queue alert with replay instructions."
  ]
}""")


def build_template() -> Dict[str, str]:
    """Create starter JSON keyed by every required field."""
    return {item["field"]: "" for item in SKILL_SPEC["inputsRequired"]}


def validate_payload(payload: Dict[str, Any]) -> Dict[str, Any]:
    """Validate input JSON against required fields."""
    missing: List[str] = []
    present: List[str] = []
    for item in SKILL_SPEC["inputsRequired"]:
        field = item["field"]
        val = payload.get(field)
        if val is None or (isinstance(val, str) and not val.strip()):
            missing.append(field)
        else:
            present.append(field)
    total = len(SKILL_SPEC["inputsRequired"])
    score = round((len(present) / total) * 100, 1) if total else 100.0
    return {
        "skill": SKILL_SPEC["slug"],
        "ready": len(missing) == 0,
        "readinessPercent": score,
        "presentFields": present,
        "missingFields": missing,
    }


def render_runbook(payload: Dict[str, Any]) -> str:
    """Render structured Markdown runbook from supplied inputs."""
    lines = [
        f"# Runbook: [{SKILL_SPEC['id']}] {SKILL_SPEC['title']}",
        f"- Category: {SKILL_SPEC['category']}",
        "",
        "## Provided Inputs",
    ]
    for item in SKILL_SPEC["inputsRequired"]:
        field = item["field"]
        lines.append(f"- **{field}**: {payload.get(field, '<missing>')}")
    lines.append("")
    lines.append("## Workflow Steps")
    for idx, step in enumerate(SKILL_SPEC["workflowSteps"], start=1):
        lines.append(f"{idx}. **{step['stepTitle']}**")
        for act in step["actions"]:
            lines.append(f"   - {act}")
    lines.append("")
    lines.append("## Checklist")
    for chk in SKILL_SPEC["checklist"]:
        lines.append(f"- [ ] {chk}")
    return "\n".join(lines)


def main() -> int:
    parser = argparse.ArgumentParser(description=f"Runner for {SKILL_SPEC['slug']}")
    parser.add_argument("--info", action="store_true")
    parser.add_argument("--checklist", action="store_true")
    parser.add_argument("--template", metavar="FILE")
    parser.add_argument("--validate", metavar="FILE")
    parser.add_argument("--runbook", metavar="FILE")
    args = parser.parse_args()

    if args.template:
        out_path = Path(args.template)
        out_path.write_text(json.dumps(build_template(), indent=2, ensure_ascii=False) + "\n", encoding="utf-8")
        print(f"Wrote starter input template to {out_path}")
        return 0
    if args.validate:
        data = json.loads(Path(args.validate).read_text(encoding="utf-8"))
        report = validate_payload(data)
        print(json.dumps(report, indent=2, ensure_ascii=False))
        return 0 if report["ready"] else 2
    if args.runbook:
        data = json.loads(Path(args.runbook).read_text(encoding="utf-8"))
        print(render_runbook(data))
        return 0
    if args.checklist:
        for idx, chk in enumerate(SKILL_SPEC["checklist"], start=1):
            print(f"{idx}. [ ] {chk}")
        return 0

    print(json.dumps({
        "id": SKILL_SPEC["id"],
        "slug": SKILL_SPEC["slug"],
        "title": SKILL_SPEC["title"],
        "category": SKILL_SPEC["category"],
        "requiredInputCount": len(SKILL_SPEC["inputsRequired"]),
        "workflowStepCount": len(SKILL_SPEC["workflowSteps"]),
    }, indent=2, ensure_ascii=False))
    return 0


if __name__ == "__main__":
    sys.exit(main())
