import dotenv from 'dotenv'
import fs from 'fs'
import path from 'path'
import os from 'os'
import { execSync } from 'child_process'
import { chromium } from 'playwright'
import { env, getJsonFromFile } from '../env/parseEnv'
import { RETRY_PASS_MARKER } from '../env/report-markers'

dotenv.config({path: env('COMMON_CONFIG_FILE', 'env/common.env')})

type CucumberStepResult = { status?: string; duration?: number; error_message?: string }
type CucumberTag = { name: string }
type CucumberEmbedding = { data: string; mime_type?: string; media?: { type?: string } }
type CucumberStep = { keyword: string; name?: string; hidden?: boolean; result?: CucumberStepResult; embeddings?: CucumberEmbedding[] }
type CucumberElement = { name: string; keyword: string; tags?: CucumberTag[]; steps?: CucumberStep[] }
type CucumberFeature = { name: string; uri?: string; elements?: CucumberElement[] }

type Status = 'passed' | 'failed' | 'skipped'

const scenarioStatus = (element: CucumberElement): Status => {
    const statuses = (element.steps ?? []).map(step => step.result?.status)
    if (statuses.includes('failed')) return 'failed'
    if (statuses.length > 0 && statuses.every(status => status === 'passed')) return 'passed'
    return 'skipped'
}

// Cucumber step results can also be 'pending' / 'undefined' / 'ambiguous' -
// none of those are "failed", so bucket them with 'skipped' for colouring
// while still showing their real (capitalised) status text in the table.
const normalizeStatus = (raw?: string): Status => {
    if (raw === 'passed') return 'passed'
    if (raw === 'failed') return 'failed'
    return 'skipped'
}

const displayStatusLabel = (raw?: string): string => {
    const status = raw ?? 'skipped'
    return status.charAt(0).toUpperCase() + status.slice(1)
}

// Amber, distinct from the pass/fail/skip colours: a retried pass is a
// pass, but one worth a second look.
const RETRY_COLOR = '#B76E00'

const escapeHtml = (value: string) =>
    value.replace(/&/g, '&amp;').replace(/</g, '&lt;').replace(/>/g, '&gt;')

const STATUS_COLOR: Record<Status, string> = {
    passed: '#00875A',
    failed: '#DE350B',
    skipped: '#6B7785',
}

const formatDuration = (nanoseconds?: number): string => {
    if (!nanoseconds) return ''
    const ms = nanoseconds / 1_000_000
    if (ms < 1000) return `${Math.round(ms)}ms`
    return `${(ms / 1000).toFixed(1)}s`
}

// HH:MM:SS.mmm - used for the run-level and scenario-level "time spent"
// figures, which want the same clock-style formatting throughout.
const formatClock = (nanoseconds = 0): string => {
    const totalMs = Math.round(nanoseconds / 1_000_000)
    const totalSeconds = Math.floor(totalMs / 1000)
    const millis = totalMs % 1000
    const hours = Math.floor(totalSeconds / 3600)
    const minutes = Math.floor((totalSeconds % 3600) / 60)
    const seconds = totalSeconds % 60
    const pad2 = (n: number) => String(n).padStart(2, '0')
    const pad3 = (n: number) => String(n).padStart(3, '0')
    return `${pad2(hours)}:${pad2(minutes)}:${pad2(seconds)}.${pad3(millis)}`
}

const formatTimestamp = (date: Date): string => {
    const pad = (n: number) => String(n).padStart(2, '0')
    return `${date.getFullYear()}-${pad(date.getMonth() + 1)}-${pad(date.getDate())} ${pad(date.getHours())}:${pad(date.getMinutes())}:${pad(date.getSeconds())}`
}

// Filename-safe variant - colons aren't valid in Windows filenames and are
// awkward on macOS, so the file itself uses hyphens while the in-document
// title keeps the more readable colon-separated formatTimestamp() above.
const formatTimestampForFilename = (date: Date): string => {
    const pad = (n: number) => String(n).padStart(2, '0')
    return `${date.getFullYear()}-${pad(date.getMonth() + 1)}-${pad(date.getDate())}_${pad(date.getHours())}-${pad(date.getMinutes())}-${pad(date.getSeconds())}`
}

// Who ran this: prefer git's configured user (matches how the rest of the
// suite attributes checkout test data, e.g. "Velstar Test" notes) and fall
// back to the OS account if git isn't configured in this environment.
const getRunner = (): string => {
    try {
        const name = execSync('git config user.name', {encoding: 'utf-8'}).trim()
        if (name) return name
    } catch {
        // git not available / no user.name set - fall through
    }
    try {
        return os.userInfo().username
    } catch {
        return '-'
    }
}

// Resolves the actual base URL a run targeted (e.g.
// "https://release-2-8-1.mipa-paints.pub/" for MIPA_RELEASE's
// release_branch host), the same lookup loadGlobalConfig.ts does for the
// step definitions - so a report can be told apart from another run of the
// same project against a different environment (staging vs. a release
// branch bumped mid-sprint) without having to go check the env file. Falls
// back to '-' rather than throwing, since HOSTS_URL_PATH/UI_AUTOMATION_HOST
// are always set by every real run but this is purely cosmetic - a lookup
// failure here shouldn't break report generation.
const resolveTargetUrl = (): string => {
    try {
        const hostsConfig = getJsonFromFile<Record<string, string>>(env('HOSTS_URL_PATH'))
        const host = env('UI_AUTOMATION_HOST', 'staging')
        return hostsConfig[host] ?? '-'
    } catch {
        return '-'
    }
}

// hooks.ts attaches RETRY_PASS_MARKER (as text/plain, on the hidden After
// hook step) to a passing attempt whose earlier attempts failed. Cucumber's
// JSON formatter stores it base64-encoded (confirmed in report.json), so
// decode before matching. Returns the marker's full text, or null for a
// clean first-attempt result.
const retryNote = (element: CucumberElement): string | null =>
    (element.steps ?? []).flatMap(step => step.embeddings ?? [])
        .filter(embedding => (embedding.mime_type ?? embedding.media?.type) === 'text/plain')
        .map(embedding => embedding.data.startsWith(RETRY_PASS_MARKER)
            ? embedding.data
            : Buffer.from(embedding.data, 'base64').toString('utf-8'))
        .find(text => text.startsWith(RETRY_PASS_MARKER)) ?? null

// Per-project known issues: config/<PROJECT>_config/known-issues.json (next to
// pages.json, found via PAGES_URL_PATH), mapping an exact scenario name to a
// short note, e.g. a defect the client or PM has decided not to fix. A listed
// scenario that fails stays FAILED (it is still broken) but gets a KNOWN ISSUE
// badge and the note, so whoever reads the report knows it is expected. A
// listed scenario that passes gets a note saying the entry may be stale.
// The file is optional; keys starting with "_" are comments.
const loadKnownIssues = (): Record<string, string> => {
    const pagesPath = env('PAGES_URL_PATH', '')
    if (!pagesPath) return {}
    const file = path.join(process.cwd(), path.dirname(pagesPath), 'known-issues.json')
    if (!fs.existsSync(file)) return {}
    const parsed: Record<string, string> = JSON.parse(fs.readFileSync(file, 'utf-8'))
    return Object.fromEntries(Object.entries(parsed).filter(([name]) => !name.startsWith('_')))
}
const KNOWN_ISSUES = loadKnownIssues()
const KNOWN_ISSUE_COLOR = '#5E4DB2'
const knownIssue = (element: CucumberElement): string | null => KNOWN_ISSUES[element.name] ?? null
const isKnownFailure = (element: CucumberElement): boolean => scenarioStatus(element) === 'failed' && knownIssue(element) !== null

const sumDurations = (element: CucumberElement): number =>
    (element.steps ?? []).reduce((sum, step) => sum + (step.result?.duration ?? 0), 0)

// hooks.ts's After hook attaches the failure screenshot via this.attach(),
// which cucumber's json formatter records as an embedding on the (hidden)
// "After" hook step rather than on any visible Given/When/Then step - so
// this has to look across every step, not just the visible ones the steps
// table already renders.
const scenarioScreenshots = (element: CucumberElement): string[] =>
    (element.steps ?? []).flatMap(step => step.embeddings ?? [])
        .filter(embedding => (embedding.mime_type ?? embedding.media?.type) === 'image/png')
        .map(embedding => `data:image/png;base64,${embedding.data}`)

// Step definitions that support it (see wait-for-behaviour.ts's `expected`/
// `describeActual` and html-behaviour.ts's withDiagnostics) throw errors
// shaped as "Expected: ...\nFound: ...", optionally followed by a blank
// line and the original Playwright error for extra detail. Older/plainer
// errors (a raw Playwright timeout, a bespoke thrown Error) don't match
// this shape at all - those still fall back to the single raw block below,
// so this is purely additive.
//
// A leading "Error: " (or similar) is stripped first - Cucumber's own error
// formatter (assertion-error-formatter, see format_error.js) reconstructs
// the reported message from the error's `.stack`, and for a plain `new
// Error(...)` whose stack was never overwritten, Node's default stack
// format ("Error: <message>\n    at ...") means that prefix gets folded
// back into the message it reports - confirmed live: identical Expected/
// Found errors got a leading "Error: " when thrown from wait-for-
// behaviour.ts (untouched stack) but not from html-behaviour.ts (which
// reassigns .stack to the original failure's own stack), even though both
// are the exact same shape.
const parseExpectedFound = (message: string): { expected: string; found: string; rest: string } | null => {
    const withoutErrorPrefix = message.replace(/^[A-Za-z]*Error:\s*/, '')
    const match = withoutErrorPrefix.match(/^Expected:\s*([\s\S]*?)\nFound:\s*([\s\S]*?)(?:\n\n([\s\S]*))?$/)
    if (!match) return null
    return { expected: match[1].trim(), found: match[2].trim(), rest: (match[3] ?? '').trim() }
}

const renderStepError = (message: string): string => {
    const parsed = parseExpectedFound(message)
    if (!parsed) {
        return `<div class="step-error step-error-plain">${escapeHtml(message.slice(0, 500))}</div>`
    }

    const rawDetail = parsed.rest
        ? `<div class="step-error-raw">${escapeHtml(parsed.rest.slice(0, 500))}</div>`
        : ''

    return `<div class="step-error">
        <div class="expected-found"><span class="ef-label ef-expected">Expected</span>${escapeHtml(parsed.expected)}</div>
        <div class="expected-found"><span class="ef-label ef-found">Found</span>${escapeHtml(parsed.found)}</div>
        ${rawDetail}
    </div>`
}

const renderStepRow = (step: CucumberStep, index: number): string => {
    const rawStatus = step.result?.status
    const status = normalizeStatus(rawStatus)
    const keyword = (step.keyword ?? '').trim()
    const text = escapeHtml(step.name ?? '')
    const duration = formatDuration(step.result?.duration)
    const comment = step.result?.error_message ? renderStepError(step.result.error_message) : '-'

    return `<tr>
        <td class="col-index">${index}</td>
        <td class="col-step"><span class="step-keyword">${escapeHtml(keyword)}</span>${text}</td>
        <td class="col-comment">${comment}</td>
        <td class="col-attachments">-</td>
        <td class="col-status">
            <span class="status-text status-${status}">${escapeHtml(displayStatusLabel(rawStatus))}</span>
            ${duration ? `<div class="step-duration">${duration}</div>` : ''}
        </td>
    </tr>`
}

const renderScenarioPage = (scenario: CucumberElement, projectName: string, featureName: string, runner: string): string => {
    const status = scenarioStatus(scenario)
    const visibleSteps = (scenario.steps ?? []).filter(step => !step.hidden)
    const rows = visibleSteps.map((step, i) => renderStepRow(step, i + 1)).join('\n')
    const timeSpent = formatClock(sumDurations(scenario))
    const screenshots = scenarioScreenshots(scenario)
    const screenshotBlock = screenshots.length === 0 ? '' : `
        <h2 class="section-label">Screenshot</h2>
        ${screenshots.map(src => `<img class="failure-screenshot" src="${src}" alt="Failure screenshot" />`).join('\n')}`

    return `<section class="scenario-page">
        <div class="breadcrumb">${escapeHtml(projectName)} / ${escapeHtml(featureName)}</div>
        <h1>${escapeHtml(scenario.name)}</h1>
        <div class="meta-grid meta-grid-3">
            <div><span class="meta-label">Status</span><span class="meta-value"><span class="badge" style="background:${STATUS_COLOR[status]}">${status.toUpperCase()}</span>${retryNote(scenario) ? ` <span class="badge" style="background:${RETRY_COLOR}">RETRIED</span>` : ''}${isKnownFailure(scenario) ? ` <span class="badge" style="background:${KNOWN_ISSUE_COLOR}">KNOWN ISSUE</span>` : ''}</span></div>
            <div><span class="meta-label">Time spent</span><span class="meta-value">${timeSpent}</span></div>
            <div><span class="meta-label">Run by</span><span class="meta-value">${escapeHtml(runner)}</span></div>
        </div>
        ${retryNote(scenario) ? `<p class="retry-note">${escapeHtml(retryNote(scenario) ?? '')}. This passed, but is unstable - check it before trusting the result.</p>` : ''}
        ${knownIssue(scenario) && status === 'failed' ? `<p class="known-issue-note"><strong>Known issue:</strong> ${escapeHtml(knownIssue(scenario) ?? '')}</p>` : ''}
        ${knownIssue(scenario) && status === 'passed' ? `<p class="known-issue-note"><strong>Listed as a known issue but passed.</strong> It may have been fixed: check, then remove it from known-issues.json. (${escapeHtml(knownIssue(scenario) ?? '')})</p>` : ''}
        <h2 class="section-label">Scenario</h2>
        <table class="steps-table">
            <thead><tr><th>#</th><th>Step</th><th>Comment</th><th>Attachments</th><th>Status</th></tr></thead>
            <tbody>${rows}</tbody>
        </table>
        ${screenshotBlock}
    </section>`
}

const buildDonut = (passed: number, failed: number, skipped: number): string => {
    const total = passed + failed + skipped
    if (total === 0) return `<div class="donut" style="background:#e4e7eb"></div>`

    const passedPct = (passed / total) * 100
    const failedPct = (failed / total) * 100
    const stops = [
        `${STATUS_COLOR.passed} 0% ${passedPct}%`,
        `${STATUS_COLOR.failed} ${passedPct}% ${passedPct + failedPct}%`,
        `${STATUS_COLOR.skipped} ${passedPct + failedPct}% 100%`,
    ]
    return `<div class="donut" style="background:conic-gradient(${stops.join(', ')})"></div>`
}

const buildHtml = (features: CucumberFeature[], generatedAt: Date): string => {
    const scenariosByFeature = features.map(feature => ({
        name: feature.name,
        // Cucumber's json formatter emits the Background as its own "element";
        // it isn't a scenario and has no pass/fail status worth listing.
        scenarios: (feature.elements ?? []).filter(el => el.keyword !== 'Background'),
    })).filter(f => f.scenarios.length > 0)

    const allScenarios = scenariosByFeature.flatMap(f => f.scenarios)
    const passed = allScenarios.filter(el => scenarioStatus(el) === 'passed').length
    const failed = allScenarios.filter(el => scenarioStatus(el) === 'failed').length
    const skipped = allScenarios.length - passed - failed
    const passedOnRetry = allScenarios.filter(el => scenarioStatus(el) === 'passed' && retryNote(el)).length
    const knownFailures = allScenarios.filter(isKnownFailure).length
    const total = allScenarios.length
    const completionRate = total === 0 ? '-' : `${Math.round((passed / total) * 100)}%`

    // Derived from COMMON_CONFIG_FILE's own filename (e.g. "PizzaExpressLive"
    // from env/PIZZAEXPRESSLIVE_PROD.env) rather than the PROJECT env var - PROJECT
    // is only set by projects needing per-project credential overrides (see
    // loadGlobalConfig.ts), so it's blank for several projects, while every
    // run always sets COMMON_CONFIG_FILE.
    const projectName = path.basename(env('COMMON_CONFIG_FILE', 'env/common.env'), '.env')
    const reportTitle = `${projectName} test run - ${formatTimestamp(generatedAt)}`
    const host = env('UI_AUTOMATION_HOST', '')
    const targetUrl = resolveTargetUrl()
    const runner = getRunner()
    const totalDurationNs = allScenarios.reduce((sum, el) => sum + sumDurations(el), 0)

    const pillLabel = (status: Status): string => status === 'passed' ? 'PASS' : status === 'failed' ? 'FAIL' : 'SKIP'
    const retryPill = (scenario: CucumberElement): string =>
        (retryNote(scenario) ? ` <span class="pill" style="background:${RETRY_COLOR}">RETRIED</span>` : '') +
        (isKnownFailure(scenario) ? ` <span class="pill" style="background:${KNOWN_ISSUE_COLOR}">KNOWN ISSUE</span>` : '')

    const featureBlocks = scenariosByFeature.map(({name, scenarios}) => {
        const featurePassed = scenarios.filter(el => scenarioStatus(el) === 'passed').length
        const featureFailed = scenarios.filter(el => scenarioStatus(el) === 'failed').length
        const bullets = scenarios.map(scenario => {
            const status = scenarioStatus(scenario)
            return `<li class="scenario-bullet">
                <span class="pill pill-${status}">${pillLabel(status)}</span>${retryPill(scenario)}
                <span>${escapeHtml(scenario.name)}</span>
            </li>`
        }).join('\n')

        return `<div class="feature-block">
            <div class="feature-block-header">
                <span class="feature-block-name">${escapeHtml(name)}</span>
                <span class="feature-block-stats">${featurePassed} passed &middot; ${featureFailed} failed &middot; ${scenarios.length} total</span>
            </div>
            <ul class="scenario-bullet-list">
                ${bullets}
            </ul>
        </div>`
    }).join('\n')

    const scenarioPages = scenariosByFeature.flatMap(({name, scenarios}) =>
        scenarios.map(scenario => renderScenarioPage(scenario, projectName, name, runner))
    ).join('\n')

    return `<!doctype html>
<html>
<head>
<meta charset="utf-8" />
<title>${escapeHtml(reportTitle)}</title>
<style>
  * { box-sizing: border-box; -webkit-print-color-adjust: exact; print-color-adjust: exact; }
  body { font-family: Arial, Helvetica, sans-serif; padding: 32px; color: #1f2328; font-size: 13px; }
  h1 { font-size: 22px; margin: 0 0 16px 0; }
  h2.section-label { font-size: 14px; margin: 24px 0 10px 0; }
  h3 { font-size: 14px; margin: 0 0 10px 0; }

  .meta-label { display: block; font-weight: 700; font-size: 12px; margin-bottom: 4px; }
  .meta-value { display: block; font-size: 13px; }
  .meta-sub { font-size: 11px; color: #57606a; font-weight: normal; }
  .meta-grid { display: flex; gap: 32px; padding-bottom: 20px; margin-bottom: 20px; border-bottom: 1px solid #d0d7de; }
  .meta-grid > div { flex: 1; }
  .meta-grid-3 { margin-bottom: 6px; }

  .badge { display: inline-block; color: white; font-size: 11px; font-weight: bold; padding: 2px 8px; border-radius: 3px; letter-spacing: 0.03em; }

  /* --- Summary page --- */
  .summary-page { page-break-after: always; }
  .summary-columns { display: flex; gap: 48px; align-items: flex-start; margin-bottom: 24px; }
  .summary-columns > div { flex: 1; }

  .donut { width: 140px; height: 140px; border-radius: 50%; position: relative; }
  .donut::after { content: ''; position: absolute; top: 30px; left: 30px; width: 80px; height: 80px; border-radius: 50%; background: #ffffff; }

  .stat-list { list-style: none; margin: 0; padding: 0; }
  .stat-list li { display: flex; align-items: center; gap: 8px; padding: 3px 0; font-size: 13px; }
  .dot { width: 10px; height: 10px; border-radius: 50%; flex-shrink: 0; }
  .stat-count { color: #57606a; }

  .completion-rate { font-size: 28px; font-weight: bold; }

  .features-list { display: flex; flex-direction: column; gap: 14px; }
  .feature-block-header { display: flex; justify-content: space-between; align-items: baseline; gap: 12px; padding-bottom: 4px; margin-bottom: 6px; border-bottom: 1px solid #1f2328; }
  .feature-block-name { font-weight: bold; font-size: 13px; }
  .feature-block-stats { color: #57606a; font-size: 11px; white-space: nowrap; }
  .scenario-bullet-list { list-style: none; margin: 0; padding: 0; }
  .scenario-bullet { display: flex; align-items: center; gap: 8px; padding: 2px 0; font-size: 12px; page-break-inside: avoid; }
  .pill { display: inline-block; flex-shrink: 0; min-width: 42px; text-align: center; color: white; font-size: 9px; font-weight: bold; padding: 2px 8px; border-radius: 999px; letter-spacing: 0.03em; }
  .pill-passed { background: ${STATUS_COLOR.passed}; }
  .pill-failed { background: ${STATUS_COLOR.failed}; }
  .pill-skipped { background: ${STATUS_COLOR.skipped}; }
  .known-issue-note { background: #f3f0ff; border-left: 3px solid ${KNOWN_ISSUE_COLOR}; padding: 8px 12px; margin: 12px 0; }
  .retry-note { background: #fff4e5; border-left: 3px solid ${RETRY_COLOR}; padding: 8px 12px; margin: 12px 0; }

  /* --- Scenario pages --- */
  .scenario-page { page-break-before: always; }
  .breadcrumb { color: #8c959f; font-size: 11px; margin-bottom: 6px; }

  .steps-table { width: 100%; border-collapse: collapse; }
  .steps-table th { text-align: left; font-size: 12px; padding: 8px; border-bottom: 2px solid #1f2328; }
  .steps-table td { padding: 10px 8px; border-bottom: 1px solid #eaeef2; font-size: 12px; vertical-align: top; }
  .steps-table tr { page-break-inside: avoid; }
  .col-index { width: 28px; color: #57606a; }
  .col-comment { width: 280px; color: #57606a; }
  .col-attachments { width: 90px; color: #57606a; }
  .col-status { width: 100px; }
  .step-keyword { color: #0969da; font-weight: bold; margin-right: 4px; }
  .step-duration { color: #8c959f; font-size: 10px; margin-top: 2px; }
  .step-error { font-size: 10px; }
  .step-error-plain { font-family: monospace; font-size: 9px; white-space: pre-wrap; color: ${STATUS_COLOR.failed}; }

  .expected-found { white-space: pre-wrap; line-height: 1.5; margin-bottom: 3px; }
  .ef-label { display: inline-block; font-family: Arial, Helvetica, sans-serif; font-weight: bold; font-size: 9px; text-transform: uppercase; letter-spacing: 0.03em; border-radius: 3px; padding: 1px 5px; margin-right: 6px; }
  .ef-expected { background: #ddf4ff; color: #0969da; }
  .ef-found { background: #ffebe9; color: ${STATUS_COLOR.failed}; }

  .step-error-raw { font-family: monospace; font-size: 9px; white-space: pre-wrap; color: #57606a; margin-top: 6px; padding-top: 6px; border-top: 1px dashed #d0d7de; }

  .failure-screenshot { display: block; max-width: 100%; margin-top: 8px; border: 1px solid #d0d7de; border-radius: 4px; page-break-inside: avoid; }

  .status-text { font-weight: bold; }
  .status-passed { color: ${STATUS_COLOR.passed}; }
  .status-failed { color: ${STATUS_COLOR.failed}; }
  .status-skipped { color: ${STATUS_COLOR.skipped}; }
</style>
</head>
<body>

<section class="summary-page">
  <h1>${escapeHtml(reportTitle)}</h1>
  <div class="summary-columns">
    <div>
      <h3>Completion chart</h3>
      ${buildDonut(passed, failed, skipped)}
    </div>
    <div>
      <h3>Completion stats</h3>
      <ul class="stat-list">
        <li><span class="dot" style="background:${STATUS_COLOR.passed}"></span>Passed <span class="stat-count">(${passed})</span></li>
        <li><span class="dot" style="background:${STATUS_COLOR.failed}"></span>Failed <span class="stat-count">(${failed})</span></li>
        <li><span class="dot" style="background:${STATUS_COLOR.skipped}"></span>Skipped <span class="stat-count">(${skipped})</span></li>
        <li><span class="dot" style="background:${RETRY_COLOR}"></span>Passed only on retry <span class="stat-count">(${passedOnRetry})</span></li>
        ${knownFailures > 0 ? `<li><span class="dot" style="background:${KNOWN_ISSUE_COLOR}"></span>Failed: known issues <span class="stat-count">(${knownFailures} of the ${failed} failed)</span></li>` : ''}
      </ul>
    </div>
    <div>
      <h3>Completion rate</h3>
      <div class="completion-rate">${completionRate}</div>
    </div>
  </div>

  <div class="meta-grid">
    <div><span class="meta-label">Run by</span><span class="meta-value">${escapeHtml(runner)}</span></div>
    <div><span class="meta-label">Generated</span><span class="meta-value">${formatTimestamp(generatedAt)}</span></div>
    <div><span class="meta-label">Environment</span><span class="meta-value">${escapeHtml(host || '-')}${targetUrl !== '-' ? ` <span class="meta-sub">(${escapeHtml(targetUrl)})</span>` : ''}</span></div>
    <div><span class="meta-label">Total step time</span><span class="meta-value">${formatClock(totalDurationNs)}</span></div>
  </div>

  <h3>Features</h3>
  <div class="features-list">
    ${featureBlocks}
  </div>
</section>

${scenarioPages}
</body>
</html>`
}

const run = async () => {
    const jsonReportPath = env('JSON_REPORT_FILE')
    const features: CucumberFeature[] = JSON.parse(fs.readFileSync(jsonReportPath, 'utf-8'))
    const generatedAt = new Date()
    const html = buildHtml(features, generatedAt)

    const retried = features.flatMap(feature => feature.elements ?? [])
        .filter(el => scenarioStatus(el) === 'passed' && retryNote(el))
    if (retried.length > 0) {
        console.log(`\n⚠️  ${retried.length} scenario(s) passed only on retry (unstable):`)
        retried.forEach(el => console.log(`   - ${el.name}`))
    }
    const allElements = features.flatMap(feature => feature.elements ?? [])
    const knownFailed = allElements.filter(isKnownFailure)
    if (knownFailed.length > 0) {
        console.log(`\nℹ️  ${knownFailed.length} failed scenario(s) are listed known issues:`)
        knownFailed.forEach(el => console.log(`   - ${el.name}: ${knownIssue(el)}`))
    }
    const knownPassed = allElements.filter(el => scenarioStatus(el) === 'passed' && knownIssue(el))
    if (knownPassed.length > 0) {
        console.log(`\n⚠️  ${knownPassed.length} scenario(s) listed as known issues passed (fixed? remove from known-issues.json):`)
        knownPassed.forEach(el => console.log(`   - ${el.name}`))
    }

    // Derived the same way as buildHtml's own reportTitle, so the PDF's
    // filename and its in-document title always agree. One project's own
    // subfolder (under the existing reports dir) keeps different projects'
    // PDFs from overwriting each other, and the date+time in the filename
    // keeps successive runs of the same project from doing the same.
    const projectName = path.basename(env('COMMON_CONFIG_FILE', 'env/common.env'), '.env')
    const defaultFilename = `${projectName}-${formatTimestampForFilename(generatedAt)}.pdf`
    const defaultPath = path.join(path.dirname(env('HTML_REPORT_FILE')), projectName, defaultFilename)
    const outputPath = env('PDF_REPORT_FILE', defaultPath)
    const outputDir = path.dirname(outputPath)
    fs.mkdirSync(outputDir, {recursive: true})

    // Only the latest run's PDF should survive per project folder - these
    // were piling up unbounded (one new timestamped file per run, nothing
    // ever removed the previous ones; MIPA_RELEASE alone reached 110+
    // PDFs). Clear out any older PDFs in this project's own folder before
    // writing the new one - report.json lives in the same folder but isn't
    // touched, only *.pdf entries are removed.
    for (const entry of fs.readdirSync(outputDir)) {
        if (entry.endsWith('.pdf')) fs.unlinkSync(path.join(outputDir, entry))
    }

    const browser = await chromium.launch()
    const page = await browser.newPage()
    await page.setContent(html, {waitUntil: 'load'})
    // printBackground defaults to false in Playwright/Chromium - without it,
    // every background-only element (the donut's conic-gradient, badges,
    // dots, pills) silently renders blank in the PDF even though it looks
    // fine in a normal browser tab.
    await page.pdf({path: outputPath, format: 'A4', printBackground: true, margin: {top: '20px', bottom: '20px', left: '20px', right: '20px'}})
    await browser.close()

    console.log(`📄 Cucumber PDF report ${outputPath} generated successfully 👍`)
}

run().catch(error => {
    console.error('😞 Failed to generate PDF report:', error)
    process.exitCode = 1
})
