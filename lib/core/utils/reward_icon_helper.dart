import 'package:flutter/material.dart';

class RewardIconItem {
  final String key;
  final String labelSk;
  final String labelEn;
  final IconData iconData;
  final Color color;

  const RewardIconItem({
    required this.key,
    required this.labelSk,
    required this.labelEn,
    required this.iconData,
    required this.color,
  });
}

class RewardIconHelper {
  static const String defaultKey = 'default';

  static const List<RewardIconItem> availableIcons = [
    RewardIconItem(key: 'ice_cream', labelSk: 'Zmrzlina / Sladkosť', labelEn: 'Ice Cream / Treat', iconData: Icons.icecream_rounded, color: Colors.pinkAccent),
    RewardIconItem(key: 'gaming', labelSk: 'Hry / Konzola', labelEn: 'Gaming / Console', iconData: Icons.sports_esports_rounded, color: Colors.purple),
    RewardIconItem(key: 'movie', labelSk: 'Kino / Film', labelEn: 'Movie / Cinema', iconData: Icons.movie_rounded, color: Colors.redAccent),
    RewardIconItem(key: 'toy', labelSk: 'Darček / Hračka', labelEn: 'Gift / Toy', iconData: Icons.card_giftcard_rounded, color: Colors.amber),
    RewardIconItem(key: 'cake', labelSk: 'Koláč / Zákusok', labelEn: 'Cake / Dessert', iconData: Icons.cake_rounded, color: Colors.deepOrange),
    RewardIconItem(key: 'pizza', labelSk: 'Pizza / Jedlo', labelEn: 'Pizza / Fast Food', iconData: Icons.local_pizza_rounded, color: Colors.orange),
    RewardIconItem(key: 'bike', labelSk: 'Bicykel / Výlet', labelEn: 'Bike / Trip', iconData: Icons.directions_bike_rounded, color: Colors.green),
    RewardIconItem(key: 'park', labelSk: 'Zábavný park / Kolotoč', labelEn: 'Amusement Park', iconData: Icons.attractions_rounded, color: Colors.teal),
    RewardIconItem(key: 'screen', labelSk: 'Tablet / Obrazovka', labelEn: 'Screen Time', iconData: Icons.tablet_mac_rounded, color: Colors.blue),
    RewardIconItem(key: 'money', labelSk: 'Vreckové / Peniaze', labelEn: 'Pocket Money', iconData: Icons.savings_rounded, color: Colors.indigo),
    RewardIconItem(key: 'default', labelSk: 'Všeobecná odmena', labelEn: 'General Reward', iconData: Icons.stars_rounded, color: Colors.amber),
  ];

  static String inferIconKey(String? iconKey, [String? title]) {
    if (iconKey != null && iconKey.isNotEmpty && iconKey != 'default') {
      return iconKey;
    }
    if (title != null && title.isNotEmpty) {
      final t = title.toLowerCase();
      if (t.contains('zmrzl') || t.contains('ice') || t.contains('nanuk') || t.contains('sladk')) return 'ice_cream';
      if (t.contains('hra') || t.contains('hry') || t.contains('game') || t.contains('xbox') || t.contains('playstation') || t.contains('nintendo')) return 'gaming';
      if (t.contains('kino') || t.contains('film') || t.contains('movi') || t.contains('cinem')) return 'movie';
      if (t.contains('dar') || t.contains('toy') || t.contains('gift') || t.contains('hrac')) return 'toy';
      if (t.contains('kolac') || t.contains('zakus') || t.contains('cake') || t.contains('torta')) return 'cake';
      if (t.contains('pizz') || t.contains('burg') || t.contains('jedlo') || t.contains('restaur')) return 'pizza';
      if (t.contains('bicyk') || t.contains('bike') || t.contains('vylet') || t.contains('bicyk')) return 'bike';
      if (t.contains('park') || t.contains('kolot') || t.contains('atrakc')) return 'park';
      if (t.contains('tabl') || t.contains('mobi') || t.contains('telef') || t.contains('scree') || t.contains('displ')) return 'screen';
      if (t.contains('penia') || t.contains('vrec') || t.contains('mone') || t.contains('eur') || t.contains('cent')) return 'money';
    }
    return iconKey ?? 'default';
  }

  static IconData getIconData(String? iconKey, [String? title]) {
    final effectiveKey = inferIconKey(iconKey, title);
    final found = availableIcons.firstWhere(
      (item) => item.key == effectiveKey,
      orElse: () => availableIcons.last,
    );
    return found.iconData;
  }

  static Color getIconColor(String? iconKey, [String? title]) {
    final effectiveKey = inferIconKey(iconKey, title);
    final found = availableIcons.firstWhere(
      (item) => item.key == effectiveKey,
      orElse: () => availableIcons.last,
    );
    return found.color;
  }

  static String? get3dImageAsset(String? iconKey, [String? title]) {
    final key = inferIconKey(iconKey, title);
    switch (key) {
      case 'ice_cream':
      case 'cake':
        return 'assets/images/3d_slider/icon_icecream_3d.jpg';
      case 'gaming':
      case 'screen':
        return 'assets/images/3d_slider/icon_gaming_3d.jpg';
      case 'movie':
        return 'assets/images/3d_slider/icon_movie_3d.jpg';
      case 'toy':
      case 'money':
        return 'assets/images/3d_slider/icon_toy_3d.jpg';
      default:
        return null;
    }
  }

  static Widget buildModernRewardIconBadge(String? iconKey, {String? title, double size = 44, double iconSize = 22}) {
    final effectiveKey = inferIconKey(iconKey, title);
    final iconData = getIconData(effectiveKey, title);
    final color = getIconColor(effectiveKey, title);
    final imageAsset = get3dImageAsset(effectiveKey, title);

    if (imageAsset != null) {
      return Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(size * 0.35),
          boxShadow: [
            BoxShadow(
              color: color.withOpacity(0.35),
              blurRadius: 8,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(size * 0.35),
          child: Image.asset(
            imageAsset,
            width: size,
            height: size,
            fit: BoxFit.cover,
          ),
        ),
      );
    }

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          colors: [
            color.withOpacity(0.9),
            color,
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        boxShadow: [
          BoxShadow(
            color: color.withOpacity(0.35),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Center(
        child: Icon(
          iconData,
          size: iconSize,
          color: Colors.white,
        ),
      ),
    );
  }
}
