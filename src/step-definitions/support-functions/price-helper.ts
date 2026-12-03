// Currency-symbol-agnostic and decimal/thousands-separator-agnostic - shared
// by every step that needs to compare prices (basket totals, PLP card
// prices), since different storefronts in this framework format prices
// differently even though the underlying testids/selectors are the same
// shape ("£1,234.56" vs "1.234,56 €" etc).
//
// Prices of 1000+ can also use a space (often a non-breaking or narrow
// no-break space) as the thousands separator, e.g. "1 014,45 €" - CONFIRMED
// live on Insinkerator EU production (2026-11-30), where the plain
// [\d.,]*\d pattern read it as "1". A space only counts as a separator
// when exactly 3 digits follow it.
export const parsePrice = (text: string | null): number => {
    const match = text?.match(/\d{1,3}(?:[\s\u00a0\u202f]\d{3})+(?:[.,]\d+)?|[\d.,]*\d/);
    if (!match) {
        throw new Error(`Could not parse a price out of "${text}"`);
    }
    const raw = match[0].replace(/[\s\u00a0\u202f]/g, "");
    const lastComma = raw.lastIndexOf(",");
    const lastDot = raw.lastIndexOf(".");
    const normalized = lastComma > lastDot
        ? raw.replace(/\./g, "").replace(",", ".")
        : raw.replace(/,/g, "");
    return parseFloat(normalized);
};
