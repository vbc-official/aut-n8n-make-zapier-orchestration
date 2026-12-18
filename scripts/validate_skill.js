#!/usr/bin/env node
"use strict";

const fs = require("fs");
const path = require("path");

const SKILL_SPEC = {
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
};

function buildTemplate() {
  const tpl = {};
  for (const item of SKILL_SPEC.inputsRequired) {
    tpl[item.field] = "";
  }
  return tpl;
}

function validateInput(payload) {
  const present = [];
  const missing = [];
  for (const item of SKILL_SPEC.inputsRequired) {
    const val = payload[item.field];
    if (val === undefined || val === null || String(val).trim() === "") missing.push(item.field);
    else present.push(item.field);
  }
  const total = SKILL_SPEC.inputsRequired.length;
  const score = total > 0 ? Math.round((present.length / total) * 1000) / 10 : 100;
  return { slug: SKILL_SPEC.slug, ready: missing.length === 0, readinessPercent: score, presentFields: present, missingFields: missing };
}

function main() {
  const args = process.argv.slice(2);
  const tplIdx = args.indexOf("--template");
  if (tplIdx !== -1 && args[tplIdx + 1]) {
    const target = path.resolve(args[tplIdx + 1]);
    fs.writeFileSync(target, JSON.stringify(buildTemplate(), null, 2) + "\n", "utf8");
    console.log("Created template:", target);
    return;
  }
  const valIdx = args.indexOf("--validate");
  if (valIdx !== -1 && args[valIdx + 1]) {
    const result = validateInput(JSON.parse(fs.readFileSync(path.resolve(args[valIdx + 1]), "utf8")));
    console.log(JSON.stringify(result, null, 2));
    if (!result.ready) process.exitCode = 2;
    return;
  }
  if (args.includes("--checklist")) {
    SKILL_SPEC.checklist.forEach((item, i) => console.log(`${i + 1}. [ ] ${item}`));
    return;
  }
  console.log(JSON.stringify({
    id: SKILL_SPEC.id,
    slug: SKILL_SPEC.slug,
    title: SKILL_SPEC.title,
    category: SKILL_SPEC.category,
    requiredFields: SKILL_SPEC.inputsRequired.map((x) => x.field),
  }, null, 2));
}

if (require.main === module) {
  main();
}

module.exports = { SKILL_SPEC, buildTemplate, validateInput };
