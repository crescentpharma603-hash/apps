const fs = require('fs');
const path = require('path');

const files = [
  'lib/features/marketing_management/pos/presentation/pos_screen.dart',
  'lib/features/marketing_management/dashboard/presentation/marketing_dashboard_screen.dart',
  'lib/features/marketing_management/pos/presentation/drafts_screen.dart',
  'lib/features/marketing_management/booking/presentation/product_booking_screen.dart',
  'lib/features/marketing_management/distribution/presentation/sample_distribution_screen.dart',
  'lib/features/marketing_management/closing/presentation/monthly_closing_screen.dart',
  'lib/features/marketing_management/reporting/presentation/reporting_screen.dart',
  'lib/features/marketing_management/target_tracking/presentation/target_tracking_screen.dart',
];

let total = 0;

files.forEach(file => {
  if (!fs.existsSync(file)) {
    console.log(`❌ Not found: ${file}`);
    return;
  }
  
  let content = fs.readFileSync(file, 'utf8');
  const original = content;
  let changes = 0;
  
  // Pattern 1: '\$${' → '৳${'
  const p1 = /'\$\$\{/g;
  changes += (content.match(p1) || []).length;
  content = content.replace(p1, "'৳${");
  
  // Pattern 2: '\$$var' → '৳$var'
  const p2 = /'\$\$([a-zA-Z_])/g;
  changes += (content.match(p2) || []).length;
  content = content.replace(p2, "'৳$$$1");
  
  // Pattern 3: 'Flat \$' → 'Flat ৳'
  const p3 = /Flat \\\$/g;
  changes += (content.match(p3) || []).length;
  content = content.replace(p3, "Flat ৳");
  
  // Pattern 4: (\$) → (৳)
  const p4 = /\(\\\$\)/g;
  changes += (content.match(p4) || []).length;
  content = content.replace(p4, "(৳)");
  
  // Pattern 5: '\$' standalone
  const p5 = /'\\\$\$'/g;
  changes += (content.match(p5) || []).length;
  content = content.replace(p5, "'৳'");
  
  // Pattern 6: \${var} without leading quote
  const p6 = /\\\$\{/g;
  changes += (content.match(p6) || []).length;
  content = content.replace(p6, "৳{");
  
  if (content !== original) {
    fs.writeFileSync(file, content, 'utf8');
    total += changes;
    console.log(`✅ ${path.basename(file)} - ${changes} changes`);
  } else {
    console.log(`⚪ ${path.basename(file)} - No changes`);
  }
});

console.log(`\n✅ Total: ${total} changes`);