class AvatarItem {
  final String id;
  final String nameSk;
  final String nameEn;
  final String svgContent;
  final int cost;
  final String category; // 'background', 'skin', 'hair', 'hairColor', 'eyes', 'eyebrows', 'mouth', 'accessory'

  const AvatarItem({
    required this.id,
    required this.nameSk,
    required this.nameEn,
    required this.svgContent,
    this.cost = 0,
    required this.category,
  });

  bool get isFree => cost == 0;
}

class CustomAvatarHelper {
  static const String prefix = 'custom_avatar:';

  static bool isCustomAvatar(String? url) {
    if (url == null) return false;
    return url.startsWith(prefix);
  }

  static String getDefaultAvatarToken() {
    return '${prefix}bg_b6e3f4|skin_f2d3b1|hair_short01|hcolor_0e0e0e|eyes_variant01|eyebrows_variant01|mouth_variant01|acc_none';
  }

  static const List<AvatarItem> allItems = [
    // Backgrounds (Free)
    AvatarItem(id: 'bg_b6e3f4', nameSk: 'Svetlomodré', nameEn: 'Light Blue', svgContent: '', category: 'background'),
    AvatarItem(id: 'bg_ffd5dc', nameSk: 'Ružové', nameEn: 'Pink', svgContent: '', category: 'background'),
    AvatarItem(id: 'bg_c0aede', nameSk: 'Fialové', nameEn: 'Purple', svgContent: '', category: 'background'),
    AvatarItem(id: 'bg_ffd0a5', nameSk: 'Oranžové', nameEn: 'Orange', svgContent: '', category: 'background'),
    AvatarItem(id: 'bg_d2f4d2', nameSk: 'Zelené', nameEn: 'Green', svgContent: '', category: 'background'),
    AvatarItem(id: 'bg_transparent', nameSk: 'Priehľadné', nameEn: 'Transparent', svgContent: '', category: 'background'),

    // Skins (Free)
    AvatarItem(id: 'skin_f2d3b1', nameSk: 'Svetlá', nameEn: 'Fair', svgContent: '', category: 'skin'),
    AvatarItem(id: 'skin_ecad80', nameSk: 'Opálená', nameEn: 'Tanned', svgContent: '', category: 'skin'),
    AvatarItem(id: 'skin_9e5622', nameSk: 'Tmavá', nameEn: 'Dark', svgContent: '', category: 'skin'),
    AvatarItem(id: 'skin_763900', nameSk: 'Veľmi tmavá', nameEn: 'Very Dark', svgContent: '', category: 'skin'),

    // Hair Styles (Free)
    AvatarItem(id: 'hair_short01', nameSk: 'Krátke vlasy 1', nameEn: 'Short Hair 1', svgContent: '', category: 'hair'),
    AvatarItem(id: 'hair_short02', nameSk: 'Krátke vlasy 2', nameEn: 'Short Hair 2', svgContent: '', category: 'hair'),
    AvatarItem(id: 'hair_short03', nameSk: 'Krátke vlasy 3', nameEn: 'Short Hair 3', svgContent: '', category: 'hair'),
    AvatarItem(id: 'hair_short04', nameSk: 'Krátke vlasy 4', nameEn: 'Short Hair 4', svgContent: '', category: 'hair'),
    AvatarItem(id: 'hair_short05', nameSk: 'Krátke vlasy 5', nameEn: 'Short Hair 5', svgContent: '', category: 'hair'),
    AvatarItem(id: 'hair_short06', nameSk: 'Krátke vlasy 6', nameEn: 'Short Hair 6', svgContent: '', category: 'hair'),
    AvatarItem(id: 'hair_short07', nameSk: 'Krátke vlasy 7', nameEn: 'Short Hair 7', svgContent: '', category: 'hair'),
    AvatarItem(id: 'hair_short08', nameSk: 'Krátke vlasy 8', nameEn: 'Short Hair 8', svgContent: '', category: 'hair'),
    AvatarItem(id: 'hair_short09', nameSk: 'Krátke vlasy 9', nameEn: 'Short Hair 9', svgContent: '', category: 'hair'),
    AvatarItem(id: 'hair_short10', nameSk: 'Krátke vlasy 10', nameEn: 'Short Hair 10', svgContent: '', category: 'hair'),
    AvatarItem(id: 'hair_long01', nameSk: 'Dlhé vlasy 1', nameEn: 'Long Hair 1', svgContent: '', category: 'hair'),
    AvatarItem(id: 'hair_long02', nameSk: 'Dlhé vlasy 2', nameEn: 'Long Hair 2', svgContent: '', category: 'hair'),
    AvatarItem(id: 'hair_long03', nameSk: 'Dlhé vlasy 3', nameEn: 'Long Hair 3', svgContent: '', category: 'hair'),
    AvatarItem(id: 'hair_long04', nameSk: 'Dlhé vlasy 4', nameEn: 'Long Hair 4', svgContent: '', category: 'hair'),
    AvatarItem(id: 'hair_long05', nameSk: 'Dlhé vlasy 5', nameEn: 'Long Hair 5', svgContent: '', category: 'hair'),
    AvatarItem(id: 'hair_long06', nameSk: 'Dlhé vlasy 6', nameEn: 'Long Hair 6', svgContent: '', category: 'hair'),
    AvatarItem(id: 'hair_long07', nameSk: 'Dlhé vlasy 7', nameEn: 'Long Hair 7', svgContent: '', category: 'hair'),
    AvatarItem(id: 'hair_long08', nameSk: 'Dlhé vlasy 8', nameEn: 'Long Hair 8', svgContent: '', category: 'hair'),
    AvatarItem(id: 'hair_long09', nameSk: 'Dlhé vlasy 9', nameEn: 'Long Hair 9', svgContent: '', category: 'hair'),
    AvatarItem(id: 'hair_long10', nameSk: 'Dlhé vlasy 10', nameEn: 'Long Hair 10', svgContent: '', category: 'hair'),

    // Hair Colors (Free)
    AvatarItem(id: 'hcolor_0e0e0e', nameSk: 'Čierna', nameEn: 'Black', svgContent: '', category: 'hairColor'),
    AvatarItem(id: 'hcolor_6a4e35', nameSk: 'Hnedá', nameEn: 'Brown', svgContent: '', category: 'hairColor'),
    AvatarItem(id: 'hcolor_562306', nameSk: 'Tmavohnedá', nameEn: 'Dark Brown', svgContent: '', category: 'hairColor'),
    AvatarItem(id: 'hcolor_e5d7a3', nameSk: 'Svetlá (Blond)', nameEn: 'Blonde', svgContent: '', category: 'hairColor'),
    AvatarItem(id: 'hcolor_cb6820', nameSk: 'Ryšavá', nameEn: 'Ginger', svgContent: '', category: 'hairColor'),
    AvatarItem(id: 'hcolor_afafaf', nameSk: 'Sivá', nameEn: 'Grey', svgContent: '', category: 'hairColor'),
    AvatarItem(id: 'hcolor_85c2c6', nameSk: 'Svetlomodrá', nameEn: 'Light Blue', svgContent: '', category: 'hairColor'),
    AvatarItem(id: 'hcolor_dba3be', nameSk: 'Svetloružová', nameEn: 'Light Pink', svgContent: '', category: 'hairColor'),
    AvatarItem(id: 'hcolor_3eac2c', nameSk: 'Zelená', nameEn: 'Green', svgContent: '', category: 'hairColor'),
    AvatarItem(id: 'hcolor_592454', nameSk: 'Fialová', nameEn: 'Purple', svgContent: '', category: 'hairColor'),

    // Eyes (Free)
    AvatarItem(id: 'eyes_variant01', nameSk: 'Oči 1', nameEn: 'Eyes 1', svgContent: '', category: 'eyes'),
    AvatarItem(id: 'eyes_variant02', nameSk: 'Oči 2', nameEn: 'Eyes 2', svgContent: '', category: 'eyes'),
    AvatarItem(id: 'eyes_variant03', nameSk: 'Oči 3', nameEn: 'Eyes 3', svgContent: '', category: 'eyes'),
    AvatarItem(id: 'eyes_variant04', nameSk: 'Oči 4', nameEn: 'Eyes 4', svgContent: '', category: 'eyes'),
    AvatarItem(id: 'eyes_variant05', nameSk: 'Oči 5', nameEn: 'Eyes 5', svgContent: '', category: 'eyes'),
    AvatarItem(id: 'eyes_variant06', nameSk: 'Oči 6', nameEn: 'Eyes 6', svgContent: '', category: 'eyes'),
    AvatarItem(id: 'eyes_variant07', nameSk: 'Oči 7', nameEn: 'Eyes 7', svgContent: '', category: 'eyes'),
    AvatarItem(id: 'eyes_variant08', nameSk: 'Oči 8', nameEn: 'Eyes 8', svgContent: '', category: 'eyes'),
    AvatarItem(id: 'eyes_variant09', nameSk: 'Oči 9', nameEn: 'Eyes 9', svgContent: '', category: 'eyes'),
    AvatarItem(id: 'eyes_variant10', nameSk: 'Oči 10', nameEn: 'Eyes 10', svgContent: '', category: 'eyes'),
    AvatarItem(id: 'eyes_variant11', nameSk: 'Oči 11', nameEn: 'Eyes 11', svgContent: '', category: 'eyes'),
    AvatarItem(id: 'eyes_variant12', nameSk: 'Oči 12', nameEn: 'Eyes 12', svgContent: '', category: 'eyes'),

    // Eyebrows (Free)
    AvatarItem(id: 'eyebrows_variant01', nameSk: 'Obočie 1', nameEn: 'Eyebrows 1', svgContent: '', category: 'eyebrows'),
    AvatarItem(id: 'eyebrows_variant02', nameSk: 'Obočie 2', nameEn: 'Eyebrows 2', svgContent: '', category: 'eyebrows'),
    AvatarItem(id: 'eyebrows_variant03', nameSk: 'Obočie 3', nameEn: 'Eyebrows 3', svgContent: '', category: 'eyebrows'),
    AvatarItem(id: 'eyebrows_variant04', nameSk: 'Obočie 4', nameEn: 'Eyebrows 4', svgContent: '', category: 'eyebrows'),
    AvatarItem(id: 'eyebrows_variant05', nameSk: 'Obočie 5', nameEn: 'Eyebrows 5', svgContent: '', category: 'eyebrows'),
    AvatarItem(id: 'eyebrows_variant06', nameSk: 'Obočie 6', nameEn: 'Eyebrows 6', svgContent: '', category: 'eyebrows'),
    AvatarItem(id: 'eyebrows_variant07', nameSk: 'Obočie 7', nameEn: 'Eyebrows 7', svgContent: '', category: 'eyebrows'),
    AvatarItem(id: 'eyebrows_variant08', nameSk: 'Obočie 8', nameEn: 'Eyebrows 8', svgContent: '', category: 'eyebrows'),
    AvatarItem(id: 'eyebrows_variant09', nameSk: 'Obočie 9', nameEn: 'Eyebrows 9', svgContent: '', category: 'eyebrows'),
    AvatarItem(id: 'eyebrows_variant10', nameSk: 'Obočie 10', nameEn: 'Eyebrows 10', svgContent: '', category: 'eyebrows'),

    // Mouths (Free)
    AvatarItem(id: 'mouth_variant01', nameSk: 'Ústa 1', nameEn: 'Mouth 1', svgContent: '', category: 'mouth'),
    AvatarItem(id: 'mouth_variant02', nameSk: 'Ústa 2', nameEn: 'Mouth 2', svgContent: '', category: 'mouth'),
    AvatarItem(id: 'mouth_variant03', nameSk: 'Ústa 3', nameEn: 'Mouth 3', svgContent: '', category: 'mouth'),
    AvatarItem(id: 'mouth_variant04', nameSk: 'Ústa 4', nameEn: 'Mouth 4', svgContent: '', category: 'mouth'),
    AvatarItem(id: 'mouth_variant05', nameSk: 'Ústa 5', nameEn: 'Mouth 5', svgContent: '', category: 'mouth'),
    AvatarItem(id: 'mouth_variant06', nameSk: 'Ústa 6', nameEn: 'Mouth 6', svgContent: '', category: 'mouth'),
    AvatarItem(id: 'mouth_variant07', nameSk: 'Ústa 7', nameEn: 'Mouth 7', svgContent: '', category: 'mouth'),
    AvatarItem(id: 'mouth_variant08', nameSk: 'Ústa 8', nameEn: 'Mouth 8', svgContent: '', category: 'mouth'),
    AvatarItem(id: 'mouth_variant09', nameSk: 'Ústa 9', nameEn: 'Mouth 9', svgContent: '', category: 'mouth'),
    AvatarItem(id: 'mouth_variant10', nameSk: 'Ústa 10', nameEn: 'Mouth 10', svgContent: '', category: 'mouth'),
    AvatarItem(id: 'mouth_variant11', nameSk: 'Ústa 11', nameEn: 'Mouth 11', svgContent: '', category: 'mouth'),
    AvatarItem(id: 'mouth_variant12', nameSk: 'Ústa 12', nameEn: 'Mouth 12', svgContent: '', category: 'mouth'),

    // Accessories (Unlockable)
    AvatarItem(id: 'acc_none', nameSk: 'Žiadne okuliare', nameEn: 'No Glasses', svgContent: '', category: 'accessory'),
    AvatarItem(id: 'acc_variant01', nameSk: 'Slnečné okuliare', nameEn: 'Sunglasses', svgContent: '', cost: 50, category: 'accessory'),
    AvatarItem(id: 'acc_variant02', nameSk: 'Štýlové okuliare', nameEn: 'Stylish Glasses', svgContent: '', cost: 80, category: 'accessory'),
    AvatarItem(id: 'acc_variant03', nameSk: 'Čítacie okuliare', nameEn: 'Reading Glasses', svgContent: '', cost: 100, category: 'accessory'),
    AvatarItem(id: 'acc_variant04', nameSk: 'Okrúhle okuliare', nameEn: 'Round Glasses', svgContent: '', cost: 120, category: 'accessory'),
    AvatarItem(id: 'acc_variant05', nameSk: 'Športové okuliare', nameEn: 'Sports Glasses', svgContent: '', cost: 150, category: 'accessory'),
    AvatarItem(id: 'acc_feat_variant03', nameSk: 'Náplasť 🩹', nameEn: 'Bandage 🩹', svgContent: '', cost: 50, category: 'accessory'),
    AvatarItem(id: 'acc_feat_variant04', nameSk: 'Jazva cez oko 👁️', nameEn: 'Eye Scar 👁️', svgContent: '', cost: 70, category: 'accessory'),
    AvatarItem(id: 'acc_ear_variant01', nameSk: 'Strieborný krúžok 🪙', nameEn: 'Silver Hoop 🪙', svgContent: '', cost: 80, category: 'accessory'),
    AvatarItem(id: 'acc_ear_variant02', nameSk: 'Zlatý krúžok 🪙', nameEn: 'Gold Hoop 🪙', svgContent: '', cost: 100, category: 'accessory'),
  ];

  static List<AvatarItem> getByCategory(String category) {
    return allItems.where((e) => e.category == category).toList();
  }

  // Parse config token and return DiceBear URL
  static String getDicebearSvgUrl(String? configToken) {
    String token = configToken ?? getDefaultAvatarToken();
    if (!token.startsWith(prefix)) {
      if (token.startsWith('http')) {
        return token;
      }
      return 'https://api.dicebear.com/7.x/adventurer/svg?seed=$token';
    }

    final content = token.substring(prefix.length);
    final parts = content.split('|');

    String background = 'b6e3f4';
    String skinColor = 'f2d3b1';
    String hair = 'short01';
    String hairColor = '0e0e0e';
    String eyes = 'variant01';
    String eyebrows = 'variant01';
    String mouth = 'variant01';
    String glasses = 'none';
    String features = 'none';
    String earrings = 'none';

    for (var part in parts) {
      if (part.startsWith('bg_')) {
        background = part.substring(3);
      } else if (part.startsWith('skin_')) {
        skinColor = part.substring(5);
      } else if (part.startsWith('hair_')) {
        hair = part.substring(5);
      } else if (part.startsWith('hcolor_')) {
        hairColor = part.substring(7);
      } else if (part.startsWith('eyes_')) {
        eyes = part.substring(5);
      } else if (part.startsWith('eyebrows_')) {
        eyebrows = part.substring(9);
      } else if (part.startsWith('mouth_')) {
        mouth = part.substring(6);
      } else if (part.startsWith('acc_')) {
        final val = part.substring(4);
        if (val.startsWith('feat_')) {
          features = val.substring(5);
        } else if (val.startsWith('ear_')) {
          earrings = val.substring(4);
        } else if (val == 'none') {
          glasses = 'none';
        } else {
          glasses = val;
        }
      }
    }

    // Backwards compatibility translation
    if (background == 'blue') background = 'b6e3f4';
    else if (background == 'pink') background = 'ffd5dc';
    else if (background == 'purple') background = 'c0aede';
    else if (background == 'yellow') background = 'ffd0a5';
    else if (background == 'green') background = 'd2f4d2';

    if (skinColor == 'fair') skinColor = 'f2d3b1';
    else if (skinColor == 'tanned') skinColor = 'ecad80';
    else if (skinColor == 'dark') skinColor = '9e5622';

    if (eyes == 'happy') eyes = 'variant01';
    else if (eyes == 'wink') eyes = 'variant02';
    else if (eyes == 'sparkle') eyes = 'variant03';

    if (mouth == 'smile') mouth = 'variant01';
    else if (mouth == 'big_smile') mouth = 'variant02';
    else if (mouth == 'surprised') mouth = 'variant03';

    if (hair == 'spiky') hair = 'short01';
    else if (hair == 'long') hair = 'long01';
    else if (hair == 'curly') hair = 'short02';
    else if (hair == 'bob') hair = 'long02';

    if (glasses == 'glasses') glasses = 'variant01';
    else if (glasses == 'scar' || glasses == 'wizard' || glasses == 'crown') glasses = 'none';

    final queryParams = [
      'radius=50',
      'backgroundColor=$background',
      'skinColor=$skinColor',
      'eyes=$eyes',
      'eyebrows=$eyebrows',
      'mouth=$mouth',
      'hair=$hair',
      'hairColor=$hairColor',
      if (glasses != 'none') 'glasses=$glasses&glassesProbability=100' else 'glassesProbability=0',
      if (features != 'none') 'features=$features&featuresProbability=100' else 'featuresProbability=0',
      if (earrings != 'none') 'earrings=$earrings&earringsProbability=100' else 'earringsProbability=0',
    ].join('&');

    return 'https://api.dicebear.com/7.x/adventurer/svg?$queryParams';
  }

  // Deprecated placeholder to avoid breaking any other references
  static String generateSvgString(String? configToken) {
    return '<svg viewBox="0 0 100 100" xmlns="http://www.w3.org/2000/svg"><circle cx="50" cy="50" r="48" fill="#E0F7FA"/></svg>';
  }
}
