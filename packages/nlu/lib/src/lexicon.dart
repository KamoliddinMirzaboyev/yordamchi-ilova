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
  'ber',
  'bering',
  'iltimos',
  'menga',
  'hozir',
  'tezroq',
};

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
const messageNouns = <String>{'xabar', 'habar', 'sms'};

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
};

/// Words that, together with filler, make a "no".
const noStrongWords = <String>{
  'yoq',
  'emas',
  'notogri',
  'bekor',
  'qilma',
  'qilmang',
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
};
