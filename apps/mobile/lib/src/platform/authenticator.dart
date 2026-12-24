import 'package:local_auth/local_auth.dart';
import 'package:local_auth_android/local_auth_android.dart';

enum UnlockResult {
  success,
  cancelled,

  /// Too many attempts: Android refuses to ask for a while.
  lockedOut,

  /// The phone has no PIN, pattern, password or fingerprint.
  noScreenLock,
  failed,
}

/// Asks who is holding the phone (FR-05).
abstract interface class Authenticator {
  Future<UnlockResult> unlock({required String reason, required String title});
  Future<void> cancel();
}

class LocalAuthenticator implements Authenticator {
  LocalAuthenticator();

  final LocalAuthentication _auth = LocalAuthentication();

  @override
  Future<UnlockResult> unlock({required String reason, required String title}) async {
    try {
      final unlocked = await _auth.authenticate(
        localizedReason: reason,
        authMessages: [AndroidAuthMessages(signInTitle: title)],
        // Face unlock would otherwise need one more tap for something that is no payment.
        sensitiveTransaction: false,
        persistAcrossBackgrounding: true,
      );
      return unlocked ? UnlockResult.success : UnlockResult.failed;
    } on LocalAuthException catch (error) {
      return switch (error.code) {
        LocalAuthExceptionCode.userCanceled ||
        LocalAuthExceptionCode.systemCanceled ||
        LocalAuthExceptionCode.timeout => UnlockResult.cancelled,
        LocalAuthExceptionCode.temporaryLockout ||
        LocalAuthExceptionCode.biometricLockout => UnlockResult.lockedOut,
        LocalAuthExceptionCode.noCredentialsSet => UnlockResult.noScreenLock,
        _ => UnlockResult.failed,
      };
    }
  }

  @override
  Future<void> cancel() async {
    await _auth.stopAuthentication();
  }
}
