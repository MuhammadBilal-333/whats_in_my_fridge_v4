import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import '../core/theme.dart';
import '../services/app_services.dart';
import 'auth_screen.dart';
import 'history_screen.dart';
import 'settings_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  bool _uploading = false;

  String _themeLabel(ThemeMode mode) {
    switch (mode) {
      case ThemeMode.light:
        return 'Light';
      case ThemeMode.dark:
        return 'Dark';
      case ThemeMode.system:
        return 'System';
    }
  }

  ImageProvider? _resolveAvatar(String? photo) {
    if (photo == null || photo.isEmpty) return null;
    if (kIsWeb || photo.startsWith('http') || photo.startsWith('blob:')) {
      return NetworkImage(photo);
    }
    return FileImage(File(photo));
  }

  Future<void> _editProfileDialog(BuildContext context, AppServices app) async {
    final ctrl = TextEditingController(text: app.displayName);
    final saved = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Edit Profile'),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          textCapitalization: TextCapitalization.words,
          decoration: const InputDecoration(labelText: 'Display Name'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, ctrl.text),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    ctrl.dispose();
    if (saved != null && saved.trim().isNotEmpty) {
      await app.updateDisplayName(saved);
    }
  }

  void _showInfoDialog(BuildContext context, String title, String message) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          FilledButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppServices>();
    final avatar = _resolveAvatar(app.photoUrl);

    return Scaffold(
      appBar: AppBar(title: const Text('Profile & Settings')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(18, 10, 18, 28),
        children: [
          Center(
            child: Column(
              children: [
                Stack(
                  children: [
                    CircleAvatar(
                      radius: 46,
                      backgroundColor: AppColors.mintSoft,
                      backgroundImage: avatar,
                      child: avatar == null
                          ? const Icon(
                              Icons.person_rounded,
                              size: 46,
                              color: AppColors.primaryGreen,
                            )
                          : null,
                    ),
                    Positioned(
                      right: 0,
                      bottom: 0,
                      child: CircleAvatar(
                        radius: 16,
                        backgroundColor: AppColors.primaryGreen,
                        child: IconButton(
                          padding: EdgeInsets.zero,
                          iconSize: 16,
                          color: Colors.white,
                          icon: const Icon(Icons.camera_alt_rounded),
                          onPressed: _uploading
                              ? null
                              : () async {
                                  final image = await ImagePicker().pickImage(
                                    source: ImageSource.gallery,
                                    imageQuality: 85,
                                  );
                                  if (image == null || !context.mounted) return;
                                  setState(() => _uploading = true);
                                  final error =
                                      await app.uploadProfilePhoto(image.path);
                                  if (!mounted || !context.mounted) return;
                                  setState(() => _uploading = false);
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(
                                        error ?? 'Profile photo updated.',
                                      ),
                                    ),
                                  );
                                },
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  app.displayName,
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                ),
                const SizedBox(height: 2),
                Text(
                  app.email.isNotEmpty
                      ? app.email
                      : 'guest@whatsinmyfridge.app',
                  style: const TextStyle(
                    color: AppColors.textMuted,
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 12),
                FilledButton.tonal(
                  onPressed: () => _editProfileDialog(context, app),
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.mintSoft,
                    foregroundColor: AppColors.darkGreen,
                    padding: const EdgeInsets.symmetric(
                        horizontal: 20, vertical: 8),
                  ),
                  child: const Text('Edit Profile'),
                ),
                if (_uploading)
                  const Padding(
                    padding: EdgeInsets.only(top: 10),
                    child: CircularProgressIndicator(),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 22),

          Card(
            margin: EdgeInsets.zero,
            child: Column(
              children: [
                _SettingsRow(
                  icon: Icons.palette_outlined,
                  title: 'Theme',
                  trailingText: _themeLabel(app.themeMode),
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const SettingsScreen()),
                  ),
                ),
                const Divider(height: 1, indent: 52),
                _SettingsRow(
                  icon: Icons.language_rounded,
                  title: 'Language',
                  trailingText: 'English',
                  onTap: () => _showInfoDialog(
                    context,
                    'Language',
                    'English is currently active.',
                  ),
                ),
                const Divider(height: 1, indent: 52),
                ListTile(
                  leading: const Icon(Icons.notifications_none_rounded),
                  title: const Text(
                    'Notifications',
                    style:
                        TextStyle(fontWeight: FontWeight.w600, fontSize: 14.5),
                  ),
                  trailing: Switch(
                    value: app.notificationsEnabled,
                    activeTrackColor: AppColors.primaryGreen,
                    onChanged: (v) => app.setNotificationsEnabled(v),
                  ),
                ),
                const Divider(height: 1, indent: 52),
                _SettingsRow(
                  icon: Icons.history_rounded,
                  title: 'Recipe History',
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const HistoryScreen()),
                  ),
                ),
                const Divider(height: 1, indent: 52),
                _SettingsRow(
                  icon: Icons.info_outline_rounded,
                  title: 'About App',
                  onTap: () => _showInfoDialog(
                    context,
                    "About What's in My Fridge?",
                    "Version 1.0.0\n\nDiscover Pakistani, Indian, Asian, and International recipes tailored to the ingredients in your fridge, with step-by-step Cooking Mode and AI Chef guidance.",
                  ),
                ),
                const Divider(height: 1, indent: 52),
                _SettingsRow(
                  icon: Icons.help_outline_rounded,
                  title: 'Help & Support',
                  onTap: () => _showInfoDialog(
                    context,
                    'Help & Support',
                    'Add ingredients from the Home banner to see instant recipe matches. Tap any recipe to open Ingredients, Instructions, Cooking Mode, or Ask AI Chef.',
                  ),
                ),
                const Divider(height: 1, indent: 52),
                _SettingsRow(
                  icon: Icons.privacy_tip_outlined,
                  title: 'Privacy Policy',
                  onTap: () => _showInfoDialog(
                    context,
                    'Privacy Policy',
                    'Your fridge ingredients, favorites, and history are stored locally on your device in Guest Mode, or synced securely to your private Firebase account when signed in.',
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          SizedBox(
            height: 50,
            child: FilledButton(
              onPressed: () async {
                await app.signOut();
                if (!context.mounted) return;
                Navigator.of(context).pushAndRemoveUntil(
                  MaterialPageRoute(builder: (_) => const AuthScreen()),
                  (_) => false,
                );
              },
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.logoutBg,
                foregroundColor: AppColors.logoutText,
                elevation: 0,
              ),
              child: const Text(
                'Logout',
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SettingsRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? trailingText;
  final VoidCallback onTap;

  const _SettingsRow({
    required this.icon,
    required this.title,
    this.trailingText,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Icon(icon),
      title: Text(
        title,
        style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14.5),
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (trailingText != null)
            Text(
              trailingText!,
              style: const TextStyle(
                color: AppColors.textMuted,
                fontSize: 13,
              ),
            ),
          const SizedBox(width: 4),
          const Icon(Icons.chevron_right_rounded, color: AppColors.textMuted),
        ],
      ),
      onTap: onTap,
    );
  }
}
