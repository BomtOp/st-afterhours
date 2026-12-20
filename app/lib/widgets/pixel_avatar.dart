import 'package:flutter/material.dart';

/// Customizable pixel-art character configuration (Hair, Face/Skin, Clothes, Shoes).
class PixelAvatarConfig {
  final int hairStyle; // 0: Long, 1: Spiky, 2: Bob, 3: Buns, 4: Cap
  final int hairColorIndex;
  final int skinIndex;
  final int outfitStyle; // 0: Overalls, 1: Hoodie, 2: Jacket, 3: Festival Tee
  final int outfitColorIndex;
  final int shoeColorIndex;

  const PixelAvatarConfig({
    this.hairStyle = 0,
    this.hairColorIndex = 0,
    this.skinIndex = 1,
    this.outfitStyle = 0,
    this.outfitColorIndex = 0,
    this.shoeColorIndex = 0,
  });

  static const hairStyleNames = ['Long', 'Spiky', 'Bob', 'Twin Buns', 'Cap'];
  static const outfitStyleNames = ['Overalls', 'Hoodie', 'Jacket', 'Fest Tee'];

  static const hairColors = [
    Color(0xFF4A2545), // Plum purple (ref image!)
    Color(0xFF2B2118), // Espresso
    Color(0xFFE6B84C), // Blonde
    Color(0xFFD94E4E), // Crimson
    Color(0xFF38B6FF), // Electric cyan
    Color(0xFFFF6EC7), // Neon pink
  ];

  static const skinTones = [
    Color(0xFFFFDFC4),
    Color(0xFFF3C69F),
    Color(0xFFD89E6F),
    Color(0xFFA86B43),
    Color(0xFF6B3E26),
  ];

  static const outfitColors = [
    Color(0xFF3B6E8C), // Denim blue
    Color(0xFFE08E2B), // Mustard overalls
    Color(0xFF7B3FE4), // Neon purple
    Color(0xFF2FA866), // Emerald
    Color(0xFFE04B7A), // Hot pink
    Color(0xFF2D3142), // Charcoal
  ];

  static const shoeColors = [
    Color(0xFF6E3B26), // Brown boots
    Color(0xFF222222), // Black sneakers
    Color(0xFFC8F542), // Lime kicks
    Color(0xFFE04B7A), // Pink high-tops
  ];

  Color get hairColor => hairColors[hairColorIndex % hairColors.length];
  Color get skinColor => skinTones[skinIndex % skinTones.length];
  Color get outfitColor => outfitColors[outfitColorIndex % outfitColors.length];
  Color get shoeColor => shoeColors[shoeColorIndex % shoeColors.length];

  Map<String, dynamic> toJson() => {
        'hair': hairStyle,
        'hairColor': hairColorIndex,
        'skin': skinIndex,
        'outfit': outfitStyle,
        'outfitColor': outfitColorIndex,
        'shoes': shoeColorIndex,
      };

  static PixelAvatarConfig fromJson(Map<String, dynamic>? j) {
    if (j == null) return const PixelAvatarConfig();
    int v(String k, int max) => (((j[k] as num?)?.toInt() ?? 0) % max).abs();
    return PixelAvatarConfig(
      hairStyle: v('hair', hairStyleNames.length),
      hairColorIndex: v('hairColor', hairColors.length),
      skinIndex: v('skin', skinTones.length),
      outfitStyle: v('outfit', outfitStyleNames.length),
      outfitColorIndex: v('outfitColor', outfitColors.length),
      shoeColorIndex: v('shoes', shoeColors.length),
    );
  }

  PixelAvatarConfig copyWith({
    int? hairStyle,
    int? hairColorIndex,
    int? skinIndex,
    int? outfitStyle,
    int? outfitColorIndex,
    int? shoeColorIndex,
  }) =>
      PixelAvatarConfig(
        hairStyle: hairStyle ?? this.hairStyle,
        hairColorIndex: hairColorIndex ?? this.hairColorIndex,
        skinIndex: skinIndex ?? this.skinIndex,
        outfitStyle: outfitStyle ?? this.outfitStyle,
        outfitColorIndex: outfitColorIndex ?? this.outfitColorIndex,
        shoeColorIndex: shoeColorIndex ?? this.shoeColorIndex,
      );

  /// Deterministic avatar for other students based on their id hash.
  factory PixelAvatarConfig.forSeed(String id) {
    final h = id.codeUnits.fold<int>(17, (a, b) => (a * 31 + b) & 0x7fffffff);
    return PixelAvatarConfig(
      hairStyle: h % hairStyleNames.length,
      hairColorIndex: (h ~/ 3) % hairColors.length,
      skinIndex: (h ~/ 7) % skinTones.length,
      outfitStyle: (h ~/ 11) % outfitStyleNames.length,
      outfitColorIndex: (h ~/ 13) % outfitColors.length,
      shoeColorIndex: (h ~/ 19) % shoeColors.length,
    );
  }
}

/// Crisp 12x16 pixel-art avatar widget with dark pixel outline.
class PixelAvatarSprite extends StatelessWidget {
  final PixelAvatarConfig config;
  final double size;
  final int walkFrame; // 0 or 1

  const PixelAvatarSprite({
    super.key,
    required this.config,
    this.size = 64,
    this.walkFrame = 0,
  });

  @override
  Widget build(BuildContext context) => SizedBox(
        width: size,
        height: size * (16 / 12),
        child: CustomPaint(
          painter: _PixelSpritePainter(config, walkFrame),
        ),
      );
}

class _PixelSpritePainter extends CustomPainter {
  final PixelAvatarConfig c;
  final int walkFrame;
  _PixelSpritePainter(this.c, this.walkFrame);

  @override
  void paint(Canvas canvas, Size size) {
    final pw = size.width / 12;
    final ph = size.height / 16;
    const ink = Color(0xFF1A1624);
    final blush = Color.lerp(c.skinColor, const Color(0xFFFF6B6B), 0.35)!;
    final shirtLight = Color.lerp(c.outfitColor, Colors.white, 0.45)!;
    final hairShade = Color.lerp(c.hairColor, Colors.black, 0.25)!;

    void px(int x, int y, Color color, [int w = 1, int h = 1]) {
      canvas.drawRect(
        Rect.fromLTWH(x * pw, y * ph, w * pw + 0.3, h * ph + 0.3),
        Paint()..color = color..isAntiAlias = false,
      );
    }

    // Ground shadow
    px(3, 15, Colors.black.withValues(alpha: 0.22), 6, 1);

    // Hair back / outline (top of head)
    px(3, 1, ink, 6, 1);
    px(2, 2, ink, 8, 1);
    px(2, 3, c.hairColor, 8, 2);
    px(3, 2, c.hairColor, 6, 1);
    // Hair highlight
    px(4, 2, Color.lerp(c.hairColor, Colors.white, 0.28)!, 4, 1);

    if (c.hairStyle == 1) {
      // Spiky
      px(3, 0, ink, 1, 1);
      px(6, 0, ink, 1, 1);
      px(8, 0, ink, 1, 1);
      px(4, 1, c.hairColor, 1, 1);
      px(7, 1, c.hairColor, 1, 1);
    } else if (c.hairStyle == 3) {
      // Twin buns
      px(1, 1, ink, 2, 2);
      px(9, 1, ink, 2, 2);
      px(1, 2, c.hairColor, 1, 1);
      px(10, 2, c.hairColor, 1, 1);
    } else if (c.hairStyle == 4) {
      // Festival cap
      px(3, 1, c.outfitColor, 6, 2);
      px(2, 3, ink, 9, 1);
    }

    // Side hair framing
    if (c.hairStyle == 0) {
      // Long hair
      px(1, 3, ink, 1, 7);
      px(10, 3, ink, 1, 7);
      px(2, 4, hairShade, 1, 6);
      px(9, 4, hairShade, 1, 6);
    } else if (c.hairStyle == 2) {
      // Bob
      px(2, 4, hairShade, 1, 4);
      px(9, 4, hairShade, 1, 4);
    }

    // Face
    px(3, 4, c.skinColor, 6, 4);
    px(2, 5, ink, 1, 2);
    px(9, 5, ink, 1, 2);
    // Eyes
    px(4, 5, ink, 1, 2);
    px(7, 5, ink, 1, 2);
    // Blush cheeks
    px(3, 7, blush, 1, 1);
    px(8, 7, blush, 1, 1);
    // Chin outline
    px(3, 8, ink, 6, 1);

    // Torso / Outfit
    px(3, 9, ink, 6, 4);
    px(3, 9, c.outfitColor, 6, 4);
    if (c.outfitStyle == 0) {
      // Overalls: lighter shirt underneath + straps
      px(3, 9, shirtLight, 6, 1);
      px(4, 9, c.outfitColor, 1, 4);
      px(7, 9, c.outfitColor, 1, 4);
    } else if (c.outfitStyle == 1) {
      // Hoodie pocket & strings
      px(5, 9, shirtLight, 2, 2);
      px(4, 11, Color.lerp(c.outfitColor, Colors.black, 0.2)!, 4, 2);
    } else if (c.outfitStyle == 2) {
      // Jacket with center stripe
      px(5, 9, shirtLight, 2, 4);
    }

    // Arms & hands
    final armY = walkFrame == 0 ? 10 : 9;
    px(2, armY, shirtLight, 1, 2);
    px(9, armY, shirtLight, 1, 2);
    px(1, armY + 1, c.skinColor, 1, 1);
    px(10, armY + 1, c.skinColor, 1, 1);

    // Legs & Shoes (alternating stride)
    final leftY = walkFrame == 0 ? 13 : 12;
    final rightY = walkFrame == 0 ? 12 : 13;
    px(3, leftY, ink, 2, 2);
    px(3, leftY, c.shoeColor, 2, 1);
    px(7, rightY, ink, 2, 2);
    px(7, rightY, c.shoeColor, 2, 1);
  }

  @override
  bool shouldRepaint(covariant _PixelSpritePainter old) => old.c != c || old.walkFrame != walkFrame;
}
