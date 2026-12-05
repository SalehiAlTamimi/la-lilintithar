import 'dart:convert';

import 'package:material_ui/material_ui.dart';

import '../routes.dart';

class WaitPlace {
  const WaitPlace({
    required this.category,
    required this.district,
    required this.neighborhood,
    required this.placeName,
  });

  final String category;
  final String district;
  final String neighborhood;
  final String placeName;

  String get id {
    final raw = '$category|$district|$neighborhood|$placeName';
    return base64Url.encode(utf8.encode(raw)).replaceAll('=', '');
  }

  String get title {
    if (neighborhood.isEmpty) return placeName;
    return '$placeName - $neighborhood';
  }

  /// Reverses [id]. Returns null when [raw] is not a place id.
  static WaitPlace? tryFromId(String raw) {
    if (raw.isEmpty) return null;
    try {
      final remainder = raw.length % 4;
      final padded = remainder == 0 ? raw : raw + ('=' * (4 - remainder));
      final parts = utf8.decode(base64Url.decode(padded)).split('|');
      if (parts.length < 4 || parts[3].isEmpty) return null;
      return WaitPlace(
        category: parts[0],
        district: parts[1],
        neighborhood: parts[2],
        placeName: parts.sublist(3).join('|'),
      );
    } catch (_) {
      return null;
    }
  }
}

void openWait(BuildContext context, WaitPlace place) {
  Navigator.pushNamed(context, AppRoutes.wait, arguments: place);
}
