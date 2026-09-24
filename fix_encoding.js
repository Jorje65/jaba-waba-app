const fs = require('fs');

const f = 'C:/Users/George.Macharia/jaba-waba-app/lib/screens/mood/mood_checkin_sheet.dart';
let content = fs.readFileSync(f, 'utf8');

// Replace garbled emoji sequences with simple ASCII alternatives
// The emojis are too corrupted to recover - use text labels instead
content = content.replace("'\u00c3\u00b0\u0178\u02dc\u00c2\u00b4'", "'ZZZ'");  // tired
content = content.replace("'\u00c3\u00b0\u0178\u00a5\u00b5'", "'HOT'");  // drained
content = content.replace("'\u00c3\u00b0\u0178\u00a7\u00a0'", "'BRAIN'");  // focused
content = content.replace("'\u00c3\u00b0\u0178\u00a4\u00a2'", "'SICK'");  // hungover
content = content.replace("'\u00c3\u00b0\u0178\u2019\u00aa'", "'FLEX'");  // gym
content = content.replace("'\u00c3\u00b0\u0178\u0178\u2030'", "'PARTY'");  // social
content = content.replace("'\u00c3\u00b0\u0178\u0178\u00a8'", "'ART'");  // creative
content = content.replace("'\u00c3\u00b0\u0178\u02dc\u00b0'", "'WORRY'");  // stressed

// If the above didn't match, do a broader replace
const lines = content.split('\n');
const emojiMap = ['ZZZ', 'HOT', 'BRAIN', 'SICK', 'FLEX', 'PARTY', 'ART', 'WORRY'];
let emojiIdx = 0;
for (let i = 0; i < lines.length; i++) {
  if (lines[i].includes("'emoji':") && lines[i].match(/[\u00c0-\u00ff]/)) {
    lines[i] = lines[i].replace(/'emoji': '[^']*'/, `'emoji': '${emojiMap[emojiIdx] || 'X'}'`);
    emojiIdx++;
  }
}

fs.writeFileSync(f, lines.join('\n'), 'utf8');
console.log('Fixed mood_checkin_sheet.dart - replaced', emojiIdx, 'emojis with text labels');
