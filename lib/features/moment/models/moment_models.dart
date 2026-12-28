import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';

/// Occasion definition shared across Kartu Ucapan create flow, Link cards,
/// and the Ucapan inbox screen. Matches `DesignMobileNew/src/MomentCard.tsx`.
class MomentOccasion {
  final String name;
  final String defaultTitle;
  final String detail;
  final Color colorA;
  final Color colorB;

  const MomentOccasion({
    required this.name,
    required this.defaultTitle,
    required this.detail,
    required this.colorA,
    required this.colorB,
  });
}

const List<MomentOccasion> kMomentOccasions = [
  MomentOccasion(
    name: 'Ulang tahun',
    defaultTitle: 'Selamat ulang tahun!',
    detail: 'Tiup lilin dan kumpulkan doa baik.',
    colorA: Color(0xFFFFD166),
    colorB: Color(0xFFF9A8C4),
  ),
  MomentOccasion(
    name: 'Kelulusan',
    defaultTitle: 'Selamat lulus!',
    detail: 'Rayakan langkah besar berikutnya.',
    colorA: Color(0xFF9DDBFA),
    colorB: Color(0xFFFFD166),
  ),
  MomentOccasion(
    name: 'Semangat ujian',
    defaultTitle: 'Semangat ujiannya!',
    detail: 'Kirim dorongan sebelum hari ujian.',
    colorA: Color(0xFFFFB57D),
    colorB: Color(0xFF91E8BE),
  ),
  MomentOccasion(
    name: 'Anniversary',
    defaultTitle: 'Selamat anniversary!',
    detail: 'Kenang hari istimewa bersama.',
    colorA: Color(0xFFF9A8C4),
    colorB: Color(0xFFCCB6FF),
  ),
  MomentOccasion(
    name: 'Lebaran',
    defaultTitle: 'Selamat Lebaran!',
    detail: 'Sambut hari raya dengan ucapan hangat.',
    colorA: Color(0xFF91E8BE),
    colorB: Color(0xFFFFD166),
  ),
];

enum MomentTemplateMode { builtin, gradient, photo }

/// Individual wish message strictly scoped to a single [MomentCardItem] via
/// [momentId]. Completely isolated from Menfess & Songfess inbox messages.
class MomentWish {
  final String id;
  final String momentId;
  final String? sender;
  final String text;
  final DateTime createdAt;
  final bool isRead;
  final bool isArchived;

  const MomentWish({
    required this.id,
    required this.momentId,
    this.sender,
    required this.text,
    required this.createdAt,
    this.isRead = false,
    this.isArchived = false,
  });

  String get displaySender =>
      (sender != null && sender!.trim().isNotEmpty) ? sender!.trim() : 'Anonim';

  MomentWish copyWith({bool? isRead, bool? isArchived}) {
    return MomentWish(
      id: id,
      momentId: momentId,
      sender: sender,
      text: text,
      createdAt: createdAt,
      isRead: isRead ?? this.isRead,
      isArchived: isArchived ?? this.isArchived,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'moment_id': momentId,
    'sender': sender,
    'text': text,
    'created_at': createdAt.toIso8601String(),
    'is_read': isRead,
    'is_archived': isArchived,
  };

  factory MomentWish.fromJson(Map<String, dynamic> json) {
    return MomentWish(
      id: json['id']?.toString() ?? '',
      momentId: json['moment_id']?.toString() ?? '',
      sender: json['sender'] as String?,
      text: json['text']?.toString() ?? '',
      createdAt:
          DateTime.tryParse(json['created_at']?.toString() ?? '') ??
          DateTime.now(),
      isRead: json['is_read'] == true,
      isArchived: json['is_archived'] == true,
    );
  }
}

/// Persisted Kartu Ucapan (Moment Card) model belonging to a single account.
class MomentCardItem {
  final String id;
  final String ownerId;
  final int occasionIndex;
  final String recipient;
  final String title;
  final String slug;
  final MomentTemplateMode templateMode;
  final String? photoBase64;
  final bool reverseGradient;
  final DateTime createdAt;
  final List<MomentWish> wishes;

  const MomentCardItem({
    required this.id,
    required this.ownerId,
    required this.occasionIndex,
    required this.recipient,
    required this.title,
    required this.slug,
    this.templateMode = MomentTemplateMode.builtin,
    this.photoBase64,
    this.reverseGradient = false,
    required this.createdAt,
    this.wishes = const [],
  });

  MomentOccasion get occasion =>
      kMomentOccasions[occasionIndex.clamp(0, kMomentOccasions.length - 1)];

  String get displayLink => 'solvzie.fess/momen/$slug';
  String get publicLink => 'https://$displayLink';

  String get displayTitle {
    final trimmed = title.trim();
    final rec = recipient.trim();
    if (trimmed == occasion.defaultTitle && rec.isNotEmpty) {
      return '${trimmed.substring(0, trimmed.length - 1)}, $rec!';
    }
    return trimmed.isEmpty ? occasion.defaultTitle : trimmed;
  }

  Uint8List? get photoBytes {
    if (photoBase64 == null || photoBase64!.isEmpty) return null;
    try {
      return base64Decode(photoBase64!);
    } catch (_) {
      return null;
    }
  }

  List<MomentWish> get activeWishes =>
      wishes.where((w) => !w.isArchived).toList();

  int get activeWishCount => activeWishes.length;

  int get unreadWishCount => activeWishes.where((w) => !w.isRead).length;

  MomentCardItem copyWith({
    List<MomentWish>? wishes,
    String? title,
    String? recipient,
  }) {
    return MomentCardItem(
      id: id,
      ownerId: ownerId,
      occasionIndex: occasionIndex,
      recipient: recipient ?? this.recipient,
      title: title ?? this.title,
      slug: slug,
      templateMode: templateMode,
      photoBase64: photoBase64,
      reverseGradient: reverseGradient,
      createdAt: createdAt,
      wishes: wishes ?? this.wishes,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'owner_id': ownerId,
    'occasion_index': occasionIndex,
    'recipient': recipient,
    'title': title,
    'slug': slug,
    'template_mode': templateMode.name,
    'photo_base64': photoBase64,
    'reverse_gradient': reverseGradient,
    'created_at': createdAt.toIso8601String(),
    'wishes': wishes.map((w) => w.toJson()).toList(),
  };

  factory MomentCardItem.fromJson(Map<String, dynamic> json) {
    final modeName = json['template_mode']?.toString() ?? 'builtin';
    final mode = MomentTemplateMode.values.firstWhere(
      (e) => e.name == modeName,
      orElse: () => MomentTemplateMode.builtin,
    );
    final rawWishes = json['wishes'];
    final parsedWishes = <MomentWish>[];
    if (rawWishes is List) {
      for (final entry in rawWishes) {
        if (entry is Map<String, dynamic>) {
          parsedWishes.add(MomentWish.fromJson(entry));
        } else if (entry is Map) {
          parsedWishes.add(
            MomentWish.fromJson(Map<String, dynamic>.from(entry)),
          );
        }
      }
    }
    return MomentCardItem(
      id: json['id']?.toString() ?? '',
      ownerId: json['owner_id']?.toString() ?? '',
      occasionIndex: (json['occasion_index'] as num?)?.toInt() ?? 0,
      recipient: json['recipient']?.toString() ?? '',
      title: json['title']?.toString() ?? '',
      slug: json['slug']?.toString() ?? '',
      templateMode: mode,
      photoBase64: json['photo_base64'] as String?,
      reverseGradient: json['reverse_gradient'] == true,
      createdAt:
          DateTime.tryParse(json['created_at']?.toString() ?? '') ??
          DateTime.now(),
      wishes: parsedWishes,
    );
  }
}
