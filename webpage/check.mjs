// Checks the demo rules, links and outside requests.
//   node check.mjs            while working
//   node check.mjs --launch   also fails while placeholders remain
import assert from "node:assert/strict";
import { existsSync, readFileSync } from "node:fs";
import { createRequire } from "node:module";

const at = (name) => new URL(name, import.meta.url);
const read = (name) => readFileSync(at(name), "utf8");
const { outcome } = createRequire(import.meta.url)("./demo.js");

// Every rule with the VPN on and off, as in docs/DESIGN.md.
const table = [
  ["VPN", true, "tunnel", "Goes through the VPN"],
  ["VPN", false, "closed", "No internet until the VPN is back"],
  ["Normal", true, "open", "Skips the VPN, uses normal Wi-Fi"],
  ["Normal", false, "open", "Uses normal Wi-Fi"],
  ["Block", true, "blocked", "No connections at all"],
  ["Block", false, "blocked", "No connections at all"],
];
for (const [rule, vpnOn, road, text] of table) assert.deepEqual(outcome(rule, vpnOn), { road, text });

// The results written in the page must match, because they show without JavaScript.
const rows = read("index.html").match(/<fieldset[\s\S]*?<\/fieldset>/g);
assert.equal(rows.length, 4);
for (const row of rows) {
  const rule = row.match(/value="(\w+)" checked/)[1];
  const { road, text } = outcome(rule, true);
  assert.equal(row.match(/<output>(.*?)<\/output>/)[1], text);
  assert.equal(row.match(/data-road="(\w+)"/)[1], road);
}

const { redirects } = JSON.parse(read("vercel.json"));
for (const r of redirects) assert.equal(r.permanent, false, `${r.source} must stay changeable`);
const routes = ["/", ...redirects.map((r) => r.source)];
const problems = [];

for (const page of ["index.html", "privacy.html", "404.html"]) {
  const html = read(page);
  for (const [tag, , url] of html.matchAll(/<[^>]*\s(href|src)="([^"]*)"[^>]*>/g)) {
    if (/^https?:/.test(url)) {
      if (!tag.startsWith("<a ")) problems.push(`${page} loads from outside: ${url}`);
    } else if (url.startsWith("#")) {
      if (!html.includes(`id="${url.slice(1)}"`)) problems.push(`${page} has no section ${url}`);
    } else if (!routes.includes(url) && !existsSync(at(url.replace(/^\//, "")))) {
      problems.push(`${page} links to a missing file: ${url}`);
    }
  }
}
for (const [, url] of (read("style.css") + read("fonts.css")).matchAll(/url\("([^"]*)"\)/g)) {
  if (!existsSync(at(url))) problems.push(`style.css uses a missing file: ${url}`);
}
if (!existsSync(at("assets/share.png"))) problems.push("assets/share.png is missing");

if (process.argv.includes("--launch")) {
  if (read("vercel.json").includes("id0000000000")) problems.push("vercel.json: App Store link is a placeholder");
  if (read("index.html").includes("skrrt.example")) problems.push("index.html: site address is a placeholder");
  if (read("privacy.html").includes("<!-- IP SERVICE")) problems.push("privacy.html: the IP service is not named");
}

if (problems.length) {
  console.error(problems.join("\n"));
  process.exit(1);
}
console.log("All checks passed");
