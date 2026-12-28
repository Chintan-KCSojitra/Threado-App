class TrackEventRequest {
  TrackEventRequest({
    required this.eventType,
    this.productId,
    this.companyId,
    this.screen,
    this.platform,
    this.referrer,
    this.meta,
  });

  final String eventType;
  final String? productId;
  final String? companyId;
  final String? screen;
  final String? platform;
  final String? referrer;
  final dynamic meta;

  Map<String, dynamic> toJson() {
    final map = <String, dynamic>{'event_type': eventType};
    if (productId != null && productId!.isNotEmpty) {
      map['product_id'] = productId;
    }
    if (companyId != null && companyId!.isNotEmpty) {
      map['company_id'] = companyId;
    }
    if (screen != null && screen!.isNotEmpty) {
      map['screen'] = screen;
    }
    if (platform != null && platform!.isNotEmpty) {
      map['platform'] = platform;
    }
    if (referrer != null && referrer!.isNotEmpty) {
      map['referrer'] = referrer;
    }
    if (meta != null) {
      map['meta'] = meta;
    }
    return map;
  }
}
