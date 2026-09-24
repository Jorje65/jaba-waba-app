const fs = require('fs');

// Fix home_screen hydration card
let f = 'C:/Users/George.Macharia/jaba-waba-app/lib/screens/home/home_screen.dart';
let t = fs.readFileSync(f, 'utf8');
// Replace the garbled emoji text with water_drop icon
t = t.replace(/const Text\('[^']{1,3}', style: TextStyle\(fontSize: 32\)\)/g, 'const Icon(Icons.water_drop_rounded, size: 32, color: kWhite)');
fs.writeFileSync(f, t, 'utf8');
console.log('Fixed hydration card: water_drop icon');

// Fix promo_banner - ensure 80% Power uses bolt, hydrate uses water_drop
f = 'C:/Users/George.Macharia/jaba-waba-app/lib/screens/home/promo_banner.dart';
t = fs.readFileSync(f, 'utf8');
// The icon map - make sure power=bolt is for 80% card
// Already correct from previous fix, just verify
if (t.includes("case 'power': return Icons.bolt_rounded;")) {
  console.log('80% Power card already uses bolt_rounded');
}
if (t.includes("case 'hydrate': return Icons.water_drop_rounded;")) {
  console.log('Hydrate card already uses water_drop_rounded');
}
