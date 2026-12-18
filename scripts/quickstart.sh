#!/usr/bin/env bash
set -euo pipefail

SKILL_ID="229"
SKILL_SLUG="aut-n8n-make-zapier-orchestration"
REPO_URL="https://github.com/vbc-official/aut-n8n-make-zapier-orchestration.git"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

show_help() {
  cat <<EOF
Usage: bash scripts/quickstart.sh [--info | --inputs | --checklist | --template FILE | --validate FILE | --install DIR]
Skill: [${SKILL_ID}] ${SKILL_SLUG}
EOF
}

show_info() {
  printf 'Skill ID: %s\n' "${SKILL_ID}"
  printf 'Slug:     %s\n' "${SKILL_SLUG}"
  printf 'Repo:     %s\n' "${REPO_URL}"
}

show_inputs() {
  printf 'Required inputs for %s:\n' "${SKILL_SLUG}"
  printf '  - %s: %s\n' "Target Platform" "n8n (self-hosted or cloud), Make (Integromat), or Zapier, including available plan tier and execution limits."
  printf '  - %s: %s\n' "Trigger & Source Systems" "Webhook payload schema, polling interval, or schedule trigger, plus authentication/HMAC signature header details."
  printf '  - %s: %s\n' "Destination Actions & Rate Limits" "Target APIs/apps, API quota limits (requests/second), and required field mappings."
  printf '  - %s: %s\n' "Failure & Alerting Channel" "Slack, Discord, email, or Notion/Sheet dead-letter log where failed executions must be recorded."
}

show_checklist() {
  printf 'Verification checklist for %s:\n' "${SKILL_SLUG}"
  printf '%s\n' "1. [ ] Exported workflow blueprint/JSON with clear node naming and grouped sections."
  printf '%s\n' "2. [ ] Signature validation + idempotency check preventing duplicate side effects."
  printf '%s\n' "3. [ ] Configured retry/backoff settings and rate-limit batch throttling."
  printf '%s\n' "4. [ ] Tested Error Workflow / Dead-Letter Queue alert with replay instructions."
}

MODE="${1:---info}"
case "${MODE}" in
  --help|-h) show_help ;;
  --info) show_info ;;
  --inputs) show_inputs ;;
  --checklist) show_checklist ;;
  --playbook)
    printf 'Workflow Playbook for %s:\n' "${SKILL_SLUG}"
  printf '%s\n' "1. Verify Webhook Authenticity and Schema"
  printf '   - %s\n' "Validate incoming webhook HMAC signatures or bearer tokens in the trigger or first Code/Filter node, returning `401` on mismatch."
  printf '   - %s\n' "Normalize and validate required payload fields early; route malformed payloads to a quarantine log instead of crashing downstream."
  printf '%s\n' "2. Enforce Idempotency Deduplication"
  printf '   - %s\n' "Extract a unique `event_id` or composite key (`source + record_id + timestamp`) and check a fast store (Redis, n8n Static Data, Data Store, or Airtable/Sheet)."
  printf '   - %s\n' "Short-circuit duplicate deliveries with a clean `200 OK` no-op log entry."
  printf '%s\n' "3. Pace Batches and Configure Retries"
  printf '   - %s\n' "Split large arrays with `Split In Batches` (n8n), `Iterator/Aggregator` (Make), or Looping (Zapier) with explicit sleep/throttle delays."
  printf '   - %s\n' "Enable node-level retries on `429` and `5xx` responses (e.g., 3-5 attempts with exponential backoff and `Retry-After` respect)."
  printf '%s\n' "4. Wire Error Handler and Dead-Letter Queue"
  printf '   - %s\n' "Attach an n8n `Error Trigger` workflow, Make `Break`/`Resume` error directives, or Zapier Manager error alert."
  printf '   - %s\n' "Persist the failed execution ID, node name, sanitized payload, and error message to a Dead-Letter table or Slack channel for replay."
  printf '%s\n' "5. Test with Replay Payloads and Document"
  printf '   - %s\n' "Replay sample valid, duplicate, malformed, and rate-limited (`429`) payloads in staging mode."
  printf '   - %s\n' "Export workflow JSON/blueprint and document credential names, trigger URLs, and manual replay steps."
    printf '\nRules & Guardrails:\n'
  printf '  * %s\n' "Timeout budget: most webhook senders time out in 3-10 seconds; acknowledge receipt early before running multi-step enrichments."
  printf '  * %s\n' "Backoff formula: `wait_seconds = min(max_wait, base * (2 ** attempt) + jitter)`."
  printf '  * %s\n' "Pagination guard: set a hard `max_iterations` cap on any polling or cursor loop to prevent runaway task/operation consumption."
  printf '  * %s\n' "PII hygiene: redact tokens and sensitive fields before posting error payloads to Slack or email."
    ;;
  --template)
    OUT_FILE="${2:-input-template.json}"
    if command -v python >/dev/null 2>&1; then python "${SCRIPT_DIR}/run_skill.py" --template "${OUT_FILE}"; else node "${SCRIPT_DIR}/validate_skill.js" --template "${OUT_FILE}"; fi
    ;;
  --validate)
    IN_FILE="${2:?Missing input JSON file path}"
    if command -v python >/dev/null 2>&1; then python "${SCRIPT_DIR}/run_skill.py" --validate "${IN_FILE}"; else node "${SCRIPT_DIR}/validate_skill.js" --validate "${IN_FILE}"; fi
    ;;
  --install)
    TARGET_DIR="${2:-.agents/skills/${SKILL_SLUG}}"
    git clone "${REPO_URL}" "${TARGET_DIR}"
    ;;
  *)
    show_help
    exit 1
    ;;
esac
