const fs = require('fs');
const f = 'C:/Users/George.Macharia/jaba-waba-app/lib/screens/home/promo_banner.dart';
let t = fs.readFileSync(f, 'utf8');

// Replace all emoji field values with unique keys
const lines = t.split('\n');
const newKeys = ['delivery', 'blend', 'refer', 'wellness', 'power', 'fresh', 'hydrate', 'sunrise', 'detox', 'bundle', 'energy'];
let idx = 0;
for (let i = 0; i < lines.length; i++) {
  if (lines[i].includes("emoji: '")) {
    lines[i] = `      emoji: '${newKeys[idx] || 'juice'}',`;
    idx++;
  }
}
t = lines.join('\n');

// Replace the icon map with more diverse icons
t = t.replace(
  /IconData _emojiIcon\(String key\) \{[\s\S]*?^}/m,
  `IconData _emojiIcon(String key) {
  switch (key) {
    case 'delivery': return Icons.local_shipping_rounded;
    case 'blend': return Icons.blender_rounded;
    case 'refer': return Icons.people_rounded;
    case 'wellness': return Icons.spa_rounded;
    case 'power': return Icons.bolt_rounded;
    case 'fresh': return Icons.eco_rounded;
    case 'hydrate': return Icons.water_drop_rounded;
    case 'sunrise': return Icons.wb_sunny_rounded;
    case 'detox': return Icons.healing_rounded;
    case 'bundle': return Icons.shopping_basket_rounded;
    case 'energy': return Icons.flash_on_rounded;
    default: return Icons.local_drink_rounded;
  }
}`
);

fs.writeFileSync(f, t, 'utf8');
console.log('Fixed promo icons - all unique');
