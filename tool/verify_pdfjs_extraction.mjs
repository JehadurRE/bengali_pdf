// Checks the validation PDF with pdf.js (Firefox's viewer) text content.
// Usage: node tool/verify_pdfjs_extraction.mjs <pdf> (needs pdfjs-dist).
import { readFileSync } from 'node:fs';
import { getDocument } from 'pdfjs-dist/legacy/build/pdf.mjs';

const source = readFileSync(new URL('./verify_validation_extraction.py', import.meta.url), 'utf8');
const block = source.slice(source.indexOf('EXPECTED_FRAGMENTS'), source.indexOf(')\n'));
const expected = [...block.matchAll(/"((?:[^"\\]|\\.)*)"/g)].map((m) => JSON.parse(`"${m[1]}"`));

const data = new Uint8Array(readFileSync(process.argv[2]));
const doc = await getDocument({ data, disableFontFace: true }).promise;
const content = await (await doc.getPage(1)).getTextContent();
const text = content.items.map((item) => item.str + (item.hasEOL ? '\n' : '')).join('');
const failures = [];
for (const fragment of expected) {
  const count = text.split(fragment).length - 1;
  if (count !== 1) failures.push(`${JSON.stringify(fragment)} appeared ${count} times`);
}
if (/[\u0000-\u0008\u000e-\u001f]/u.test(text)) failures.push('control characters leaked into text');
if (failures.length) {
  console.log('pdf.js text content failed:');
  for (const failure of failures) console.log(`- ${failure}`);
  console.log(`Extracted text: ${JSON.stringify(text)}`);
  process.exit(1);
}
console.log('pdf.js text content matched every expected Bengali fragment.');
