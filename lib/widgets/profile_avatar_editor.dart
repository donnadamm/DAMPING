import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../services/session_service.dart';
import 'user_avatar.dart';

class ProfileAvatarEditor extends StatefulWidget {
  final double size;
  final VoidCallback? onChanged;

  const ProfileAvatarEditor({
    super.key,
    this.size = 96,
    this.onChanged,
  });

  @override
  State<ProfileAvatarEditor> createState() => _ProfileAvatarEditorState();
}

class _ProfileAvatarEditorState extends State<ProfileAvatarEditor> {
  bool _isUpdating = false;

  Future<void> _openPickerSheet() async {
    if (_isUpdating) return;
    final user = SessionService.instance.currentUser;
    if (user == null) return;

    final source = await showModalBottomSheet<String>(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo_library_rounded),
              title: const Text('Pilih dari Galeri'),
              onTap: () => Navigator.pop(ctx, 'gallery'),
            ),
            ListTile(
              leading: const Icon(Icons.photo_camera_rounded),
              title: const Text('Ambil Foto Kamera'),
              onTap: () => Navigator.pop(ctx, 'camera'),
            ),
            if (user.avatarPath != null && user.avatarPath!.isNotEmpty)
              ListTile(
                leading: const Icon(
                  Icons.delete_outline_rounded,
                  color: Colors.redAccent,
                ),
                title: const Text(
                  'Hapus Foto Profil',
                  style: TextStyle(color: Colors.redAccent),
                ),
                onTap: () => Navigator.pop(ctx, 'remove'),
              ),
          ],
        ),
      ),
    );

    if (source == null || !mounted) return;
    setState(() => _isUpdating = true);

    try {
      if (source == 'remove') {
        await SessionService.instance.removeAvatar();
      } else {
        final imageSource =
            source == 'camera' ? ImageSource.camera : ImageSource.gallery;
        final result = await SessionService.instance.pickAndSaveAvatar(
          source: imageSource,
        );
        if (!mounted) return;
        if (!result.success && result.errorMessage != null) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(result.errorMessage!)),
          );
        }
      }
      widget.onChanged?.call();
    } finally {
      if (mounted) setState(() => _isUpdating = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<UserSession?>(
      valueListenable: SessionService.instance.sessionNotifier,
      builder: (context, session, _) {
        final user = session ?? SessionService.instance.currentUser;
        final name = user?.name ?? 'Pengguna';
        final avatarPath = user?.avatarPath;

        return Stack(
          alignment: Alignment.bottomRight,
          children: [
            UserAvatar(
              name: name,
              avatarPath: avatarPath,
              size: widget.size,
              borderColor: Colors.white,
            ),
            Material(
              color: const Color(0xFF246BCE),
              shape: const CircleBorder(),
              elevation: 2,
              child: InkWell(
                customBorder: const CircleBorder(),
                onTap: _isUpdating ? null : _openPickerSheet,
                child: SizedBox(
                  width: 34,
                  height: 34,
                  child: _isUpdating
                      ? const Padding(
                          padding: EdgeInsets.all(8),
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(
                          Icons.camera_alt_rounded,
                          size: 17,
                          color: Colors.white,
                        ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}