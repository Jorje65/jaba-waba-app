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
let totalFixed = 0;

for (const f of walk(base)) {
  let t = fs.readFileSync(f, 'utf8');
  let changed = false;

  // Replace kWhite in BoxDecoration color (card/container backgrounds)
  // But NOT when inside TextStyle or as text foreground color
  const lines = t.split('\n');
  for (let i = 0; i < lines.length; i++) {
    const line = lines[i];
    
    // Skip if this is a TextStyle color, Icon color, or foreground color
    if (line.includes('TextStyle') || line.includes('Icon(') || line.includes('foregroundColor') || 
        line.includes('child: Text') || line.includes('style:') && line.includes('color: kWhite')) {
      // Check if it's definitely text color - skip
      if (line.match(/TextStyle\([^)]*color: kWhite/) || line.match(/Text\([^)]*color: kWhite/) ||
          line.match(/style:.*color: kWhite/) || line.match(/Icon\([^)]*color: kWhite/)) {
        continue;
      }
    }
    
    // Replace in BoxDecoration context
    if (line.includes('BoxDecoration') && line.includes('color: kWhite')) {
      lines[i] = line.replace(/color: kWhite/g, 'color: Theme.of(context).brightness == Brightness.dark ? const Color(0xFF1E1E2A) : kWhite');
      changed = true;
    }
    // Replace standalone container color: kWhite (not in TextStyle)
    else if (line.includes('color: kWhite') && !line.includes('TextStyle') && !line.includes('Text(') && 
             !line.includes('Icon(') && !line.includes('style:') && !line.includes('foreground')) {
      // Check context - is this a decoration/container background?
      const prev5 = lines.slice(Math.max(0, i-5), i).join(' ');
      if (prev5.includes('decoration') || prev5.includes('Container') || prev5.includes('BoxDecoration') || 
          prev5.includes('Scaffold') || line.includes('backgroundColor')) {
        lines[i] = line.replace(/color: kWhite([,\)])/g, 'color: Theme.of(context).brightness == Brightness.dark ? const Color(0xFF1E1E2A) : kWhite$1');
        changed = true;
      }
    }
    // Replace backgroundColor: kWhite
    else if (line.includes('backgroundColor: kWhite')) {
      lines[i] = line.replace(/backgroundColor: kWhite/g, 'backgroundColor: Theme.of(context).brightness == Brightness.dark ? const Color(0xFF1E1E2A) : kWhite');
      changed = true;
    }
  }

  if (changed) {
    fs.writeFileSync(f, lines.join('\n'), 'utf8');
    totalFixed++;
    console.log('Fixed:', path.relative(base, f));
  }
}

console.log('\nTotal files fixed:', totalFixed);
