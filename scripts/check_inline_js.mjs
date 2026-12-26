// Every inline script of the built site must parse.
//
// _layouts/compress.html joins the lines of a page, so a `//` comment in an inline script
// comments out everything after it: the script dies in silence and the page still looks fine.
// That is how /fitness/ lost its charts. html-proofer does not look inside scripts.
//
//   node scripts/check_inline_js.mjs _site      # exit 1 if a script does not parse
//
// Node standard library only.

import { readdirSync, readFileSync } from 'node:fs';
import { join, relative } from 'node:path';
import vm from 'node:vm';

const root = process.argv[2] || '_site';
const SCRIPT = /<script\b([^>]*)>([\s\S]*?)<\/script>/gi;
const verdicts = new Map(); // the shared scripts are the same on every page: parse them once
let pages = 0;
let failures = 0;

function parseError(code) {
  if (!verdicts.has(code)) {
    let error = null;
    try {
      new vm.Script(code);
    } catch (e) {
      error = e.message;
    }
    verdicts.set(code, error);
  }
  return verdicts.get(code);
}

for (const entry of readdirSync(root, { recursive: true, withFileTypes: true })) {
  if (!entry.isFile() || !entry.name.endsWith('.html')) continue;
  const file = join(entry.parentPath, entry.name);
  pages += 1;
  for (const [, attributes, code] of readFileSync(file, 'utf8').matchAll(SCRIPT)) {
    if (/\bsrc\s*=/i.test(attributes)) continue;
    const type = (attributes.match(/\btype\s*=\s*["']?([^"'\s>]+)/i) || [])[1];
    if (type && !/javascript/i.test(type)) continue; // JSON-LD and other data blocks
    const error = parseError(code);
    if (error) {
      failures += 1;
      console.error(`${relative(root, file)}: ${error}\n  ${code.trim().slice(0, 120)}`);
    }
  }
}

if (pages === 0) {
  console.error(`No HTML page under ${root}: build the site first.`);
  process.exit(1);
}
console.log(`${pages} pages, ${verdicts.size} distinct inline scripts, ${failures} that do not parse.`);
process.exit(failures ? 1 : 0);
