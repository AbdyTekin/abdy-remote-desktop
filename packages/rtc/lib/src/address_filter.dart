import 'dart:io';

import 'package:ard_protocol/ard_protocol.dart';

/// Tailscale's address ranges: 100.64.0.0/10 and fd7a:115c:a1e0::/48.
bool isTailscaleAddress(String address) {
  final ip = InternetAddress.tryParse(address);
  if (ip == null) return false;
  final raw = ip.rawAddress;
  if (ip.type == InternetAddressType.IPv4) return raw[0] == 100 && raw[1] & 0xC0 == 64;
  return raw[0] == 0xFD &&
      raw[1] == 0x7A &&
      raw[2] == 0x11 &&
      raw[3] == 0x5C &&
      raw[4] == 0xA1 &&
      raw[5] == 0xE0;
}

/// Addresses that can't be reached from the public internet.
bool isPrivateAddress(String address) {
  final ip = InternetAddress.tryParse(address);
  if (ip == null) return false;
  if (ip.isLoopback || ip.isLinkLocal || isTailscaleAddress(address)) return true;
  final raw = ip.rawAddress;
  if (ip.type == InternetAddressType.IPv4) {
    return raw[0] == 10 ||
        (raw[0] == 172 && raw[1] >= 16 && raw[1] <= 31) ||
        (raw[0] == 192 && raw[1] == 168);
  }
  return raw[0] & 0xFE == 0xFC;
}

/// K-04: only direct candidates on the tailnet or the local network are used. Anything
/// reflexive, relayed or public is dropped, in both directions.
bool isAllowedCandidate(String candidate) {
  if (candidate.isEmpty) return true; // End of candidates.
  final parts = candidate.replaceFirst('a=', '').split(' ');
  if (parts.length < 8 || parts[6] != 'typ') return false;
  // Nobody opens TCP ports (see tcpCandidatePolicy), so a TCP candidate can't be ours.
  return parts[2].toLowerCase() == 'udp' && parts[7] == 'host' && isPrivateAddress(parts[4]);
}

final RegExp _lineBreak = RegExp(r'\r?\n');

/// Lines of a session description. The standard asks for CR LF, but libwebrtc also reads
/// plain LF, so a check that only knows CR LF could be avoided.
List<String> sdpLines(String sdp) => sdp.split(_lineBreak);

/// Removes disallowed candidates that are embedded in a session description.
String filterSdp(String sdp) =>
    sdpLines(sdp)
        .where((line) => !line.startsWith('a=candidate:') || isAllowedCandidate(line))
        .join('\r\n');

/// Tells from the selected pair which network carries the session.
ConnectionKind classifyConnection(String? localAddress, String? remoteAddress) {
  final known = [localAddress, remoteAddress].whereType<String>().where((a) => a.isNotEmpty);
  if (known.isEmpty) return ConnectionKind.unknown;
  return known.any(isTailscaleAddress) ? ConnectionKind.tailscale : ConnectionKind.local;
}

/// Unencrypted `http` is only accepted for a private address, for the local demo server.
/// Everything else must use `https`, which Tailscale Serve provides.
bool isServerUrlAllowed(Uri url) =>
    url.isScheme('https') ||
    (url.isScheme('http') && (url.host == 'localhost' || isPrivateAddress(url.host)));
