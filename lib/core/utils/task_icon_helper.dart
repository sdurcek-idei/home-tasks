import 'package:flutter/material.dart';

class TaskIconItem {
  final String key;
  final String labelSk;
  final String labelEn;
  final IconData iconData;
  final Color color;

  const TaskIconItem({
    required this.key,
    required this.labelSk,
    required this.labelEn,
    required this.iconData,
    required this.color,
  });
}

class PredefinedChore {
  final String titleSk;
  final String titleEn;
  final String iconKey;
  final int defaultPoints;
  final String timeOfDay;
  final String priority;

  const PredefinedChore({
    required this.titleSk,
    required this.titleEn,
    required this.iconKey,
    this.defaultPoints = 10,
    this.timeOfDay = 'any',
    this.priority = 'medium',
  });
}

class TaskIconHelper {
  static const String defaultKey = 'default';

  static const List<TaskIconItem> availableIcons = [
    TaskIconItem(key: 'vacuum', labelSk: 'Vysávanie', labelEn: 'Vacuuming', iconData: Icons.cleaning_services_rounded, color: Colors.indigo),
    TaskIconItem(key: 'dishwasher', labelSk: 'Umývačka riadu', labelEn: 'Dishwasher', iconData: Icons.countertops_rounded, color: Colors.blue),
    TaskIconItem(key: 'bed', labelSk: 'Ustielanie postele', labelEn: 'Making Bed', iconData: Icons.bed_rounded, color: Colors.purple),
    TaskIconItem(key: 'book', labelSk: 'Čítanie knihy', labelEn: 'Reading Book', iconData: Icons.menu_book_rounded, color: Colors.orange),
    TaskIconItem(key: 'trash', labelSk: 'Vynášanie smetí', labelEn: 'Taking Trash Out', iconData: Icons.delete_outline_rounded, color: Colors.brown),
    TaskIconItem(key: 'pets', labelSk: 'Zvieratká', labelEn: 'Pets Care', iconData: Icons.pets_rounded, color: Colors.amber),
    TaskIconItem(key: 'cleaning', labelSk: 'Uratovanie', labelEn: 'Cleaning', iconData: Icons.sanitizer_rounded, color: Colors.teal),
    TaskIconItem(key: 'cooking', labelSk: 'Varenie / Kuchyňa', labelEn: 'Cooking', iconData: Icons.soup_kitchen_rounded, color: Colors.deepOrange),
    TaskIconItem(key: 'plants', labelSk: 'Polievanie kvetov', labelEn: 'Watering Plants', iconData: Icons.local_florist_rounded, color: Colors.green),
    TaskIconItem(key: 'sports', labelSk: 'Šport / Cvičenie', labelEn: 'Sports / Exercise', iconData: Icons.fitness_center_rounded, color: Colors.redAccent),
    TaskIconItem(key: 'study', labelSk: 'Učenie / Domáce úlohy', labelEn: 'Study / Homework', iconData: Icons.school_rounded, color: Colors.deepPurple),
    TaskIconItem(key: 'clothes', labelSk: 'Odkladanie oblečenia', labelEn: 'Putting Clothes Away', iconData: Icons.checkroom_rounded, color: Colors.pink),
    TaskIconItem(key: 'default', labelSk: 'Všeobecná úloha', labelEn: 'General Task', iconData: Icons.task_alt_rounded, color: Colors.blueGrey),
  ];

  static const List<PredefinedChore> predefinedChores = [
    PredefinedChore(titleSk: 'Vysávanie izby', titleEn: 'Vacuuming the room', iconKey: 'vacuum', defaultPoints: 15, timeOfDay: 'afternoon', priority: 'medium'),
    PredefinedChore(titleSk: 'Umytie / Naloženie riadu', titleEn: 'Loading the dishwasher', iconKey: 'dishwasher', defaultPoints: 10, timeOfDay: 'afternoon', priority: 'medium'),
    PredefinedChore(titleSk: 'Ustlanie postele', titleEn: 'Making the bed', iconKey: 'bed', defaultPoints: 5, timeOfDay: 'morning', priority: 'low'),
    PredefinedChore(titleSk: 'Vyniesť smeti', titleEn: 'Take out the trash', iconKey: 'trash', defaultPoints: 10, timeOfDay: 'afternoon', priority: 'medium'),
    PredefinedChore(titleSk: 'Čítanie knihy (20 min)', titleEn: 'Reading a book (20 min)', iconKey: 'book', defaultPoints: 15, timeOfDay: 'any', priority: 'high'),
    PredefinedChore(titleSk: 'Poliať kvety', titleEn: 'Water the plants', iconKey: 'plants', defaultPoints: 10, timeOfDay: 'morning', priority: 'low'),
    PredefinedChore(titleSk: 'Odložiť si oblečenie', titleEn: 'Put clothes away', iconKey: 'clothes', defaultPoints: 10, timeOfDay: 'afternoon', priority: 'medium'),
    PredefinedChore(titleSk: 'Popsiť / Nakŕmiť psa alebo mačku', titleEn: 'Feed the pet', iconKey: 'pets', defaultPoints: 10, timeOfDay: 'morning', priority: 'high'),
  ];

  static String inferIconKey(String? iconKey, [String? title]) {
    if (iconKey != null && iconKey.isNotEmpty && iconKey != 'default') {
      return iconKey;
    }
    if (title != null && title.isNotEmpty) {
      final t = title.toLowerCase();
      if (t.contains('postel') || t.contains('izb') || t.contains('bed')) return 'bed';
      if (t.contains('kvet') || t.contains('plant') || t.contains('polia') || t.contains('voda')) return 'plants';
      if (t.contains('vysav') || t.contains('vacuum')) return 'vacuum';
      if (t.contains('riad') || t.contains('dish') || t.contains('tanier') || t.contains('laundr')) return 'dishwasher';
      if (t.contains('kni') || t.contains('cit') || t.contains('read') || t.contains('book')) return 'book';
      if (t.contains('sme') || t.contains('trash') || t.contains('kos')) return 'trash';
      if (t.contains('pes') || t.contains('zvier') || t.contains('dog') || t.contains('cat') || t.contains('mack') || t.contains('zvierat')) return 'pets';
      if (t.contains('uprat') || t.contains('clean') || t.contains('hrac')) return 'cleaning';
      if (t.contains('var') || t.contains('kuch') || t.contains('cook') || t.contains('jedlo')) return 'cooking';
      if (t.contains('spor') || t.contains('cvic') || t.contains('fit') || t.contains('run')) return 'sports';
      if (t.contains('ucen') || t.contains('dikt') || t.contains('skol') || t.contains('test') || t.contains('stud')) return 'study';
      if (t.contains('oblec') || t.contains('saty') || t.contains('pran')) return 'clothes';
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
      case 'bed':
        return 'assets/images/3d_slider/icon_bed_3d.jpg';
      case 'dishwasher':
      case 'cooking':
        return 'assets/images/3d_slider/icon_dish_3d.jpg';
      case 'trash':
        return 'assets/images/3d_slider/icon_trash_3d.jpg';
      case 'vacuum':
      case 'cleaning':
        return 'assets/images/3d_slider/icon_vacuum_3d.jpg';
      case 'plants':
        return 'assets/images/3d_slider/icon_plants_3d.jpg';
      case 'book':
      case 'study':
        return 'assets/images/3d_slider/icon_reading_3d.jpg';
      default:
        return null;
    }
  }

  static Widget buildModernIconBadge(String? iconKey, {String? title, double size = 44, double iconSize = 22}) {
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
