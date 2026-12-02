# راهنمای کامل کاربری SplitRoute (اسپلیت‌روت)

> **زبان / Language:** **فارسی** | [English (User Guide)](USER_GUIDE.md)

**SplitRoute** یک ابزار بومی لینوکس برای مدیریت مسیریابی بر اساس مقصد (Split Tunneling)، تفکیک DNS بر اساس دامنه و فایروال/Kill Switch ایزوله‌شده با `nftables` است. این برنامه بدون تغییر دادن فایل‌های تنظیمات کلاینت VPN، تصمیم‌های مسیریابی را مستقیماً در هسته لینوکس مدیریت می‌کند.

---

## فهرست مطالب

1. [پیش‌نیازهای سیستم](#1-پیش‌نیازهای-سیستم)
2. [روش‌های نصب](#2-روش‌های-نصب)
3. [راه‌اندازی اولیه (Setup Assistant)](#3-راه‌اندازی-اولیه-setup-assistant)
4. [آموزش گام‌به‌گام سناریوهای کاربردی](#4-آموزش-گام‌به‌گام-سناریوهای-کاربردی)
5. [معرفی کامل تمام بخش‌های برنامه](#5-معرفی-کامل-تمام-بخش‌های-برنامه)
6. [دستورات ترمینال و ابزارهای عیب‌یابی](#6-دستورات-ترمینال-و-ابزارهای-عیب‌یابی)
7. [مسیر فایل‌ها و تنظیمات در سیستم](#7-مسیر-فایل‌ها-و-تنظیمات-در-سیستم)
8. [رفع مشکلات رایج و حذف برنامه](#8-رفع-مشکلات-رایج-و-حذف-برنامه)

---

## 1. پیش‌نیازهای سیستم

تست‌شده روی **Ubuntu 24.04 LTS** و سازگار با توزیع‌های مدرن لینوکس مبتنی بر `systemd`:

- **Python `3.10+`** همراه با کتابخانه‌های GTK4 و Libadwaita (`python3-gi`, `python3-cairo`, `gir1.2-gtk-4.0`, `gir1.2-adw-1`)
- **ابزارهای استاندارد شبکه لینوکس**: `iproute2` (`ip`, `ss`), `nftables` (`nft`), `network-manager` (`nmcli`), `systemd-resolved` (`resolvectl`), `pkexec` / `policykit-1`, `traceroute`, `libcap2-bin`
- **Go `1.22+`** *(فقط برای بیلد از روی سورس لازم است؛ هنگام نصب با فایل `.deb` یا `.run` نیازی به Go نیست)*

---

## 2. روش‌های نصب

### روش اول: فایل نصبی تکی `.run` (مشابه نصاب تک‌فایلی — پیشنهادی برای کاربران)

در این روش نیازی به نصب Go یا `git` نیست و پیش‌نیازهای `apt` هم به‌طور خودکار نصب می‌شوند:

```bash
chmod +x splitroute-1.0.0-linux-amd64.run
./splitroute-1.0.0-linux-amd64.run
```

سوییچ‌های کمکی فایل `.run`:
- `./splitroute-1.0.0-linux-amd64.run --check` — بررسی سلامت بسته درون فایل نصبی
- `./splitroute-1.0.0-linux-amd64.run --extract ./out` — استخراج فایل `.deb` داخل پوشه دلخواه
- `./splitroute-1.0.0-linux-amd64.run --uninstall` — حذف کامل برنامه از سیستم

### روش دوم: بسته استاندارد `.deb` (Ubuntu / Debian)

می‌توانید روی فایل `.deb` دو بار کلیک کنید یا از ترمینال اجرا نمایید:

```bash
sudo apt install ./splitroute_1.0.0_amd64.deb
```

در هر دو روش بالا، موارد زیر نصب می‌شوند:
- کدهای برنامه در `/opt/splitroute`
- دستور اجرایی `/usr/bin/splitroute` و آیکون **SplitRoute** در منوی برنامه‌ها
- سرویس روت `/usr/local/libexec/splitroute-helper`
- ابزار تست پینگ/سرعت `/usr/local/libexec/splitroute-probe` (با دسترسی `cap_net_raw=ep`)

### روش سوم: دانلود سورس و بیلد دستی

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

> **نکته:** اگر با `./scripts/install.sh` نصب می‌کنید، فایل `.desktop` به `./scripts/run.sh` داخل همان پوشه اشاره دارد، پس پوشه `split-router` را پاک نکنید. برای ساخت فایل‌های `.deb` و `.run` در پوشه `dist/` می‌توانید از `./scripts/package.sh` استفاده کنید.

---

## 3. راه‌اندازی اولیه (Setup Assistant)

در اولین اجرا (یا از منوی بالا سمت راست `≡` ← **Setup Assistant…** / بخش **Persistence › Setup Assistant**):

1. **Install the background service & probe**: روی **Install…** کلیک کنید و رمز عبور سیستم را وارد کنید. با این کار `/usr/local/libexec/splitroute-helper`، `/usr/local/libexec/splitroute-probe` (`cap_net_raw=ep`) و سرویس `splitroute-helper.service` نصب و فعال می‌شوند.
2. **Open the app at login** *(اختیاری)*: اجرای خودکار پنجره برنامه پس از لاگین. توجه کنید حتی با بسته بودن پنجره هم مادامی که سرویس پس‌زمینه فعال باشد، مسیریابی‌ها کار می‌کنند.
3. **Show the system tray icon** *(اختیاری)*: نمایش آیکون در نوار وضعیت (System Tray) و زنده ماندن برنامه هنگام بستن پنجره.
4. **Import existing static routes** *(در صورت وجود مسیر استاتیک قدیمی)*: تبدیل مسیرهای دستی قبلی به Ruleهای تحت مدیریت SplitRoute.

---

## 4. آموزش گام‌به‌گام سناریوهای کاربردی

### الف) دسترسی به سایت‌ها و سرورهای داخلی شرکت هنگام روشن بودن VPN

**هدف:** اینترنت عادی از VPN (`ppp0`، `tun0`، `wg0` و...) عبور کند، اما دامنه‌ها و IPهای داخلی شرکت مستقیم از کارت شبکه محلی (LAN / Wi-Fi) باز شوند.

1. در منوی سمت چپ وارد **Routing Rules** شوید و روی **New Rule** بزنید.
2. در بخش **General**:
   - **Name**: یک نام دلخواه بگذارید (مثلاً `Tiddev Internal`).
   - **Enabled**: روشن (ON).
   - **Persistent (restored after reboot)**: روشن (ON) تا بعد از ریستارت و قطع و وصل شدن VPN دوباره اعمال شود.
3. در کادر **Destinations**، هر دامنه، IP یا رنج شبکه (CIDR) را در یک خط جدا بنویسید:
   ```text
   talk.tiddev.com
   ci.tiddev.com
   portal.tiddev.com
   fin.tiddev.com
   192.168.100.67
   192.168.100.52
   192.168.100.105
   ```
   *(نکته: اگر کل یک رنج مثل `192.168.100.0/24` باید مستقیم رد شود، می‌توانید مستقیم همان CIDR را وارد کنید.)*
4. در بخش **Send traffic via**:
   - گزینه **Interface's router** را انتخاب کنید.
   - از لیست کشویی، کارت شبکه متصل به اینترنت/شبکه شرکت (مثل `enp3s0` / **Ethernet** یا **Wi-Fi**) را انتخاب کنید — **نه** تانل VPN (مثل `ppp0`).
5. دکمه **Resolve domains now** را بزنید تا دستورات دقیق `ip route replace ...` و IPهای ترجمه‌شده هر دامنه را ببینید.
6. روی **Save & Apply** کلیک کنید و رمز PolicyKit را وارد کنید.

### ب) تنظیم DNS داخلی شرکت (وقتی دامنه‌های داخلی فقط با DNS شرکت باز می‌شوند)

اگر دامنه‌های شرکت (مثل `*.tiddev.com`) فقط توسط DNS سرورهای داخلی شرکت (مثلاً `192.168.100.2` و `192.168.100.3`) ترجمه می‌شوند:

1. IP این DNS سرورها (یا کل رنج مثلاً `192.168.100.0/24`) را هم داخل همان Rule بخش **Destinations** قرار دهید تا بسته DNS از کارت شبکه شرکت خارج شود و داخل VPN نیفتد.
2. از منوی سمت چپ وارد **DNS** شوید ← در کارت **Per-domain resolvers** روی **Add** بزنید:
   - **Domain**: مثلاً `tiddev.com` *(تمام زیردامنه‌ها مثل `portal.tiddev.com` و `fin.tiddev.com` را پوشش می‌دهد)*
   - **Name servers**: مثلاً `192.168.100.2 192.168.100.3`
   - **Enabled** را روشن بگذارید، **Save** را بزنید و سپس دکمه **Apply** بالا را کلیک کنید.
3. از بخش **Path Check** دامنه یا IP مورد نظر را تست کنید تا مطمئن شوید مسیر خروجی روی Ethernet/Wi-Fi قرار گرفته است.

### ج) جلوگیری از نشت ترافیک با Kill Switch هنگام قطع شدن VPN

1. وارد بخش **Kill Switch** شوید.
2. یکی از دو حالت را انتخاب کنید:
   - **Block selected services**: فقط سرویس‌های انتخاب‌شده (مثلاً لیست آماده تلگرام یا لیست‌های سفارشی) را در مسیرهای غیرمجاز مسدود می‌کند.
   - **Block everything except allowed**: حالت سخت‌گیرانه؛ کل ترافیک خروجی را می‌بندد به‌جز تانل(های) VPN انتخابی، شبکه‌های محلی (در صورت نیاز) و آدرس سرورهای VPN که به‌صورت خودکار شناسایی/یادگیری شده‌اند (`xray`، `sing-box`، `v2ray`، `openvpn`، `wireguard` و...).
3. با دکمه **Preview nftables Rules** می‌توانید قوانین دقیق `table inet splitroute` را قبل از اعمال ببینید و سپس **Apply** را بزنید.

---

## 5. معرفی کامل تمام بخش‌های برنامه

### بخش Overview (نمای کلی)
- **Dashboard**: نمایش IP محلی، IP عمومی IPv4/IPv6 همراه پرچم کشور، شهر و ISP/ASN، مسیر پیش‌فرض اینترنت (**Internet Egress**)، خلاصه وضعیت قوانین، مقایسه IP عمومی به تفکیک هر کارت شبکه (**My public IP by path**)، مسیرهای تحت مدیریت و وضعیت لحظه‌ای کارت‌های شبکه.
- **Connections**: مانیتور زنده اتصالات (`ss -tunap`) همراه نمایش نام برنامه، آدرس مقصد، پورت و کارت شبکه عبوری. اتصالات خارج از تانل VPN را مشخص می‌کند و اجازه می‌دهد با یک کلیک برای آن‌ها Rule بسازید یا مسدودشان کنید.
- **Traffic**: نمودار تاریخی مصرف دانلود/آپلود هر کارت شبکه در بازه‌های **15m**، **1h**، **24h** و **7d**.
- **Speed Test**: تست سرعت چندجریانه (Cloudflare و LibreSpeed) همراه عقربه لگاریتمی ۲۷۰ درجه، نمودار لحظه‌ای، پینگ و جیتر، پینگ تحت بار و امکان تست اختصاصی روی یک کارت شبکه مشخص با `splitroute-probe`.

### بخش Routing (مسیریابی و امنیت)
- **Routing Rules**: ساخت، ویرایش، کپی (**Duplicate**)، جستجو، فعال/غیرفعال‌سازی و حذف قوانین مسیریابی. از سه حالت ارسال پشتیبانی می‌کند: **Interface's router** (هماهنگ با تغییرات گیت‌وی DHCP)، **Directly on interface** (مناسب تانل‌های VPN/PPP)، و **Specific gateway**. گزینه **Leave routes in place when removed** برای مسیرهایی است که نباید با غیرفعال شدن قانون حذف شوند.
- **Profiles**: ساخت پروفایل‌های مختلف (مثلاً خانه / شرکت) شامل مجموعه قوانین فعال و تنظیمات Kill Switch (`Leave as configured`، `Force on`، `Force off`). قابلیت تغییر دستی یا خودکار بر اساس اثر انگشت شبکه (IP/MAC روتر).
- **Kill Switch**: کنترل فایروال ایزوله در جدول `table inet splitroute` بدون دستکاری قوانین `ufw` و `docker`.
- **Block List**: مسدودسازی دائمی IP، رنج IPv4/IPv6 و دامنه روی تمام کارت‌های شبکه (حتی VPN) با استفاده از `nftables` + `systemd-resolved` + `/etc/hosts`.
- **Routing Table**: نمایش زنده جدول مسیریابی IPv4 و IPv6 هسته لینوکس همراه برچسب مالکیت هر مسیر، افزودن/حذف مسیر تک‌باره و ابزار **Import Static Routes**.
- **Path Check**: ابزار بررسی دقیق مسیر هر IP یا دامنه؛ خروجی DNS، تصمیم `ip route get`، قانون منطبق در SplitRoute، وضعیت Kill Switch/Block List، تاخیر TCP 443 و `traceroute` زنده را نمایش می‌دهد.
- **DNS**: شامل **DNS leak test** از طریق `bash.ws`، لیست Resolverهای فعال `resolvectl` همراه هشدار نشت، و مدیریت **Per-domain resolvers** (از طریق لینک‌های مجازی `srdns*`).

### بخش System (سیستم و نگهداری)
- **Network Adapters**: جزئیات کامل کارت‌های شبکه (IP، MAC، گیت‌وی، DNS، MTU، حجم مصرف)، نام‌گذاری دلخواه کارت‌ها، خاموش/روشن کردن کارت یا Wi-Fi، تمدید DHCP، ویرایش DNS/MTU و دکمه **Flush DNS Cache**.
- **Automation**: تعریف قانون‌های خودکار روی رویدادهای Netlink در سرویس پس‌زمینه:
  - رویدادها: قطع VPN (`Full-tunnel VPN disconnects`)، وصل VPN (`Full-tunnel VPN connects`)، قطع/وصل اینترفیس، تغییر مسیر اینترنت، یا تغییر شبکه.
  - اکشن‌ها: ارسال نوتیفیکیشن، یادگیری مجدد سرورهای VPN، تغییر حالت Kill Switch یا تعویض/پاک کردن پروفایل.
- **Persistence**: مدیریت سرویس `splitroute-helper.service` (روشن/خاموش، بازه بررسی دوره‌ای **Interval (s)** بین `15` تا `3600` ثانیه، دکمه **Run Now** و **Update Service**)، تنظیم اجرای خودکار در استارتاپ، آیکون Tray و مشاهده زنده لاگ سرویس (`/var/log/splitroute.log`).
- **Backup & Restore**: خروجی گرفتن و بازیابی فایل پشتیبان JSON (جایگزینی یا ادغام قوانین و تنظیمات)، دسترسی به اسنپ‌شات‌های خودکار و بازگشت به تنظیمات اولیه.
- **Activity Log**: گزارش تمام عملیات و تغییرات این نشست همراه جزئیات موفقیت یا خطا.
- **About**: اطلاعات نسخه، معماری و لینک‌های پروژه.

### نوار بالا، منو و System Tray
- دکمه **Apply / Applied**: هر زمان تغییری بدهید فعال می‌شود و با یک پرامپت `pkexec` تمام تغییرات را هم‌زمان اعمال می‌کند.
- دکمه رفرش (`Ctrl+R`): اسکن فوری وضعیت شبکه، سوکت‌ها، DNS و سرویس.
- منوی `≡`: دسترسی سریع به `New Routing Rule`، `Flush DNS Cache`، `Setup Assistant…`، `Settings…` و `Quit SplitRoute`.

---

## 6. دستورات ترمینال و ابزارهای عیب‌یابی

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

---

## 7. مسیر فایل‌ها و تنظیمات در سیستم

| مسیر | مالک | کاربرد |
|---|---|---|
| `~/.config/splitroute/workspace.json` | کاربر | پیش‌نویس قوانین، پروفایل‌ها، اتوماسیون، Kill Switch، نام کارت‌ها و تنظیمات |
| `~/.config/splitroute/ui_prefs.json` | کاربر | تنظیمات رابط کاربری و System Tray |
| `~/.local/share/splitroute/Backups/` | کاربر | بکاپ‌های دستی و خودکار JSON |
| `~/.local/share/splitroute/traffic-history.json` | کاربر | تاریخچه مصرف ترافیک کارت‌های شبکه |
| `~/.local/share/splitroute/speedtests.json` | کاربر | تاریخچه تست‌های سرعت |
| `/etc/splitroute/rules.json` | `root` | قوانین ماندگار برای اعمال هنگام بوت شدن سیستم |
| `/etc/splitroute/killswitch.json` | `root` | تنظیمات اعمال‌شده Kill Switch، Block List و اتوماسیون |
| `/etc/splitroute/dns-cache.json` | `root` | آخرین IPهای Resolveشده دامنه‌ها برای بازیابی سریع در بوت |
| `/etc/splitroute/learned-vpn-servers.json` | `root` | IP سرورهای VPN یادگیری‌شده برای اجازه عبور در Kill Switch |
| `/etc/systemd/system/splitroute-helper.service` | `root` | فایل سرویس `systemd` پس‌زمینه |
| `/run/splitroute/` | `root` | مسیر موقت `tmpfs` (`session-rules.json`، `status.json`، `events.json`، `killswitch.nft`) |
| `/var/log/splitroute.log` | `root` | فایل لاگ اجرای `splitroute-helper` و سرویس |

---

## 8. رفع مشکلات رایج و حذف برنامه

### مشکلات رایج

1. **وضعیت یک قانون دامنه روی `waiting` می‌ماند یا Resolve نمی‌شود**
   - در پنجره ویرایش قانون دکمه **Resolve domains now** را بزنید یا دامنه را در **Path Check** چک کنید.
   - اگر دامنه داخلی است، مطمئن شوید خود DNS سرور شرکت خارج از تانل VPN قابل دسترسی است و در **DNS › Per-domain resolvers** تعریف شده است.
2. **تست سرعت یا Public IP برای یک کارت شبکه خاص خطا می‌دهد**
   - بررسی کنید دسترسی `cap_net_raw=ep` روی `splitroute-probe` فعال باشد:
     ```bash
     getcap /usr/local/libexec/splitroute-probe
     ```
     در صورت نبودن، از بخش **Persistence** دوباره سرویس را نصب/به‌روزرسانی کنید یا بزنید:
     ```bash
     sudo setcap cap_net_raw=ep /usr/local/libexec/splitroute-probe
     ```
3. **مسیرها بعد از ریبوت یا قطع و وصل شدن VPN برنمی‌گردند**
   - مطمئن شوید تیک **Persistent (restored after reboot)** داخل آن Rule روشن است و سرویس پس‌زمینه در بخش **Persistence** فعال (`On`) است.

### حذف کامل برنامه

- **اگر با `.deb` یا `.run` نصب کرده‌اید:**
  ```bash
  sudo apt remove splitroute
  # یا برای پاک کردن کامل فایل‌های /etc/splitroute و سرویس systemd:
  sudo apt purge splitroute
  ```
- **اگر از سورس نصب کرده‌اید:**
  1. از بخش **Persistence** سرویس و قوانین را پاک کنید (یا `sudo /usr/local/libexec/splitroute-helper remove-all` را بزنید).
  2. فایل‌های `/usr/local/libexec/splitroute-helper`، `/usr/local/libexec/splitroute-probe` و `~/.local/share/applications/splitroute.desktop` را حذف کنید.
