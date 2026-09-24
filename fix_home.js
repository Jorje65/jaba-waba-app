const fs = require('fs');
const f = 'C:/Users/George.Macharia/jaba-waba-app/lib/screens/home/home_screen.dart';
let t = fs.readFileSync(f, 'utf8');

// Replace garbled _moodChip calls (lines 105-110)
t = t.replace(/_moodChip\('[^']*',\s*'Focus'/g, "_moodChip('Focus', 'Focus'");
t = t.replace(/_moodChip\('[^']*',\s*'Recovery'/g, "_moodChip('Recovery', 'Recovery'");
t = t.replace(/_moodChip\('[^']*',\s*'Social'/g, "_moodChip('Social', 'Social'");
t = t.replace(/_moodChip\('[^']*',\s*'Gym Fuel'/g, "_moodChip('Gym', 'Gym Fuel'");
t = t.replace(/_moodChip\('[^']*',\s*'Hangover'/g, "_moodChip('Hangover', 'Hangover'");
t = t.replace(/_moodChip\('[^']*',\s*'Creative'/g, "_moodChip('Creative', 'Creative'");

// Fix wellness tip text (line 142, 144)
t = t.replace(/Text\('[^']*Wellness Tip'/g, "Text('Wellness Tip'");
t = t.replace(/Need clean focus today\? Try Minty Pine [^\n]*sharpens your mind naturally\.'/g, 
  "Need clean focus today? Try Minty Pine - cool mint sharpens your mind naturally.'");

// Fix the icon in hydration card (line 159)
t = t.replace(/const Text\('[^']*', style: const TextStyle\(fontSize: 32\)\)/g, 
  "const Icon(Icons.water_drop_rounded, size: 32, color: kWhite)");

// Fix fizzy/fresh label (line 236)
t = t.replace(/type == 'fizzy' \? '[^']*Fizzy' : '[^']*Fresh'/g, 
  "type == 'fizzy' ? 'Fizzy' : 'Fresh'");

// Fix added snackbar (line 249)
t = t.replace(/Text\('\$name added [^']*'/g, "Text('\$name added to cart'");

// Replace all remaining replacement characters
t = t.replace(/\ufffd/g, '');

fs.writeFileSync(f, t, 'utf8');
console.log('Fixed home_screen.dart');

// Verify no garbled chars remain
const remaining = (t.match(/[\ufffd]/g) || []).length;
console.log('Remaining garbled:', remaining);
