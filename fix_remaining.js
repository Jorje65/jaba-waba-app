const fs = require('fs');
const path = require('path');

const base = 'C:/Users/George.Macharia/jaba-waba-app/lib/';
const files = [
  'screens/checkout/checkout_screen.dart',
  'screens/home/promo_banner.dart',
  'screens/loyalty/referral_screen.dart',
  'screens/orders/orders_screen.dart',
  'screens/product/product_detail_screen.dart',
  'screens/subscriptions/subscriptions_screen.dart',
  'screens/tracking/tracking_screen.dart',
];

for (const f of files) {
  const full = base + f;
  let t = fs.readFileSync(full, 'utf8');
  const before = (t.match(/\ufffd/g) || []).length;
  
  // Remove isolated replacement characters
  t = t.replace(/\ufffd/g, '');
  
  // Fix common broken patterns that result from removed chars
  t = t.replace(/''/g, "''"); // empty strings from removed chars are fine
  t = t.replace(/"""/g, '""'); // same
  
  fs.writeFileSync(full, t, 'utf8');
  console.log(`${path.basename(f)}: removed ${before} garbled chars`);
}
console.log('Done');
