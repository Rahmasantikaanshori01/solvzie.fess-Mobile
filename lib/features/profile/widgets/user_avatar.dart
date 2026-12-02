import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

/// Shared circular avatar widget that displays the user's saved profile photo
/// (`avatarPath` or `avatarUrl`) with `BoxFit.cover`, falling back cleanly to
/// [fallback] when no photo is set or the file cannot be read.
class UserAvatar extends StatelessWidget {
  final double size;
  final String? avatarPath;
  final String? avatarUrl;
  final Widget fallback;

  const UserAvatar({
    super.key,
    required this.size,
    this.avatarPath,
    this.avatarUrl,
    required this.fallback,
  });

  @override
  Widget build(BuildContext context) {
    final path = avatarPath?.trim();
    if (!kIsWeb && path != null && path.isNotEmpty) {
      final file = File(path);
      if (file.existsSync()) {
        return ClipOval(
          child: Image.file(
            file,
            width: size,
            height: size,
            fit: BoxFit.cover,
            errorBuilder: (_, _, _) => fallback,
          ),
        );
      }
    }

    final url = avatarUrl?.trim();
    if (url != null && url.isNotEmpty) {
      return ClipOval(
        child: Image.network(
          url,
          width: size,
          height: size,
          fit: BoxFit.cover,
          errorBuilder: (_, _, _) => fallback,
        ),
      );
    }

    return fallback;
  }
}
