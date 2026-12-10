import 'package:flutter/cupertino.dart';
import '../../core/app_theme.dart';
import '../../core/private_image.dart';

class InventoryItemThumbnail extends StatelessWidget {
  const InventoryItemThumbnail(this.url, {super.key});
  final String url;

  @override
  Widget build(BuildContext context) {
    final fallback = Icon(
      CupertinoIcons.cube_box,
      size: 21,
      color: AppTheme.textSecondary(context),
    );
    return Container(
      width: 46,
      height: 46,
      alignment: Alignment.center,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: AppTheme.surface2(context),
        borderRadius: BorderRadius.circular(12),
      ),
      child: url.isEmpty
          ? fallback
          : PrivateImage(
              url,
              width: 46,
              height: 46,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => fallback,
            ),
    );
  }
}
