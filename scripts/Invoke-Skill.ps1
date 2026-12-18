<#
.SYNOPSIS
PowerShell runner for standalone skill repository aut-n8n-make-zapier-orchestration.
#>
[CmdletBinding()]
param(
    [ValidateSet('Info', 'Checklist', 'Template', 'Validate', 'InstallLocal')]
    [string]$Mode = 'Info',
    [string]$Path = '',
    [string]$TargetDir = '.agents/skills/aut-n8n-make-zapier-orchestration'
)

$ErrorActionPreference = 'Stop'
$SkillId = '229'
$SkillSlug = 'aut-n8n-make-zapier-orchestration'
$RepoUrl = 'https://github.com/vbc-official/aut-n8n-make-zapier-orchestration.git'

$RequiredInputs = @(
    @{ Field = 'Target Platform'; Detail = 'n8n (self-hosted or cloud), Make (Integromat), or Zapier, including available plan tier and execution limits.' },
    @{ Field = 'Trigger & Source Systems'; Detail = 'Webhook payload schema, polling interval, or schedule trigger, plus authentication/HMAC signature header details.' },
    @{ Field = 'Destination Actions & Rate Limits'; Detail = 'Target APIs/apps, API quota limits (requests/second), and required field mappings.' },
    @{ Field = 'Failure & Alerting Channel'; Detail = 'Slack, Discord, email, or Notion/Sheet dead-letter log where failed executions must be recorded.' }
)
$Checklist = @(
    'Exported workflow blueprint/JSON with clear node naming and grouped sections.',
    'Signature validation + idempotency check preventing duplicate side effects.',
    'Configured retry/backoff settings and rate-limit batch throttling.',
    'Tested Error Workflow / Dead-Letter Queue alert with replay instructions.'
)

switch ($Mode) {
    'Info' {
        [PSCustomObject]@{
            Id = $SkillId
            Slug = $SkillSlug
            Title = 'Fault-Tolerant No-Code Workflows in n8n, Make, and Zapier'
            Category = 'Workflow Automation & Scripting'
            RequiredInputs = $RequiredInputs.Count
            ChecklistItems = $Checklist.Count
            CloneCommand = "git clone $RepoUrl $TargetDir"
        } | Format-List
    }
    'Checklist' {
        for ($i = 0; $i -lt $Checklist.Count; $i++) {
            Write-Output ("{0}. [ ] {1}" -f ($i + 1), $Checklist[$i])
        }
    }
    'Template' {
        $outPath = if ($Path) { $Path } else { "$SkillSlug-input.json" }
        $tpl = [ordered]@{}
        foreach ($item in $RequiredInputs) { $tpl[$item.Field] = '' }
        $tpl | ConvertTo-Json -Depth 4 | Set-Content -Path $outPath -Encoding UTF8
        Write-Output "Created template at $outPath"
    }
    'Validate' {
        if (-not $Path -or -not (Test-Path $Path)) { throw "Provide an existing JSON file via -Path." }
        $payload = Get-Content -Path $Path -Raw -Encoding UTF8 | ConvertFrom-Json
        $missing = @()
        $present = @()
        foreach ($item in $RequiredInputs) {
            $f = $item.Field
            $val = $payload.$f
            if ($null -eq $val -or [string]::IsNullOrWhiteSpace([string]$val)) { $missing += $f } else { $present += $f }
        }
        [PSCustomObject]@{ Skill = $SkillSlug; Ready = ($missing.Count -eq 0); Present = $present; Missing = $missing } | ConvertTo-Json -Depth 4
        if ($missing.Count -gt 0) { exit 2 }
    }
    'InstallLocal' {
        git clone $RepoUrl $TargetDir
    }
}
