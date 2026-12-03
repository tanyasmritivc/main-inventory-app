import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/core/label_link.dart';
import 'package:mobile/core/invitation_destination.dart';

void main() {
  test('camera scanner resolves both generations of Space labels', () {
    expect(
      LabelLink.fromBarcode(Uri.parse('findez://space/A%2FB'))?.space,
      'A/B',
    );
    final label = LabelLink.fromBarcode(
      Uri.parse('https://www.findez.ai/inventory?space=Tools&inventory=inv-1'),
    );
    expect(label?.space, 'Tools');
    expect(label?.inventory, 'inv-1');
    expect(LabelLink.fromBarcode(Uri.parse('0123456789')), isNull);
  });
  test('printed camera links and Safari handoff retain their destination', () {
    for (final host in ['findez.ai', 'www.findez.ai']) {
      for (final path in ['inventory', 'open-app']) {
        final link = LabelLink.parse(
          Uri.parse('https://$host/$path?inventory=inv-1&item=i-2'),
        )!;
        expect(link.inventory, 'inv-1');
        expect(link.item, 'i-2');
        final inbox = InvitationNavigation()
          ..open('account', InvitationDestination(label: link));
        expect(inbox.take('different-account'), isNull);
        expect(inbox.take('account')?.label, same(link));
        expect(inbox.take('account'), isNull);
      }
    }
    expect(
      LabelLink.parse(
        Uri.parse('https://findez.ai/inventory?space=A+%26+B'),
      )?.space,
      'A & B',
    );
    expect(
      LabelLink.parse(
        Uri.parse('https://findez.ai/inventory?item=legacy'),
      )?.item,
      'legacy',
    );
  });
  test(
    'ordinary inventory, unrelated hosts and ambiguous targets are ignored',
    () {
      for (final url in [
        'https://findez.ai/inventory',
        'https://findez.ai/inventory?inventory=inv',
        'https://elsewhere.test/inventory?item=x',
        'http://findez.ai/inventory?item=x',
        'https://findez.ai/inventory?item=a&item=b',
        'https://findez.ai/inventory?item=a&space=b',
        'https://findez.ai/inventory?item=a&inventory=',
        'https://findez.ai/inventory?item=%2Fother',
        'https://findez.ai/inventory?item=a&role=editor',
      ]) {
        expect(LabelLink.parse(Uri.parse(url)), isNull, reason: url);
      }
    },
  );
}
