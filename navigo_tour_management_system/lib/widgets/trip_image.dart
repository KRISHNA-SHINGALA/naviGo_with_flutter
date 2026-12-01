import 'dart:convert';

import 'package:flutter/material.dart';

// Returns the trip's own cover photo (saved by the admin) when there is one,
// otherwise the fallback picture from your assets folder.
ImageProvider tripImageProvider(String? base64Image, String fallbackAsset) {
  if (base64Image != null && base64Image.isNotEmpty) {
    try {
      return MemoryImage(base64Decode(base64Image));
    } catch (_) {
      // fall through to the asset picture
    }
  }
  return AssetImage(fallbackAsset);
}