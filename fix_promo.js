const fs = require('fs');
const f = 'C:/Users/George.Macharia/jaba-waba-app/lib/screens/home/promo_banner.dart';
let t = fs.readFileSync(f, 'utf8');

// Replace all corrupted emoji fields with descriptive icon names
const emojiReplacements = [
  ["emoji: 'x:',", "emoji: 'delivery',"],
  ["emoji: 'x}0',", "emoji: 'blend',"],
  ["emoji: 'x',", "emoji: 'gift',"],
  ["emoji: 'a',", "emoji: 'power',"],
];

for (const [old, rep] of emojiReplacements) {
  while (t.includes(old)) t = t.replace(old, rep);
}

// Also fix any remaining garbled emojis in the emoji field
t = t.replace(/emoji: '[^']*[^\x20-\x7e][^']*',/g, "emoji: 'juice',");

// Change the rendering from Text to Icon
t = t.replace(
  "child: Text(promo.emoji, style: const TextStyle(fontSize: 50)),",
  "child: Icon(_emojiIcon(promo.emoji), size: 50, color: promo.accent),"
);

// Add the _emojiIcon helper before the _Promo class
t = t.replace(
  "class _Promo {",
  `IconData _emojiIcon(String key) {
  switch (key) {
    case 'delivery': return Icons.local_shipping_rounded;
    case 'blend': return Icons.blender_rounded;
    case 'gift': return Icons.card_giftcard_rounded;
    case 'power': return Icons.bolt_rounded;
    default: return Icons.local_drink_rounded;
  }
}

class _Promo {`
);

// Clean up garbled text in subtitles
t = t.replace(/ xa\b/g, '');
t = t.replace(/ x\b/g, '');
t = t.replace(/ x}\b/g, '');
t = t.replace(/⬢/g, '-');
t = t.replace(/ܬ️/g, '');

fs.writeFileSync(f, t, 'utf8');
console.log('Fixed promo_banner.dart');
