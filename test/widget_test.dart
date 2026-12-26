import 'package:flutter_test/flutter_test.dart';
import 'package:mcidhub_mobile/core/rust_bridge.dart';

void main() {
  test('URL validator rejects unsafe schemes', () {
    expect(RustCore.instance.validateUrl('javascript:alert(1)'), isNull);
    expect(RustCore.instance.validateUrl('file:///etc/passwd'), isNull);
    expect(RustCore.instance.validateUrl('https://hub.mcid.web.id'), isNotNull);
  });
}
