import 'package:nlu/nlu.dart';
import 'package:test/test.dart';

void main() {
  folders();
  const p = IntentParser();

  test('addresses open as websites', () {
    for (final (said, site) in [
      ('kun.uz ni och', 'kun.uz'),
      ('Кун уз сайтини оч', 'kun.uz'),
      ("Chrome'da gmailni och", 'mail.google.com'),
      ('Googleʼda Youtubeni оч', 'youtube.com'),
    ]) {
      final i = p.parse(said);
      expect(i.type, IntentType.openWebsite, reason: said);
      expect(i.searchQuery, site, reason: said);
    }
  });

  test('searches', () {
    expect(p.parse('Гуглда об-ҳаво қидир').searchQuery, 'ob havo');
    final i = p.parse('Toshkent ob havosini qidirib ber');
    expect(i.type, IntentType.webSearch);
    expect(i.searchQuery, 'toshkent ob havosi');
  });

  test('apps, YouTube and switches are not taken for web commands', () {
    expect(p.parse('Google Chromeni och').type, IntentType.openApp);
    expect(p.parse('Telegramni och').type, IntentType.openApp);
    expect(
      p.parse("YouTube'dan Sherali Jo'rayevni qo'yib ber").type,
      IntentType.playVideo,
    );
    expect(p.parse("Internetni o'chir").systemTarget, SystemTarget.mobileData);
  });

  test('split "wi-fi" and "bulutsi" (how the model hears them)', () {
    for (final said in ['Вай файни ўчир', "Wi fayni o'chir"]) {
      final i = p.parse(said);
      expect(i.systemTarget, SystemTarget.wifi, reason: said);
      expect(i.turnOn, isFalse);
    }
    for (final said in ['Булутсини ёқ', 'Bulutsini yoq']) {
      expect(p.parse(said).systemTarget, SystemTarget.bluetooth, reason: said);
    }
  });
}

void folders() {
  const p = IntentParser();
  test('folders are opened by name', () {
    for (final (said, name) in [
      ('Desktop papkasini och', 'desktop'),
      ('Loyihalar papkasini оч', 'loyihalar'),
      ('Десктоп папкасини оч', 'desktop'),
      ('Hujjatlar papkasiga kir', 'hujjatlar'),
    ]) {
      final i = p.parse(said);
      expect(i.type, IntentType.openFolder, reason: said);
      expect(i.searchQuery, name, reason: said);
    }
    expect(p.parse('Telegramni och').type, IntentType.openApp);
  });
}
