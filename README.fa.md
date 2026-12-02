<div dir="rtl">

# اسپلیت‌روت (SplitRoute)

> **زبان / Language:** [English (README.md)](README.md) | **فارسی**  
> **مستندات کامل کاربری:** [راهنمای کامل کاربری (فارسی)](docs/USER_GUIDE.fa.md) | [User Guide (English)](docs/USER_GUIDE.md)

**مسیریابی بومی لینوکس بر اساس مقصد (`Split Tunneling`)، تفکیک DNS بر اساس دامنه و Kill Switch ایزوله‌شده با `nftables`.**

این برنامه با **GTK4 + Libadwaita** (تم Obsidian & Emerald) و یک سرویس سیستمی **Go + Netlink + `systemd`** ساخته شده است و به شما اجازه می‌دهد بدون دست‌زدن به تنظیمات کلاینت VPN، دقیقاً مشخص کنید هر آدرس IP، رنج شبکه (CIDR) یا دامنه از کدام کارت شبکه یا گیت‌وی عبور کند.

---

## چرا SplitRoute؟

وقتی یک VPN تمام‌تانل (`ppp0`، `tun0`، `wg0`، `xray`، `sing-box`، OpenVPN و...) را روشن می‌کنید، تمام ترافیک سیستم — از جمله پرتال‌ها و سرورهای داخلی شرکت — هم به اجبار وارد تانل VPN می‌شود و از دسترس خارج می‌شوند. برنامه **SplitRoute** این مشکل را در سطح جدول مسیریابی هسته لینوکس و `nftables` حل می‌کند:

- ارسال دامنه‌ها و سرورهای داخلی شرکت به‌صورت مستقیم از کارت شبکه Ethernet یا Wi-Fi هنگام روشن بودن VPN.
- ارسال رنج‌های شبکه شرکت از طریق یک VPN یا گیت‌وی اختصاصی دیگر.
- هدایت درخواست‌های DNS دامنه‌های داخلی (مثل `*.company.com`) به DNS سرورهای داخلی از طریق `systemd-resolved` بدون برهم زدن DNS عمومی.
- فعال‌سازی Kill Switch یا لیست مسدودسازی سراسری در جدول ایزوله `inet splitroute` بدون تداخل با `ufw`، `firewalld` یا `docker`.

---

## امکانات اصلی

| بخش برنامه | قابلیت‌ها |
|---|---|
| **داشبورد (`Dashboard`)** | نمایش IP عمومی IPv4/IPv6 همراه پرچم کشور، شهر و ISP/ASN؛ IP عمومی به تفکیک هر مسیر؛ IP محلی، مسیر پیش‌فرض اینترنت، وضعیت قوانین و ترافیک زنده هر کارت شبکه |
| **قوانین مسیریابی (`Routing Rules`)** | تعریف قانون برای IPv4، رنج CIDR یا دامنه از طریق روتر کارت شبکه، مستقیم روی اینترفیس یا گیت‌وی دلخواه؛ پشتیبانی از قوانین ماندگار (بعد از ریبوت) و موقت (تا ریبوت بعدی) |
| **کیل‌سوییچ (`Kill Switch`)** | جدول ایزوله `table inet splitroute` با دو حالت **Block selected services** (همراه لیست آماده تلگرام و لیست سفارشی) و **Block everything except allowed** (همراه شناسایی خودکار سرورهای VPN) |
| **لیست مسدودی (`Block List`)** | مسدودسازی کامل IP، CIDR یا دامنه روی تمام اینترفیس‌ها (حتی داخل VPN) با ترکیب `nftables` + `systemd-resolved` + `/etc/hosts` |
| **جدول مسیریابی (`Routing Table`)** | مشاهده زنده جدول مسیریابی IPv4 و IPv6 هسته (`ip -j route`)، فیلتر، نمایش مالکیت هر مسیر، افزودن/حذف مسیر تک‌باره و ایمپورت مسیرهای استاتیک موجود |
| **بررسی مسیر (`Path Check`)** | تست یک دامنه یا IP برای دیدن پاسخ DNS، تصمیم مسیریابی هسته (`ip route get`)، قانون منطبق، وضعیت Kill Switch و Block List، پینگ TCP 443 و `traceroute` زنده |
| **تنظیمات DNS (`DNS`)** | تست نشت DNS از طریق `bash.ws`، بررسی Resolverهای فعال `resolvectl` همراه هشدار نشت، و تعریف **Per-domain resolvers** |
| **کارت‌های شبکه (`Network Adapters`)** | نمایش آدرس‌ها، MAC، گیت‌وی، DNS، شمارنده‌های ترافیک، نام‌گذاری سفارشی کارت‌ها، خاموش/روشن کردن اینترفیس یا Wi-Fi، تمدید DHCP، تغییر MTU و Flush DNS |
| **اتصالات و ترافیک (`Connections & Traffic`)** | نمایش زنده سوکت‌ها و برنامه‌های متصل (`ss -tunap`) همراه تشخیص نشت ترافیک خارج از VPN + نمودار مصرف ۱۵ دقیقه تا ۷ روز |
| **تست سرعت (`Speed Test`)** | تست سرعت چندجریانه (Cloudflare و LibreSpeed) با سرعت‌سنج لگاریتمی ۲۷۰ درجه، پینگ و جیتر، پینگ تحت بار و قفل کردن تست روی یک کارت شبکه مشخص با `splitroute-probe` |
| **پروفایل‌ها و اتوماسیون (`Profiles & Automation`)** | پروفایل‌های آماده قوانین با جابه‌جایی دستی، بر اساس اثر انگشت شبکه (IP/MAC روتر) یا رویدادهای Netlink (قطع/وصل VPN یا تغییر شبکه) |
| **سرویس و بکاپ (`Persistence & Backup`)** | سرویس `systemd` پس‌زمینه (`splitroute-helper.service`) همراه `ip monitor`، پشتیبان‌گیری JSON، اسنپ‌شات خودکار و بازگشت به پیش‌فرض |
| **آیکون کنار ساعت (`System Tray`)** | نمایش وضعیت، پرچم کشور، IP یا سرعت لحظه‌ای در نوار وضعیت و اجرای برنامه در پس‌زمینه پس از بستن پنجره |

---

## نصب سریع

### روش اول: نصب بدون نیاز به Go با فایل نصبی تکی (`.deb` یا `.run`)

آخرین فایل `.deb` یا نصاب اجرایی `.run` را از صفحه [GitHub Releases](https://github.com/lord-amin/split-router/releases/latest) دانلود و نصب کنید:

<div dir="ltr">

```bash
# با فایل اجرایی تکی (.run):
chmod +x splitroute-*-linux-amd64.run
./splitroute-*-linux-amd64.run

# یا با بسته استاندارد دبیان/اوبونتو (.deb):
sudo apt install ./splitroute_*_amd64.deb
```

</div>

### روش دوم: دانلود سورس و بیلد روی سیستم

**پیش‌نیازها در Ubuntu / Debian:**

<div dir="ltr">

```bash
sudo apt install golang-go python3-gi python3-cairo gir1.2-gtk-4.0 gir1.2-adw-1 \
  iproute2 nftables network-manager policykit-1 traceroute libcap2-bin
```

</div>

**دریافت و نصب:**

<div dir="ltr">

```bash
git clone https://github.com/lord-amin/split-router.git
cd split-router

./scripts/build.sh
./scripts/install.sh
./scripts/run.sh
```

</div>

برای ساخت بسته‌های نصبی `.deb` و `.run` در پوشه `dist/`:

<div dir="ltr">

```bash
./scripts/package.sh
```

</div>

برای آموزش کامل تمام صفحات، سناریوهای عملی و خطایابی، **[راهنمای کامل کاربری فارسی](docs/USER_GUIDE.fa.md)** را بخوانید.

---

## مجوز و توسعه‌دهنده

توسعه و نگهداری توسط **lord-amin** ([GitHub](https://github.com/lord-amin) · `sadeghi.yaser@gmail.com`).  
تحت مجوز **MIT** — فایل [LICENSE](LICENSE) را ببینید.

</div>
