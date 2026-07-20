import 'package:shaxsiy_advokat_v2/features/lawyers/data/lawyer_status.dart';

import 'package:shaxsiy_advokat_v2/features/lawyers/data/models/lawyer_services.dart';



class Lawyer {

  const Lawyer({

    required this.id,

    required this.firstName,

    required this.lastName,

    required this.photoUrl,

    required this.specialization,

    required this.experience,

    required this.rating,

    required this.reviewCount,

    required this.priceFrom,

    required this.region,

    required this.district,

    this.city = '',

    this.isVerified = false,

    this.isOnline = false,

    this.status = LawyerStatus.approved,

    this.services = const LawyerServices(),

    this.completedCases = 0,

    this.profileCompletion = 0,

  });



  final String id;

  final String firstName;

  final String lastName;

  final String photoUrl;

  final String specialization;

  final int experience;

  final double? rating;

  final int reviewCount;

  final double priceFrom;

  final String region;

  final String district;

  final String city;

  final bool isVerified;

  final bool isOnline;

  final String status;

  final LawyerServices services;

  final int completedCases;

  final int profileCompletion;



  String get fullName {

    final name = '$firstName $lastName'.trim();

    return name;

  }



  /// Backward-compatible aliases used by the home recommended section.

  String get name => fullName;

  String get avatarUrl => photoUrl;



  int get experienceYears => experience;



  bool get hasPhoto => photoUrl.trim().isNotEmpty;

  bool get hasAvatar => hasPhoto;

  bool get hasRating => rating != null;

  bool get showReviewCount => reviewCount > 0;

  bool get isPro => isVerified && profileCompletion >= 70;



  String get ratingLabel =>

      hasRating ? rating!.toStringAsFixed(1) : 'Yangi advokat';



  String get formattedPrice => "${_formatPrice(priceFrom)} so'm dan";



  String get locationLabel {

    if (region.isEmpty && district.isEmpty) return '';

    if (district.isEmpty) return region;

    if (region.isEmpty) return district;

    return '$region, $district';

  }



  static String _formatPrice(double price) {

    final digits = price.toStringAsFixed(0);

    final buffer = StringBuffer();

    for (var i = 0; i < digits.length; i++) {

      final position = digits.length - i;

      buffer.write(digits[i]);

      if (position > 1 && position % 3 == 1) {

        buffer.write(',');

      }

    }

    return buffer.toString();

  }

}


