import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../core/config.dart';
import '../core/rust_bridge.dart';
import '../models/models.dart';
import '../state/providers.dart';

Future<bool?> showAuthSheet(BuildContext context, {bool initialRegister = false}) {
  return showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
    ),
    builder: (_) => AuthSheet(initialRegister: initialRegister),
  );
}

class AuthSheet extends ConsumerStatefulWidget {
  const AuthSheet({super.key, this.initialRegister = false});
  final bool initialRegister;

  @override
  ConsumerState<AuthSheet> createState() => _AuthSheetState();
}

class _AuthSheetState extends ConsumerState<AuthSheet> {
  final _userCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  final _confirmCtrl = TextEditingController();
  final _nameCtrl = TextEditingController();
  final _otpCtrl = TextEditingController();

  late bool _isRegister = widget.initialRegister;
  bool _busy = false;
  bool _hidePass = true;
  bool _hideConfirm = true;
  String? _errorMsg;
  String? _infoMsg;

  LoginResult? _challenge;
  bool _useRecovery = false;
  bool _openedBrowserAuth = false;

  @override
  void dispose() {
    _userCtrl.dispose();
    _passCtrl.dispose();
    _confirmCtrl.dispose();
    _nameCtrl.dispose();
    _otpCtrl.dispose();
    super.dispose();
  }

  Future<void> _openExternalAuth(String path, String label) async {
    final fullUrl = '${AppConfig.apiBaseUrl}$path';
    final safe = RustCore.instance.validateUrl(fullUrl);
    if (safe == null) {
      setState(() => _errorMsg = 'URL autentikasi tidak valid.');
      return;
    }
    setState(() {
      _errorMsg = null;
      _infoMsg = 'Membuka $label di browser. Setelah selesai masuk, kembali ke aplikasi lalu ketuk Segarkan Sesi.';
      _openedBrowserAuth = true;
    });
    try {
      final ok = await launchUrl(Uri.parse(safe), mode: LaunchMode.inAppBrowserView);
      if (!ok) {
        await launchUrl(Uri.parse(safe), mode: LaunchMode.externalApplication);
      }
    } catch (_) {
      try {
        await launchUrl(Uri.parse(safe), mode: LaunchMode.externalApplication);
      } catch (e) {
        if (!mounted) return;
        setState(() => _errorMsg = 'Gagal membuka browser untuk $label.');
      }
    }
  }

  Future<void> _refreshSessionFromBrowser() async {
    setState(() {
      _busy = true;
      _errorMsg = null;
    });
    try {
      final me = await ref.read(apiClientProvider).fetchMe();
      if (!mounted) return;
      if (me != null) {
        Navigator.of(context).pop(true);
      } else {
        setState(() {
          _busy = false;
          _infoMsg = 'Sesi belum terdeteksi di aplikasi. Pastikan login di browser selesai atau masuk dengan username/email.';
        });
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _errorMsg = ref.read(apiClientProvider).extractError(e);
      });
    }
  }

  Future<void> _submit() async {
    final username = _userCtrl.text.trim();
    final password = _passCtrl.text;

    if (username.isEmpty || password.isEmpty) {
      setState(() => _errorMsg = 'Username/email dan password wajib diisi.');
      return;
    }
    if (_isRegister) {
      if (password.length < 6) {
        setState(() => _errorMsg = 'Password minimal 6 karakter.');
        return;
      }
      if (password != _confirmCtrl.text) {
        setState(() => _errorMsg = 'Konfirmasi password tidak sama.');
        return;
      }
    }

    setState(() {
      _busy = true;
      _errorMsg = null;
      _infoMsg = null;
    });
    try {
      final api = ref.read(apiClientProvider);
      if (_isRegister) {
        await api.register(username, password, _nameCtrl.text);
        if (!mounted) return;
        Navigator.of(context).pop(true);
        return;
      }
      final res = await api.loginWithChallenge(username, password);
      if (!mounted) return;
      if (res.needsChallenge) {
        setState(() {
          _busy = false;
          _challenge = res;
          _otpCtrl.clear();
          _useRecovery = false;
        });
        return;
      }
      Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _errorMsg = ref.read(apiClientProvider).extractError(e);
      });
    }
  }

  Future<void> _submitChallenge() async {
    final ch = _challenge;
    if (ch == null) return;
    final code = _otpCtrl.text.trim();
    if (code.isEmpty) {
      setState(() => _errorMsg = 'Kode verifikasi wajib diisi.');
      return;
    }
    setState(() {
      _busy = true;
      _errorMsg = null;
    });
    try {
      final api = ref.read(apiClientProvider);
      if (ch.requires2fa) {
        await api.verify2faLogin(ch.pendingToken, code, isRecovery: _useRecovery);
      } else {
        await api.verifyNewDeviceOtp(ch.pendingToken, code);
      }
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _errorMsg = ref.read(apiClientProvider).extractError(e);
      });
    }
  }

  Widget _buildChallengeView(ColorScheme cs, LoginResult ch) {
    final is2fa = ch.requires2fa;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: cs.primaryContainer,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(
                is2fa ? Icons.security_rounded : Icons.mark_email_read_rounded,
                color: cs.onPrimaryContainer,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    is2fa ? 'Verifikasi 2FA' : 'Verifikasi Perangkat Baru',
                    style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900),
                  ),
                  Text(
                    is2fa
                        ? (_useRecovery
                            ? 'Masukkan salah satu recovery code akunmu.'
                            : 'Masukkan 6 digit kode dari aplikasi Authenticator.')
                        : 'Kami mengirim kode OTP 6 digit ke email akunmu${ch.deviceHint.isNotEmpty ? ' (${ch.deviceHint})' : ''}.',
                    style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant),
                  ),
                ],
              ),
            ),
          ],
        ),
        if (_errorMsg != null) ...[
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: cs.errorContainer,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Text(
              _errorMsg!,
              style: TextStyle(color: cs.onErrorContainer, fontSize: 13, fontWeight: FontWeight.w600),
            ),
          ),
        ],
        const SizedBox(height: 16),
        TextField(
          controller: _otpCtrl,
          keyboardType: _useRecovery ? TextInputType.text : TextInputType.number,
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800, letterSpacing: 4),
          onSubmitted: (_) => _submitChallenge(),
          decoration: InputDecoration(
            labelText: _useRecovery ? 'Recovery Code' : 'Kode 6 Digit',
            hintText: _useRecovery ? 'XXXX-XXXX' : '000000',
          ),
        ),
        const SizedBox(height: 16),
        FilledButton.icon(
          style: FilledButton.styleFrom(
            minimumSize: const Size.fromHeight(52),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          ),
          onPressed: _busy ? null : _submitChallenge,
          icon: _busy
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.verified_user_rounded),
          label: const Text('Verifikasi & Masuk', style: TextStyle(fontWeight: FontWeight.w800)),
        ),
        const SizedBox(height: 8),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            TextButton(
              onPressed: _busy
                  ? null
                  : () => setState(() {
                        _challenge = null;
                        _errorMsg = null;
                      }),
              child: const Text('Kembali'),
            ),
            if (is2fa)
              TextButton(
                onPressed: _busy
                    ? null
                    : () => setState(() {
                          _useRecovery = !_useRecovery;
                          _otpCtrl.clear();
                          _errorMsg = null;
                        }),
                child: Text(_useRecovery ? 'Pakai Authenticator' : 'Pakai Recovery Code'),
              ),
          ],
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    final providers = ref.watch(authProvidersProvider).value ?? const AuthProvidersInfo();

    return Padding(
      padding: EdgeInsets.fromLTRB(20, 12, 20, bottomInset + 24),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: cs.outlineVariant.withValues(alpha: 0.6),
                  borderRadius: BorderRadius.circular(99),
                ),
              ),
            ),
            const SizedBox(height: 18),
            if (_challenge != null)
              _buildChallengeView(cs, _challenge!)
            else ...[
              Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: cs.primaryContainer,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Icon(Icons.lock_person_rounded, color: cs.onPrimaryContainer),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _isRegister ? 'Daftar Akun Baru' : 'Masuk ke Mcid Hub',
                          style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w900),
                        ),
                        Text(
                          _isRegister
                              ? 'Buat akun untuk chat, rating & request addon.'
                              : 'Gunakan akun, OAuth, atau Passkey Mcid Hub.',
                          style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              SegmentedButton<bool>(
                segments: const [
                  ButtonSegment(value: false, label: Text('Masuk'), icon: Icon(Icons.login_rounded)),
                  ButtonSegment(
                    value: true,
                    label: Text('Daftar'),
                    icon: Icon(Icons.person_add_alt_1_rounded),
                  ),
                ],
                selected: {_isRegister},
                onSelectionChanged: _busy
                    ? null
                    : (s) => setState(() {
                          _isRegister = s.first;
                          _errorMsg = null;
                          _infoMsg = null;
                        }),
              ),
              if (_errorMsg != null) ...[
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: cs.errorContainer,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.error_outline_rounded, color: cs.onErrorContainer, size: 18),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          _errorMsg!,
                          style: TextStyle(
                            color: cs.onErrorContainer,
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              if (_infoMsg != null) ...[
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: cs.secondaryContainer,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _infoMsg!,
                        style: TextStyle(
                          color: cs.onSecondaryContainer,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      if (_openedBrowserAuth) ...[
                        const SizedBox(height: 8),
                        FilledButton.tonalIcon(
                          onPressed: _busy ? null : _refreshSessionFromBrowser,
                          icon: const Icon(Icons.refresh_rounded, size: 16),
                          label: const Text('Segarkan Sesi'),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
              if (!_isRegister && (providers.hasAnyOAuth || providers.passkeyEnabled)) ...[
                const SizedBox(height: 14),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    if (providers.google)
                      OutlinedButton.icon(
                        onPressed: _busy
                            ? null
                            : () => _openExternalAuth('/api/auth/oauth/google/start?from=app', 'Google'),
                        icon: const Icon(Icons.g_mobiledata_rounded, size: 22),
                        label: const Text('Google'),
                      ),
                    if (providers.github)
                      OutlinedButton.icon(
                        onPressed: _busy
                            ? null
                            : () => _openExternalAuth('/api/auth/oauth/github/start?from=app', 'GitHub'),
                        icon: const Icon(Icons.code_rounded, size: 18),
                        label: const Text('GitHub'),
                      ),
                    if (providers.discord)
                      OutlinedButton.icon(
                        onPressed: _busy
                            ? null
                            : () => _openExternalAuth('/api/auth/oauth/discord/start?from=app', 'Discord'),
                        icon: const Icon(Icons.forum_outlined, size: 18),
                        label: const Text('Discord'),
                      ),
                    if (providers.passkeyEnabled)
                      FilledButton.tonalIcon(
                        onPressed: _busy
                            ? null
                            : () => _openExternalAuth('/login?mode=passkey&from=app', 'Passkey'),
                        icon: const Icon(Icons.fingerprint_rounded, size: 18),
                        label: const Text('Passkey'),
                      ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    const Expanded(child: Divider()),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      child: Text(
                        'atau pakai akun',
                        style: TextStyle(fontSize: 11.5, color: cs.onSurfaceVariant),
                      ),
                    ),
                    const Expanded(child: Divider()),
                  ],
                ),
              ],
              const SizedBox(height: 12),
              if (_isRegister) ...[
                TextField(
                  controller: _nameCtrl,
                  textInputAction: TextInputAction.next,
                  decoration: const InputDecoration(
                    labelText: 'Nama panggilan',
                    prefixIcon: Icon(Icons.badge_outlined),
                  ),
                ),
                const SizedBox(height: 12),
              ],
              TextField(
                controller: _userCtrl,
                textInputAction: TextInputAction.next,
                autocorrect: false,
                decoration: const InputDecoration(
                  labelText: 'Username atau Email',
                  prefixIcon: Icon(Icons.alternate_email_rounded),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _passCtrl,
                obscureText: _hidePass,
                textInputAction: _isRegister ? TextInputAction.next : TextInputAction.done,
                onSubmitted: (_) => _isRegister ? null : _submit(),
                decoration: InputDecoration(
                  labelText: 'Password',
                  prefixIcon: const Icon(Icons.lock_outline_rounded),
                  suffixIcon: IconButton(
                    tooltip: _hidePass ? 'Tampilkan password' : 'Sembunyikan password',
                    icon: Icon(
                      _hidePass ? Icons.visibility_outlined : Icons.visibility_off_outlined,
                    ),
                    onPressed: () => setState(() => _hidePass = !_hidePass),
                  ),
                ),
              ),
              if (_isRegister) ...[
                const SizedBox(height: 12),
                TextField(
                  controller: _confirmCtrl,
                  obscureText: _hideConfirm,
                  textInputAction: TextInputAction.done,
                  onSubmitted: (_) => _submit(),
                  decoration: InputDecoration(
                    labelText: 'Konfirmasi Password',
                    prefixIcon: const Icon(Icons.lock_reset_rounded),
                    suffixIcon: IconButton(
                      tooltip: _hideConfirm ? 'Tampilkan password' : 'Sembunyikan password',
                      icon: Icon(
                        _hideConfirm ? Icons.visibility_outlined : Icons.visibility_off_outlined,
                      ),
                      onPressed: () => setState(() => _hideConfirm = !_hideConfirm),
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 18),
              FilledButton.icon(
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(52),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                ),
                onPressed: _busy ? null : _submit,
                icon: _busy
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : Icon(_isRegister ? Icons.person_add_alt_1_rounded : Icons.login_rounded),
                label: Text(
                  _isRegister ? 'Daftar Sekarang' : 'Masuk Sekarang',
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
