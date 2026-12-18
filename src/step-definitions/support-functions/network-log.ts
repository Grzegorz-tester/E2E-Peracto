import { BrowserContext, Request, Response } from "playwright";

// NETWORK_LOG_URL_PATTERN (a regex, set per project in env/<PROJECT>_<ENV>.env)
// records every matching request the page makes during a scenario, and the
// After hook attaches the log to the report only when the scenario fails.
// Added 2026-12-08 for Intapart's intermittent Add to basket refusal (no
// popup, empty basket, PDP says In stock), which no screenshot or headed run
// could explain: the next failure shows what the basket API actually did.
// Off unless the env var is set.

export type NetworkLogEntry = {
    at: number;
    step: string;
    method: string;
    url: string;
    status: number | string;
    requestBody: string;
    responseBody: string;
};

const MAX_BODY = 1500;
const MAX_ENTRIES = 200;
// Never let a credential or token reach the report, whatever the pattern matches.
const SECRET_KEYS = /("(?:[a-z_]*password[a-z_]*|token|refresh_token|access_token|authorization|cardNumber|cvv|securityCode)"\s*:\s*)"[^"]*"/gi;

const redact = (text: string): string => text.replace(SECRET_KEYS, '$1"[redacted]"');

const clip = (text: string): string => {
    const clean = redact(text.replace(/\s+/g, ' ').trim());
    return clean.length > MAX_BODY ? `${clean.slice(0, MAX_BODY)}... [${clean.length - MAX_BODY} more chars]` : clean;
};

export class NetworkLog {
    readonly entries: NetworkLogEntry[] = [];
    private readonly started = Date.now();

    constructor(private readonly pattern: RegExp, private readonly currentStep: () => string) {}

    attachTo(context: BrowserContext): void {
        // Recorded when SENT, so a request still waiting for its response when
        // the scenario fails shows up as "no response yet" instead of missing.
        const pending = new Map<Request, NetworkLogEntry>();
        context.on('request', (request) => {
            if (!this.pattern.test(request.url()) || request.method() === 'OPTIONS') return;
            if (this.entries.length >= MAX_ENTRIES) this.entries.shift();
            const entry: NetworkLogEntry = {
                at: Date.now() - this.started,
                step: this.currentStep(),
                method: request.method(),
                url: request.url().split('?')[0],
                status: 'no response yet',
                requestBody: clip(request.postData() ?? ''),
                responseBody: '',
            };
            this.entries.push(entry);
            pending.set(request, entry);
        });
        context.on('response', async (response: Response) => {
            const entry = pending.get(response.request());
            if (!entry) return;
            pending.delete(response.request());
            entry.status = response.status();
            try { entry.responseBody = clip(await response.text()); } catch { entry.responseBody = '(body unavailable)'; }
        });
        context.on('requestfailed', (request) => {
            const entry = pending.get(request);
            if (!entry) return;
            pending.delete(request);
            entry.status = `FAILED (${request.failure()?.errorText ?? 'unknown'})`;
        });
    }

    format(): string {
        const lines = this.entries.map((e) => [
            `+${(e.at / 1000).toFixed(1)}s ${e.method} ${e.status} ${e.url}`,  // time the request was sent
            `  during step: ${e.step || '(scenario setup)'}`,
            e.requestBody ? `  request: ${e.requestBody}` : '',
            e.responseBody ? `  response: ${e.responseBody}` : '',
        ].filter(Boolean).join('\n'));
        return `NETWORK LOG (${this.pattern}), ${this.entries.length} request(s):\n\n${lines.join('\n\n')}`;
    }
}

export const networkLogPattern = (raw: string): RegExp | undefined => (raw.trim() ? new RegExp(raw.trim(), 'i') : undefined);
