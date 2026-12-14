import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool _reminderEnabled = true;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Pengaturan')),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            children: [
              InfoCard(
                padding: EdgeInsets.zero,
                child: Column(
                  children: [
                    SwitchListTile(
                      activeThumbColor: AppColors.oliveGreen,
                      title: const Text('Pengingat kelas',
                          style: TextStyle(fontWeight: FontWeight.w700)),
                      subtitle: const Text('15 menit sebelum mulai'),
                      value: _reminderEnabled,
                      onChanged: (v) => setState(() => _reminderEnabled = v),
                    ),
                    const Divider(height: 1),
                    _menuTile('Daftar ulang wajah',
                        subtitle: 'Perlu persetujuan akademik', onTap: () {}),
                    const Divider(height: 1),
                    _menuTile('Ubah kata sandi', onTap: () {}),
                    const Divider(height: 1),
                    _menuTile('Izin kamera dan lokasi', onTap: () {}),
                    const Divider(height: 1),
                    _menuTile('Privasi data wajah', onTap: () {}),
                    const Divider(height: 1),
                    _menuTile('Bantuan', onTap: () {}),
                  ],
                ),
              ),
              const Spacer(),
              OutlinedButton(
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.errorRed,
                  side: const BorderSide(color: AppColors.errorRed),
                ),
                onPressed: () => Navigator.pushNamedAndRemoveUntil(
                  context,
                  '/login',
                  (route) => false,
                ),
                child: const Text('Keluar'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _menuTile(String title,
      {String? subtitle, required VoidCallback onTap}) {
    return ListTile(
      title: Text(title,
          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
      subtitle: subtitle != null ? Text(subtitle) : null,
      trailing: const Icon(Icons.chevron_right_rounded),
      onTap: onTap,
    );
  }
}
