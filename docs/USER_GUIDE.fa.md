<div dir="rtl">

# راهنمای کامل کاربری اسپلیت‌روت (SplitRoute)

> **زبان / Language:** **فارسی** | [English (User Guide)](USER_GUIDE.md)

نرم‌افزار **SplitRoute** یک ابزار بومی لینوکس برای مدیریت مسیریابی بر اساس مقصد (`Split Tunneling`)، تفکیک DNS بر اساس دامنه و فایروال/Kill Switch ایزوله‌شده با `nftables` است. این برنامه بدون تغییر دادن فایل‌های تنظیمات کلاینت VPN، تصمیم‌های مسیریابی را مستقیماً در هسته لینوکس مدیریت می‌کند.

---

## فهرست مطالب

- [بخش ۱: پیش‌نیازهای سیستم](#بخش-۱-پیش‌نیازهای-سیستم)
- [بخش ۲: روش‌های نصب](#بخش-۲-روش‌های-نصب)
- [بخش ۳: راه‌اندازی اولیه (`Setup Assistant`)](#بخش-۳-راه‌اندازی-اولیه-setup-assistant)
- [بخش ۴: آموزش گام‌به‌گام سناریوهای کاربردی](#بخش-۴-آموزش-گام‌به‌گام-سناریوهای-کاربردی)
- [بخش ۵: معرفی کامل تمام بخش‌های برنامه](#بخش-۵-معرفی-کامل-تمام-بخش‌های-برنامه)
- [بخش ۶: دستورات ترمینال و ابزارهای عیب‌یابی](#بخش-۶-دستورات-ترمینال-و-ابزارهای-عیب‌یابی)
- [بخش ۷: مسیر فایل‌ها و تنظیمات در سیستم](#بخش-۷-مسیر-فایل‌ها-و-تنظیمات-در-سیستم)
- [بخش ۸: رفع مشکلات رایج و حذف برنامه](#بخش-۸-رفع-مشکلات-رایج-و-حذف-برنامه)

---

## بخش ۱: پیش‌نیازهای سیستم

تست‌شده روی **Ubuntu 24.04 LTS** و سازگار با توزیع‌های مدرن لینوکس مبتنی بر `systemd`:

- **زبان پایتون (`Python 3.10+`)** همراه با کتابخانه‌های GTK4 و Libadwaita (`python3-gi`، `python3-cairo`، `gir1.2-gtk-4.0`، `gir1.2-adw-1`)
- **ابزارهای استاندارد شبکه لینوکس:** `iproute2` (`ip` و `ss`)، `nftables` (`nft`)، `network-manager` (`nmcli`)، `systemd-resolved` (`resolvectl`)، `pkexec` / `policykit-1`، `traceroute` و `libcap2-bin`
- **زبان Go (`1.22+`):** فقط برای بیلد از روی سورس لازم است؛ هنگام نصب با فایل `.deb` یا `.run` نیازی به Go نیست.

---

## بخش ۲: روش‌های نصب

### روش اول: بسته استاندارد `.deb` (Ubuntu / Debian)

آخرین نسخه فایل `.deb` را از صفحه [GitHub Releases](https://github.com/lord-amin/split-router/releases/latest) دانلود کنید، روی آن دو بار کلیک کنید یا با دستور زیر نصب نمایید:

<div dir="ltr">

```bash
wget https://github.com/lord-amin/split-router/releases/download/v1.0.0/splitroute_1.0.0_amd64.deb
sudo apt install ./splitroute_1.0.0_amd64.deb
```

</div>

### روش دوم: فایل نصبی تکی `.run` (مشابه نصاب تک‌فایلی)

در این روش هم نیازی به نصب Go یا `git` نیست و پیش‌نیازهای `apt` به‌طور خودکار نصب می‌شوند:

<div dir="ltr">

```bash
chmod +x splitroute-1.0.0-linux-amd64.run
./splitroute-1.0.0-linux-amd64.run
```

</div>

سوییچ‌های کمکی فایل `.run`:
- **بررسی سلامت فایل نصبی:** `./splitroute-1.0.0-linux-amd64.run --check`
- **استخراج فایل `.deb` در پوشه دلخواه:** `./splitroute-1.0.0-linux-amd64.run --extract ./out`
- **حذف کامل برنامه از سیستم:** `./splitroute-1.0.0-linux-amd64.run --uninstall`

در هر دو روش بالا، موارد زیر نصب می‌شوند:
- کدهای برنامه در `/opt/splitroute`
- دستور اجرایی `/usr/bin/splitroute` و آیکون **SplitRoute** در منوی برنامه‌ها
- سرویس روت `/usr/local/libexec/splitroute-helper`
- ابزار تست پینگ و سرعت `/usr/local/libexec/splitroute-probe` (با دسترسی `cap_net_raw=ep`)

### روش سوم: دانلود سورس و بیلد دستی

<div dir="ltr">

```bash
sudo apt update && sudo apt install -y \
  golang-go python3-gi python3-cairo gir1.2-gtk-4.0 gir1.2-adw-1 \
  iproute2 nftables network-manager policykit-1 traceroute libcap2-bin

git clone https://github.com/lord-amin/split-router.git
cd split-router

# ۱. بیلد باینری‌های Go و بررسی محیط GTK4/Libadwaita
./scripts/build.sh

# ۲. نصب شورتکات منوی برنامه‌ها برای کاربر فعلی
./scripts/install.sh

# ۳. (اختیاری) نصب باینری‌های سیستمی در /usr/local/libexec
./scripts/install.sh --system

# ۴. اجرای برنامه
./scripts/run.sh
```

</div>

> **نکته:** اگر با `./scripts/install.sh` نصب می‌کنید، فایل `.desktop` به `./scripts/run.sh` داخل همان پوشه اشاره دارد، پس پوشه `split-router` را پاک نکنید. برای ساخت فایل‌های `.deb` و `.run` در پوشه `dist/` می‌توانید از `./scripts/package.sh` استفاده کنید.

---

## بخش ۳: راه‌اندازی اولیه (`Setup Assistant`)

در اولین اجرا (یا از منوی بالا سمت راست `≡` ← **Setup Assistant…** / بخش **Persistence › Setup Assistant**):

- **نصب سرویس پس‌زمینه و ابزار پینگ (`Install the background service & probe`):** روی **Install…** کلیک کنید و رمز عبور سیستم را وارد کنید. با این کار `/usr/local/libexec/splitroute-helper`، `/usr/local/libexec/splitroute-probe` (`cap_net_raw=ep`) و سرویس `splitroute-helper.service` نصب و فعال می‌شوند.
- **اجرای خودکار هنگام ورود (`Open the app at login`):** *(اختیاری)* پنجره برنامه را پس از لاگین باز می‌کند. توجه کنید حتی با بسته بودن پنجره هم مادامی که سرویس پس‌زمینه فعال باشد، مسیریابی‌ها کار می‌کنند.
- **نمایش آیکون در نوار وضعیت (`Show the system tray icon`):** *(اختیاری)* با بستن پنجره، برنامه در پس‌زمینه و کنار ساعت فعال می‌ماند.
- **وارد کردن مسیرهای استاتیک قبلی (`Import existing static routes`):** *(در صورت وجود)* مسیرهای دستی قبلی سیستم را به قانون‌های تحت مدیریت SplitRoute تبدیل می‌کند.

---

## بخش ۴: آموزش گام‌به‌گام سناریوهای کاربردی

### الف) دسترسی به سایت‌ها و سرورهای داخلی شرکت هنگام روشن بودن VPN

**هدف:** اینترنت عادی از VPN (`ppp0`، `tun0`، `wg0` و...) عبور کند، اما دامنه‌ها و IPهای داخلی شرکت مستقیم از کارت شبکه محلی (LAN / Wi-Fi) باز شوند.

- **گام اول:** در منوی سمت چپ وارد **Routing Rules** شوید و روی دکمه **New Rule** بزنید.
- **گام دوم (بخش `General`):**
  - فیلد **Name:** یک نام دلخواه بنویسید (مثلاً `Tiddev Internal`).
  - گزینه **Enabled:** روشن بگذارید (`ON`).
  - گزینه **Persistent (restored after reboot):** روشن بگذارید (`ON`) تا بعد از ریستارت و قطع و وصل شدن VPN دوباره اعمال شود.
- **گام سوم (کادر `Destinations`):** هر دامنه، IP یا رنج شبکه (CIDR) را در یک خط جدا وارد کنید:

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

*(نکته: اگر کل یک رنج مثل `192.168.100.0/24` باید مستقیم رد شود، می‌توانید مستقیم همان CIDR را وارد کنید.)*

- **گام چهارم (بخش `Send traffic via`):**
  - حالت **Interface's router** را انتخاب کنید.
  - از لیست کشویی، کارت شبکه متصل به اینترنت/شبکه شرکت (مثل `enp3s0` / **Ethernet** یا **Wi-Fi**) را انتخاب کنید — **نه** تانل VPN (مثل `ppp0`).
- **گام پنجم (اختیاری):** دکمه **Resolve domains now** را بزنید تا دستورات دقیق `ip route replace ...` و IPهای ترجمه‌شده هر دامنه را ببینید.
- **گام ششم:** روی **Save & Apply** کلیک کنید و رمز PolicyKit را وارد نمایید.

### ب) تنظیم DNS داخلی شرکت (وقتی دامنه‌های داخلی فقط با DNS شرکت باز می‌شوند)

اگر دامنه‌های شرکت (مثل `*.tiddev.com`) فقط توسط DNS سرورهای داخلی شرکت (مثلاً `192.168.100.2` و `192.168.100.3`) ترجمه می‌شوند:

- **گام اول:** آدرس IP این DNS سرورها (یا کل رنج مثلاً `192.168.100.0/24`) را هم داخل همان Rule در بخش **Destinations** قرار دهید تا بسته DNS از کارت شبکه شرکت خارج شود و داخل VPN نیفتد.
- **گام دوم:** از منوی سمت چپ وارد **DNS** شوید و در کارت **Per-domain resolvers** روی **Add** بزنید:
  - کادر **Domain:** دامنه اصلی مثل `tiddev.com` را وارد کنید *(تمام زیردامنه‌ها مثل `portal.tiddev.com` و `fin.tiddev.com` را پوشش می‌دهد)*.
  - کادر **Name servers:** آدرس سرورها مثل `192.168.100.2 192.168.100.3` را بنویسید.
  - گزینه **Enabled** را روشن بگذارید، **Save** را بزنید و سپس دکمه **Apply** بالا را کلیک کنید.
- **گام سوم:** از بخش **Path Check** دامنه یا IP مورد نظر را تست کنید تا مطمئن شوید مسیر خروجی روی Ethernet یا Wi-Fi قرار گرفته است.

### ج) جلوگیری از نشت ترافیک با Kill Switch هنگام قطع شدن VPN

- **گام اول:** وارد بخش **Kill Switch** شوید.
- **گام دوم:** یکی از دو حالت زیر را انتخاب کنید:
  - حالت **Block selected services:** فقط سرویس‌های انتخاب‌شده (مثلاً لیست آماده تلگرام یا لیست‌های سفارشی) را در مسیرهای غیرمجاز مسدود می‌کند.
  - حالت **Block everything except allowed:** حالت سخت‌گیرانه؛ کل ترافیک خروجی را می‌بندد به‌جز تانل(های) VPN انتخابی، شبکه‌های محلی (در صورت نیاز) و آدرس سرورهای VPN که به‌صورت خودکار شناسایی و یادگیری شده‌اند (`xray`، `sing-box`، `v2ray`، `openvpn`، `wireguard` و...).
- **گام سوم:** با دکمه **Preview nftables Rules** می‌توانید قوانین دقیق `table inet splitroute` را قبل از اعمال ببینید و سپس **Apply** را بزنید.

---

## بخش ۵: معرفی کامل تمام بخش‌های برنامه

### صفحات نمای کلی (`Overview`)
- **داشبورد (`Dashboard`):** نمایش IP محلی، IP عمومی IPv4/IPv6 همراه پرچم کشور، شهر و ISP/ASN، مسیر پیش‌فرض اینترنت (`Internet Egress`)، خلاصه وضعیت قوانین، مقایسه IP عمومی به تفکیک هر کارت شبکه (`My public IP by path`)، مسیرهای تحت مدیریت و وضعیت لحظه‌ای کارت‌های شبکه.
- **اتصالات زنده (`Connections`):** مانیتور لحظه‌ای سوکت‌ها (`ss -tunap`) همراه نام برنامه، آدرس مقصد، پورت و کارت شبکه عبوری. اتصالات خارج از تانل VPN را مشخص می‌کند و اجازه می‌دهد با یک کلیک برای آن‌ها Rule بسازید یا مسدودشان کنید.
- **نمودار ترافیک (`Traffic`):** نمودار تاریخی مصرف دانلود و آپلود هر کارت شبکه در بازه‌های **15m**، **1h**، **24h** و **7d**.
- **تست سرعت (`Speed Test`):** تست سرعت چندجریانه (Cloudflare و LibreSpeed) همراه عقربه لگاریتمی ۲۷۰ درجه، نمودار لحظه‌ای، پینگ و جیتر، پینگ تحت بار و امکان تست اختصاصی روی یک کارت شبکه مشخص با `splitroute-probe`.

### صفحات مسیریابی و امنیت (`Routing`)
- **قوانین مسیریابی (`Routing Rules`):** ساخت، ویرایش، کپی (`Duplicate`)، جستجو، فعال/غیرفعال‌سازی و حذف قوانین مسیریابی. از سه حالت ارسال پشتیبانی می‌کند: `Interface's router` (هماهنگ با تغییرات گیت‌وی DHCP)، `Directly on interface` (مناسب تانل‌های VPN/PPP) و `Specific gateway`. گزینه `Leave routes in place when removed` برای مسیرهایی است که نباید با غیرفعال شدن قانون حذف شوند.
- **پروفایل‌ها (`Profiles`):** ساخت پروفایل‌های مختلف (مثلاً خانه / شرکت) شامل مجموعه قوانین فعال و تنظیمات Kill Switch (`Leave as configured`، `Force on`، `Force off`). قابلیت تغییر دستی یا خودکار بر اساس اثر انگشت شبکه (IP/MAC روتر).
- **کیل‌سوییچ (`Kill Switch`):** کنترل فایروال ایزوله در جدول `table inet splitroute` بدون دستکاری قوانین `ufw` و `docker`.
- **لیست مسدودی (`Block List`):** مسدودسازی دائمی IP، رنج IPv4/IPv6 و دامنه روی تمام کارت‌های شبکه (حتی VPN) با استفاده از `nftables` + `systemd-resolved` + `/etc/hosts`.
- **جدول مسیریابی (`Routing Table`):** نمایش زنده جدول مسیریابی IPv4 و IPv6 هسته لینوکس همراه برچسب مالکیت هر مسیر، افزودن/حذف مسیر تک‌باره و ابزار `Import Static Routes`.
- **بررسی مسیر (`Path Check`):** ابزار بررسی دقیق مسیر هر IP یا دامنه؛ خروجی DNS، تصمیم `ip route get`، قانون منطبق در SplitRoute، وضعیت Kill Switch و Block List، تاخیر TCP 443 و `traceroute` زنده را نمایش می‌دهد.
- **تنظیمات DNS (`DNS`):** شامل **DNS leak test** از طریق `bash.ws`، لیست Resolverهای فعال `resolvectl` همراه هشدار نشت، و مدیریت **Per-domain resolvers** (از طریق لینک‌های مجازی `srdns*`).

### صفحات سیستم و نگهداری (`System`)
- **کارت‌های شبکه (`Network Adapters`):** جزئیات کامل کارت‌های شبکه (IP، MAC، گیت‌وی، DNS، MTU، حجم مصرف)، نام‌گذاری دلخواه کارت‌ها، خاموش/روشن کردن کارت یا Wi-Fi، تمدید DHCP، ویرایش DNS/MTU و دکمه **Flush DNS Cache**.
- **اتوماسیون (`Automation`):** تعریف قانون‌های خودکار روی رویدادهای Netlink در سرویس پس‌زمینه:
  - رویدادهای قابل انتخاب: قطع VPN (`Full-tunnel VPN disconnects`)، وصل VPN (`Full-tunnel VPN connects`)، قطع یا وصل اینترفیس، تغییر مسیر اینترنت، یا تغییر شبکه.
  - اکشن‌های قابل اجرا: ارسال نوتیفیکیشن، یادگیری مجدد سرورهای VPN، تغییر حالت Kill Switch یا تعویض/پاک کردن پروفایل.
- **ماندگاری و سرویس (`Persistence`):** مدیریت سرویس `splitroute-helper.service` (روشن/خاموش، بازه بررسی دوره‌ای `Interval (s)` بین `15` تا `3600` ثانیه، دکمه **Run Now** و **Update Service**)، تنظیم اجرای خودکار در استارتاپ، آیکون Tray و مشاهده زنده لاگ سرویس (`/var/log/splitroute.log`).
- **پشتیبان‌گیری (`Backup & Restore`):** خروجی گرفتن و بازیابی فایل پشتیبان JSON (جایگزینی یا ادغام قوانین و تنظیمات)، دسترسی به اسنپ‌شات‌های خودکار و بازگشت به تنظیمات اولیه.
- **گزارش فعالیت (`Activity Log`):** گزارش تمام عملیات و تغییرات این نشست همراه جزئیات موفقیت یا خطا.
- **درباره برنامه (`About`):** اطلاعات نسخه، معماری و لینک‌های پروژه.

### نوار بالا، منو و آیکون کنار ساعت (`System Tray`)
- دکمه **Apply / Applied:** هر زمان تغییری بدهید فعال می‌شود و با یک پرامپت `pkexec` تمام تغییرات را هم‌زمان اعمال می‌کند.
- دکمه رفرش (`Ctrl+R`):** اسکن فوری وضعیت شبکه، سوکت‌ها، DNS و سرویس.
- منوی اصلی (`≡`):** دسترسی سریع به `New Routing Rule`، `Flush DNS Cache`، `Setup Assistant…`، `Settings…` و `Quit SplitRoute`.

---

## بخش ۶: دستورات ترمینال و ابزارهای عیب‌یابی

<div dir="ltr">

```bash
# اجرای برنامه (در صورت نصب با .deb یا .run)
splitroute

# اجرای برنامه (از پوشه سورس)
./scripts/run.sh

# تست عیب‌یابی بدون نیاز به دسترسی روت (نمایش کارت‌ها، DNS، تست مسیر، پیش‌نمایش nft و IP عمومی)
splitroute --selftest          # یا: ./scripts/run.sh --selftest

# بررسی پیش‌نمایش اجرای قوانین از فایل JSON
/usr/local/libexec/splitroute-helper plan /etc/splitroute/rules.json

# دستورات مدیریتی سرویس روت
splitroute-helper version
sudo splitroute-helper apply --trigger manual
sudo splitroute-helper detect-vpn
sudo splitroute-helper killswitch-off
sudo splitroute-helper remove-all

# تست پینگ یا IP عمومی روی یک اینترفیس مشخص با probe
/usr/local/libexec/splitroute-probe public-ip --interface enp3s0
/usr/local/libexec/splitroute-probe ping --interface enp3s0 --url https://speed.cloudflare.com/__down?bytes=0
```

</div>

---

## بخش ۷: مسیر فایل‌ها و تنظیمات در سیستم

| شرح فایل یا پوشه | مسیر در سیستم | مالک | کاربرد |
|---|---|---|---|
| **پیکربندی کاربر** | `~/.config/splitroute/workspace.json` | `کاربر` | پیش‌نویس قوانین، پروفایل‌ها، اتوماسیون، Kill Switch، نام کارت‌ها و تنظیمات |
| **تنظیمات رابط کاربری** | `~/.config/splitroute/ui_prefs.json` | `کاربر` | تنظیمات پنجره و System Tray |
| **پوشه بکاپ‌ها** | `~/.local/share/splitroute/Backups/` | `کاربر` | بکاپ‌های دستی و خودکار JSON |
| **تاریخچه ترافیک** | `~/.local/share/splitroute/traffic-history.json` | `کاربر` | تاریخچه مصرف ترافیک کارت‌های شبکه |
| **تاریخچه تست سرعت** | `~/.local/share/splitroute/speedtests.json` | `کاربر` | تاریخچه تست‌های سرعت |
| **قوانین ماندگار** | `/etc/splitroute/rules.json` | `root` | قوانین ماندگار برای اعمال هنگام بوت شدن سیستم |
| **تنظیمات Kill Switch** | `/etc/splitroute/killswitch.json` | `root` | تنظیمات اعمال‌شده Kill Switch، Block List و اتوماسیون |
| **کش DNS دامنه‌ها** | `/etc/splitroute/dns-cache.json` | `root` | آخرین IPهای Resolveشده دامنه‌ها برای بازیابی سریع در بوت |
| **سرورهای VPN یادگیری‌شده** | `/etc/splitroute/learned-vpn-servers.json` | `root` | IP سرورهای VPN برای اجازه عبور در Kill Switch |
| **سرویس systemd** | `/etc/systemd/system/splitroute-helper.service` | `root` | فایل سرویس پس‌زمینه سیستم |
| **وضعیت زمان اجرا** | `/run/splitroute/` | `root` | مسیر موقت `tmpfs` (`session-rules.json`، `status.json`، `events.json`، `killswitch.nft`) |
| **فایل لاگ سرویس** | `/var/log/splitroute.log` | `root` | گزارش اجرای `splitroute-helper` و سرویس |

---

## بخش ۸: رفع مشکلات رایج و حذف برنامه

### مشکلات رایج

- **وضعیت یک قانون دامنه روی `waiting` می‌ماند یا Resolve نمی‌شود:**
  - در پنجره ویرایش قانون دکمه **Resolve domains now** را بزنید یا دامنه را در **Path Check** چک کنید.
  - اگر دامنه داخلی است، مطمئن شوید خود DNS سرور شرکت خارج از تانل VPN قابل دسترسی است و در بخش **DNS › Per-domain resolvers** تعریف شده است.
- **تست سرعت یا Public IP برای یک کارت شبکه خاص خطا می‌دهد:**
  - بررسی کنید دسترسی `cap_net_raw=ep` روی `splitroute-probe` فعال باشد؛ در صورت نبودن، از بخش **Persistence** سرویس را دوباره نصب یا با دستور زیر فعال کنید:

<div dir="ltr">

```bash
getcap /usr/local/libexec/splitroute-probe
sudo setcap cap_net_raw=ep /usr/local/libexec/splitroute-probe
```

</div>

- **مسیرها بعد از ریبوت یا قطع و وصل شدن VPN برنمی‌گردند:**
  - مطمئن شوید تیک **Persistent (restored after reboot)** داخل آن Rule روشن است و سرویس پس‌زمینه در بخش **Persistence** فعال (`On`) است.

### حذف کامل برنامه

- **در صورت نصب با بسته `.deb` یا `.run`:**

<div dir="ltr">

```bash
sudo apt remove splitroute
# یا برای پاک کردن کامل فایل‌های /etc/splitroute و سرویس systemd:
sudo apt purge splitroute
```

</div>

- **در صورت نصب از روی سورس:**
  - ابتدا از بخش **Persistence** سرویس و قوانین را پاک کنید (یا دستور `sudo /usr/local/libexec/splitroute-helper remove-all` را اجرا کنید).
  - سپس فایل‌های `/usr/local/libexec/splitroute-helper`، `/usr/local/libexec/splitroute-probe` و `~/.local/share/applications/splitroute.desktop` را حذف نمایید.

</div>
