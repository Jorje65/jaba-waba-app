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

const base = 'C:/Users/George.Macharia/jaba-waba-app/lib/screens';
let fixed = 0;

for (const f of walk(base)) {
  let content = fs.readFileSync(f, 'utf8');
  
  // Replace any remaining garbled emoji patterns with safe alternatives
  if (content.match(/[\u00c0-\u00c3][\u00b0-\u00bf\u0178\u0152\u0153\u02dc]/)) {
    // Replace all garbled emoji strings in quotes with safe text
    content = content.replace(/'[\u00c0-\u00ff][\u0080-\u017f]{1,6}'/g, "'*'");
    content = content.replace(/"[\u00c0-\u00ff][\u0080-\u017f]{1,6}"/g, '"*"');
    fs.writeFileSync(f, content, 'utf8');
    fixed++;
    console.log('Fixed:', path.basename(f));
  }
}

console.log('Total:', fixed);
