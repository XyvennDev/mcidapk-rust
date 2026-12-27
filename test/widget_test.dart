import 'package:flutter_test/flutter_test.dart';
import 'package:mcidhub_mobile/core/rust_bridge.dart';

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
}
