const fs = require('fs');

// Fix loyalty_screen - replace kLightGrey card backgrounds with theme-aware
let f = 'C:/Users/George.Macharia/jaba-waba-app/lib/screens/loyalty/loyalty_screen.dart';
let t = fs.readFileSync(f, 'utf8');
// The kLightGrey boxes are card backgrounds that should be dark in dark mode
// Add a context-based check at the build level
if (!t.includes('Brightness.dark')) {
  // Add isDark variable at the top of build method
  t = t.replace(
    "Widget build(BuildContext context) {",
    "Widget build(BuildContext context) {\n    final isDark = Theme.of(context).brightness == Brightness.dark;\n    final cardBg = isDark ? const Color(0xFF1E1E2A) : kLightGrey;"
  );
  // Replace kLightGrey in BoxDecoration with cardBg
  t = t.replace(/BoxDecoration\(color: kLightGrey,/g, 'BoxDecoration(color: cardBg,');
  // Fix LinearProgressIndicator backgroundColor
  t = t.replace('backgroundColor: kLightGrey', 'backgroundColor: isDark ? const Color(0xFF2A2A3A) : kLightGrey');
}
fs.writeFileSync(f, t, 'utf8');
console.log('Fixed loyalty_screen');

// Fix referral_screen - replace kCream scaffold background
f = 'C:/Users/George.Macharia/jaba-waba-app/lib/screens/loyalty/referral_screen.dart';
t = fs.readFileSync(f, 'utf8');
// Replace hardcoded kCream backgroundColor with theme scaffold color
t = t.replace(/backgroundColor: kCream,/g, 'backgroundColor: Theme.of(context).scaffoldBackgroundColor,');
// Replace any kLightGrey containers
t = t.replace(/color: kLightGrey([,\)])/g, 'color: Theme.of(context).brightness == Brightness.dark ? const Color(0xFF2A2A3A) : kLightGrey$1');
fs.writeFileSync(f, t, 'utf8');
console.log('Fixed referral_screen');
