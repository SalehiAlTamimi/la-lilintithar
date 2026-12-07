import 'package:flutter/foundation.dart';

/// Universal map search. Apple Maps on iOS, Google Maps elsewhere.
/// No API key and no device location: the query is the place text plus الرياض.
Uri mapsSearchUri({
  required TargetPlatform platform,
  required String placeName,
  required String neighborhood,
}) {
  final query = [placeName, neighborhood, 'الرياض'].map((part) => part.trim()).where((part) => part.isNotEmpty).join(' ');
  final encoded = Uri.encodeComponent(query);
  if (platform == TargetPlatform.iOS) {
    return Uri.parse('https://maps.apple.com/?q=$encoded');
  }
  return Uri.parse('https://www.google.com/maps/search/?api=1&query=$encoded');
}
