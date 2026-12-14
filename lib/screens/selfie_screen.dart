import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../data.dart';
import '../theme.dart';

class SelfieScreen extends StatefulWidget {
  const SelfieScreen({super.key, required this.course});
  final Course course;

  @override
  State<SelfieScreen> createState() => _SelfieScreenState();
}

class _SelfieScreenState extends State<SelfieScreen> {
  String? _photo;

  Future<void> _takePhoto() async {
    try {
      final file = await ImagePicker().pickImage(
        source: ImageSource.camera,
        preferredCameraDevice: CameraDevice.front,
        imageQuality: 70,
      );
      if (file != null && mounted) setState(() => _photo = file.path);
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Kamera tidak bisa dibuka.')));
    }
  }

  void _submit() {
    history.value = [
      Attendance(widget.course.name, DateTime.now(), photoPath: _photo),
      ...history.value,
    ];
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('Absen berhasil!')));
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Absen Selfie')),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              Text(widget.course.name,
                  style: const TextStyle(
                      fontSize: 20, fontWeight: FontWeight.bold)),
              Text('${widget.course.time} · ${widget.course.room}'),
              const SizedBox(height: 20),
              Expanded(
                child: Container(
                  width: double.infinity,
                  clipBehavior: Clip.antiAlias,
                  decoration: BoxDecoration(
                    color: AppColors.mint,
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(color: AppColors.green, width: 3),
                  ),
                  child: _photo == null
                      ? const Icon(Icons.face, size: 140)
                      : Image.file(File(_photo!), fit: BoxFit.cover),
                ),
              ),
              const SizedBox(height: 16),
              OutlinedButton.icon(
                onPressed: _takePhoto,
                icon: const Icon(Icons.camera_alt),
                label: Text(_photo == null ? 'Ambil selfie' : 'Foto ulang'),
              ),
              const SizedBox(height: 12),
              FilledButton(
                onPressed: _photo == null ? null : _submit,
                child: const Text('Kirim Absen'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
