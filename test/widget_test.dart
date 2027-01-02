import 'package:flutter_test/flutter_test.dart';
import 'package:mcidhub_mobile/core/config.dart';
import 'package:mcidhub_mobile/core/rust_bridge.dart';
import 'package:mcidhub_mobile/models/models.dart';

void main() {
  test('URL validator enforces HTTPS and rejects unsafe hosts/schemes', () {
    expect(RustCore.instance.validateUrl('javascript:alert(1)'), isNull);
    expect(RustCore.instance.validateUrl('file:///etc/passwd'), isNull);
    expect(RustCore.instance.validateUrl('http://example.com/file.mcaddon'), isNull);
    expect(RustCore.instance.validateUrl('https://hub.mcid.web.id@evil.example/x'), isNull);
    expect(RustCore.instance.validateUrl('https://127.0.0.1/admin'), isNull);
    expect(RustCore.instance.validateUrl('https://127.1/admin'), isNull);
    expect(RustCore.instance.validateUrl('https://0x7f.0.0.1/admin'), isNull);
    expect(RustCore.instance.validateUrl('https://192.168.1.1/test'), isNull);
    expect(RustCore.instance.validateUrl('https://hub.mcid.web.id'), isNotNull);
  });

  test('Direct download detection distinguishes Tigris/B2/GitHub from MediaFire', () {
    expect(AppConfig.isDirectDownloadUrl('https://s3.us-east-005.backblazeb2.com/bucket/a.mcaddon'), isTrue);
    expect(AppConfig.isDirectDownloadUrl('https://fly.storage.tigris.dev/bucket/a.zip'), isTrue);
    expect(AppConfig.isDirectDownloadUrl('https://github.com/XyvennDev/mcidapk-rust/releases/download/v1.1.0/app.apk'), isTrue);
    expect(AppConfig.isDirectDownloadUrl('https://hub.mcid.web.id/dl/item123'), isTrue);
    expect(AppConfig.isDirectDownloadUrl('https://www.mediafire.com/file/abc/pack.mcaddon/file'), isFalse);
    expect(AppConfig.categories.contains('Resource Pack'), isTrue);
  });

  test('Author prefix and profile path respect member role', () {
    expect(AppConfig.authorPrefix('member'), 'Dari member');
    expect(AppConfig.authorProfilePath('azril', 'member'), '/member/azril');
    expect(AppConfig.authorPrefix('creator'), 'Oleh');
    expect(AppConfig.authorProfilePath('admin', 'admin'), '/creator/admin');
  });

  test('MaintenanceInfo handles scope, schedule, state, and countdown', () {
    final webOnly = MaintenanceInfo.fromJson({'enabled': true, 'active': true, 'scope': 'web'});
    final both = MaintenanceInfo.fromJson({
      'enabled': true,
      'active': true,
      'scope': 'both',
      'state': 'active',
      'startAt': 1000,
      'endAt': 1000 + 3665000,
    });
    final scheduled = MaintenanceInfo.fromJson({
      'enabled': true,
      'active': false,
      'scheduled': true,
      'scope': 'both',
      'state': 'scheduled',
    });
    expect(webOnly.blocksAndroidApk, isFalse);
    expect(both.blocksAndroidApk, isTrue);
    expect(both.state, 'active');
    expect(both.formatRemaining(1000), '01:01:05');
    expect(scheduled.blocksAndroidApk, isFalse);
    expect(scheduled.state, 'scheduled');
  });

  test('SitePopup parses all dismiss modes safely', () {
    final p = SitePopup.fromJson({
      'id': 'popup-1',
      'title': 'Selamat Tahun Baru',
      'body': 'Halo **MCID**!',
      'dismissMode': 'always',
      'active': true,
    });
    expect(p.dismissMode, 'always');
    expect(p.active, isTrue);
  });
}
