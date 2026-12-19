/// Keyword tables for the intent parser. All keywords are in folded form
/// (normalized, apostrophes removed): "qo'ng'iroq" is stored as "qongiroq".
library;

/// Nouns that mean "make a phone call". Matched with one typo allowed (length > 4).
const callNouns = <String>{
  'telefon',
  'qongiroq',
  'zvonit',
  'zvonok',
  'pozvoni',
  'pozvonit',
  'naberi',
};

/// Verbs that mean "call" by themselves: "Sardorni chaqir", "Sardorni ter".
const callVerbs = <String>{
  'chaqir',
  'chaqirib',
  'chaqiring',
  'chaqirgin',
  'chaqirsang',
  'chaqirsangiz',
  'chaqiray',
  'chaqirchi',
  'chaqirish',
  'ter',
  'terib',
  'tering',
};

/// Helper words removed from a call command before the rest is read as the contact.
const callFillers = <String>{
  'qil',
  'qi',
  'qilib',
  'qiling',
  'qilgin',
  'qilsang',
  'qilvor',
  'qilay',
  'qilish',
  'qilishni',
  'qilsangiz',
  'qilsam',
  'qilsak',
  'qilmoqchiman',
  'qilaylik',
  'qilolasizmi',
  'qilasizmi',
  'qilasanmi',
  'kilib',
  'kil',
  'ber',
  'bering',
  'bergin',
  'berchi',
  'beringchi',
  'iltimos',
  'menga',
  'hozir',
  'tezroq',
  'darrov',
  'boladimi',
  'boladi',
  'bormi',
  'mumkinmi',
  'olib',
  'ol',
  'raqam',
  'raqami',
  'raqamini',
  'raqamiga',
  'nomer',
  'nomerini',
  'nomeriga',
  'ursang',
  'ursangiz',
  'ur',
  'urib',
  'uring',
  'chi',
};

/// "Talk to X" verbs: "Anvar bilan gaplashmoqchiman". Matched by prefix.
const talkVerbPrefixes = <String>['gaplash', 'suhbatlash'];

/// "Write" verbs that may follow "deb" or "xabar".
const sendVerbs = <String>{
  'yoz',
  'yozing',
  'yozib',
  'yozgin',
  'jonat',
  'jonating',
  'jonatib',
  'jonatgin',
  'yubor',
  'yuboring',
  'yuborgin',
  'yuborib',
};

/// Words for "message" in "xabar yoz".
const messageNouns = <String>{
  'xabar',
  'habar',
  'sms',
  'esemes',
  'esmes',
  'smska',
  'sms-xabar',
};

/// Stems of ordinal words and numerals used to pick from a shown list (folded form).
/// Value: 0-based index, -1 = last. Words may carry suffixes ("ikkinchisini").
const choiceStems = <String, int>{
  'birinchi': 0,
  'ikkinchi': 1,
  'ikinchi': 1,
  'uchinchi': 2,
  'tortinchi': 3,
  'beshinchi': 4,
  'oxirgi': -1,
  'songgi': -1,
  'bir': 0,
  'ikki': 1,
  'uch': 2,
  'tort': 3,
  'besh': 4,
  '1': 0,
  '2': 1,
  '3': 2,
  '4': 3,
  '5': 4,
};

/// Words allowed next to a choice ("ikkinchisini tanla").
const choiceFillers = <String>{
  'ni',
  'tanla',
  'tanlang',
  'tanlayman',
  'qil',
  'qiling',
  'kerak',
  'shuni',
  'shu',
  'ol',
  'olaman',
  'raqam',
  'raqami',
  'nomer',
  'nomeri',
  'iltimos',
};

/// "Read" verbs (exact: names like "Oqil" must not trigger it).
const readVerbs = <String>{
  'oqi',
  'oqib',
  'oqing',
  'oqigin',
  'oqish',
  'oqishni',
  'oqiy',
};

/// "Open" verbs: "Telegramni och", "Telegramga kir", "ishga tushir".
const openVerbs = <String>{
  'och',
  'ochish',
  'oching',
  'ochgin',
  'ochib',
  'ochsang',
  'ochsangiz',
  'ochchi',
  'kir',
  'kiring',
  'kirgin',
  'kirish',
  'ishgatushir',
};

/// "Ishga tushir" is two words; the first one marks it.
const startWordPairs = <String, Set<String>>{
  'ishga': {'tushir', 'tushiring', 'tushirgin', 'tushirib'},
};

/// Words that may surround an app name without being part of it.
const openFillers = <String>{
  'ber',
  'bering',
  'bergin',
  'iltimos',
  'menga',
  'hozir',
  'tezroq',
  'ilova',
  'ilovani',
  'ilovasini',
  'ilovasi',
  'dastur',
  'dasturni',
  'dasturini',
  'app',
  'ni',
};

/// Words for "photo" and "video" (suffixes -ga/-ni included, folded form).
const photoNouns = <String>{
  'rasm',
  'rasmga',
  'rasmni',
  'surat',
  'suratga',
  'suratni',
  'foto',
  'fotoga',
  'fotoni',
  'fotosurat',
  'fotosuratga',
  'selfi',
  'selfini',
  'selfiga',
};
const videoNouns = <String>{
  'video',
  'videoga',
  'videoni',
  'videosini',
  'videoyozuv',
};

/// "Take / shoot" verbs after those nouns.
const captureVerbs = <String>{
  'ol',
  'olish',
  'oling',
  'olgin',
  'olib',
  'tushir',
  'tushiring',
  'tushirib',
  'tushirgin',
  'yoz',
  'yozing',
  'yozib',
  'yozgin',
  'boshla',
  'boshlang',
  'suratga',
};

/// "Switch on" / "switch off" verbs (folded). "yoq" alone also means "no": the parser needs a
/// target word next to it.
const onVerbPrefixes = <String>[
  'yoq',
  'yoqing',
  'yoqib',
  'yoqgin',
  'yoqish',
  'yondir',
  'ulang',
  'ula',
];
const offVerbPrefixes = <String>[
  'ochir',
  'ochiring',
  'ochirib',
  'ochirgin',
  'ochirish',
  'uzing',
  'uz',
  'toxtat',
];

/// Word starts that name a switchable thing.
const wifiStarts = <String>[
  'wifi',
  'vayfay',
  'vayfai',
  'vaifai',
  'vaifay',
  'vifi',
  'vayfa',
];
const bluetoothStarts = <String>[
  'bluet',
  'blyut',
  'blut',
  'bluto',
  'blyuto',
  'buluts', // "bulutsini yoq" (how the model hears "bluetooth")
  'bulutuz',
  'bulutus',
  'blyutuz',
];

/// First half of a split "wi-fi" ("wi fayni", "vay fayni").
const wifiFirstHalves = <String>{'wi', 'vi', 'vay', 'vai', 'uay', 'way'};

/// Web words (laptop): the search engine, the browser, "search" verbs.
const googleStarts = <String>['google', 'gugl', 'gugil', 'gogl', 'gogul'];
const browserStarts = <String>[
  'chrome',
  'xrom',
  'krom',
  'brauzer',
  'brovzer',
  'browser',
  'firefox',
  'internetda',
];
const searchStarts = <String>['qidir', 'izla', 'izlab'];

/// Words around a search or an address that are not part of it.
const webFillers = <String>{
  'da',
  'dan',
  'ni',
  'ga',
  'sayt',
  'saytini',
  'saytiga',
  'saytni',
  'sayti',
  'www',
  'http',
  'https',
};

/// The ends of addresses people say ("kun uz", "gmail com").
const topLevelDomains = <String>{
  'uz',
  'com',
  'ru',
  'org',
  'net',
  'io',
  'tv',
  'me',
};

/// "Desktop papkasini och": the word that says it is a folder.
const folderStarts = <String>['papka', 'katalog', 'direktoriya', 'folder'];

/// Sites opened by name in the browser.
const knownSites = <String, String>{
  'gmail': 'mail.google.com',
  'pochta': 'mail.google.com',
  'google': 'google.com',
  'telegram': 'web.telegram.org',
  'facebook': 'facebook.com',
  'instagram': 'instagram.com',
  'chatgpt': 'chatgpt.com',
  'github': 'github.com',
  'kun': 'kun.uz',
  'wikipedia': 'wikipedia.org',
  'vikipediya': 'wikipedia.org',
};
const hotspotStarts = <String>[
  'hotspot',
  'xotspot',
  'hotsp',
  'modem',
  'tochka', // "mobil tochka" (Russian "точка доступа")
  'tarqat', // "internet tarqatishni yoq"
];

/// "Internetni o'chir", "mobil internetni yoq", "mobil datani yoq".
const mobileDataStarts = <String>['internet', 'inernet', 'intirnet'];
const mobileDataAfterMobil = <String>['data', 'malumot', 'dannie', 'danni'];
const flashlightStarts = <String>[
  'fonar',
  'flesh',
  'torch',
  'chiroq',
  'flashlight',
  'fanar',
];

/// "Telefonni qulfla".
const lockStarts = <String>['qulfla', 'blokla', 'blokirovka', 'qulf'];

/// Words around "read" that are not the source of the messages.
const readFillers = <String>{
  'oxirgi',
  'songgi',
  'kelgan',
  'yangi',
  'yangisini',
  'habar',
  'habarni',
  'habarlarni',
  'habarlar',
  'xabar',
  'xabarni',
  'xabarlarni',
  'xabarlar',
  'menga',
  'ber',
  'bering',
  'iltimos',
  'barcha',
  'hamma',
  'hammasini',
  'dan',
  'ni',
  'dagi',
};

/// Words that ask for more than the latest message.
const readManyWords = <String>{
  'habarlarni',
  'habarlar',
  'xabarlarni',
  'xabarlar',
  'barcha',
  'hamma',
  'hammasini',
};

/// Whole-utterance confirmations. Repeated letters are collapsed before lookup.
const yesWords = <String>{
  'ha',
  'xa',
  'albatta',
  'yubor',
  'xop',
  'mayli',
  'ok',
  'okey',
  'tasdiqlayman',
  'togri',
  'aynan',
  'shunday',
  'xuop',
  'hop',
  'boladi',
  'bolsin',
};

/// Words that may accompany a "yes" ("ha, qil", "ha, qo'ng'iroq qil") but never mean it alone.
const yesFillers = <String>{
  'qil',
  'qiling',
  'qilsin',
  'qilaver',
  'qilgin',
  'qongiroq',
  'telefon',
  'chaqir',
  'chaqiring',
  'tez',
  'tezroq',
  'iltimos',
};

/// Words that, together with filler, make a "no".
const noStrongWords = <String>{
  'yoq',
  'emas',
  'notogri',
  'bekor',
  'qilma',
  'qilmang',
  'net',
  'nyet',
  'xohlamayman',
  'kerakmas',
};
const noWeakWords = <String>{
  'qil',
  'yoq',
  'emas',
  'notogri',
  'bekor',
  'qilma',
  'qilmang',
  'yoqyoq',
  'kerak',
  'hozir',
  'shart',
  'shartmas',
  'net',
  'nyet',
  'xohlamayman',
  'kerakmas',
  'telefon',
  'qongiroq',
};

/// Phrases that stop the whole interaction.
const cancelPhrases = <String>{
  'toxta',
  'toxtat',
  'toxtating',
  'qoldir',
  'yetarli',
  'stop',
  'cancel',
  'kerak emas',
  'kerakmas',
  'hech narsa kerak emas',
  // Saying goodbye ends the conversation: the card goes away and the assistant waits again.
  'hayr',
  'xayr',
  'hayr hayr',
  'xayr xayr',
  'hayrli kun',
  'xayrli kun',
  'xayrlashamiz',
  'rahmat hayr',
  'rahmat xayr',
  'sogbolin',
  'sog bolin',
  'bas',
  'boldi',
};
