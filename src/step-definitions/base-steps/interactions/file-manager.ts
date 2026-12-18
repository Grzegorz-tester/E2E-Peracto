import { When, Then } from "@cucumber/cucumber";
import path from "path";
import { FrameLocator } from "playwright";
import { ElementKey } from "../../../env/global";
import { getElementLocator } from "../../support-functions/web-element-helper";
import { waitFor } from "../../support-functions/wait-for-behaviour";
import { ScenarioWorld } from "../../setup/world";

// The File Manager nav item (by the account name in Peracto Admin's left
// nav) opens a classic CKFinder file browser. An earlier live check found
// it absent on Carbon Admin and concluded it wasn't part of the common
// Peracto Admin boilerplate - that finding turned out to be stale:
// re-verified live 2026-09-10 and found it genuinely present and working
// on Carbon Admin too (as well as MIPA and Andy Thornton), so the feature
// file using these steps now lives in the shared CARBON_ADMIN_SHARED_features suite, not
// a project-specific path.
//
// CKFinder renders inside a real <iframe> - Playwright can drive it via
// frameLocator - but that iframe's own src attribute stays empty the
// whole time (confirmed live: CKFinder writes its UI into the frame's
// document via JS rather than ever navigating it to a URL). Every step
// below goes through page.frameLocator("iframe") for that reason; none of
// this repo's generic mapping-driven steps can reach inside an iframe, so
// only the nav button that OPENS the widget (still on the real page) goes
// through the normal getElementLocator/mapping route.
When(/^I open the File Manager$/, async function (this: ScenarioWorld) {
    const { screen: { page }, globalConfig } = this;

    const elementIdentifier = getElementLocator(page, "File Manager", globalConfig);
    await page.click(elementIdentifier);

    // Toolbar readiness is the real "it's usable" signal - CKFinder's own
    // async Init/GetFolders/GetFiles connector calls (confirmed live) mean
    // the iframe exists well before its UI is actually interactive.
    await page.frameLocator("iframe").locator("[data-ckf-name='Upload']")
        .waitFor({ state: "visible", timeout: 15000 });
});

// CKFinder opens on whichever resource type the backend lists first, and a
// tenant can add its own restricted types. CONFIRMED live (INSINKERATOR_ADMIN
// staging, 2026-11-11): it opens on "3D Models" (allowedExtensions: glb only),
// so every .txt/.png upload came back "Uploaded files: 0 of 1" and never
// appeared - it looked like staging slowness for two runs. The connector's
// Init lists Files (txt, png, ...), Images and 3D Models. When the active
// type is not one of the two standard ones, go up to the root ("/" crumb)
// and open "Files". Tenants that already open on Files or Images are left
// exactly as before.
async function ensureStandardResourceType(fl: FrameLocator): Promise<void> {
    const activeCrumb = fl.locator("a.ui-btn-active[data-ckf-path]").first();
    if (!(await activeCrumb.count())) return;
    const activePath = (await activeCrumb.getAttribute("data-ckf-path")) ?? "";
    const resourceType = activePath.split(":")[0];
    if (!resourceType || resourceType === "Files" || resourceType === "Images") return;

    await fl.getByText("/", { exact: true }).first().click();
    const filesEntry = fl.getByText("Files", { exact: true }).first();
    const target = (await filesEntry.waitFor({ state: "visible", timeout: 15000 }).then(() => true).catch(() => false))
        ? "Files"
        : resourceType;
    // No "Files" type at all: the tenant names its general-purpose type
    // differently. CONFIRMED live (ANDY_THORNTON_ADMIN staging, 2026-12-15):
    // the types are "Content" (txt, png, pdf, ...) and "Products" (images
    // only), and leaving the widget on the root listing removed the Upload
    // button, so all three upload scenarios timed out. Go back into the type
    // it opened on rather than stranding it at the root.
    await fl.getByText(target, { exact: true }).first().dblclick();
    await fl.locator(`a.ui-btn-active[data-ckf-path^='${target}:']`).first()
        .waitFor({ state: "visible", timeout: 15000 });
}

// CKFinder never overwrites on upload: a second "x.png" lands as "x(1).png",
// then "x(2).png". Confirmed live on Insinkerator staging 2026-12-09: one
// failed run left "velstar-test-file-manager-upload.png" behind, every later
// upload became "(1)", "(2)", "(3)", and the upload/"should list" checks
// quietly matched the STALE file, so they passed without the new upload being
// tested at all. These helpers match a fixture's file and all its numbered
// copies so leftovers can be cleared before uploading.
function fixtureCopiesPattern(fileName: string): RegExp {
    const ext = path.extname(fileName);
    const base = fileName.slice(0, fileName.length - ext.length);
    const esc = (v: string) => v.replace(/[.*+?^${}()|[\]\\]/g, "\\$&");
    return new RegExp(`^\\s*${esc(base)}(\\(\\d+\\))?${esc(ext)}`);
}

// Selects one file and deletes it through the confirm dialog. The toolbar
// only grows its DeleteFiles button once a file is selected, and a click on
// the file right after the listing re-renders (e.g. just after an upload)
// can be dropped, which used to leave the step waiting for DeleteFiles until
// the 20s step timeout (Insinkerator staging 2026-12-09). Re-click the file
// until DeleteFiles shows instead of clicking once.
async function deleteFileItem(fl: FrameLocator, item: ReturnType<FrameLocator["locator"]>, label: string): Promise<void> {
    const deleteButton = fl.locator("[data-ckf-name='DeleteFiles']");
    await waitFor(async () => {
        await item.click({ timeout: 3000 }).catch(() => {});
        return deleteButton.isVisible({ timeout: 1000 }).catch(() => false);
    }, { expected: `File Manager to offer Delete after selecting "${label}"`, timeout: 15000 });
    await deleteButton.click();

    const dialog = fl.locator("[role='dialog']");
    await dialog.waitFor({ state: "visible", timeout: 10000 });
    await dialog.locator("button", { hasText: "OK" }).click();
}

// Fixture files live once under src/features/fixtures/, same convention as
// the page-level "I upload the ... file to the ... input" step
// (file-upload.ts) - reusable test data rather than duplicated per project.
// Longer than the default step timeout: clearing a backlog of leftovers
// deletes several files before the upload itself.
When(/^I upload the "([^"]*)" file to the File Manager$/, { timeout: 90000 }, async function (this: ScenarioWorld, fixtureFile: string) {
    const { screen: { page } } = this;
    const filePath = path.join(process.cwd(), "src/features/fixtures", fixtureFile);
    const fl = page.frameLocator("iframe");

    await ensureStandardResourceType(fl);

    // Clear leftovers of this fixture (from an earlier run that failed
    // before its delete step) so the upload keeps its exact name and the
    // checks below can only match the file uploaded now. Staging-only:
    // every scenario using this step requires a staging admin.
    // The listing renders asynchronously after the widget (or a resource
    // type switch) opens: counting straight away saw an empty folder
    // (confirmed live 2026-12-09). Best-effort, since a genuinely empty
    // folder never shows an item.
    await fl.locator(".ckf-file-item").first().waitFor({ state: "visible", timeout: 10000 }).catch(() => {});
    const leftovers = fl.locator(".ckf-file-item").filter({ hasText: fixtureCopiesPattern(path.basename(fixtureFile)) });
    while (await leftovers.count() > 0) {
        const leftover = leftovers.first();
        const label = ((await leftover.textContent()) ?? "").trim();
        console.log(`File Manager: deleting leftover test file before upload: ${label}`);
        const before = await leftovers.count();
        await deleteFileItem(fl, leftover, label);
        await waitFor(async () => (await leftovers.count()) < before, { expected: `leftover "${label}" to be removed from the File Manager`, timeout: 10000 });
    }

    await fl.locator("[data-ckf-name='Upload']").click();

    const fileInput = fl.locator("input[type='file']");
    await fileInput.waitFor({ state: "attached", timeout: 10000 });
    await fileInput.setInputFiles(filePath);

    // The real completion signal is the uploaded file's own name appearing
    // in the listing, not CKFinder's "Upload finished!" toast text -
    // confirmed live that wording is exactly what a future re-skin or
    // translation would change first, and it disappears on its own shortly
    // after, unlike the listing entry.
    const fileName = path.basename(fixtureFile);
    await fl.getByText(fileName, { exact: true }).first().waitFor({ state: "visible", timeout: 15000 });

    // Close the upload panel so later steps (selecting a row, deleting)
    // aren't blocked by it - confirmed live it stays open until dismissed.
    // Best-effort and picks the first VISIBLE match rather than just the
    // first match: confirmed live there can be more than one "Close" text
    // node in this widget with only one of them actually visible/
    // clickable, and dismissing this panel isn't itself part of what any
    // scenario asserts on, so a failure here shouldn't fail the whole
    // upload.
    const closeCandidates = fl.locator("[data-ckf-name='Close']").or(fl.getByText("Close", { exact: true }));
    const closeCandidateCount = await closeCandidates.count();
    for (let i = 0; i < closeCandidateCount; i++) {
        const candidate = closeCandidates.nth(i);
        if (await candidate.isVisible().catch(() => false)) {
            await candidate.click({ timeout: 5000 }).catch(() => {});
            break;
        }
    }
});

Then(/^the File Manager should\s*(not)?\s*list a file named "([^"]*)"$/, async function (this: ScenarioWorld, negate: string, fileName: string) {
    const { screen: { page } } = this;
    const fl = page.frameLocator("iframe");

    await waitFor(async () => {
        const count = await fl.getByText(fileName, { exact: true }).count();
        return (count > 0) === !negate;
    }, {
        expected: `File Manager to ${negate ? "not " : ""}list a file named "${fileName}"`,
    });
});

// Generic counterpart to "I open the File Manager" - for the SAME
// CKFinder widget opened from a form field's own "Browse" button (its
// real-world use as an image picker) rather than the standalone top-nav
// File Manager button. Parameterised on the trigger's mapping key since
// this shape is reusable anywhere a form embeds one of these (confirmed
// live at least on Category's "Main Image"/"Secondary Image" fields and
// a Page's "Content Image" field) - not fixed to one project/field.
When(/^I click on the "([^"]*)" button, opening an image picker$/, async function (this: ScenarioWorld, elementKey: ElementKey) {
    const { screen: { page }, globalConfig } = this;

    const elementIdentifier = getElementLocator(page, elementKey, globalConfig);
    await page.click(elementIdentifier);

    await page.frameLocator("iframe").locator("[data-ckf-name='Upload']")
        .waitFor({ state: "visible", timeout: 15000 });
});

// Selects an existing file already in the File Manager and confirms the
// selection via CKFinder's own "Choose" toolbar button (appears once a
// file is selected - confirmed live distinct from "DeleteFiles"/etc.,
// the button this picker mode specifically adds to hand the selection
// back to whatever host field opened it).
When(/^I choose the "([^"]*)" file in the image picker$/, async function (this: ScenarioWorld, fileName: string) {
    const { screen: { page } } = this;
    const fl = page.frameLocator("iframe");

    await fl.getByText(fileName, { exact: true }).first().click();
    await fl.locator("[data-ckf-name='Choose']").click();
});

// Confirmed live: scoping the confirm click to the dialog's own
// role="dialog" container matters - a page-wide text/button locator for
// "OK" can resolve to the still-open, overlay-blocked toolbar Delete
// button instead of the actual confirm button, which then hangs retrying
// against an element a CKFinder popup screen is intercepting.
When(/^I delete the "([^"]*)" file from the File Manager$/, async function (this: ScenarioWorld, fileName: string) {
    const { screen: { page } } = this;
    const fl = page.frameLocator("iframe");

    const item = fl.locator(".ckf-file-item").filter({ has: fl.getByText(fileName, { exact: true }) }).first();
    await deleteFileItem(fl, item, fileName);

    // Wait for the file to actually leave the listing: image-picker.feature
    // ends on this step with no follow-up assertion, and the browser closed
    // before the delete landed, leaving the file behind every run
    // (confirmed live 2026-12-09).
    await waitFor(async () => (await fl.getByText(fileName, { exact: true }).count()) === 0, {
        expected: `File Manager to no longer list "${fileName}" after deleting it`,
    });
});
