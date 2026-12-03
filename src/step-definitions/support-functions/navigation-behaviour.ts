import {GlobalConfig, PageId} from "../../env/global";
import {Page} from "playwright";

export const navigateToPage = async (
    page: Page,
    pageId: PageId,
    {pagesConfig, hostsConfig}: GlobalConfig
): Promise<void> => {
    const {
        UI_AUTOMATION_HOST: hostName = 'release_branch',
    } = process.env;

    const hostPath = hostsConfig[`${hostName}`];

    const url = new URL(hostPath);

    const pageConfigItem = pagesConfig[pageId];
    url.pathname = pageConfigItem.route;

    // waitUntil: "load" (Playwright's default) blocks until every
    // subresource finishes, including flaky third-party embeds (newsletter
    // popups, reCAPTCHA, analytics, etc.) - one project's "load" event was
    // observed hanging past 60s on some navigations even though the page
    // itself was fully usable within seconds. "domcontentloaded" only
    // waits for HTML parsing, which is all navigation needs here since
    // every step already waits for its own specific element afterward.
    await page.goto(url.href, { waitUntil: "domcontentloaded", timeout: 60000 });

    // Opt-in per project (SETTLE_AFTER_NAVIGATION=true in its env file):
    // the same bounded wait as the "I wait for the page to settle" step,
    // applied after every page navigation. CONFIRMED live (Insinkerator EU
    // staging, 2026-11-29): the first click after a goto (Menu, Add to
    // Basket, Sign In, quantity "+") was intermittently lost because the
    // page wasn't interactive yet, while a settle before that one click
    // fixed it and the next unwaited click failed instead. Best-effort: a
    // tracker that never goes idle only costs the 8s cap.
    if (process.env.SETTLE_AFTER_NAVIGATION === "true") {
        await page.waitForLoadState("networkidle", { timeout: 8000 }).catch(() => {});
        await new Promise((resolve) => setTimeout(resolve, 1000));
    }
};

const pathMatchesPageId = (
    path: string,
    pageId: PageId,
    {pagesConfig}: GlobalConfig
): boolean => {
    const pagesRegexString = pagesConfig[pageId].regex

    const pageRegex = new RegExp(pagesRegexString);

    return pageRegex.test(path);
}

export const currentPathMatchesPageId = (
    page: Page,
    pageId: PageId,
    globalConfig: GlobalConfig,
): boolean => {
    const {pathname: currentPath} = new URL(page.url());

    console.log("currentPath ", currentPath)

    return pathMatchesPageId(currentPath, pageId, globalConfig);
}

export const getCurrentPageId = (
    page: Page,
    globalConfig: GlobalConfig,
): PageId => {
    const {pagesConfig} = globalConfig;

    const pageConfigPageIds = Object.keys(pagesConfig);

    const {pathname: currentPath} = new URL(page.url());

    console.log("pathname ", currentPath)

    const currentPageId = pageConfigPageIds.find(pageId =>
        pathMatchesPageId(currentPath, pageId, globalConfig));

    if (!currentPageId) {
        throw Error(
            `Failed to find page name from current route: ${currentPath}, 
            possible pages: ${JSON.stringify(pagesConfig)}`
        );
    }
    return currentPageId;
}

// Temporary functions till I figure out how to create a regex for the page url
const routeMatchesPageIdRoute = (
    path: string,
    pageId: PageId,
    {pagesConfig}: GlobalConfig
): boolean => {
    return pagesConfig[pageId].route === path;
}
export const currentPathMatchesPageIdRoute = (
    page: Page,
    pageId: PageId,
    globalConfig: GlobalConfig,
): boolean => {
    const {pathname: currentPath} = new URL(page.url());

    console.log("currentPath ", currentPath)

    return routeMatchesPageIdRoute(currentPath, pageId, globalConfig);
}