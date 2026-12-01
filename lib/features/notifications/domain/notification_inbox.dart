class NotificationInboxItem {
  const NotificationInboxItem({
    required this.id,
    required this.title,
    required this.body,
    required this.route,
    required this.source,
    required this.createdAt,
    required this.isRead,
  });

  final String id;
  final String title;
  final String body;
  final String route;
  final String source;
  final DateTime createdAt;
  final bool isRead;

  NotificationInboxItem copyWith({bool? isRead}) {
    return NotificationInboxItem(
      id: id,
      title: title,
      body: body,
      route: route,
      source: source,
      createdAt: createdAt,
      isRead: isRead ?? this.isRead,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'body': body,
    'route': route,
    'source': source,
    'createdAt': createdAt.toIso8601String(),
    'isRead': isRead,
  };

  factory NotificationInboxItem.fromJson(Map<String, dynamic> json) {
    return NotificationInboxItem(
      id: json['id'] as String? ?? '',
      title: json['title'] as String? ?? 'yukDiet',
      body: json['body'] as String? ?? '',
      route: json['route'] as String? ?? '/home',
      source: json['source'] as String? ?? 'Lokal',
      createdAt:
          DateTime.tryParse(json['createdAt'] as String? ?? '') ??
          DateTime.now(),
      isRead: json['isRead'] as bool? ?? false,
    );
  }
}
