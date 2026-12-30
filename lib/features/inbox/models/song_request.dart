/// Structured metadata for a song attached to an anonymous NGL message.
///
/// Mirrors the actual backend API contract (`song_request` / `song` when
/// provided as a structured object) while also supporting strict parsing of
/// the legacy trailer appended by `PublicNglController::storeMessage`.
class SongRequestData {
  final String title;
  final String artist;
  final String? album;
  final String? duration;
  final String? thumbnail;
  final String? videoId;
  final String? youtubeMusicUrl;

  const SongRequestData({
    required this.title,
    this.artist = '',
    this.album,
    this.duration,
    this.thumbnail,
    this.videoId,
    this.youtubeMusicUrl,
  });

  /// Compact display label used in Inbox chips (`Judul - Artis`).
  String get chipLabel => artist.trim().isNotEmpty
      ? '${title.trim()} - ${artist.trim()}'
      : title.trim();

  /// Parses structured JSON metadata (`song_request` or `song`) from the API.
  static SongRequestData? fromJson(dynamic raw) {
    if (raw is! Map) return null;
    final map = Map<String, dynamic>.from(raw);

    final rawTitle = (map['title'] ?? '').toString().trim();
    if (rawTitle.isEmpty) return null;

    final rawArtist = (map['artist'] ?? map['channelTitle'] ?? '')
        .toString()
        .trim();

    String? optionalString(List<String> keys) {
      for (final key in keys) {
        final value = map[key];
        if (value is String && value.trim().isNotEmpty) {
          return value.trim();
        }
      }
      return null;
    }

    return SongRequestData(
      title: rawTitle,
      artist: rawArtist,
      album: optionalString(const ['album']),
      duration: optionalString(const ['duration']),
      thumbnail: optionalString(const ['thumbnail']),
      videoId: optionalString(const ['video_id', 'videoId']),
      youtubeMusicUrl: optionalString(const [
        'youtube_music_url',
        'youtubeMusicUrl',
        'youtube_url',
        'youtubeUrl',
      ]),
    );
  }
}

/// Result of separating an anonymous message body from song request metadata.
class ParsedMessageContent {
  final String bodyText;
  final SongRequestData? songRequest;

  const ParsedMessageContent({required this.bodyText, this.songRequest});
}

/// Strict anchored matcher for the exact 2-line suffix written by Laravel's
/// `PublicNglController::storeMessage`:
///
/// ```
/// <message body>
///
/// Request Lagu (YouTube Music): <title> — <artist>
/// https://music.youtube.com/watch?v=<videoId>
/// ```
///
/// Also supports the legacy `(YouTube)` suffix with `www.youtube.com/watch?v=`.
/// Anchored to the end of string so ordinary messages mentioning "request lagu"
/// or containing arbitrary YouTube URLs are never misclassified as song cards.
final RegExp _backendSongTrailerPattern = RegExp(
  r'\r?\n\r?\nRequest Lagu \((YouTube Music|YouTube)\): ([^\r\n]+)\r?\n(https://(?:music|www)\.youtube\.com/watch\?v=([A-Za-z0-9_-]{6,20}))\s*$',
);

/// Resolves clean body text and optional [SongRequestData] from an API payload.
///
/// Prefers structured `song_request` / `song` JSON whenever present. Falls back
/// strictly to [_backendSongTrailerPattern] for existing backend records until
/// Laravel exposes structured song metadata directly on `UserMessageResource`.
ParsedMessageContent parseMessageWithSongRequest({
  required String rawContent,
  dynamic structuredSong,
}) {
  final parsedStructured = SongRequestData.fromJson(structuredSong);
  if (parsedStructured != null) {
    // Still strip the exact backend trailer if the backend sends both
    // structured metadata and concatenated content.
    final strippedBody = _stripTrailerOnly(rawContent);
    return ParsedMessageContent(
      bodyText: strippedBody,
      songRequest: parsedStructured,
    );
  }

  final match = _backendSongTrailerPattern.firstMatch(rawContent);
  if (match == null) {
    return ParsedMessageContent(bodyText: rawContent, songRequest: null);
  }

  final body = rawContent.substring(0, match.start).trimRight();
  final songLine = (match.group(2) ?? '').trim();
  final musicUrl = (match.group(3) ?? '').trim();
  final videoId = (match.group(4) ?? '').trim();

  if (songLine.isEmpty || body.isEmpty) {
    return ParsedMessageContent(bodyText: rawContent, songRequest: null);
  }

  final separatorIdx = songLine.lastIndexOf(' — ');
  final String title;
  final String artist;
  if (separatorIdx > 0) {
    title = songLine.substring(0, separatorIdx).trim();
    artist = songLine.substring(separatorIdx + 3).trim();
  } else {
    title = songLine;
    artist = '';
  }

  if (title.isEmpty) {
    return ParsedMessageContent(bodyText: rawContent, songRequest: null);
  }

  return ParsedMessageContent(
    bodyText: body,
    songRequest: SongRequestData(
      title: title,
      artist: artist,
      videoId: videoId.isNotEmpty ? videoId : null,
      youtubeMusicUrl: musicUrl.isNotEmpty ? musicUrl : null,
    ),
  );
}

String _stripTrailerOnly(String rawContent) {
  final match = _backendSongTrailerPattern.firstMatch(rawContent);
  if (match == null) return rawContent;
  final stripped = rawContent.substring(0, match.start).trimRight();
  return stripped.isNotEmpty ? stripped : rawContent;
}
