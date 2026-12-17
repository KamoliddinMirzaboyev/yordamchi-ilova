import 'package:nlu/nlu.dart';
import 'package:test/test.dart';

void main() {
  const p = IntentParser();
  void sys(String t, SystemTarget target, bool on) {
    test(t, () {
      final i = p.parse(t);
      expect(i.type, IntentType.systemToggle);
      expect(i.systemTarget, target);
      expect(i.turnOn, on);
    });
  }

  group('toggles', () {
    sys('Wifini oʻchir', SystemTarget.wifi, false);
    sys("Wi-Fi ni o'chir", SystemTarget.wifi, false);
    sys('Вайфайни ёқ', SystemTarget.wifi, true);
    sys('wifini yoq', SystemTarget.wifi, true);
    sys('Bluetoothni yoq', SystemTarget.bluetooth, true);
    sys('Блютузни ўчир', SystemTarget.bluetooth, false);
    sys('Mobil faol nuqtani yoq', SystemTarget.hotspot, true);
    sys('Мобил фаол нуқтани ўчир', SystemTarget.hotspot, false);
    sys('Fonarni yoq', SystemTarget.flashlight, true);
    sys("Fonarni o'chir", SystemTarget.flashlight, false);
    sys('Chiroqni yoqing', SystemTarget.flashlight, true);
    sys('Фонарни ёқ', SystemTarget.flashlight, true);
  });

  group('lock', () {
    for (final t in [
      'Telefonni qulfla',
      'Телефонни қулфла',
      'Ekranni qulflang',
      "Ekranni o'chir",
      'bloklab qo\'y',
    ]) {
      test(t, () => expect(p.parse(t).type, IntentType.lockScreen));
    }
  });

  group('not mistaken', () {
    test('no is no', () => expect(p.parse("yo'q").type, IntentType.confirmNo));
    test(
      'call',
      () => expect(p.parse('Akamga telefon qil').type, IntentType.call),
    );
    test(
      'open',
      () => expect(p.parse('Telegramni och').type, IntentType.openApp),
    );
    test('"wifini och" is not a toggle', () {
      expect(
        p.parse('wifi sozlamalarini och').type,
        isNot(IntentType.systemToggle),
      );
    });
  });
}
