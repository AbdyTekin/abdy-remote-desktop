import 'dart:io';

/// Source address of a request, for limits and never for authorization.
///
/// Behind Tailscale Serve every connection comes from the proxy. It overwrites
/// `X-Forwarded-For` with the tailnet address of the caller; the last entry is the one the
/// nearest proxy added.
String clientAddress({
  required InternetAddress? remote,
  required String? forwardedFor,
  required bool trustProxy,
}) {
  if (trustProxy && forwardedFor != null) {
    final last = InternetAddress.tryParse(forwardedFor.split(',').last.trim());
    if (last != null) return last.address;
  }
  return remote?.address ?? 'unknown';
}
