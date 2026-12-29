import 'package:flutter_test/flutter_test.dart';

import 'package:al_othmaniyoun/config/app_config.dart';
import 'package:al_othmaniyoun/models/country_code.dart';
import 'package:al_othmaniyoun/models/models.dart';

void main() {
  test('Default country is Sudan (+249)', () {
    expect(CountryCode.sudan.dialCode, '+249');
    expect(CountryCode.all.first.iso, 'SD');
    expect(AppConfig.defaultDialCode, '+249');
  });

  test('Notification tone catalog exposes matching Android channel IDs', () {
    expect(NotificationTone.catalog.length, 8);
    expect(NotificationTone.byId('tone_ottoman_chime').channelId,
        'ch_msg_tone_ottoman_chime');
    expect(NotificationTone.byId('unknown_id').id, 'tone_ottoman_chime');
  });
}
