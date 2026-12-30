import { Locator } from "playwright";

// Shared reading of a form field's client-side validation state, for the
// front-end validation module Peracto storefronts render (built against
// Watco WAT-389, 2026-12-22, but nothing here is Watco-specific).
//
// The markup it expects (confirmed live on the WAT-389 feature site):
//   <input id="x" class="form-control is-invalid" aria-invalid="true"
//          aria-describedby="x_error">
//   <div class="invalid-feedback d-block" id="x_error">This field is required</div>
// Fields without an id (Watco's product quantity) have no aria-describedby
// to follow, so the error is looked up as the nearest .invalid-feedback
// around the field instead. The form-level "Please correct the errors above"
// message ([data-form-submit-error]) also carries .invalid-feedback and is
// never treated as a field's own error.

export type FieldValidationState = {
    invalid: boolean;
    errorText: string;
    errorVisible: boolean;
    errorId: string;
    borderColor: string;
    backgroundImage: string;
    neutralBackgroundImage: string;
};

export const readFieldValidationState = async (field: Locator): Promise<FieldValidationState> =>
    field.first().evaluate((el: Element) => {
        const isShown = (node: Element | null) => {
            if (!node) return false;
            const style = getComputedStyle(node);
            return node.getClientRects().length > 0 && style.visibility !== "hidden" && style.display !== "none";
        };
        const notFormLevel = (node: Element | null) => node && !node.hasAttribute("data-form-submit-error") ? node : null;

        let error: Element | null = null;
        const describedBy = el.getAttribute("aria-describedby");
        if (describedBy) {
            for (const id of describedBy.split(/\s+/)) {
                const candidate = notFormLevel(document.getElementById(id));
                if (candidate && candidate.classList.contains("invalid-feedback")) { error = candidate; break; }
            }
        }
        if (!error && el.id) {
            error = notFormLevel(document.getElementById(`${el.id}_error`));
        }
        if (!error) {
            // Nearest wrapper (up to 3 levels) that holds an error message,
            // stopping before any wrapper that also holds another field, so
            // a neighbouring field's error is never read as this one's.
            const isOtherField = (node: Element) => node !== el && node.matches("input:not([type=hidden]), select, textarea");
            let ancestor: Element | null = el.parentElement;
            for (let depth = 0; ancestor && depth < 3 && !error; depth++, ancestor = ancestor.parentElement) {
                if ([...ancestor.querySelectorAll("input, select, textarea")].some(isOtherField)) break;
                error = [...ancestor.querySelectorAll(".invalid-feedback")]
                    .find((node) => !node.hasAttribute("data-form-submit-error")) ?? null;
            }
        }

        const style = getComputedStyle(el);
        // The same element without its invalid state, to tell an error icon
        // apart from a background image the field always has (a select's
        // dropdown arrow). The clone sits beside the field so it picks up
        // the same CSS context, then is removed straight away.
        const clone = el.cloneNode(false) as HTMLElement;
        clone.classList.remove("is-invalid");
        clone.removeAttribute("aria-invalid");
        clone.removeAttribute("id");
        clone.removeAttribute("name");
        clone.style.position = "absolute";
        clone.style.visibility = "hidden";
        el.parentElement?.appendChild(clone);
        const neutralBackgroundImage = getComputedStyle(clone).backgroundImage;
        clone.remove();

        return {
            invalid: el.getAttribute("aria-invalid") === "true" || el.classList.contains("is-invalid"),
            errorText: (error?.textContent ?? "").replace(/\s+/g, " ").trim(),
            errorVisible: isShown(error) && (error?.textContent ?? "").trim() !== "",
            errorId: error?.id ?? "",
            borderColor: style.borderTopColor,
            backgroundImage: style.backgroundImage,
            neutralBackgroundImage,
        };
    });

export const describeFieldState = (state: FieldValidationState): string =>
    `invalid=${state.invalid}, error ${state.errorVisible ? `shown "${state.errorText}"` : state.errorText ? `hidden "${state.errorText}"` : "absent"}`;

// "Red" as the validation styling renders it (Watco: rgb(227, 3, 3);
// Bootstrap's default #dc3545 also passes).
export const isRedColour = (colour: string): boolean => {
    const match = colour.match(/rgba?\((\d+),\s*(\d+),\s*(\d+)/);
    if (!match) return false;
    const [r, g, b] = match.slice(1).map(Number);
    return r >= 150 && g <= 60 && b <= 60;
};

const countImages = (backgroundImage: string) => (backgroundImage.match(/url\(/g) ?? []).length;

// An error icon is a background image the field only has while invalid.
export const hasErrorIcon = (state: FieldValidationState): boolean =>
    countImages(state.backgroundImage) > countImages(state.neutralBackgroundImage);

// WCAG 2 relative luminance contrast ratio between two rgb()/rgba() colours.
export const contrastRatio = (foreground: string, background: string): number => {
    const luminance = (colour: string) => {
        const match = colour.match(/rgba?\(([\d.]+),\s*([\d.]+),\s*([\d.]+)/);
        if (!match) throw new Error(`Cannot parse colour "${colour}"`);
        const [r, g, b] = match.slice(1).map((v) => {
            const c = Number(v) / 255;
            return c <= 0.03928 ? c / 12.92 : ((c + 0.055) / 1.055) ** 2.4;
        });
        return 0.2126 * r + 0.7152 * g + 0.0722 * b;
    };
    const [light, dark] = [luminance(foreground), luminance(background)].sort((a, b) => b - a);
    return (light + 0.05) / (dark + 0.05);
};

// The fields of a form that take part in validation: visible inputs,
// selects and textareas plus checkboxes (often visually replaced by a
// custom control), skipping hidden inputs, the honeypot (.disnone) and
// reCAPTCHA's own textarea. Runs inside the page.
export const validatableFieldsScript = (formEl: Element): Element[] =>
    [...formEl.querySelectorAll("input, select, textarea")].filter((el) => {
        const input = el as HTMLInputElement;
        if (input.type === "hidden" || input.type === "submit" || input.type === "button") return false;
        if (el.closest(".disnone") || input.name === "g-recaptcha-response") return false;
        if (input.type === "checkbox") return true;
        return el.getClientRects().length > 0;
    });
