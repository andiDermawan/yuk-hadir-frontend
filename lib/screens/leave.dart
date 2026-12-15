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
      LeaveReviewStatus.pending => C.amberSoft,
      LeaveReviewStatus.approved => C.mint,
      LeaveReviewStatus.rejected => C.badSoft,
    };

Color _leaveDotColor(LeaveReviewStatus status) => switch (status) {
      LeaveReviewStatus.pending => C.amber,
      LeaveReviewStatus.approved => C.darkGreen,
      LeaveReviewStatus.rejected => C.red,
    };

class LetterItem extends StatelessWidget {
  const LetterItem(
    this.name,
    this.info,
    this.status,
    this.color, {
    super.key,
    this.dotColor,
    this.note,
    this.onTap,
  });

  final String name;
  final String info;
  final String status;
  final Color color;
  final Color? dotColor;
  final String? note;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => AppCard(
        padding: 12,
        gap: 8,
        onTap: onTap,
        [
          InfoRow(
            'doc',
            name,
            sub: info,
            iconColor: dotColor ?? C.inkSoft,
            badgeBg: color,
            trailing: Pill(status, color, null, C.ink, dotColor),
          ),
          if (note != null && note!.isNotEmpty)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: C.paper,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: C.borderSoft),
              ),
              child: T('Catatan dosen: $note', size: 12, color: C.muted),
            ),
        ],
      );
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
          onRefresh: () => app.studentLeave.load(),
          children: [
            Btn(
              'Ajukan surat',
              () => go(context, 'AjukanIzin'),
              icon: 'doc',
            ),
            SectionHeader(
              'Pengajuanmu',
              trailing: leaves.isNotEmpty
                  ? Pill('${leaves.length} surat', C.mintSoft, null, C.darkGreen)
                  : null,
            ),
            if (app.studentLeave.isLoading && leaves.isEmpty)
              const AppCard([
                InfoRow(
                  'clock',
                  'Memuat pengajuan surat...',
                  iconColor: C.muted,
                  badgeBg: C.mintSoft,
                ),
              ])
            else if (leaves.isEmpty)
              const AppCard([
                InfoRow(
                  'doc',
                  'Belum ada pengajuan surat',
                  sub: 'Ketuk tombol di atas untuk mengajukan izin atau sakit',
                  iconColor: C.muted,
                  badgeBg: C.paper,
                ),
              ])
            else
              for (final lv in leaves)
                LetterItem(
                  lv.courseName,
                  '${lv.leaveType.displayName} · ${AppFmt.shortDate(lv.createdAt)}',
                  lv.status.displayName,
                  _leaveColor(lv.status),
                  dotColor: _leaveDotColor(lv.status),
                  note: lv.reviewNote,
                ),
          ],
        );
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
            const NoticeBanner(
              'Belum ada sesi kuliah tersedia. Menunggu dosen membuka sesi kuliah.',
              icon: 'cal',
            ),
          Labeled(
            'Jenis pengajuan',
            Row(
              children: spaced([
                for (final type in const [LeaveType.sakit, LeaveType.izin])
                  Expanded(
                    child: Material(
                      color: vm.leaveType == type ? C.amber : C.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                        side: BorderSide(
                          color: vm.leaveType == type ? C.amber : C.line,
                          width: 1.5,
                        ),
                      ),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(12),
                        onTap: () => vm.setLeaveType(type),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          child: Center(
                            child: T(
                              type.displayName,
                              size: 14,
                              weight: vm.leaveType == type ? bold : semi,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
              ], 10),
            ),
          ),
          Field(
            'Alasan',
            'Tulis alasanmu (min. 5 karakter)',
            controller: _reason,
            lines: 3,
          ),
          AppCard(
            color: C.mintSoft,
            border: C.mint,
            divided: true,
            gap: 8,
            [
              InfoRow(
                'doc',
                'Lampirkan file',
                sub: attachment != null
                    ? '${attachment.fileName} (${AppFmt.fileSize(attachment.bytes.length)})'
                    : 'PDF, JPG, atau PNG · maks. 5 MB',
                iconColor: C.darkGreen,
                badgeBg: C.white,
                trailing: attachment != null
                    ? checkMark
                    : const Pill('Pilih', C.white),
                onTap: () => vm.pickDocumentFile(),
              ),
              InfoRow(
                'cam',
                'Foto surat',
                sub: 'Ambil langsung dengan kamera',
                iconColor: C.darkGreen,
                badgeBg: C.white,
                trailing: chevron,
                onTap: () => vm.pickPhotoFromCamera(),
              ),
              if (app.auth.isMockMode)
                InfoRow(
                  'doc',
                  'Gunakan contoh surat (uji coba)',
                  sub: 'Pasang surat_keterangan_dokter.pdf otomatis',
                  iconColor: C.ink,
                  badgeBg: C.amberSoft,
                  trailing: const Pill('Demo', C.yellow),
                  onTap: () {
                    vm.attachSamplePdfForDemo();
                    toast(context, 'Contoh surat terpasang.');
                  },
                ),
            ],
          ),
          gapFill,
          Btn(
            vm.isSubmitting ? 'Mengirim...' : 'Kirim pengajuan',
            vm.isSubmitting ? null : _submit,
            isLoading: vm.isSubmitting,
            icon: 'check',
          ),
        ]);
      },
    );
  }
}
