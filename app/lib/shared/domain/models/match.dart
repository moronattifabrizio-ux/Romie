/// Coincidencia mutua (tabla `matches`). Visible también para usuarios free.
class Match {
  const Match({
    required this.id,
    required this.userA,
    required this.userB,
    required this.createdAt,
    this.listingId,
    this.lastMessageAt,
  });

  final String id;
  final String userA;
  final String userB;
  final String? listingId;
  final DateTime createdAt;
  final DateTime? lastMessageAt;

  /// La otra persona del match, desde el punto de vista de [myId].
  String otherUserId(String myId) => myId == userA ? userB : userA;

  factory Match.fromJson(Map<String, dynamic> j) => Match(
    id: j['id'] as String,
    userA: j['user_a'] as String,
    userB: j['user_b'] as String,
    listingId: j['listing_id'] as String?,
    createdAt: DateTime.parse(j['created_at'] as String),
    lastMessageAt: j['last_message_at'] == null
        ? null
        : DateTime.parse(j['last_message_at'] as String),
  );
}
