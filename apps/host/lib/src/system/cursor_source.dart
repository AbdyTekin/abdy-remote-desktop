import 'dart:ffi';

import 'package:ard_protocol/ard_protocol.dart';
import 'package:ffi/ffi.dart';
import 'package:win32/win32.dart';

/// Where the mouse pointer is and how it looks, in physical pixels.
typedef CursorState = ({int x, int y, bool visible, CursorShape shape});

abstract interface class CursorSource {
  CursorState? read();
}

class Win32CursorSource implements CursorSource {
  final Pointer<CURSORINFO> _info = calloc<CURSORINFO>()..ref.cbSize = sizeOf<CURSORINFO>();

  /// System cursors are shared, so a program that uses one reports the same handle.
  late final Map<int, CursorShape> _shapes = {
    for (final (resource, shape) in [
      (IDC_ARROW, CursorShape.arrow),
      (IDC_IBEAM, CursorShape.text),
      (IDC_HAND, CursorShape.hand),
      (IDC_WAIT, CursorShape.wait),
      (IDC_APPSTARTING, CursorShape.wait),
      (IDC_CROSS, CursorShape.cross),
      (IDC_SIZEWE, CursorShape.resizeH),
      (IDC_SIZENS, CursorShape.resizeV),
      (IDC_SIZENWSE, CursorShape.resizeNwse),
      (IDC_SIZENESW, CursorShape.resizeNesw),
      (IDC_SIZEALL, CursorShape.move),
      (IDC_NO, CursorShape.no),
    ])
      LoadCursor(null, resource).value.address: shape,
  };

  @override
  CursorState? read() {
    _info.ref.cbSize = sizeOf<CURSORINFO>();
    // Fails on the lock screen and while a UAC prompt is open.
    if (!GetCursorInfo(_info).value) return null;
    final info = _info.ref;
    return (
      x: info.ptScreenPos.x,
      y: info.ptScreenPos.y,
      visible: info.flags & CURSOR_SHOWING != 0,
      // Programs with their own cursor still get an arrow, which is always usable.
      shape: _shapes[info.hCursor.address] ?? CursorShape.arrow,
    );
  }
}
