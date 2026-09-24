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

// For files with static methods that can't access context,
// replace Theme.of(context) with a simple null-safe approach
// that uses kWhite as default (the theme's cardTheme handles the rest)
for (const f of walk(base)) {
  let t = fs.readFileSync(f, 'utf8');
  
  // Check if file has static methods using Theme.of(context)
  if (t.includes('static') && t.includes('Theme.of(context)')) {
    // In static methods, we can't use context. Replace with just removing the white bg
    // and letting the parent handle it, or use a simple null
    t = t.replace(
      /static Widget [^}]+Theme\.of\(context\)\.brightness == Brightness\.dark \? const Color\(0xFF1E1E2A\) : kWhite/g,
      (match) => match.replace(
        /Theme\.of\(context\)\.brightness == Brightness\.dark \? const Color\(0xFF1E1E2A\) : kWhite/g,
        'null'
      )
    );
    fs.writeFileSync(f, t, 'utf8');
    console.log('Fixed static context:', path.basename(f));
  }
}

console.log('Done');
