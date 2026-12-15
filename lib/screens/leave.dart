import 'package:flutter/material.dart';
import '../app/app_state.dart';
import '../app/formatters.dart';
import '../domain/models/leave_request.dart';
import '../ui.dart';

final Map<String, WidgetBuilder> leaveScreens = {
  'IzinSakit': (_) => const LeaveScreen(),
  'AjukanIzin': (_) => const LeaveFormScreen(),
};

Color _leaveColor(LeaveReviewStatus status) => switch (status) {
      LeaveReviewStatus.pending => C.yellow,
      LeaveReviewStatus.approved => C.mint,
      LeaveReviewStatus.rejected => C.bad,
    };

class LetterItem extends StatelessWidget {
  const LetterItem(this.name, this.info, this.status, this.color,
      {super.key, this.onTap});
  final String name;
  final String info;
  final String status;
  final Color color;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => AppCard([
        InfoRow('doc', name,
            sub: info, trailing: Pill(status, color), onTap: onTap)
      ]);
}

class LeaveScreen extends StatefulWidget {
  const LeaveScreen({super.key});

  @override
  State<LeaveScreen> createState() => _LeaveScreenState();
}

class _LeaveScreenState extends State<LeaveScreen> {
  bool _loaded = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_loaded) {
      _loaded = true;
      final app = AppScope.of(context);
      if (app.auth.isAuthenticated &&
          app.studentLeave.leaves.isEmpty &&
          !app.studentLeave.isLoading) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) app.studentLeave.load();
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    return ListenableBuilder(
      listenable: app.studentLeave,
      builder: (context, _) {
        final leaves = app.studentLeave.leaves;
        return Screen(
            title: 'Izin / Sakit',
            nav: const BottomMenu.student('Izin'),
            children: [
              Btn('Ajukan surat', () => go(context, 'AjukanIzin'),
                  icon: 'doc'),
              const T('Pengajuanmu', size: 16, weight: bold),
              if (app.studentLeave.isLoading && leaves.isEmpty)
                const AppCard([
                  InfoRow('clock', 'Memuat pengajuan surat...')
                ])
              else if (leaves.isEmpty)
                const AppCard([
                  InfoRow('doc', 'Belum ada pengajuan surat',
                      sub: 'Ketuk tombol di atas untuk mengajukan izin atau sakit')
                ])
              else
                for (final lv in leaves)
                  LetterItem(
                    lv.courseName,
                    '${lv.leaveType.displayName} · ${AppFmt.shortDate(lv.createdAt)}'
                    '${lv.reviewNote != null && lv.reviewNote!.isNotEmpty ? " · ${lv.reviewNote}" : ""}',
                    lv.status.displayName,
                    _leaveColor(lv.status),
                  ),
            ]);
      },
    );
  }
}

class LeaveFormScreen extends StatefulWidget {
  const LeaveFormScreen({super.key});

  @override
  State<LeaveFormScreen> createState() => _LeaveFormScreenState();
}

class _LeaveFormScreenState extends State<LeaveFormScreen> {
  final _reason = TextEditingController();
  bool _loaded = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_loaded) {
      _loaded = true;
      final app = AppScope.of(context);
      if (app.auth.isAuthenticated &&
          app.studentLeave.availableClasses.isEmpty &&
          !app.studentLeave.isLoading) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) app.studentLeave.load();
        });
      }
    }
  }

  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final app = AppScope.of(context);
    final ok = await app.studentLeave.submit(_reason.text);
    if (!mounted) return;
    if (ok) {
      toast(context, app.studentLeave.successMessage ?? 'Pengajuan terkirim.');
      go(context, 'IzinSakit');
    } else {
      toast(context, app.studentLeave.errorMessage ?? 'Gagal mengirim surat.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    return ListenableBuilder(
      listenable: app.studentLeave,
      builder: (context, _) {
        final vm = app.studentLeave;
        final classes = vm.availableClasses;
        final classOptions = classes
            .map((c) => '${c.courseName} · ${c.scheduleTimeLabel}')
            .toList();
        String? selectedClassLabel;
        for (final c in classes) {
          if (c.session?.id == vm.selectedSessionId) {
            selectedClassLabel = '${c.courseName} · ${c.scheduleTimeLabel}';
            break;
          }
        }
        final attachment = vm.attachment;

        return Screen(title: 'Ajukan surat', back: 'IzinSakit', children: [
          if (classOptions.isNotEmpty)
            Select(
              'Sesi kuliah',
              classOptions,
              value: selectedClassLabel,
              onChanged: (label) {
                for (final c in classes) {
                  if ('${c.courseName} · ${c.scheduleTimeLabel}' == label) {
                    vm.setSelectedSessionId(c.session?.id);
                    break;
                  }
                }
              },
            )
          else
            const AppCard([
              InfoRow('cal', 'Belum ada sesi kuliah tersedia',
                  sub: 'Menunggu dosen membuka sesi kuliah')
            ]),
          Select(
            'Jenis',
            const ['Sakit', 'Izin'],
            value: vm.leaveType.displayName,
            onChanged: (v) => vm.setLeaveType(
              v == 'Izin' ? LeaveType.izin : LeaveType.sakit,
            ),
          ),
          Field('Alasan', 'Tulis alasanmu (min. 5 karakter)',
              controller: _reason, lines: 3),
          AppCard(color: C.mint, border: C.mint, [
            InfoRow('doc', 'Lampirkan file',
                sub: attachment != null
                    ? '${attachment.fileName} (${AppFmt.fileSize(attachment.bytes.length)})'
                    : 'PDF, JPG, atau PNG · maks. 5 MB',
                trailing: attachment != null ? checkMark : null,
                onTap: () => vm.pickDocumentFile()),
            InfoRow('cam', 'Foto surat',
                sub: 'Ambil dengan kamera',
                onTap: () => vm.pickPhotoFromCamera()),
            if (app.auth.isMockMode)
              InfoRow('doc', 'Gunakan contoh surat (uji coba)',
                  sub: 'Pasang surat_keterangan_dokter.pdf otomatis',
                  onTap: () {
                    vm.attachSamplePdfForDemo();
                    toast(context, 'Contoh surat terpasang.');
                  }),
          ]),
          gapFill,
          Btn(
            vm.isSubmitting ? 'Mengirim...' : 'Kirim pengajuan',
            vm.isSubmitting ? null : _submit,
          ),
        ]);
      },
    );
  }
}
