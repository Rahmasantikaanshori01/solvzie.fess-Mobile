import 'package:flutter/material.dart';

/// Five Kartu Momen categories matching `DesignMobileNew/src/MomentCard.tsx`.
enum MomentType { ulangTahun, kelulusan, semangatUjian, anniversary, lebaran }

extension MomentTypeMeta on MomentType {
  int get occasionIndex => index;

  String get label => switch (this) {
    MomentType.ulangTahun => 'Ulang tahun',
    MomentType.kelulusan => 'Kelulusan',
    MomentType.semangatUjian => 'Semangat ujian',
    MomentType.anniversary => 'Anniversary',
    MomentType.lebaran => 'Lebaran',
  };

  String get defaultTitle => switch (this) {
    MomentType.ulangTahun => 'Selamat ulang tahun!',
    MomentType.kelulusan => 'Selamat lulus!',
    MomentType.semangatUjian => 'Semangat ujiannya!',
    MomentType.anniversary => 'Selamat anniversary!',
    MomentType.lebaran => 'Selamat Lebaran!',
  };

  String get detail => switch (this) {
    MomentType.ulangTahun => 'Tiup lilin dan kumpulkan doa baik.',
    MomentType.kelulusan => 'Rayakan langkah besar berikutnya.',
    MomentType.semangatUjian => 'Kirim dorongan sebelum hari ujian.',
    MomentType.anniversary => 'Kenang hari istimewa bersama.',
    MomentType.lebaran => 'Sambut hari raya dengan ucapan hangat.',
  };

  Color get colorA => switch (this) {
    MomentType.ulangTahun => const Color(0xFFFFD166),
    MomentType.kelulusan => const Color(0xFF9DDBFA),
    MomentType.semangatUjian => const Color(0xFFFFB57D),
    MomentType.anniversary => const Color(0xFFF9A8C4),
    MomentType.lebaran => const Color(0xFF91E8BE),
  };

  Color get colorB => switch (this) {
    MomentType.ulangTahun => const Color(0xFFF9A8C4),
    MomentType.kelulusan => const Color(0xFFFFD166),
    MomentType.semangatUjian => const Color(0xFF91E8BE),
    MomentType.anniversary => const Color(0xFFCCB6FF),
    MomentType.lebaran => const Color(0xFFFFD166),
  };
}

/// Text contrast mode over template art (`dark` = #241C29, `light` = #FFF9EB).
enum MomentTextColorMode { dark, light }

/// Horizontal text alignment inside the wish area.
enum MomentTextAlign { left, center, right }

/// Relative 0..1 text bounds and styling ported from `DesignMobileNew/src/momentText.ts`
/// where the design coordinate space is 360x640.
class MomentTextSettings {
  static const double stageWidth = 360.0;
  static const double stageHeight = 640.0;

  // Relative 0..1 safe limits matching `adjustBox()` in `MomentCard.tsx`.
  static const double minLeft = 12.0 / stageWidth;
  static const double maxRight = 348.0 / stageWidth;
  static const double minTop = 86.0 / stageHeight;
  static const double maxBottom = 560.0 / stageHeight;
  static const double minWidth = 76.0 / stageWidth;
  static const double minHeight = 53.0 / stageHeight;

  static const Rect defaultBox = Rect.fromLTWH(
    78.0 / stageWidth,
    244.0 / stageHeight,
    204.0 / stageWidth,
    222.0 / stageHeight,
  );

  static const Rect ribbonBox = Rect.fromLTWH(
    43.0 / stageWidth,
    315.0 / stageHeight,
    274.0 / stageWidth,
    159.0 / stageHeight,
  );

  static const Rect smallBox = Rect.fromLTWH(
    110.0 / stageWidth,
    295.0 / stageHeight,
    140.0 / stageWidth,
    106.0 / stageHeight,
  );

  static const MomentTextSettings defaults = MomentTextSettings(
    box: defaultBox,
    colorMode: MomentTextColorMode.dark,
    align: MomentTextAlign.center,
  );

  /// Relative rectangle (values in 0..1 of the 9:16 card canvas).
  final Rect box;
  final MomentTextColorMode colorMode;
  final MomentTextAlign align;

  const MomentTextSettings({
    this.box = defaultBox,
    this.colorMode = MomentTextColorMode.dark,
    this.align = MomentTextAlign.center,
  });

  Color get inkColor => colorMode == MomentTextColorMode.dark
      ? const Color(0xFF241C29)
      : const Color(0xFFFFF9EB);

  TextAlign get textAlign => switch (align) {
    MomentTextAlign.left => TextAlign.left,
    MomentTextAlign.center => TextAlign.center,
    MomentTextAlign.right => TextAlign.right,
  };

  /// Clamps a relative rectangle within the stage safe bounds.
  static Rect clampRelativeBox(Rect candidate) {
    final width = candidate.width.clamp(minWidth, maxRight - minLeft);
    final height = candidate.height.clamp(minHeight, maxBottom - minTop);
    final left = candidate.left.clamp(minLeft, maxRight - width);
    final top = candidate.top.clamp(minTop, maxBottom - height);
    return Rect.fromLTWH(left, top, width, height);
  }

  /// Resolves the relative box into concrete pixel coordinates for any [size].
  Rect resolveForSize(Size size) {
    final clamped = clampRelativeBox(box);
    return Rect.fromLTWH(
      clamped.left * size.width,
      clamped.top * size.height,
      clamped.width * size.width,
      clamped.height * size.height,
    );
  }

  MomentTextSettings copyWith({
    Rect? box,
    MomentTextColorMode? colorMode,
    MomentTextAlign? align,
  }) {
    return MomentTextSettings(
      box: box ?? this.box,
      colorMode: colorMode ?? this.colorMode,
      align: align ?? this.align,
    );
  }

  Map<String, dynamic> toJson() => {
    'left': box.left,
    'top': box.top,
    'width': box.width,
    'height': box.height,
    'color': colorMode.name,
    'align': align.name,
  };

  factory MomentTextSettings.fromJson(Map<String, dynamic> json) {
    final left = (json['left'] as num?)?.toDouble();
    final top = (json['top'] as num?)?.toDouble();
    final width = (json['width'] as num?)?.toDouble();
    final height = (json['height'] as num?)?.toDouble();
    final Rect parsedBox;
    if (left != null && top != null && width != null && height != null) {
      parsedBox = clampRelativeBox(Rect.fromLTWH(left, top, width, height));
    } else {
      parsedBox = defaultBox;
    }

    final colorMode = MomentTextColorMode.values.firstWhere(
      (e) => e.name == json['color']?.toString(),
      orElse: () => MomentTextColorMode.dark,
    );
    final align = MomentTextAlign.values.firstWhere(
      (e) => e.name == json['align']?.toString(),
      orElse: () => MomentTextAlign.center,
    );
    return MomentTextSettings(
      box: parsedBox,
      colorMode: colorMode,
      align: align,
    );
  }
}

/// Configuration for each of the 5 built-in 9:16 stationery templates.
/// Currently rendered via `MomentStationeryPainter` (matching
/// `DesignMobileNew/src/momentTemplates.ts`); [assetPath] is optional and can
/// be populated later if replaced with exported PNGs in `assets/images/momen/`.
class MomentTemplateConfig {
  final MomentType type;
  final String name;
  final String? assetPath;
  final Rect textArea;
  final MomentTextColorMode defaultColorMode;
  final Color clothColor;
  final Color paperColor;
  final Color borderColor;
  final Color threadColor;

  const MomentTemplateConfig({
    required this.type,
    required this.name,
    this.assetPath,
    this.textArea = MomentTextSettings.defaultBox,
    this.defaultColorMode = MomentTextColorMode.dark,
    required this.clothColor,
    required this.paperColor,
    required this.borderColor,
    required this.threadColor,
  });

  MomentTextSettings get defaultSettings => MomentTextSettings(
    box: textArea,
    colorMode: defaultColorMode,
    align: MomentTextAlign.center,
  );
}

const List<MomentTemplateConfig> kMomentTemplates = [
  MomentTemplateConfig(
    type: MomentType.ulangTahun,
    name: 'Ulang tahun',
    clothColor: Color(0xFFE9CD86),
    paperColor: Color(0xFFFFF8E8),
    borderColor: Color(0xFFBA7865),
    threadColor: Color(0xFFF9E6AD),
  ),
  MomentTemplateConfig(
    type: MomentType.kelulusan,
    name: 'Kelulusan',
    clothColor: Color(0xFF273A52),
    paperColor: Color(0xFFFCF0D8),
    borderColor: Color(0xFFB69153),
    threadColor: Color(0xFF78859B),
  ),
  MomentTemplateConfig(
    type: MomentType.semangatUjian,
    name: 'Semangat ujian',
    clothColor: Color(0xFFA9CABA),
    paperColor: Color(0xFFFDF8E8),
    borderColor: Color(0xFF76A194),
    threadColor: Color(0xFFD9EDE0),
  ),
  MomentTemplateConfig(
    type: MomentType.anniversary,
    name: 'Anniversary',
    clothColor: Color(0xFF783947),
    paperColor: Color(0xFFF9EBD8),
    borderColor: Color(0xFFAB6672),
    threadColor: Color(0xFFC5878F),
  ),
  MomentTemplateConfig(
    type: MomentType.lebaran,
    name: 'Lebaran',
    clothColor: Color(0xFF788252),
    paperColor: Color(0xFFFFF2D6),
    borderColor: Color(0xFF9A8147),
    threadColor: Color(0xFFB5BD8A),
  ),
];

MomentTemplateConfig momentTemplateForIndex(int index) =>
    kMomentTemplates[index.clamp(0, kMomentTemplates.length - 1)];
