import 'package:flutter_test/flutter_test.dart';
import 'package:matematik/main.dart';

void main() {
  testWidgets('yazı tipinin lisansı uygulamadadır', (t) async {
    final l = (await t.runAsync(() => yaziLisansi().toList()))!.single;
    final metin = l.paragraphs.map((p) => p.text).join('\n');
    expect(metin, contains('The Baloo 2 Project Authors'));
    expect(metin, contains('SIL OPEN FONT LICENSE'));
  });
}
