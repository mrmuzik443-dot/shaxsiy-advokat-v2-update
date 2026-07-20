import 'package:shaxsiy_advokat_v2/features/lawyers/data/models/lawyer_service_item.dart';

class LawyerServices {
  const LawyerServices({
    this.video = const LawyerServiceItem(),
    this.phone = const LawyerServiceItem(),
    this.chat = const LawyerServiceItem(),
    this.offline = const LawyerServiceItem(),
    this.documents = const LawyerServiceItem(),
    this.court = const LawyerServiceItem(),
  });

  final LawyerServiceItem video;
  final LawyerServiceItem phone;
  final LawyerServiceItem chat;
  final LawyerServiceItem offline;
  final LawyerServiceItem documents;
  final LawyerServiceItem court;

  double get minEnabledPrice {
    final prices = [
      video,
      phone,
      chat,
      offline,
      documents,
      court,
    ]
        .where((service) => service.enabled && service.price > 0)
        .map((service) => service.price)
        .toList();
    if (prices.isEmpty) return 0;
    prices.sort();
    return prices.first;
  }

  factory LawyerServices.fromMap(Object? value) {
    if (value is! Map) return const LawyerServices();
    final map = Map<String, dynamic>.from(value);
    return LawyerServices(
      video: LawyerServiceItem.fromMap(map['video']),
      phone: LawyerServiceItem.fromMap(map['phone']),
      chat: LawyerServiceItem.fromMap(map['chat']),
      offline: LawyerServiceItem.fromMap(map['offline']),
      documents: LawyerServiceItem.fromMap(map['documents']),
      court: LawyerServiceItem.fromMap(map['court']),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'video': video.toMap(),
      'phone': phone.toMap(),
      'chat': chat.toMap(),
      'offline': offline.toMap(),
      'documents': documents.toMap(),
      'court': court.toMap(),
    };
  }
}
