// ===== Apne parivar ki settings (setup.sql ke STEP 1 se milti-julti honi chahiye) =====
// Supabase → Project Settings → API se copy karein. Publishable key public hoti hai; suraksha database ke RLS se aati hai.
window.SUPABASE_URL = "https://YOUR-REF.supabase.co";
window.SUPABASE_ANON_KEY = "sb_publishable_XXXX";

// Login: username + "@" + LOGIN_DOMAIN = Supabase Auth user ka email (asli email nahi, bas pehchaan)
window.LOGIN_DOMAIN = "sharma-parivar.app";   // setup.sql: login_domain
window.MASTER_USER = "mukhiya";               // setup.sql: master_user

// Shuru ka naam (database se naam aane tak dikhta hai). Asli naam Master login se "✎ परिवार का नाम बदलें" se badlein.
window.FAMILY_NAME_HI = "शर्मा परिवार";
window.FAMILY_NAME_EN = "Sharma Pariwar";
