# Play Console: "Data safety" va ruxsat deklaratsiyalari

Faqat **play** versiyasi uchun (`app-play-release.aab`). `full` versiya Play'ga yuklanmaydi.

## 1. Data safety (Ma'lumotlar xavfsizligi) javoblari

Ilovada INTERNET ruxsati yo'q, hamma narsa telefonda qayta ishlanadi va tashqariga yuborilmaydi.
Google qoidasi bo'yicha qurilmadan chiqmaydigan ma'lumot «to'plangan» hisoblanmaydi.

| Savol | Javob |
|---|---|
| Ilova foydalanuvchi ma'lumotlarini to'playdimi yoki ulashadimi? | **Yo'q** |
| Barcha ma'lumotlar qurilmadan chiqmay qayta ishlanadimi | Ha (tavsif sifatida yozing) |
| Ma'lumotlar uzatishda shifrlanganmi | Qo'llanilmaydi (uzatish yo'q) |
| Foydalanuvchi ma'lumotni o'chirishni so'ray oladimi | Ilovani o'chirsa hammasi o'chadi |
| Maxfiylik siyosati havolasi | privacy-policy.md joylangan sahifa |

Tekshirish uchun qisqa izoh (agar so'ralsa): «Ovoz, kontaktlar va bildirishnomalar faqat qurilmada qayta ishlanadi; ilova INTERNET ruxsatini e'lon qilmaydi; hech narsa saqlanmaydi yoki yuborilmaydi».

## 2. Ruxsatlar va ularni asoslash

| Ruxsat | Play'da nima kerak | Asoslash matni (ingliz tilida, formaga qo'yish uchun) |
|---|---|---|
| `RECORD_AUDIO` | Oddiy runtime ruxsati | Core feature: the user speaks voice commands and the wake phrase. Processed on-device only. |
| `FOREGROUND_SERVICE_MICROPHONE` va `FOREGROUND_SERVICE` | **Foreground service deklaratsiyasi + video** | Foreground service type "microphone": the assistant must keep listening for the wake phrase "Hey Jimi" while the app is closed so a driver can use it hands-free. A permanent notification with a Stop button is shown. |
| `RECEIVE_BOOT_COMPLETED` | — | Shows a notification after reboot so the user can restart listening with one tap. |
| `READ_CONTACTS` | Runtime ruxsat | Match a spoken contact name to a number for "call X". Not stored or sent. |
| `CALL_PHONE` | Runtime ruxsat | Place the call the user asked for by voice. Calls are made with the system telecom service. |
| `SYSTEM_ALERT_WINDOW` | Maxsus ruxsat | Optional small card while a command is heard; also lets the assistant open apps from the background. The app works without it. |
| `POST_NOTIFICATIONS` | Runtime | Required to show the foreground-service notification on Android 13+. |
| `SET_ALARM` | Oddiy | "Set an alarm for 6": handed to the system clock app. |
| `KILL_BACKGROUND_PROCESSES` | Oddiy | "Close all apps": stops other apps' background processes. |
| `WAKE_LOCK` | Oddiy | Keeps the CPU awake so listening does not pause with the screen off. |
| Notification listener (`BIND_NOTIFICATION_LISTENER_SERVICE`) | **Sezgir: sharh bo'lishi mumkin** | Optional. Lets "read my last message" read SMS and chat notification text that Android already shows. The user enables it in system settings. Kept in memory only (max 60), never stored or sent. The app does NOT request READ_SMS or call log permissions. |

### Play versiyasida YO'Q narsalar (bularni deklaratsiya qilmang)
`SEND_SMS`, `REQUEST_IGNORE_BATTERY_OPTIMIZATIONS`, qurilma administratori (ekranni qulflash), maxsus imkoniyatlar (Accessibility) xizmati, `READ_SMS`, `READ_CALL_LOG`, `QUERY_ALL_PACKAGES`.
(Ilovalarni nomi bilan ochish uchun faqat `<queries>` + LAUNCHER ishlatiladi.)

## 3. Foreground service uchun video (taxminan 30–60 soniya)
Play bu ruxsat uchun qisqa video so'raydi. Ssenariy:
1. Ilovani oching, ruxsatlar ekranida mikrofonni bering.
2. Sozlamalar → «Ilova yopiq bo'lganda ham ishlasin» yoqilgan.
3. Doimiy bildirishnoma ko'rinadi («Hey Jimi deb ayting»).
4. Ilovani yoping, ekranni qulflang, «Hey Jimi, soat necha bo'ldi?» deng, javobni ko'rsating.
5. Bildirishnomadagi «O'chirish» tugmasi bilan xizmatni to'xtating.

## 4. Doim yoniq mikrofon uchun «prominent disclosure»
Play fon mikrofon uchun ilova ichida aniq ogohlantirish va rozilik so'raydi. Hozirgi ruxsatlar ekrani faqat «Buyruqlarni eshitish uchun» deydi, bu **yetarli emas**. Yuklashdan oldin birinchi ishga tushishda quyidagiga o'xshash alohida ekran kerak (Rozi bo'laman / Rad etaman):

> «Koma Asist «Hey Jimi» degan so'zni eshitish uchun ilova yopiq bo'lganda ham mikrofonni yoqiq tutadi. Ovoz faqat telefonda qayta ishlanadi, yozib olinmaydi va hech qayerga yuborilmaydi. Buni istalgan vaqt Sozlamalardan o'chirishingiz mumkin.»

Shuningdek, bildirishnomalarni o'qish uchun ham ruxsat berishdan oldin nima o'qilishini tushuntiruvchi ekran bo'lgani yaxshi.

## 5. Yuklashdan oldingi tekshiruv ro'yxati
- [ ] Maxfiylik siyosatiga aloqa emailini yozish va ochiq havolaga joylash
- [ ] Skrinshotlar (kamida 2), ikonka 512×512, banner 1024×500
- [ ] Prominent disclosure ekrani (4-bo'lim) ilovaga qo'shilgan
- [ ] Foreground service videosi
- [ ] Data safety formasi (1-bo'lim) va kontent reytingi to'ldirilgan
- [ ] Play versiyasini (`app-play-release.aab`) telefonga o'rnatib sinash
- [ ] TinyASR (GPL-3.0) va ovoz modeli litsenziyalarini tekshirish
- [ ] Yangi dasturchi hisobi bo'lsa: yopiq sinov (taxminan 12 sinovchi, 14 kun)
- [ ] `~/yordamchi-keys/upload.jks` va parolning zaxira nusxasi
