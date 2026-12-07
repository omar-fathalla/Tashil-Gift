import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/design/widgets/sheets.dart';

/// Camera or gallery for a receipt photo: the kit's C-28 modal bottom sheet
/// (TAG-105). [context] must be inside an `M3Scope` so the sheet takes the
/// kit theme. Returns null when the sheet is dismissed.
Future<ImageSource?> showReceiptSourceSheet(
  BuildContext context, {
  required String title,
  required String cameraLabel,
  required String galleryLabel,
}) => showActionSheet<ImageSource>(
  context: context,
  title: title,
  groups: [
    [
      SheetAction(
        label: cameraLabel,
        value: ImageSource.camera,
        icon: Icons.camera_alt_rounded,
      ),
      SheetAction(
        label: galleryLabel,
        value: ImageSource.gallery,
        icon: Icons.photo_library_rounded,
      ),
    ],
  ],
);
