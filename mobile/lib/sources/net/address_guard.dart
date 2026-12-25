import 'dart:io';
import 'dart:typed_data';

/// true bila alamat tidak boleh dihubungi: loopback, privat, link-local,
/// multicast, atau cadangan.
bool isBlockedAddress(InternetAddress address) {
  final bytes = address.rawAddress;
  return bytes.length == 4 ? _blockedV4(bytes) : _blockedV6(bytes);
}

bool _blockedV4(Uint8List b) {
  return b[0] == 0 ||
      b[0] == 10 ||
      b[0] == 127 ||
      b[0] >= 224 ||
      (b[0] == 100 && b[1] >= 64 && b[1] <= 127) ||
      (b[0] == 169 && b[1] == 254) ||
      (b[0] == 172 && b[1] >= 16 && b[1] <= 31) ||
      (b[0] == 192 && b[1] == 0 && b[2] == 0) ||
      (b[0] == 192 && b[1] == 168) ||
      (b[0] == 198 && (b[1] == 18 || b[1] == 19));
}

bool _blockedV6(Uint8List b) {
  bool zeros(int from, int to) => b.sublist(from, to).every((x) => x == 0);

  // ::, ::1, dan IPv4-compatible.
  if (zeros(0, 12)) return true;
  // IPv4-mapped (::ffff:a.b.c.d).
  if (zeros(0, 10) && b[10] == 0xff && b[11] == 0xff) {
    return _blockedV4(b.sublist(12));
  }
  // NAT64 (64:ff9b::/96).
  if (b[0] == 0 && b[1] == 0x64 && b[2] == 0xff && b[3] == 0x9b) {
    return !zeros(4, 12) || _blockedV4(b.sublist(12));
  }
  // 6to4 (2002::/16) membawa alamat IPv4.
  if (b[0] == 0x20 && b[1] == 0x02) return _blockedV4(b.sublist(2, 6));
  return (b[0] & 0xfe) == 0xfc || // ULA
      (b[0] == 0xfe && (b[1] & 0x80) != 0) || // link-local dan site-local
      b[0] == 0xff; // multicast
}
