# 🌳 परिवार वंशावली — Family Tree Kit

Apne parivar ki online vanshavali (family tree) site banane ka taiyar kit. **Bilkul free** hai: site GitHub Pages par chalti hai, aur data Supabase ke free plan par rehta hai.

**Kya-kya milta hai:**
- Vanshavali ke 4 view: मेरा परिवार, सूची, वृक्ष aur कार्ड
- Hindi/English dono bhashayein
- Rishta apne aap batana (चाचा, ममेरा भाई…)
- Janamdin panel, photo, print/PDF
- Kisi bhi card se bachha, bhai-bahan, ya **upar ki taraf पिता/माता** jodna (purane buzurg baad me pata chalein to bhi)
- WhatsApp share
- India ka naksha, jismein dikhe ki kaun kis zile me rehta hai
- Do login: Master aur Family
- Approval: Family login ke badlaav Master ki manzoori ke baad hi lagte hain
- Admin ka naam/number aur family ka naam Master site se hi badal sakta hai

**Live demo:** https://lalpur-pariwar.github.io/family-tree-demo/ (isi kit se clean install kiya hua)

Setup me ~20 minute lagte hain. Computer chahiye, phone se setup mushkil hai.

---

## Files

| File | Kya hai |
|---|---|
| `index.html` | Poori site (isme kuch badalna zaroori nahi, sirf upar ke preview tags optional) |
| `config.js` | Aapke parivar ki 6 settings: Supabase ka pata, login domain, naam |
| `setup.sql` | Database banane wali file: ek baar Supabase me chalani hai |
| `og.png` | WhatsApp par link bhejne par dikhne wali photo (apni bana sakte hain, niche dekhein) |
| `make-og.ps1` | Apne parivar ke naam wali `og.png` banane ki script (Windows) |

---

## Step 1 — Supabase (database) banayein

1. https://supabase.com par free account banayein, phir **New project** banayein. Region ke liye **Mumbai (ap-south-1)** chunein, aur database password kahin likh kar rakhein.
2. Project ban jaane ke baad **Project Settings → API** kholein aur ye do cheezein copy karein:
   - **Project URL**, jaise `https://abcd1234.supabase.co`
   - **Publishable (anon) key**, jo `sb_publishable_…` se shuru hoti hai

## Step 2 — Database setup (setup.sql)

1. Supabase me **SQL Editor → New query** kholein.
2. `setup.sql` ki poori file paste karein.
3. Sabse upar **STEP 1** wala hissa apne parivar ke hisaab se badlein:
   - `login_domain`: koi bhi naam jaise `sharma-parivar.app` (asli website domain nahi chahiye)
   - `master_user` / `family_user`: dono logins ke username
   - `owner_email`: **aapka asli email**. Password bhoolne par reset link yahin aayega.
   - `site_url`: aapki site ka pata (Step 4 me banega), jaise `https://sharma-parivar.github.io/`
   - `supabase_url`, `anon_key`: Step 1 wale
   - Family ka naam aur admin ka naam/mobile
4. **Run** dabayein. Neeche `OK — setup ho gaya` dikhna chahiye.

> File dobara chalana safe hai, data nahi mitega. Baad me koi setting badalni ho to STEP 1 badal kar phir Run kar sakte hain.

## Step 3 — Login users banayein

Supabase me **Authentication → Users → Add user → Create new user** se ye 3 users banayein. Har ek par **Auto Confirm User** ✅ zaroor lagayein.

| Email | Password | Kiske liye |
|---|---|---|
| `mukhiya@sharma-parivar.app` (master_user@login_domain) | mazboot password | Master: sab kuch badal sakta hai, approval deta hai |
| `parivar@sharma-parivar.app` (family_user@login_domain) | aasaan password | Family: rishtedaar isi se login karke badlaav bhejte hain |
| aapka asli email (owner_email) | koi bhi | Password reset ke liye |

Phir ye do settings karein:
- **Authentication → Sign In / Providers →** "Allow new users to sign up" ko **OFF** karein.
- **Authentication → URL Configuration → Site URL** me apni site ka pata daalein.

## Step 4 — Site banayein (GitHub Pages)

1. https://github.com par free account banayein. Username jaise `sharma-parivar` rakhein.
2. Is kit ke page (https://github.com/lalpur-pariwar/family-tree-kit) par hare **Use this template → Create a new repository** dabayein. Owner me apna account, naam bilkul `sharma-parivar.github.io` (yaani `username.github.io`) rakhein, aur **Public** chunein. Saari files apne aap copy ho jayengi.
   - Template na chale to: khud **New repository** banayein aur **Add file → Upload files** se `index.html`, `config.js`, `og.png` upload karein.
3. Apni repository me `config.js` kholein → ✏️ (Edit) → apni 6 settings bharein → **Commit changes**. Ye `setup.sql` STEP 1 se milti-julti honi chahiye.
4. (`setup.sql`, `README.md`, `make-og.ps1` site par rehne se koi nuksaan nahi; chahein to hata dein.)
5. **Settings → Pages →** Branch `main` / `(root)` chunein aur **Save** karein. 1–2 minute me site `https://sharma-parivar.github.io` par khul jayegi.

## Step 5 — Shuru karein

1. Site kholein → upar **👑 मास्टर लॉगिन** → `mukhiya` + password.
2. **➕ नया नाम जोड़ें** se sabse bade buzurg ko jodein (khaali site par ye form apne aap khul jaata hai). Phir har card ke "➕ बच्चा जोड़ें" se aage badhein. Sabse upar wale ke bhi buzurg pata chalein to unke card par **⬆️ पिता/माता जोड़ें** dabayein: लिंग पुरुष = पिता, महिला = माता.
3. Upar **✎ परिवार का नाम बदलें** aur **✎ एडमिन बदलें** se naam/number theek karein.
4. Rishtedaaron ko site ka link aur **Family login** (`parivar` + password) bhej dein.

---

## Optional: WhatsApp preview apne naam ka

- `index.html` ke upar `<head>` me `YOUR-NAME` ki jagah apna GitHub username likhein, aur `og:title` me apne parivar ka naam.
- Apni photo banane ke liye Windows PowerShell me:
  `powershell -ExecutionPolicy Bypass -File make-og.ps1 -FamilyHi "शर्मा परिवार" -FamilyEn "Sharma Pariwar" -Url "sharma-parivar.github.io"`
  Bani hui `og.png` upload kar dein.

## Naya version aane par

Sirf nayi `index.html` upload karein. Aapki `config.js` aur sara data waise hi rahega. Agar naye version ke saath nayi `setup.sql` aaye, to wahi STEP 1 bhar kar phir se Run karein.

## Suraksha (security)

- Bina login koi sirf naam, rishte aur photo dekh sakta hai. Phone, email, pata aur janamdin sirf login ke baad dikhte hain.
- Family login ke badlaav Master ki manzoori ke baad lagte hain (Master ise band bhi kar sakta hai).
- Kaun Master hai, ye database ki `app_roles` table tay karti hai. Browser se ise na koi padh sakta hai na badal sakta hai.
- `config.js` ki publishable key public hoti hai, ye normal hai.

## Kharcha aur dhyaan dene wali baat

- GitHub Pages aur Supabase free plan dono free hain. ~1000 logon ka parivar aur photos aaram se aa jaate hain (500 MB database, 1 GB photos).
- ⚠️ **Supabase free project 7 din tak koi na khole to "pause" ho jaata hai.** Hafte me ek baar site khol lein. Pause ho jaye to Supabase dashboard me **Restore** dabayein; data nahi jaata.
