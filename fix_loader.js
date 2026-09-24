const fs = require('fs');
const path = require('path');

function walk(dir) {
  let r = [];
  for (const f of fs.readdirSync(dir)) {
    const full = path.join(dir, f);
    if (fs.statSync(full).isDirectory()) r = r.concat(walk(full));
    else if (f.endsWith('.dart')) r.push(full);
  }
  return r;
}

let fixed = 0;
for (const f of walk('C:/Users/George.Macharia/jaba-waba-app/lib/screens')) {
  let t = fs.readFileSync(f, 'utf8');
  if (t.includes('CircularProgressIndicator(color: kPrimary)') && t.includes('Center(child:')) {
    if (!t.includes('jaba_loader.dart')) {
      t = t.replace("import '../../theme.dart';", "import '../../theme.dart';\nimport '../../widgets/jaba_loader.dart';");
    }
    t = t.replace(/const Center\(child: CircularProgressIndicator\(color: kPrimary\)\)/g, 'const JabaLoader()');
    t = t.replace(/Center\(child: CircularProgressIndicator\(color: kPrimary\)\)/g, 'const JabaLoader()');
    fs.writeFileSync(f, t, 'utf8');
    fixed++;
    console.log('Fixed:', path.basename(f));
  }
}
console.log('Total:', fixed);
