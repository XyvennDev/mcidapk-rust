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
    expect(AppConfig.isDirectDownloadUrl('https://github.com/XyvennDev/mcidapk-rust/releases/download/v1.0.10/app.apk'), isTrue);
    expect(AppConfig.isDirectDownloadUrl('https://www.mediafire.com/file/abc/pack.mcaddon/file'), isFalse);
  });

  test('Author prefix and profile path respect member role', () {
    expect(AppConfig.authorPrefix('member'), 'Dari member');
    expect(AppConfig.authorProfilePath('azril', 'member'), '/member/azril');
    expect(AppConfig.authorPrefix('creator'), 'Oleh');
    expect(AppConfig.authorProfilePath('admin', 'admin'), '/creator/admin');
  });

  test('MaintenanceInfo only blocks APK when scope is both', () {
    final webOnly = MaintenanceInfo.fromJson({'enabled': true, 'active': true, 'scope': 'web'});
    final both = MaintenanceInfo.fromJson({'enabled': true, 'active': true, 'scope': 'both'});
    expect(webOnly.blocksAndroidApk, isFalse);
    expect(both.blocksAndroidApk, isTrue);
  });
}
