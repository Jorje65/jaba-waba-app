const fs = require('fs');

// Fix home_screen - replace kWhite container backgrounds with theme-aware
let f = 'C:/Users/George.Macharia/jaba-waba-app/lib/screens/home/home_screen.dart';
let t = fs.readFileSync(f, 'utf8');
// Only replace in BoxDecoration contexts (container backgrounds), not text colors
t = t.replace(/BoxDecoration\(color: kWhite,/g, 'BoxDecoration(color: Theme.of(context).cardTheme.color ?? kWhite,');
fs.writeFileSync(f, t, 'utf8');
console.log('Fixed home_screen containers');

// Fix shop_screen
f = 'C:/Users/George.Macharia/jaba-waba-app/lib/screens/shop/shop_screen.dart';
t = fs.readFileSync(f, 'utf8');
t = t.replace(/BoxDecoration\(color: kWhite,/g, 'BoxDecoration(color: Theme.of(context).cardTheme.color ?? kWhite,');
fs.writeFileSync(f, t, 'utf8');
console.log('Fixed shop_screen containers');

// Fix cart_screen
f = 'C:/Users/George.Macharia/jaba-waba-app/lib/screens/cart/cart_screen.dart';
t = fs.readFileSync(f, 'utf8');
t = t.replace(/BoxDecoration\(color: kWhite,/g, 'BoxDecoration(color: Theme.of(context).cardTheme.color ?? kWhite,');
fs.writeFileSync(f, t, 'utf8');
console.log('Fixed cart_screen containers');

// Fix checkout_screen
f = 'C:/Users/George.Macharia/jaba-waba-app/lib/screens/checkout/checkout_screen.dart';
t = fs.readFileSync(f, 'utf8');
t = t.replace(/BoxDecoration\(color: kWhite,/g, 'BoxDecoration(color: Theme.of(context).cardTheme.color ?? kWhite,');
fs.writeFileSync(f, t, 'utf8');
console.log('Fixed checkout_screen containers');

console.log('All container backgrounds updated for dark mode');
