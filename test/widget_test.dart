import 'package:flutter_test/flutter_test.dart';

import 'package:al_othmaniyoun/config/app_config.dart';
import 'package:al_othmaniyoun/models/country_code.dart';
import 'package:al_othmaniyoun/models/models.dart';
import 'package:al_othmaniyoun/services/app_state.dart';

void main() {
  test('Default country is Sudan (+249)', () {
    expect(CountryCode.sudan.dialCode, '+249');
    expect(CountryCode.all.first.iso, 'SD');
    expect(AppConfig.defaultDialCode, '+249');
  });

  test('Owner phone is configured to +249127558891', () {
    expect(AppConfig.isOwnerPhone('+249127558891'), isTrue);
    expect(AppConfig.isOwnerPhone('+249999999999'), isFalse);
  });

  test('Free card-less phone auth maps cleanly to synthetic email', () {
    expect(
      AppState.phoneToAuthEmail('+249 127-558-891'),
      '249127558891@phone.alothmaniyoun.app',
    );
  });

  test('Notification tone catalog exposes matching Android channel IDs', () {
    expect(NotificationTone.catalog.length, 8);
    expect(NotificationTone.byId('tone_ottoman_chime').channelId,
        'ch_msg_tone_ottoman_chime');
    expect(NotificationTone.byId('unknown_id').id, 'tone_ottoman_chime');
  });
}
