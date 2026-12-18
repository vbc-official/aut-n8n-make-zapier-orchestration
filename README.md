# Fault-Tolerant No-Code Workflows in n8n, Make, and Zapier (Thiết kế luồng No-Code chịu lỗi trên n8n, Make và Zapier)

> **Category / Danh mục:** Workflow Automation & Scripting | **Repository:** `vbc-official/aut-n8n-make-zapier-orchestration` | **License:** MIT

- **EN:** Architects production-ready no-code and low-code automations in n8n, Make, and Zapier with webhook verification, idempotency keys, exponential backoff retries, and dead-letter alerting.
- **VI:** **Thiết kế luồng No-Code chịu lỗi trên n8n, Make và Zapier** - Kiến trúc luồng tự động hóa no-code và low-code chuẩn production trên n8n, Make và Zapier với xác thực webhook, khóa chống trùng lặp, retry lùi lũy thừa và cảnh báo dead-letter.

---

## 1. Overview & Core Capabilities / Tổng quan & Chức năng

This bilingual SEO skill equips AI agents and practitioners with a complete, repeatable execution workflow for **Fault-Tolerant No-Code Workflows in n8n, Make, and Zapier** (**Thiết kế luồng No-Code chịu lỗi trên n8n, Make và Zapier**):
1. **Input Schema Enforcement / Kiểm tra đầu vào:** Validates 4 required input fields before execution begins.
2. **Structured 5-Step Workflow / Quy trình 5 bước chuẩn:** Guides execution from discovery and standards checks through final deliverable generation.
3. **Guardrails & Quality Gate / Kiểm soát chất lượng:** Enforces domain rules, highlights common failure modes, and provides a 4-item verification checklist.

## 2. When to Use & Sample Prompts / Khi nào sử dụng & Câu lệnh mẫu

- Connecting SaaS webhooks, CRMs, spreadsheets, and internal APIs without building a full custom backend service.
- Hardening an existing n8n, Make, or Zapier scenario that silently drops records on rate limits or transient 5xx errors.
- Preventing duplicate invoices, emails, or database rows when a webhook provider retries delivery.
- Structuring complex multi-branch workflows with clear error workflows and human-readable runbooks.

**Sample Prompts (EN / VI):**
- *"Use `aut-n8n-make-zapier-orchestration` to execute Fault-Tolerant No-Code Workflows in n8n, Make, and Zapier for my current project."*
- *"Áp dụng skill `aut-n8n-make-zapier-orchestration` (Thiết kế luồng No-Code chịu lỗi trên n8n, Make và Zapier) cho dự án hiện tại và xuất checklist nghiệm thu."*
- *"Generate the required input template and verification checklist for Fault-Tolerant No-Code Workflows in n8n, Make, and Zapier."*

## 3. Core Principles & Standards / Nguyên tắc & Tiêu chuẩn

- Treat every webhook trigger as at-least-once delivery: deduplicate using a stable event ID or idempotency key before mutating state.
- Respond to incoming webhooks immediately (`202 Accepted`) and process heavy work asynchronously when providers enforce short timeouts.
- Configure explicit retry policies with exponential backoff for transient `429`/`5xx` errors, and route terminal failures to a dead-letter queue.
- Separate environment secrets (API keys, webhook signing secrets) into platform credentials rather than inline JSON or Code nodes.

## 4. Required Inputs / Dữ liệu đầu vào

| Input Field | Requirement & Format |
| :--- | :--- |
| **Target Platform** | n8n (self-hosted or cloud), Make (Integromat), or Zapier, including available plan tier and execution limits. |
| **Trigger & Source Systems** | Webhook payload schema, polling interval, or schedule trigger, plus authentication/HMAC signature header details. |
| **Destination Actions & Rate Limits** | Target APIs/apps, API quota limits (requests/second), and required field mappings. |
| **Failure & Alerting Channel** | Slack, Discord, email, or Notion/Sheet dead-letter log where failed executions must be recorded. |

**Sample JSON Payload (`input.json`):**
```json
{
  "Target Platform": "<n8n (self-hosted or cloud), Make (Integromat), o>",
  "Trigger & Source Systems": "<Webhook payload schema, polling interval, or sch>",
  "Destination Actions & Rate Limits": "<Target APIs/apps, API quota limits (requests/sec>",
  "Failure & Alerting Channel": "<Slack, Discord, email, or Notion/Sheet dead-lett>"
}
```

## 5. Step-by-Step Workflow / Quy trình thực hiện từng bước

### Step 1: Verify Webhook Authenticity and Schema
  - Validate incoming webhook HMAC signatures or bearer tokens in the trigger or first Code/Filter node, returning `401` on mismatch.
  - Normalize and validate required payload fields early; route malformed payloads to a quarantine log instead of crashing downstream.

### Step 2: Enforce Idempotency Deduplication
  - Extract a unique `event_id` or composite key (`source + record_id + timestamp`) and check a fast store (Redis, n8n Static Data, Data Store, or Airtable/Sheet).
  - Short-circuit duplicate deliveries with a clean `200 OK` no-op log entry.

### Step 3: Pace Batches and Configure Retries
  - Split large arrays with `Split In Batches` (n8n), `Iterator/Aggregator` (Make), or Looping (Zapier) with explicit sleep/throttle delays.
  - Enable node-level retries on `429` and `5xx` responses (e.g., 3-5 attempts with exponential backoff and `Retry-After` respect).

### Step 4: Wire Error Handler and Dead-Letter Queue
  - Attach an n8n `Error Trigger` workflow, Make `Break`/`Resume` error directives, or Zapier Manager error alert.
  - Persist the failed execution ID, node name, sanitized payload, and error message to a Dead-Letter table or Slack channel for replay.

### Step 5: Test with Replay Payloads and Document
  - Replay sample valid, duplicate, malformed, and rate-limited (`429`) payloads in staging mode.
  - Export workflow JSON/blueprint and document credential names, trigger URLs, and manual replay steps.

## 6. Rules, Formulas & Guardrails / Quy tắc & Định mức kiểm soát

- Timeout budget: most webhook senders time out in 3-10 seconds; acknowledge receipt early before running multi-step enrichments.
- Backoff formula: `wait_seconds = min(max_wait, base * (2 ** attempt) + jitter)`.
- Pagination guard: set a hard `max_iterations` cap on any polling or cursor loop to prevent runaway task/operation consumption.
- PII hygiene: redact tokens and sensitive fields before posting error payloads to Slack or email.

## 7. Common Pitfalls & Verification Checklist / Lỗi thường gặp & Checklist nghiệm thu

### Common Pitfalls to Avoid
- [!] Leaving `Continue On Fail` enabled without checking the error branch, causing downstream nodes to run with `undefined` data.
- [!] Processing 500 items in parallel without batching, triggering instant `429 Too Many Requests` bans from third-party APIs.
- [!] Storing mutable state in n8n workflow static data when running in queue/multi-worker mode instead of an external DB or Redis.

### Verification Checklist
- [ ] Exported workflow blueprint/JSON with clear node naming and grouped sections.
- [ ] Signature validation + idempotency check preventing duplicate side effects.
- [ ] Configured retry/backoff settings and rate-limit batch throttling.
- [ ] Tested Error Workflow / Dead-Letter Queue alert with replay instructions.

## 8. Installation & Repository Layout / Hướng dẫn Cài đặt & Cấu trúc Kho

### Quick Install / Cài đặt nhanh
```bash
git clone https://github.com/vbc-official/aut-n8n-make-zapier-orchestration.git
```

- **Antigravity Plugin:** Copy this repository into `%USERPROFILE%\.gemini\config\plugins\aut-n8n-make-zapier-orchestration` (Windows) or `~/.gemini/config/plugins/aut-n8n-make-zapier-orchestration` (macOS/Linux).
- **Standalone Skill (Antigravity / Claude Code / Codex / Cursor / Gemini CLI):** Copy `skills/aut-n8n-make-zapier-orchestration/` into `.agents/skills/aut-n8n-make-zapier-orchestration` or `.claude/skills/aut-n8n-make-zapier-orchestration`.

### Repository Layout / Cấu trúc tệp
```text
aut-n8n-make-zapier-orchestration/
├── SKILL.md                              # Bilingual EN/VI agent instruction specification
├── skills/aut-n8n-make-zapier-orchestration/SKILL.md         # Plugin-compatible skill path
├── plugin.json                           # Antigravity plugin manifest
├── README.md                             # Bilingual EN/VI user & SEO guide
└── assets/icon.svg
```

## License / Giấy phép

MIT License - Copyright (c) 2026 Vietnam Enterprise Community Development Co., Ltd. (VBC).
