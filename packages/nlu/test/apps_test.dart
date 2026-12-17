import 'package:nlu/nlu.dart';
import 'package:test/test.dart';

void main() {
  const p = IntentParser();

  group('open app parsing', () {
    const cases = {
      'Telegramni och': 'telegram',
      'Телеграмни оч': 'telegram',
      'Sozlamalarni och': 'sozlamalar',
      'Kamerani ochib ber': 'kamera',
      'Instagramga kir': 'instagram',
      'Yutubni ishga tushir': 'yutubni',
      'Kalkulyatorni oching': 'kalkulyatorni',
      'Telefonni och': 'telefonni',
      'WhatsApp ilovasini och': 'whatsapp',
    };
    cases.forEach((t, q) {
      test(t, () {
        final i = p.parse(t);
        expect(i.type, IntentType.openApp);
        expect(
          i.appQuery!.startsWith(q.substring(0, q.length - 2)),
          isTrue,
          reason: i.appQuery,
        );
      });
    });
    test('"och" alone has no app', () {
      final i = p.parse('och');
      expect(i.type, IntentType.openApp);
      expect(i.appQuery, isNull);
    });
  });

  group('camera parsing', () {
    for (final t in [
      'Rasmga ol',
      'rasm ol',
      'Суратга ол',
      'surat ol',
      'rasmga tushir',
      'selfi ol',
      'foto ol',
    ]) {
      test(t, () => expect(p.parse(t).type, IntentType.takePhoto));
    }
    for (final t in [
      'Videoga ol',
      'video ol',
      'видео ёз',
      'video yoz',
      'videoga yozib ol',
    ]) {
      test(t, () => expect(p.parse(t).type, IntentType.recordVideo));
    }
  });

  group('calls and messages are not mistaken for apps', () {
    test(
      'call',
      () => expect(p.parse('Akamga telefon qil').type, IntentType.call),
    );
    test(
      'sms',
      () => expect(
        p.parse('Akamga ketyapman deb sms yoz').type,
        IntentType.sendMessage,
      ),
    );
    test('yes', () => expect(p.parse('ha').type, IntentType.confirmYes));
  });

  group('AppResolver', () {
    const apps = [
      AppInfo(label: 'Telegram', packageName: 'org.telegram.messenger'),
      AppInfo(label: 'Camera', packageName: 'com.sec.android.app.camera'),
      AppInfo(
        label: 'Camera Assistant',
        packageName: 'com.samsung.android.app.cameraassistant',
      ),
      AppInfo(label: 'Settings', packageName: 'com.android.settings'),
      AppInfo(label: 'Instagram', packageName: 'com.instagram.android'),
      AppInfo(label: 'WhatsApp', packageName: 'com.whatsapp'),
      AppInfo(label: 'YouTube', packageName: 'com.google.android.youtube'),
      AppInfo(
        label: 'Calculator',
        packageName: 'com.sec.android.app.popupcalculator',
      ),
      AppInfo(label: 'Phone', packageName: 'com.samsung.android.dialer'),
      AppInfo(label: 'Chrome', packageName: 'com.android.chrome'),
      AppInfo(label: 'Gallery', packageName: 'com.sec.android.gallery3d'),
    ];
    final r = AppResolver(apps);
    String? find(String q) => r.resolve(q)?.app.label;

    test('exact label', () => expect(find('telegram'), 'Telegram'));
    test('with an ending', () => expect(find('telegramni'), 'Telegram'));
    test('Cyrillic', () => expect(find('телеграмни'), 'Telegram'));
    test('Cyrillic instagram', () => expect(find('инстаграм'), 'Instagram'));
    test('camera in Uzbek', () => expect(find('kamerani'), 'Camera'));
    test('settings in Uzbek', () => expect(find('sozlamalarni'), 'Settings'));
    test('whatsapp spoken', () => expect(find('vatsap'), 'WhatsApp'));
    test('youtube spoken', () => expect(find('yutubni'), 'YouTube'));
    test('calculator', () => expect(find('kalkulyatorni'), 'Calculator'));
    test('phone', () => expect(find('telefonni'), 'Phone'));
    test('browser', () => expect(find('brauzer'), 'Chrome'));
    test('gallery', () => expect(find('galereyani'), 'Gallery'));
    test('unknown app', () => expect(find('zebra'), isNull));
    test('empty', () => expect(find(''), isNull));
  });
}
