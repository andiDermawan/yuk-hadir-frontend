import 'package:flutter/material.dart';

/// Perpindahan halaman memakai nama yang sama dengan artboard di desain.
final routeStack = <String>[];

class StackObserver extends NavigatorObserver {
  @override
  void didPush(Route route, Route? previousRoute) =>
      routeStack.add(route.settings.name ?? '');

  @override
  void didPop(Route route, Route? previousRoute) => routeStack.removeLast();

  @override
  void didRemove(Route route, Route? previousRoute) =>
      routeStack.remove(route.settings.name ?? '');

  @override
  void didReplace({Route? newRoute, Route? oldRoute}) {
    final i = routeStack.lastIndexOf(oldRoute?.settings.name ?? '');
    if (i >= 0) routeStack[i] = newRoute?.settings.name ?? '';
  }
}

// Halaman utama: membersihkan tumpukan halaman sebelumnya.
const _roots = {
  'Login', 'Beranda', 'Jadwal', 'IzinSakit', 'Riwayat', 'Profil', //
  'DosenKelas', 'ReviewSurat',
};

// Halaman sementara: diganti, tidak bisa kembali ke sini.
const _temporary = {'Main', 'VerifikasiWajah', 'GagalWajah', 'Berhasil'};

void go(BuildContext context, String name) {
  final nav = Navigator.of(context);
  final route = '/$name';
  if (_roots.contains(name)) {
    nav.pushNamedAndRemoveUntil(route, (_) => false);
  } else if (routeStack.contains(route)) {
    nav.popUntil((r) => r.settings.name == route);
  } else if (routeStack.isNotEmpty &&
      _temporary.contains(routeStack.last.substring(1))) {
    nav.pushReplacementNamed(route);
  } else {
    nav.pushNamed(route);
  }
}

void toast(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(message),
        margin: const EdgeInsets.fromLTRB(16, 0, 16, 12),
        duration: const Duration(seconds: 3),
      ),
    );
}
