import 'dart:ui' show Color;

import 'package:dogear/core/widgets/color_picker/utils/color_hex_extention.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Color.toHexString formats RGB, RGBA and ARGB', () {
    const color = Color(0x80123456);

    expect(color.toHexString(), '#123456');
    expect(color.toHexString(order: ColorHexOrder.RGBA), '#12345680');
    expect(color.toHexString(order: ColorHexOrder.ARGB), '#80123456');
    expect(
      color.toHexString(order: ColorHexOrder.RGB, withLeadingHash: false),
      '123456',
    );
  });
}
