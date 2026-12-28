import 'dart:convert';
import 'package:flutter/material.dart';

const List<String> presetAvatars = [
  'Lucky',
  'Buddy',
  'Cookie',
  'Buster',
  'Coco',
  'Angel',
  'Lily',
  'Daisy',
  'Zoe',
  'Ruby',
  'Bella',
  'Grace',
];

String getPresetAvatarUrl(String seed) {
  return 'https://api.dicebear.com/7.x/adventurer/svg?seed=$seed';
}

ImageProvider? getAvatarImageProvider(String? avatarUrl) {
  if (avatarUrl == null || avatarUrl.isEmpty) return null;
  if (avatarUrl.startsWith('assets/')) {
    return AssetImage(avatarUrl);
  }
  if (avatarUrl.startsWith('data:image')) {
    try {
      final base64Content = avatarUrl.split(',')[1];
      return MemoryImage(base64Decode(base64Content));
    } catch (e) {
      debugPrint("Error decoding base64 avatar: $e");
      return null;
    }
  }
  return NetworkImage(avatarUrl);
}
