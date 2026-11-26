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
}

void openWait(BuildContext context, WaitPlace place) {
  Navigator.pushNamed(context, AppRoutes.wait, arguments: place);
}
