.pragma library
// Launcher calculator: arithmetic and unit conversion, parsed here (no eval).
//   calc("= 1920 * 0.75")      -> { text: "1440", detail: "1920 * 0.75" }
//   calc("256 mb to gb")       -> { text: "0.256 GB", ... }
//   calc("72 f to c"), calc("1080 px")
// Returns null when the query is not a calculation, so app search goes on as usual.

const functions = {
    sqrt: Math.sqrt, abs: Math.abs, round: Math.round, floor: Math.floor, ceil: Math.ceil,
    sin: Math.sin, cos: Math.cos, tan: Math.tan, ln: Math.log, log: Math.log10, exp: Math.exp
};
const constants = { pi: Math.PI, e: Math.E };

// Units: category, factor to the category's base unit (temperatures convert separately).
const units = {
    b: ["data", 1], kb: ["data", 1e3], mb: ["data", 1e6], gb: ["data", 1e9], tb: ["data", 1e12],
    kib: ["data", 1024], mib: ["data", 1024 ** 2], gib: ["data", 1024 ** 3], tib: ["data", 1024 ** 4],
    mm: ["length", 1e-3], cm: ["length", 1e-2], m: ["length", 1], km: ["length", 1e3],
    in: ["length", 0.0254], ft: ["length", 0.3048], yd: ["length", 0.9144], mi: ["length", 1609.344],
    // CSS units: 96 px per inch, 72 pt per inch, 16 px per rem.
    px: ["length", 0.0254 / 96], pt: ["length", 0.0254 / 72], rem: ["length", 0.0254 / 6],
    g: ["mass", 1], kg: ["mass", 1e3], lb: ["mass", 453.59237], oz: ["mass", 28.349523125],
    ms: ["time", 1e-3], s: ["time", 1], min: ["time", 60], h: ["time", 3600], d: ["time", 86400],
    ml: ["volume", 1e-3], l: ["volume", 1], gal: ["volume", 3.785411784],
    c: ["temp", 0], f: ["temp", 0], k: ["temp", 0]
};
const aliases = { byte: "b", bytes: "b", sec: "s", secs: "s", hr: "h", hrs: "h", hour: "h", hours: "h",
    mins: "min", minute: "min", minutes: "min", day: "d", days: "d", kgs: "kg", lbs: "lb",
    "°c": "c", "°f": "f", celsius: "c", fahrenheit: "f", kelvin: "k" };
// What a lone unit ("1080 px") converts to.
const defaults = { px: ["rem", "pt"], rem: ["px"], pt: ["px"], c: ["f"], f: ["c"], k: ["c"], km: ["mi"], mi: ["km"],
    kg: ["lb"], lb: ["kg"], cm: ["in"], in: ["cm"], m: ["ft"], ft: ["m"], mb: ["mib"], gb: ["gib"], mib: ["mb"], gib: ["gb"],
    g: ["oz"], oz: ["g"], l: ["gal"], gal: ["l"], min: ["s"], h: ["min"], d: ["h"] };
const labels = { b: "B", kb: "KB", mb: "MB", gb: "GB", tb: "TB", kib: "KiB", mib: "MiB", gib: "GiB", tib: "TiB",
    c: "°C", f: "°F", k: "K", l: "L", ml: "mL" };

function unitOf(word) {
    const w = (word || "").toLowerCase();
    const u = aliases[w] ?? w;
    return units[u] ? u : null;
}

// Arithmetic: + - * / % ^, parentheses, unary minus, the functions and constants above.
function evaluate(src) {
    const tokens = src.match(/\d*\.?\d+(?:e[+-]?\d+)?|[a-z]+|\*\*|[-+*/%^()×÷,]/gi);
    if (!tokens || tokens.join("") !== src.replace(/\s+/g, "")) return NaN; // something unknown
    let i = 0;
    const peek = () => tokens[i], next = () => tokens[i++];
    function primary() {
        const t = next();
        if (t === undefined) throw 0;
        if (t === "(") { const v = sum(); if (next() !== ")") throw 0; return v; }
        if (t === "-") return -unary();
        if (t === "+") return unary();
        if (/^[\d.]/.test(t)) return parseFloat(t);
        const name = t.toLowerCase();
        if (name in constants) return constants[name];
        if (name in functions && peek() === "(") { next(); const v = sum(); if (next() !== ")") throw 0; return functions[name](v); }
        throw 0;
    }
    function unary() { return primary(); }
    function power() {
        const base = unary();
        if (peek() === "^" || peek() === "**") { next(); return Math.pow(base, power()); } // right-assoc
        return base;
    }
    function product() {
        let v = power();
        while (["*", "/", "%", "×", "÷"].includes(peek())) {
            const op = next(), r = power();
            v = op === "*" || op === "×" ? v * r : op === "%" ? v % r : v / r;
        }
        return v;
    }
    function sum() {
        let v = product();
        while (peek() === "+" || peek() === "-") v = next() === "+" ? v + product() : v - product();
        return v;
    }
    try {
        const v = sum();
        return i === tokens.length ? v : NaN;
    } catch (e) {
        return NaN;
    }
}

function convert(v, from, to) {
    if (units[from][0] !== units[to][0]) return NaN;
    if (units[from][0] === "temp") {
        const c = from === "c" ? v : from === "f" ? (v - 32) * 5 / 9 : v - 273.15;
        return to === "c" ? c : to === "f" ? c * 9 / 5 + 32 : c + 273.15;
    }
    return v * units[from][1] / units[to][1];
}

// 12 significant digits for arithmetic, 6 for unit conversions.
function format(v, digits) {
    if (!isFinite(v)) return "";
    if (Math.abs(v) >= 1e15 || (v !== 0 && Math.abs(v) < 1e-6)) return v.toExponential(6).replace(/\.?0+e/, "e");
    return String(Number(v.toPrecision(digits || 12)));
}
function label(u) { return labels[u] ?? u; }

function calc(query) {
    let q = query.trim();
    const forced = q.startsWith("=");
    if (forced) q = q.slice(1).trim();
    if (!q) return null;

    // "<expr> <unit> [to|in|as <unit>]"
    const m = q.match(/^(.+?)\s*([a-z°]+)(?:\s+(?:to|in|as)\s+([a-z°]+))?$/i);
    if (m) {
        const from = unitOf(m[2]);
        const value = evaluate(m[1]);
        if (from && isFinite(value)) {
            const targets = m[3] ? [unitOf(m[3])] : (defaults[from] ?? []);
            const parts = targets.filter(t => t).map(t => [format(convert(value, from, t), 6), t])
                .filter(p => p[0]).map(p => p[0] + " " + label(p[1]));
            if (parts.length) return { text: parts.join("  ·  "), copy: parts[0], detail: format(value) + " " + label(from) };
            if (m[3]) return null; // e.g. "5 kg to km"
        }
    }

    // Plain arithmetic: needs an operator, a function or "=", so a bare number stays a search.
    if (!forced && !/[-+*/%^×÷(]/.test(q.replace(/^-/, ""))) return null;
    if (!forced && !/\d/.test(q)) return null;
    const v = evaluate(q);
    if (!isFinite(v)) return null;
    return { text: format(v), copy: format(v), detail: q };
}
