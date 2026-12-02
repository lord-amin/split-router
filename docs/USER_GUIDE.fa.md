<div dir="rtl">

# راهنمای جامع کاربری اسپلیت‌روت (SplitRoute)

> **زبان / Language:** **فارسی** | [English (User Guide)](USER_GUIDE.md)

نرم‌افزار **SplitRoute** یک ابزار بومی لینوکس برای کنترل دقیق مسیریابی شبکه (`Split Tunneling`)، تفکیک DNS بر اساس دامنه و فایروال/Kill Switch ایزوله‌شده با `nftables` است. تمام قوانین بدون دست‌زدن به تنظیمات کلاینت VPN، مستقیماً در جدول مسیریابی هسته لینوکس (`ip route`) و `nftables` اعمال می‌شوند.

---

## فهرست مطالب

- [بخش ۱: پیش‌نیازهای سیستم و معماری اجرا](#بخش-۱-پیش‌نیازهای-سیستم-و-معماری-اجرا)
- [بخش ۲: روش‌های نصب و حذف](#بخش-۲-روش‌های-نصب-و-حذف)
- [بخش ۳: راه‌اندازی اولیه (`Setup Assistant`)](#بخش-۳-راه‌اندازی-اولیه-setup-assistant)
- [بخش ۴: مثال‌های عملی و سناریوهای واقعی (Cookbook)](#بخش-۴-مثال‌های-عملی-و-سناریوهای-واقعی-cookbook)
  - [مثال ۱: باز کردن سایت‌ها و سرورهای داخلی شرکت هنگام روشن بودن VPN](#مثال-۱-باز-کردن-سایت‌ها-و-سرورهای-داخلی-شرکت-هنگام-روشن-بودن-vpn)
  - [مثال ۲: تنظیم DNS اختصاصی شرکت با `Per-domain resolvers`](#مثال-۲-تنظیم-dns-اختصاصی-شرکت-با-per-domain-resolvers)
  - [مثال ۳: هدایت یک سایت یا سرویس خاص به داخل تانل VPN دوم (`Directly on interface`)](#مثال-۳-هدایت-یک-سایت-یا-سرویس-خاص-به-داخل-تانل-vpn-دوم-directly-on-interface)
  - [مثال ۴: ارسال یک رنج شبکه از طریق یک گیت‌وی خاص در شبکه محلی (`Specific gateway`)](#مثال-۴-ارسال-یک-رنج-شبکه-از-طریق-یک-گیت‌وی-خاص-در-شبکه-محلی-specific-gateway)
  - [مثال ۵: فعال‌سازی Kill Switch سخت‌گیرانه (`Block everything except allowed`)](#مثال-۵-فعال‌سازی-kill-switch-سخت‌گیرانه-block-everything-except-allowed)
  - [مثال ۶: استفاده از Kill Switch انتخابی (مثلاً قفل کردن تلگرام روی تانل VPN)](#مثال-۶-استفاده-از-kill-switch-انتخابی-مثلاً-قفل-کردن-تلگرام-روی-تانل-vpn)
  - [مثال ۷: جابه‌جایی خودکار قوانین بین خانه و شرکت با `Profiles` و `Automation`](#مثال-۷-جابه‌جایی-خودکار-قوانین-بین-خانه-و-شرکت-با-profiles-و-automation)
  - [مثال ۸: پیدا کردن برنامه‌ای که از VPN نشت می‌کند با `Connections` و مسدودسازی آن](#مثال-۸-پیدا-کردن-برنامه‌ای-که-از-vpn-نشت-می‌کند-با-connections-و-مسدودسازی-آن)
- [بخش ۵: راهنمای فیلدبه‌فیلد ویرایشگر قوانین و وضعیت‌ها](#بخش-۵-راهنمای-فیلدبه‌فیلد-ویرایشگر-قوانین-و-وضعیت‌ها)
- [بخش ۶: معرفی کامل تمام بخش‌های برنامه](#بخش-۶-معرفی-کامل-تمام-بخش‌های-برنامه)
- [بخش ۷: دستورات ترمینال، تست JSON و ابزارهای عیب‌یابی](#بخش-۷-دستورات-ترمینال-تست-json-و-ابزارهای-عیب‌یابی)
- [بخش ۸: مسیر فایل‌ها، نگهداری و رفع مشکلات رایج](#بخش-۸-مسیر-فایل‌ها-نگهداری-و-رفع-مشکلات-رایج)

---

## بخش ۱: پیش‌نیازهای سیستم و معماری اجرا

### نیازمندی‌ها
این برنامه روی **Ubuntu 24.04 LTS** تست شده و روی توزیع‌های مدرن لینوکس مبتنی بر `systemd` اجرا می‌شود:

- **زبان پایتون (`Python 3.10+`)** به‌همراه کتابخانه‌های GTK4 و Libadwaita (`python3-gi`، `python3-cairo`، `gir1.2-gtk-4.0`، `gir1.2-adw-1`)
- **ابزارهای شبکه لینوکس:** `iproute2` (`ip` و `ss`)، `nftables` (`nft`)، `network-manager` (`nmcli`)، `systemd-resolved` (`resolvectl`)، `pkexec` / `policykit-1`، `traceroute` و `libcap2-bin`
- **زبان Go (`1.22+`):** فقط در صورتی نیاز است که بخواهید سورس را دستی کامپایل کنید؛ برای نصب با فایل `.deb` یا `.run` نیازی به Go ندارید.

### برنامه چطور کار می‌کند؟
- **رابط کاربری (`SplitRoute GUI`):** بدون دسترسی روت اجرا می‌شود. تغییرات شما را در فایل پیش‌نویس `~/.config/splitroute/workspace.json` ذخیره می‌کند و تا زمانی که دکمه **Apply** (یا **Save & Apply**) را نزنید، روی شبکه سیستم تغییری ایجاد نمی‌شود.
- **سرویس اجرایی روت (`splitroute-helper`):** یک باینری Go که فقط هنگام زدن **Apply** (با پرامپت رمز `pkexec`) یا به‌صورت خودکار توسط سرویس `splitroute-helper.service` در پس‌زمینه اجرا می‌شود، دامنه‌ها را Resolve می‌کند، دستورات `ip route replace ... metric 10` را ثبت می‌کند و فایروال ایزوله `table inet splitroute` را بارگذاری می‌کند.
- **چرا ترافیک خاص بر VPN اولویت می‌گیرد؟** تمام VPNهای تمام‌تانل معمولاً مسیر پیش‌فرض `0.0.0.0/0` (یا `0.0.0.0/1 + 128.0.0.0/1`) می‌سازند. SplitRoute برای هر مقصد شما یک مسیر دقیق‌تر (`/32` یا رنج CIDR مشخص با `metric 10`) ثبت می‌کند؛ در هسته لینوکس همیشه مشخص‌ترین پیشوند (`Longest Prefix Match`) برنده می‌شود، بنابراین آن مقصدهای خاص مستقیماً از مسیر تعیین‌شده شما عبور می‌کنند.
- **ابزار کاوشگر پینگ/سرعت (`splitroute-probe`):** با قابلیت `cap_net_raw=ep` می‌تواند با `SO_BINDTODEVICE` مستقیماً سوکت را به یک کارت شبکه مشخص بچسباند و سرعت یا IP عمومی هر کارت را بدون پرامپت پسورد اندازه بگیرد.

---

## بخش ۲: روش‌های نصب و حذف

### روش اول: بسته استاندارد `.deb` (Ubuntu / Debian)

آخرین نسخه بسته `.deb` را از صفحه [GitHub Releases](https://github.com/lord-amin/split-router/releases/latest) دانلود کرده و نصب کنید:

<div dir="ltr">

```bash
wget https://github.com/lord-amin/split-router/releases/download/v1.0.0/splitroute_1.0.0_amd64.deb
sudo apt install ./splitroute_1.0.0_amd64.deb
```

</div>

### روش دوم: فایل نصبی تکی `.run` (مشابه نصاب تک‌فایلی)

برای نصب بدون نیاز به `git` و `go`، با نصب خودکار پیش‌نیازهای `apt`:

<div dir="ltr">

```bash
chmod +x splitroute-1.0.0-linux-amd64.run
./splitroute-1.0.0-linux-amd64.run
```

</div>

سوییچ‌های فایل `.run`:
- **بررسی سلامت بسته داخلی:** `./splitroute-1.0.0-linux-amd64.run --check`
- **استخراج فایل `.deb` در پوشه دلخواه:** `./splitroute-1.0.0-linux-amd64.run --extract ./out`
- **حذف کامل برنامه از سیستم:** `./splitroute-1.0.0-linux-amd64.run --uninstall`

### روش سوم: دانلود سورس و بیلد دستی

<div dir="ltr">

```bash
sudo apt update && sudo apt install -y \
  golang-go python3-gi python3-cairo gir1.2-gtk-4.0 gir1.2-adw-1 \
  iproute2 nftables network-manager policykit-1 traceroute libcap2-bin

git clone https://github.com/lord-amin/split-router.git
cd split-router

# ۱. بیلد باینری‌های Go و تست محیط GTK4/Libadwaita
./scripts/build.sh

# ۲. نصب آیکون و لانچر منوی برنامه‌ها برای کاربر فعلی
./scripts/install.sh

# ۳. (اختیاری) نصب باینری‌های سیستمی در /usr/local/libexec
./scripts/install.sh --system

# ۴. اجرای برنامه
./scripts/run.sh
```

</div>

> **نکته:** در نصب از روی سورس با `./scripts/install.sh`، شورتکات دسکتاپ به مسیر `./scripts/run.sh` داخل پوشه کلون‌شده اشاره دارد، پس آن پوشه را پاک نکنید. برای تولید فایل‌های `.deb` و `.run` دستور `./scripts/package.sh` را بزنید.

### حذف برنامه

- **در صورت نصب با بسته `.deb` یا `.run`:**

<div dir="ltr">

```bash
sudo apt remove splitroute
# یا برای حذف کامل فایل‌های /etc/splitroute و سرویس systemd:
sudo apt purge splitroute
```

</div>

- **در صورت نصب از روی سورس:**
  - ابتدا از بخش **Persistence** یا **Backup & Restore › Reset to Default** سرویس و قوانین را پاک کنید (یا دستور `sudo /usr/local/libexec/splitroute-helper remove-all` را بزنید).
  - سپس `/usr/local/libexec/splitroute-helper`، `/usr/local/libexec/splitroute-probe` و `~/.local/share/applications/splitroute.desktop` را پاک کنید.

---

## بخش ۳: راه‌اندازی اولیه (`Setup Assistant`)

در اولین اجرا (یا از منوی `≡` بالا سمت راست ← **Setup Assistant…** یا بخش **Persistence › Setup Assistant**):

- **گام ۱ — نصب سرویس پس‌زمینه (`Install the background service & probe`):** روی **Install…** کلیک کنید و یک بار رمز `pkexec` را وارد کنید. این کار موارد زیر را نصب می‌کند:
  - فایل `/usr/local/libexec/splitroute-helper`
  - فایل `/usr/local/libexec/splitroute-probe` با دسترسی `cap_net_raw=ep`
  - سرویس `/etc/systemd/system/splitroute-helper.service` (فعال و در حال اجرا)
- **گام ۲ — اجرا هنگام ورود به سیستم (`Open the app at login`):** اختیاری است؛ فایل `~/.config/autostart/splitroute.desktop` را می‌سازد. بدون روشن بودن این گزینه هم سرویس پس‌زمینه مسیرها را هنگام بوت شدن سیستم اعمال می‌کند.
- **گام ۳ — نمایش آیکون در نوار وضعیت (`Show the system tray icon`):** با روشن بودن آن، بستن پنجره اصلی فقط پنجره را می‌بندد و برنامه کنار ساعت فعال می‌ماند.
- **گام ۴ — ایمپورت مسیرهای استاتیک قبلی (`Import existing static routes`):** اگر قبلاً با `ip route` یا Netplan مسیر استاتیک دستی اضافه کرده باشید، این بخش آن‌ها را پیدا کرده و با یک کلیک به Ruleهای تحت مدیریت SplitRoute تبدیل می‌کند.
- **گام ۵ — ساخت اولین قانون (`Create your first rule`):** میانبر سریع به پنجره ساخت قانون جدید.

---

## بخش ۴: مثال‌های عملی و سناریوهای واقعی (Cookbook)

### مثال ۱: باز کردن سایت‌ها و سرورهای داخلی شرکت هنگام روشن بودن VPN

**صورت مسئله:** یک VPN تمام‌تانل (مثل `ppp0`، `tun0` یا `wg0`) روی سیستم روشن است تا به اینترنت آزاد دسترسی داشته باشید، اما به محض روشن شدن VPN دیگر نمی‌توانید به سرویس‌های داخلی شرکت (`talk.tiddev.com`، `ci.tiddev.com`، `portal.tiddev.com`، `fin.tiddev.com` و IPهای `192.168.100.67`، `192.168.100.52`، `192.168.100.105`) وصل شوید.

**راه‌حل گام‌به‌گام:**
1. از منوی کناری وارد **Routing Rules** شوید و روی **New Rule** بزنید.
2. بخش **General** را به شکل زیر پر کنید:
   - فیلد **Name:** مقدار `Tiddev Internal`
   - کلید **Enabled:** روشن (`ON`)
   - کلید **Persistent (restored after reboot):** روشن (`ON`)
   - فیلد **Notes:** اختیاری (مثلاً `دسترسی مستقیم به پرتال و سرورهای داخلی شرکت`)
3. در کادر **Destinations** آدرس‌ها را زیر هم بنویسید (یا با ویرگول جدا کنید):

<div dir="ltr">

```text
talk.tiddev.com
ci.tiddev.com
portal.tiddev.com
fin.tiddev.com
192.168.100.67
192.168.100.52
192.168.100.105
```

</div>

   *(نکته: پایین کادر بلافاصله چیپ‌های رنگی نمایش داده می‌شوند تا مطمئن شوید هر ورودی به‌درستی به عنوان `Host`، `Network` یا `Domain` شناخته شده است.)*

4. در بخش **Send traffic via**:
   - دکمه **Interface's router** را انتخاب کنید.
   - از منوی کشویی، کارت شبکه متصل به شبکه شرکت/اینترنت عادی را انتخاب کنید (مثلاً **Ethernet — `enp3s0 · 192.168.20.89`** یا **Wi-Fi — `wlp4s0`**؛ **هرگز** تانل `ppp0` را انتخاب نکنید).
5. روی دکمه **Resolve domains now** بزنید. در بخش **What will run** دستورات واقعی کرنل که قرار است اجرا شوند به شکل زیر نمایش داده می‌شوند:

<div dir="ltr">

```text
ip route replace 192.168.100.67/32 via 192.168.20.1 dev enp3s0 metric 10
ip route replace 192.168.100.52/32 via 192.168.20.1 dev enp3s0 metric 10
ip route replace 192.168.100.105/32 via 192.168.20.1 dev enp3s0 metric 10
ip route replace <resolved IP>/32 via 192.168.20.1 dev enp3s0 metric 10    # portal.tiddev.com
...
```

</div>

6. دکمه **Save & Apply** را بزنید و رمز `pkexec` را وارد کنید.

**تست و تأیید نهایی:**
- در منوی کناری وارد **Path Check** شوید، عبارت `portal.tiddev.com` را وارد کنید و **Check** را بزنید.
- در نتیجه باید کارت عبور روی **Ethernet (`enp3s0`)**، گیت‌وی روی `192.168.20.1` و نام قانون منطبق `Tiddev Internal` نمایش داده شود، در حالی که تست `1.1.1.1` همچنان از **Full-tunnel VPN (`ppp0`)** عبور می‌کند.

---

### مثال ۲: تنظیم DNS اختصاصی شرکت با `Per-domain resolvers`

**صورت مسئله:** بعد از انجام مثال ۱ می‌بینید آدرس‌های `192.168.100.x` باز می‌شوند، اما دامنه‌های `portal.tiddev.com` یا `fin.tiddev.com` باز نمی‌شوند چون فقط توسط DNS سرورهای داخلی شرکت (مثلاً `192.168.100.2` و `192.168.100.3`) ترجمه می‌شوند و وقتی VPN روشن است، درخواست‌های DNS سیستم به DNS عمومی VPN فرستاده می‌شوند.

**راه‌حل گام‌به‌گام:**
1. **مرحله اول (عبور دادن خود DNS سرور از کنار VPN):** IP سرورهای DNS شرکت (`192.168.100.2` و `192.168.100.3`) یا کل رنج شبکه (`192.168.100.0/24`) را به کادر **Destinations** قانون `Tiddev Internal` در مثال ۱ اضافه کنید تا بسته UDP/TCP پورت 53 به آن‌ها از کارت شبکه شرکت رد شود.
2. **مرحله دوم (تفکیک دامنه در `systemd-resolved`):**
   - وارد بخش **DNS** در منوی سمت چپ شوید.
   - در کارت **Per-domain resolvers** روی دکمه **Add** بزنید.
   - فیلد **Domain:** مقدار `tiddev.com` را وارد کنید *(تمام زیردامنه‌ها مثل `talk.tiddev.com`، `ci.tiddev.com`، `portal.tiddev.com` و `fin.tiddev.com` را پوشش می‌دهد)*.
   - فیلد **Name servers:** مقدار `192.168.100.2 192.168.100.3` را وارد کنید.
   - کلید **Enabled** را روشن بگذارید و **Save** را بزنید.
3. دکمه **Apply** بالای پنجره را بزنید. برنامه یک لینک مجازی `srdns0` در `systemd-resolved` با دامنه مسیریابی `~tiddev.com` می‌سازد تا فقط دامنه‌های شرکت از DNS شرکت بپرسند و سایر سایت‌ها مثل گوگل هیچ نشتی به DNS محلی نداشته باشند.
4. برای اطمینان از عدم نشت DNS عمومی، در همین صفحه **DNS** دکمه **Run Test** را زیر کارت **DNS leak test** بزنید.

---

### مثال ۳: هدایت یک سایت یا سرویس خاص به داخل تانل VPN دوم (`Directly on interface`)

**صورت مسئله:** اینترنت اصلی شما بدون VPN است (یا یک VPN دوم مثل WireGuard با نام `wg0` فقط برای سرورهای کاری/بانکی یا یک دامنه خاص روشن دارید) و می‌خواهید فقط رنج `10.80.0.0/16` و دامنه `git.work.internal` داخل `wg0` برود.

**راه‌حل گام‌به‌گام:**
1. وارد **Routing Rules** ← **New Rule** شوید.
2. فیلد **Name:** مقدار `Work WireGuard` و کلید **Persistent** را روشن کنید.
3. در **Destinations** بنویسید:

<div dir="ltr">

```text
10.80.0.0/16
git.work.internal
```

</div>

4. در بخش **Send traffic via** دکمه **Directly on interface** را انتخاب کنید و از لیست کشویی `wg0` را برگزینید *(برای اینترفیس‌های Point-to-Point و تانل مثل `wg0`، `tun0` و `ppp0` که گیت‌وی IP ندارند، حتماً باید از حالت **Directly on interface** استفاده کنید)*.
5. پیش‌نمایش دستور در **What will run** به‌صورت `ip route replace 10.80.0.0/16 dev wg0 metric 10` خواهد بود.
6. روی **Save & Apply** کلیک کنید.

---

### مثال ۴: ارسال یک رنج شبکه از طریق یک گیت‌وی خاص در شبکه محلی (`Specific gateway`)

**صورت مسئله:** روی شبکه محلی `192.168.20.0/24`، اینترنت عادی شما از مودم `192.168.20.1` می‌رود، ولی یک روتر ثانویه/میکروتیک با IP ثابت `192.168.20.254` دارید که به شبکه شعبه `10.50.0.0/16` متصل است.

**راه‌حل گام‌به‌گام:**
1. وارد **Routing Rules** ← **New Rule** شوید.
2. نام قانون: `Branch Office Router`
3. در **Destinations**: مقدار `10.50.0.0/16`
4. در بخش **Send traffic via** گزینه **Specific gateway** را انتخاب کرده و در فیلد **Gateway IP** مقدار `192.168.20.254` را وارد کنید.
5. روی **Save & Apply** کلیک کنید. دستور `ip route replace 10.50.0.0/16 via 192.168.20.254 metric 10` اعمال می‌شود.

---

### مثال ۵: فعال‌سازی Kill Switch سخت‌گیرانه (`Block everything except allowed`)

**صورت مسئله:** می‌خواهید اگر VPN تمام‌تانل شما (`ppp0` یا `tun0`) وسط کار ناگهان قطع شد، هیچ بسته‌ای از طریق کارت شبکه `enp3s0` یا `wlp4s0` به اینترنت لو نرود، اما همچنان اتصال به مودم محلی، چاپگر، Ruleهای bypass شرکت و سرور خود VPN برای وصل شدن مجدد برقرار بماند.

**راه‌حل گام‌به‌گام:**
1. ابتدا VPN خود را وصل کنید تا تانل بالا باشد.
2. وارد بخش **Kill Switch** در منوی کناری شوید.
3. در کارت **Mode** حالت **Block everything except allowed** را انتخاب کنید.
4. در کارت **Guarded interfaces** فقط کارت‌های شبکه فیزیکی/اینترنتی خود (`enp3s0`، `wlp4s0`) را تیک بزنید. *(هرگز تانل VPN را تیک نزنید!)*
5. در کارت **Allowed through guarded interfaces** موارد زیر را بررسی کنید:
   - تیک **Local networks, link-local, multicast:** دسترسی به `192.168.x.x` و شبکه محلی را حفظ می‌کند.
   - تیک **Destinations of your routing rules:** آدرس‌هایی که در مثال ۱ از کنار VPN عبور دادید را در فایروال هم باز می‌گذارد تا با روشن بودن Kill Switch قطع نشوند!
   - تیک **DNS to the system resolvers:** اجازه می‌دهد سیستم با DNSهای تعریف‌شده کار کند.
   - تیک **DHCP:** تمدید خودکار IP کارت شبکه از مودم را باز می‌گذارد.
   - تیک **Learn VPN servers automatically:** آدرس IP سرورهای VPN (`xray`، `sing-box`، `openvpn`، `wireguard` و...) را خودکار می‌خواند و ذخیره می‌کند.
6. روی دکمه **Detect VPN Servers** بزنید تا لیست IP سرورهای فعلی VPN در بخش **VPN servers learned** ثبت شود *(بدون این مورد، اگر VPN قطع شود نمی‌تواند دوباره وصل شود)*. در صورت نیاز می‌توانید IP/دامنه اضافه هم در کادر **Extra allowed destinations** بنویسید.
7. دکمه **Preview nftables Rules** را بزنید تا قوانین جدول ایزوله `table inet splitroute` را ببینید، سپس کلید بالای کارت Kill Switch را روشن کرده و **Apply** را بزنید.
8. در شرایط اضطراری هر زمان اینترنت قفل شد، دکمه قرمز **Turn Off Now** (یا دستور `sudo splitroute-helper killswitch-off`) بلافاصله قوانین Kill Switch را تخلیه می‌کند.

---

### مثال ۶: استفاده از Kill Switch انتخابی (مثلاً قفل کردن تلگرام روی تانل VPN)

**صورت مسئله:** نمی‌خواهید کل اینترنت را در زمان قطعی VPN ببندید، ولی می‌خواهید مطمئن شوید ترافیک یک سرویس خاص (مثل تلگرام) فقط از داخل تانل VPN رد شود و اگر VPN قطع شد به کارت شبکه معمولی برنگردد.

**راه‌حل گام‌به‌گام:**
1. وارد **Kill Switch** شوید و در **Mode** گزینه **Block selected services** را بزنید.
2. در کارت **Guarded interfaces** کارت‌های اینترنت عادی (`enp3s0` / `wlp4s0`) را تیک بزنید.
3. در کارت **Blocked services** لیست آماده **Telegram** وجود دارد (در صورت حذف شدن، دکمه **Add Telegram Preset** آن را برمی‌گرداند و دکمه **Update from Source** رنج‌های جدید را می‌گیرد). همچنین می‌توانید با **Add List** سرویس دیگری (مثلاً با نام `Custom App` همراه IP، CIDR یا دامنه هر خط یک مورد) اضافه کنید.
4. کلید Kill Switch را روشن کنید و **Apply** را بزنید. از این لحظه تا زمانی که تانل VPN برقرار است ترافیک تلگرام از VPN می‌رود و به محض قطع VPN روی `enp3s0`/`wlp4s0` مسدود می‌شود.

---

### مثال ۷: جابه‌جایی خودکار قوانین بین خانه و شرکت با `Profiles` و `Automation`

**صورت مسئله:** وقتی در دفتر شرکت به روتر شرکت وصل می‌شوید، نیازی به قوانین دور زدن VPN نیست یا Kill Switch باید خاموش باشد؛ اما وقتی در خانه به وای‌فای خانه وصل می‌شوید باید قوانین خاص خانه و Kill Switch فعال شوند. همچنین اگر VPN قطع شد، اعلان دسکتاپ دریافت کنید.

**راه‌حل گام‌به‌گام برای Profiles:**
1. به شبکه شرکت وصل شوید و وارد **Profiles** شوید و روی **New Profile** بزنید.
2. فیلد **Name:** `Office`، در بخش **Kill switch:** گزینه `Force off`، و زیر **Active rules** فقط قانون‌های مورد نیاز شرکت را روشن بگذارید.
3. زیر بخش **Use automatically on these networks** روی دکمه **`Add Current Network (<router IP>)`** بزنید تا اثر انگشت IP و MAC روتر شرکت ذخیره شود. روی **Create** و سپس **Apply** بزنید.
4. همین کار را برای پروفایل `Home` روی شبکه خانه انجام دهید. هر زمان به هر شبکه متصل شوید، سرویس پس‌زمینه پروفایل متناظر را خودکار اعمال می‌کند.

**راه‌حل گام‌به‌گام برای Automation Triggers:**
1. وارد بخش **Automation** شوید و روی **New Trigger** بزنید.
2. فیلد **Name:** `VPN dropped alert`
3. فیلد **When:** گزینه `Full-tunnel VPN disconnects`
4. در بخش **Then:**
   - کلید **Send a notification** را روشن کنید.
   - کلید **Re-learn VPN servers (for the kill switch)** را روشن کنید.
   - در صورت نیاز، در **Kill switch** یا **Profile** اکشن خودکار تعیین کنید.
5. ذخیره کرده و **Apply** بزنید. این Trigger بلافاصله از طریق رویدادهای Netlink هسته داخل سرویس پس‌زمینه اجرا می‌شود.

---

### مثال ۸: پیدا کردن برنامه‌ای که از VPN نشت می‌کند با `Connections` و مسدودسازی آن

**صورت مسئله:** می‌خواهید ببینید الان کدام برنامه سیستم به کدام آدرس IP وصل است و آیا ترافیکی از کنار VPN نشت می‌کند یا نه.

**راه‌حل گام‌به‌گام:**
1. وارد بخش **Connections** در منوی کناری شوید (هر ۳ ثانیه به‌روزرسانی می‌شود؛ با دکمه **Pause** می‌توانید لیست را ثابت نگه دارید).
2. تیک **Only outside VPN tunnel** را بزنید یا در کادر جستجو نام برنامه (مثل `firefox` یا `curl`) یا پورت را بنویسید.
3. روی هر اتصال در لیست:
   - می‌توانید دکمه ساخت Rule مستقیم را بزنید تا سریع به پنجره **New Rule** با همان IP بروید.
   - یا اگر آدرس مشکوک/تبلیغاتی است، با دکمه مسدودسازی آن را مستقیم به **Block List** بفرستید (که هم در `nftables` روی **همه اینترفیس‌ها حتی VPN** بسته می‌شود و هم برای دامنه به `systemd-resolved` و `/etc/hosts` اضافه می‌شود).

---

## بخش ۵: راهنمای فیلدبه‌فیلد ویرایشگر قوانین و وضعیت‌ها

### فیلدهای پنجره `New Routing Rule` / `Edit Routing Rule`
- **فیلد `Name`:** نام خوانا برای قانون (اجباری).
- **کلید `Enabled`:** اگر خاموش باشد قانون در پیش‌نویس نگه داشته می‌شود ولی روی هسته نصب نمی‌شود.
- **کلید `Persistent (restored after reboot)`:**
  - روشن (`Persistent`): قانون در `/etc/splitroute/rules.json` ذخیره شده و پس از ریبوت و تغییر شبکه توسط سرویس پس‌زمینه بازیابی می‌شود.
  - خاموش (`Until reboot`): قانون در `/run/splitroute/session-rules.json` (حافظه موقت `tmpfs`) ذخیره شده و با ریبوت سیستم پاک می‌شود.
- **فیلد `Notes`:** یادداشت دلخواه که در جستجوی قوانین هم قابل جستجو است.
- **کلید `Leave routes in place when removed`:** با روشن کردن آن، هنگام حذف یا خاموش شدن این قانون، مسیرهای آن از جدول کرنل پاک نمی‌شوند؛ این گزینه مخصوص مسیرهایی است که یک نرم‌افزار دیگر هم به آن‌ها نیاز دارد (مثل مسیر اختصاصی سرور خود VPN).
- **کادر `Destinations`:** ورودی‌های مجاز شامل آدرس IPv4 تکی (`203.0.113.10`)، شبکه CIDR (`10.20.0.0/16`) یا دامنه (`example.com`)، هر کدام در یک خط یا جداشده با فاصله/ویرگول.
- **سه حالت `Send traffic via`:**
  - حالت **Interface's router:** از روتر فعلی کارت شبکه انتخابی استفاده می‌کند؛ اگر روتر DHCP در شبکه‌های مختلف عوض شود، مسیرها هم به‌طور خودکار با آن تغییر می‌کنند.
  - حالت **Directly on interface:** بسته‌ها را بدون گیت‌وی مستقیماً روی اینترفیس می‌فرستد (مناسب `ppp0`، `tun0`، `wg0`).
  - حالت **Specific gateway:** ارسال به یک آدرس IPv4 گیت‌وی ثابت بدون وابستگی به نام کارت شبکه.
- **دکمه `Resolve domains now`:** پیش‌نمایش دستورات دقیق در بخش **What will run** را همراه IPهای واقعی دامنه‌ها نشان می‌دهد.
- **تفاوت `Save` و `Save & Apply`:** دکمه `Save` فقط تغییرات را در پیش‌نویس ذخیره می‌کند (بنر نارنجی بالای صفحه تعداد تغییرات اعمال‌نشده را نشان می‌دهد)، اما `Save & Apply` همان لحظه تغییرات را روی سیستم اعمال می‌کند.

### معنای نشانگرهای وضعیت (`Rule State`)
- **وضعیت `applied` (سبز):** تمام مسیرهای مورد انتظار این قانون در جدول کرنل فعال هستند.
- **وضعیت `partial` (زرد/نارنجی):** فقط بخشی از IPهای این قانون نصب شده‌اند (مثلاً یکی از چند دامنه موقتاً Resolve نشده است).
- **وضعیت `waiting` (نارنجی):** کارت شبکه یا روتر انتخاب‌شده هنوز آماده/متصل نیست، یا DNS دامنه هنوز پاسخ نداده است؛ به محض برقراری شرایط، سرویس پس‌زمینه به‌طور خودکار آن را اعمال می‌کند.
- **وضعیت `failed` (قرمز):** دستور `ip route replace` با خطا مواجه شده است (جزئیات خطا زیر کارت Rule و در **Activity Log** قابل مشاهده است).
- **وضعیت `disabled` (خاکستری):** قانون در تنظیمات غیرفعال است.

---

## بخش ۶: معرفی کامل تمام بخش‌های برنامه

### صفحات نمای کلی (`Overview`)
- **داشبورد (`Dashboard`):** خلاصه زنده سیستم شامل کاشی‌های `Local IP`، `Public IPv4`، `Internet Egress` و `Routing Rules`؛ کارت هویت عمومی IPv4/IPv6 (کشور، شهر، ISP/ASN و مختصات)؛ کارت مقایسه IP عمومی روی تک‌تک مسیرها (`My public IP by path` با استفاده از `splitroute-probe`)؛ لیست `Managed routes` و لیست کارت‌های شبکه با سرعت لحظه‌ای دانلود/آپلود.
- **اتصالات زنده (`Connections`):** اسکن سوکت‌های کاربر با `ss -tunap` (نکته: پروسس‌های با دسترسی `root` مثل هسته VPN در این لیست نمایش داده نمی‌شوند)، فیلتر بر اساس اینترفیس یا نشت خارج از VPN، دکمه توقف موقت (`Pause`) و دکمه‌های سریع ساخت Rule یا Block.
- **نمودار ترافیک (`Traffic`):** ثبت و نمایش نمودار خطی سرعت Rx/Tx به تفکیک هر کارت شبکه در بازه‌های `15m`، `1h`، `24h` و `7d`.
- **تست سرعت (`Speed Test`):** بنچمارک دانلود و آپلود چندجریانه علیه سرورهای **Cloudflare** و **LibreSpeed** با قابلیت انتخاب واحد (`Mbps` / `MB/s`)، انتخاب کارت شبکه هدف (تست سرعت مستقیم یا از داخل VPN)، سرعت‌سنج ۲۷۰ درجه لگاریتمی، نمایش پینگ بی‌بار، جیتر، پینگ تحت بار (Bufferbloat) و تاریخچه تست‌ها.

### صفحات مسیریابی و امنیت (`Routing`)
- **قوانین مسیریابی (`Routing Rules`):** مدیریت Ruleها، جستجو بر اساس نام/مقصد/یادداشت، دکمه **Path Check** مستقیم برای هر قانون، **Duplicate**، ویرایش، حذف، ایمپورت مسیرهای استاتیک و بنر یادآور روشن کردن سرویس برای قوانین ماندگار.
- **پروفایل‌ها (`Profiles`):** جابه‌جایی دستی و خودکار مجموعه قوانین و وضعیت Kill Switch بر اساس شبکه متصل.
- **کیل‌سوییچ (`Kill Switch`):** فایروال ایزوله در جدول `table inet splitroute` با پیش‌نمایش زنده دستورات `nftables`.
- **لیست مسدودی (`Block List`):** مسدودسازی کامل IP، رنج IPv4/IPv6 و دامنه روی کل سیستم (شامل VPN) با ترکیب `nftables` + `systemd-resolved` + `/etc/hosts`.
- **جدول مسیریابی (`Routing Table`):** مشاهده زنده تمام مسیرهای IPv4 و IPv6 هسته (`ip -j route`)، فیلتر و جستجو، برچسب مالکیت مسیر (`SplitRoute` / سیستم / VPN)، جدول راهنمای فلگ‌ها (`Flag Legend`)، ابزار **Add One-off Route** (مسیر تک‌باره بدون ذخیره دائمی) و **Import Static Routes**.
- **بررسی مسیر (`Path Check`):** نمایش نتایج DNS (IPv4، IPv6، زمان پاسخ و Resolver استفاده‌شده)، تصمیم مسیریابی `ip route get`، وضعیت تطبیق با Rule/Kill Switch/Block List، تست اتصال TCP 443 و اجرای زنده `traceroute` با دکمه `Run Traceroute`.
- **تنظیمات DNS (`DNS`):** اجرای **DNS leak test** (از طریق `bash.ws`)، بررسی تمام Resolverهای فعال `resolvectl` همراه نشانگر هشدار نارنجی (`Outside the VPN tunnel`) در صورت ارسال DNS به خارج از تانل، و مدیریت **Per-domain resolvers**.

### صفحات سیستم (`System`)، نوار بالا و تنظیمات
- **کارت‌های شبکه (`Network Adapters`):** اطلاعات کامل IPv4/IPv6، MAC، روتر، DNS، MTU، فلگ‌ها و شمارنده بایت/پکت و خطا؛ تغییر نام نمایشی (`Alias`)، خاموش/روشن کردن اینترفیس (`Disable`/`Enable Interface`)، قطع/وصل Wi-Fi، دکمه `Renew DHCP`، تغییر `MTU` و دکمه `Flush DNS Cache`.
- **اتوماسیون (`Automation`):** تعریف Triggerهای لحظه‌ای بر اساس رویدادهای Netlink داخل `splitroute-helper.service`.
- **ماندگاری و سرویس (`Persistence`):** روشن/خاموش کردن `splitroute-helper.service`، تنظیم بازه بررسی دوره‌ای `Interval (s)` از `15` تا `3600` ثانیه، اجرای دستی با **Run Now**، آپدیت سرویس و مشاهده زنده فایل لاگ `/var/log/splitroute.log`.
- **پشتیبان‌گیری (`Backup & Restore`):** خروجی گرفتن (`Export Backup…`) و بازیابی فایل JSON (`Restore from File…` با انتخاب جایگزینی یا ادغام قوانین و بازیابی تنظیمات)، مدیریت اسنپ‌شات‌های خودکار و بخش **Reset to Default** (با ۵ تیک انتخابی برای اسنپ‌شات گرفتن، حذف مسیرها، حذف Ruleها، حذف سرویس و بازگردانی تنظیمات).
- **گزارش فعالیت (`Activity Log`):** ثبت تاریخچه عملیات، خطاها و خروجی دستورات سیستمی در نشست جاری.
- **نوار بالا و `Settings…`:**
  - دکمه **Apply** / **Applied** و رفرش با کلید میانبر `Ctrl+R`.
  - در پنجره `Settings…`: تنظیم بازه رفرش داشبورد (`2`، `5`، `10` یا `30` ثانیه)، نمایش اینترفیس‌های سیستمی (`docker`، `veth`، `lo`...)، مخفی‌سازی مسیرهای Link-local، انتخاب سرویس GeoIP (`ipinfo.io` یا `ipwho.is`)، چک خودکار آپدیت روزانه از GitHub Releases و دکمه `Open Data Folder`.
  - آیکون کنار ساعت (`System Tray`): قابلیت نمایش به‌صورت آیکون، پرچم کشور، پرچم + IP، یا سرعت لحظه‌ای دانلود/آپلود.

---

## بخش ۷: دستورات ترمینال، تست JSON و ابزارهای عیب‌یابی

### دستورات رابط کاربری و سرویس

<div dir="ltr">

```bash
# اجرای رابط کاربری (در نصب با .deb / .run)
splitroute

# اجرای رابط کاربری (از پوشه سورس)
./scripts/run.sh

# اجرای تست خودکار تشخیصی بدون تغییر در سیستم و بدون نیاز به روت
splitroute --selftest          # یا: ./scripts/run.sh --selftest

# بررسی نسخه و دستورات سرویس روت
/usr/local/libexec/splitroute-helper version
sudo /usr/local/libexec/splitroute-helper apply --trigger manual
sudo /usr/local/libexec/splitroute-helper detect-vpn
sudo /usr/local/libexec/splitroute-helper killswitch-off
sudo /usr/local/libexec/splitroute-helper remove-all

# استفاده مستقیم از probe برای گرفتن IP عمومی یا تست پینگ روی یک اینترفیس خاص
/usr/local/libexec/splitroute-probe public-ip --interface enp3s0
/usr/local/libexec/splitroute-probe ping --interface enp3s0 --url https://speed.cloudflare.com/__down?bytes=0
```

</div>

### مثال پیش‌نمایش و تست فایل قوانین JSON با `splitroute-helper plan`

می‌توانید بدون ایجاد هیچ تغییری در شبکه، یک فایل JSON نمونه بسازید و ببینید `splitroute-helper` دقیقاً چه دستوراتی تولید می‌کند و آیا آن مسیرها در حال حاضر نصب هستند یا خیر:

<div dir="ltr">

```bash
cat > /tmp/sample-rules.json <<'EOF'
{
  "version": 1,
  "rules": [
    {
      "id": "tiddev-internal",
      "name": "Tiddev Internal",
      "destinations": [
        "talk.tiddev.com",
        "ci.tiddev.com",
        "portal.tiddev.com",
        "fin.tiddev.com",
        "192.168.100.67",
        "192.168.100.52",
        "192.168.100.105"
      ],
      "via": {
        "kind": "interfaceRouter",
        "interface": "enp3s0"
      },
      "enabled": true,
      "persistent": true,
      "notes": "Company internal hosts outside VPN"
    }
  ]
}
EOF

/usr/local/libexec/splitroute-helper plan /tmp/sample-rules.json
```

</div>

---

## بخش ۸: مسیر فایل‌ها، نگهداری و رفع مشکلات رایج

### نقشه فایل‌ها و دایرکتوری‌ها

| توضیح فایل یا پوشه | مسیر در سیستم | مالک | کاربرد |
|---|---|---|---|
| **پیش‌نویس کاربر** | `~/.config/splitroute/workspace.json` | `کاربر` | قوانین، پروفایل‌ها، اتوماسیون، Kill Switch، نام کارت‌ها و تنظیمات |
| **تنظیمات رابط کاربری** | `~/.config/splitroute/ui_prefs.json` | `کاربر` | تنظیمات نوار وضعیت (Tray) و زمان آخرین چک آپدیت |
| **پوشه پشتیبان‌ها** | `~/.local/share/splitroute/Backups/` | `کاربر` | فایل‌های بکاپ دستی و اسنپ‌شات‌های خودکار JSON |
| **تاریخچه ترافیک** | `~/.local/share/splitroute/traffic-history.json` | `کاربر` | نمونه‌های مصرف شبکه برای نمودار Traffic |
| **تاریخچه تست سرعت** | `~/.local/share/splitroute/speedtests.json` | `کاربر` | نتایج تست‌های سرعت گذشته |
| **قوانین ماندگار** | `/etc/splitroute/rules.json` | `root` | قوانین دائمی برای اعمال در بوت و پس از تغییر شبکه |
| **پیکربندی فایروال و اتوماسیون** | `/etc/splitroute/killswitch.json` | `root` | وضعیت اعمال‌شده Kill Switch، Block List و Triggerها |
| **کش DNS دامنه‌ها** | `/etc/splitroute/dns-cache.json` | `root` | آخرین IPهای Resolveشده برای بازیابی سریع در بوت |
| **سرورهای VPN یادگیری‌شده** | `/etc/splitroute/learned-vpn-servers.json` | `root` | آدرس سرورهای VPN کشف‌شده برای اجازه عبور در Kill Switch |
| **فایل سرویس systemd** | `/etc/systemd/system/splitroute-helper.service` | `root` | تنظیمات سرویس پس‌زمینه سیستم |
| **دایرکتوری موقت اجرا** | `/run/splitroute/` | `root` | فایل‌های موقت `tmpfs` (`session-rules.json`، `status.json`، `events.json`، `killswitch.nft`) |
| **فایل لاگ سرویس** | `/var/log/splitroute.log` | `root` | گزارش اجرای دستورات روت و سرویس |

### رفع مشکلات رایج

- **وضعیت یک قانون دامنه روی `waiting` می‌ماند یا Resolve نمی‌شود:**
  - داخل پنجره ویرایش قانون روی **Resolve domains now** کلیک کنید یا دامنه را در **Path Check** تست نمایید.
  - اگر دامنه داخلی است، طبق مثال ۲ آدرس DNS سرور شرکت را هم در **Destinations** (برای عبور از کارت شبکه شرکت) و هم در **DNS › Per-domain resolvers** ثبت کنید.
- **یک سایت با وجود اضافه شدن به Rule باز هم از VPN می‌رود:**
  - بسیاری از سایت‌های پشت CDN (مثل Cloudflare) هر بار چند IP متفاوت دارند یا مرورگر از **DNS over HTTPS (DoH)** استفاده می‌کند و IP دیگری می‌گیرد. برای آدرس‌های داخلی شرکت DNS ثابت است؛ برای سایت‌های عمومی DoH مرورگر را غیرفعال کنید یا رنج CIDR آن سرویس را وارد کنید و سپس با دکمه **Run Now** در **Persistence** یا **Refresh** مسیر را بررسی کنید.
- **تست سرعت روی یک کارت شبکه مشخص یا IP عمومی به تفکیک مسیر خطا می‌دهد:**
  - بررسی کنید مجوز `cap_net_raw=ep` روی `splitroute-probe` فعال باشد؛ در صورت نبودن، از **Persistence** یا با دستور زیر فعالش کنید:

<div dir="ltr">

```bash
getcap /usr/local/libexec/splitroute-probe
sudo setcap cap_net_raw=ep /usr/local/libexec/splitroute-probe
```

</div>

- **اگر پس از روشن کردن Kill Switch دسترسی شبکه قفل شد:**
  - در برنامه روی **Turn Off Now** در صفحه **Kill Switch** بزنید، یا در ترمینال دستور `sudo /usr/local/libexec/splitroute-helper killswitch-off` را اجرا کنید تا `table inet splitroute` فوراً خالی شود.

</div>
