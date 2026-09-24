const fs = require('fs');
const path = require('path');

function walk(dir) {
  let results = [];
  for (const f of fs.readdirSync(dir)) {
    const full = path.join(dir, f);
    if (fs.statSync(full).isDirectory()) results = results.concat(walk(full));
    else if (f.endsWith('.dart')) results.push(full);
  }
  return results;
}

const base = 'C:/Users/George.Macharia/jaba-waba-app/lib';
let fixed = 0;

for (const f of walk(base)) {
  let t = fs.readFileSync(f, 'utf8');
  let changed = false;

  // Fix 1: Remove 'const' before BoxDecoration that now has Theme.of(context)
  if (t.includes('const BoxDecoration') && t.includes('Theme.of(context)')) {
    t = t.replace(/const BoxDecoration\(([^)]*Theme\.of\(context\))/g, 'BoxDecoration($1');
    changed = true;
  }

  // Fix 2: Remove 'const' before Container/widgets that now contain Theme.of
  if (t.includes('const Container') && t.includes('Theme.of(context)')) {
    t = t.replace(/const Container\(([^;]*Theme\.of\(context\))/gs, 'Container($1');
    changed = true;
  }

  // Fix 3: In lines with "const" keyword before a widget tree containing our fix
  // Just remove 'const' from any line that has both 'const' and 'Theme.of(context)' on it
  const lines = t.split('\n');
  for (let i = 0; i < lines.length; i++) {
    if (lines[i].includes('const') && lines[i].includes('Theme.of(context)')) {
      lines[i] = lines[i].replace(/\bconst\s+/g, '');
      changed = true;
    }
  }
  t = lines.join('\n');

  if (changed) {
    fs.writeFileSync(f, t, 'utf8');
    fixed++;
    console.log('Fixed const:', path.basename(f));
  }
}

console.log('Fixed', fixed, 'files');
