import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../../../../core/utils/avatar_helper.dart';
import '../../../../core/utils/custom_avatar_helper.dart';

class AvatarWidget extends StatelessWidget {
  final String? avatarUrl;
  final double radius;
  final BoxBorder? border;

  const AvatarWidget({
    super.key,
    required this.avatarUrl,
    this.radius = 20.0,
    this.border,
  });

  @override
  Widget build(BuildContext context) {
    final double diameter = radius * 2;
    final bool isSvg = avatarUrl != null &&
        (avatarUrl!.contains('/svg') || CustomAvatarHelper.isCustomAvatar(avatarUrl));

    Widget avatarWidget;
    if (isSvg) {
      final url = CustomAvatarHelper.isCustomAvatar(avatarUrl)
          ? CustomAvatarHelper.getDicebearSvgUrl(avatarUrl)
          : avatarUrl!;
      avatarWidget = SvgPicture.network(
        url,
        width: diameter,
        height: diameter,
        fit: BoxFit.cover,
        placeholderBuilder: (context) => _buildFallback(diameter),
      );
    } else {
      final imageProvider = getAvatarImageProvider(avatarUrl);
      avatarWidget = imageProvider != null
          ? Image(
              image: imageProvider,
              width: diameter,
              height: diameter,
              fit: BoxFit.cover,
              errorBuilder: (context, error, stackTrace) {
                return _buildFallback(diameter);
              },
            )
          : _buildFallback(diameter);
    }

    Widget content = ClipOval(
      child: avatarWidget,
    );

    if (border != null) {
      content = Container(
        width: diameter,
        height: diameter,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: border,
        ),
        child: content,
      );
    } else {
      content = SizedBox(
        width: diameter,
        height: diameter,
        child: content,
      );
    }

    return content;
  }

  Widget _buildFallback(double size) {
    return Container(
      width: size,
      height: size,
      color: Colors.grey[300],
      child: Icon(
        Icons.person,
        size: size * 0.6,
        color: Colors.grey[600],
      ),
    );
  }
}
