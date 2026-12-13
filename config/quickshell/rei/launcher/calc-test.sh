#!/usr/bin/env bash
# Self-check for Calc.js (needs node): bash launcher/calc-test.sh
set -euo pipefail
dir=$(dirname "$0"); tmp=$(mktemp --suffix .mjs); trap 'rm -f "$tmp"' EXIT
{ sed 1d "$dir/Calc.js"; echo 'export { calc };'; } > "$tmp"
# shellcheck disable=SC2016 # JavaScript, not shell
node --input-type=module -e '
const { calc } = await import(process.argv[1]);
const cases = {
    "= 1920 * 0.75": "1440", "(1080 / 1.25) + 20": "884", "256 mb to gb": "0.256 GB",
    "1080 px": "67.5 rem  ·  810 pt", "72 f to c": "22.2222 °C", "100 c": "212 °F", "1 gib in mb": "1073.74 MB",
    "2^10": "1024", "-3+5": "2", "sqrt(16)*2": "8", "= pi": "3.14159265359", "10 % 3": "1",
    "firefox": null, "1080": null, "c": null, "kitty": null, "vs code": null, "5 kg to km": null, "2 +": null, "= 1/0": null,
};
let failed = 0;
for (const [q, want] of Object.entries(cases)) {
    const got = calc(q)?.text ?? null;
    if (got !== want) { failed++; console.log(`FAIL ${JSON.stringify(q)}: got ${got}, want ${want}`); }
}
console.log(failed ? `${failed} failed` : `all ${Object.keys(cases).length} pass`);
process.exit(failed ? 1 : 0);' "$tmp"
