import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:sitika_app/core/services/auth_service.dart';
import 'package:sitika_app/core/services/absensi_service.dart';
import 'package:sitika_app/core/services/rapat_service.dart';
import 'package:sitika_app/models/rapat_model.dart';
import 'package:sitika_app/models/user_model.dart';
import 'package:sitika_app/core/services/notification_service.dart';

class AdminCreateRapatPage extends StatefulWidget {
  final Rapat? rapatToEdit;
  final AppUser? user;

  const AdminCreateRapatPage({
    super.key,
    this.rapatToEdit,
    this.user,
  });

  @override
  State<AdminCreateRapatPage> createState() => _AdminCreateRapatPageState();
}

class _AdminCreateRapatPageState extends State<AdminCreateRapatPage> {
  final _formKey = GlobalKey<FormState>();
  final _judulController = TextEditingController();
  final _deskripsiController = TextEditingController();
  final _lokasiController = TextEditingController();
  final _linkController = TextEditingController();

  DateTime _tanggal = DateTime.now();
  TimeOfDay _waktu = TimeOfDay.now();
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    if (widget.rapatToEdit != null) {
      _initEditData();
    }
  }

  void _initEditData() {
    final r = widget.rapatToEdit!;
    _judulController.text = r.judul;
    _deskripsiController.text = r.deskripsi;
    _lokasiController.text = r.lokasi;
    _linkController.text = r.linkOnline ?? '';
    _tanggal = r.tanggal;
    _waktu = TimeOfDay(hour: r.tanggal.hour, minute: r.tanggal.minute);
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _tanggal,
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365 * 2)),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: ColorScheme.light(
              primary: Colors.blue[800]!,
              onPrimary: Colors.white,
              onSurface: Colors.grey[800]!,
            ),
            textButtonTheme: TextButtonThemeData(
              style: TextButton.styleFrom(
                foregroundColor: Colors.blue[800],
              ),
            ),
          ),
          child: child!,
        );
      },
    );
    if (picked != null && picked != _tanggal) {
      setState(() => _tanggal = picked);
    }
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _waktu,
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: ColorScheme.light(
              primary: Colors.blue[800]!,
              onPrimary: Colors.white,
              onSurface: Colors.grey[800]!,
            ),
            textButtonTheme: TextButtonThemeData(
              style: TextButton.styleFrom(
                foregroundColor: Colors.blue[800],
              ),
            ),
          ),
          child: child!,
        );
      },
    );
    if (picked != null && picked != _waktu) {
      setState(() => _waktu = picked);
    }
  }

  Future<void> _submitForm() async {
    if (!_formKey.currentState!.validate()) return;

    final user = widget.user ??
        Provider.of<AuthService>(context, listen: false).currentUser;
    if (user == null) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Anda harus login terlebih dahulu')),
        );
      }
      return;
    }

    setState(() => _isSaving = true);

    try {
      final rapat = await _prepareRapatData(user);
      await _saveRapat(rapat);
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) _showError(e.toString());
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  // ...existing code...

  Future<Rapat> _prepareRapatData(AppUser user) async {
    final tanggalWaktu = DateTime(
      _tanggal.year,
      _tanggal.month,
      _tanggal.day,
      _waktu.hour,
      _waktu.minute,
    );

    final absensiService = AbsensiService();

    // Jika ini edit, gunakan ID yang sudah ada. Jika baru, biarkan null dulu.
    final rapatId = widget.rapatToEdit?.id;

    final qrData = await absensiService.generateQRCodeData(
      rapatId ?? 'temp', // Gunakan 'temp' untuk rapat baru
    );

    return Rapat(
      id: rapatId, // null untuk rapat baru, ID asli untuk edit
      judul: _judulController.text.trim(),
      deskripsi: _deskripsiController.text.trim(),
      tanggal: tanggalWaktu,
      lokasi: _lokasiController.text.trim(),
      linkOnline: _linkController.text.trim().isNotEmpty
          ? _linkController.text.trim()
          : null,
      createdBy: user.name,
      createdAt: widget.rapatToEdit?.createdAt ?? DateTime.now(),
      qrCodeData: qrData,
      qrCodeActiveTime: tanggalWaktu.subtract(const Duration(minutes: 15)),
      masaAktifHingga: tanggalWaktu.add(const Duration(hours: 5)),
    );
  }

  Future<void> _saveRapat(Rapat rapat) async {
    final rapatService = Provider.of<RapatService>(context, listen: false);

    try {
      setState(() => _isSaving = true);

      if (widget.rapatToEdit == null) {
        // 🆕 Buat rapat baru
        print('📝 Creating new rapat...');

        // 🛡️ Pastikan createRapat return ID yang valid
        final createdRapatId = await rapatService.createRapat(rapat);

        // Validasi ID yang dikembalikan
        if (createdRapatId == null || createdRapatId.isEmpty) {
          throw Exception('Failed to create rapat: Invalid ID returned');
        }

        print('✅ Rapat created with ID: $createdRapatId');

        // 🎯 Jadwalkan pengingat dengan ID yang benar
        try {
          await NotificationService.scheduleRapatReminderClientSide(
            rapatId: createdRapatId, // Gunakan ID yang dikembalikan dari create
            judulRapat: rapat.judul,
            tanggalRapat: rapat.tanggal,
            lokasi: rapat.lokasi,
            linkOnline: rapat.linkOnline,
          );
          print('✅ Reminder scheduled successfully');
        } catch (reminderError) {
          print('❌ Error scheduling reminder: $reminderError');
          // Jangan throw error agar rapat tetap tersimpan
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(
                    '⚠️ Rapat berhasil dibuat, tapi pengingat gagal dijadwalkan: ${reminderError.toString()}'),
                backgroundColor: Colors.orange,
                duration: const Duration(seconds: 6),
              ),
            );
          }
          return;
        }

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                  '✅ Rapat berhasil dibuat dan pengingat telah dijadwalkan!'),
              backgroundColor: Colors.green,
              duration: Duration(seconds: 4),
            ),
          );
        }
      } else {
        // 🔄 Update rapat yang sudah ada
        await rapatService.updateRapat(rapat);

        // Validasi ID untuk update
        if (rapat.id == null || rapat.id!.isEmpty) {
          throw Exception('Cannot update rapat: Invalid ID');
        }

        // Batalkan pengingat lama dan buat yang baru
        await NotificationService.cancelRapatReminder(rapat.id!);
        await NotificationService.scheduleRapatReminderClientSide(
          rapatId: rapat.id!,
          judulRapat: rapat.judul,
          tanggalRapat: rapat.tanggal,
          lokasi: rapat.lokasi,
          linkOnline: rapat.linkOnline,
        );

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                  '✅ Rapat berhasil diupdate dan pengingat dijadwalkan ulang!'),
              backgroundColor: Colors.blue,
              duration: Duration(seconds: 4),
            ),
          );
        }
      }
    } catch (e) {
      print('❌ Error in _saveRapat: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('❌ Error: ${e.toString()}'),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 4),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Gagal: $message'),
        backgroundColor: Colors.red[600],
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
        ),
        duration: const Duration(seconds: 3),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF7FAFC),
      appBar: AppBar(
        title: Text(
          widget.rapatToEdit == null ? 'Buat Rapat Baru' : 'Edit Rapat',
          style: const TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w600,
            color: Colors.white,
          ),
        ),
        centerTitle: true,
        elevation: 0,
        backgroundColor: Colors.blue[800],
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: ListView(
            children: [
              _buildJudulField(),
              const SizedBox(height: 16),
              _buildDeskripsiField(),
              const SizedBox(height: 16),
              _buildLokasiField(),
              const SizedBox(height: 16),
              _buildLinkField(),
              const SizedBox(height: 16),
              _buildDatePicker(),
              const SizedBox(height: 8),
              _buildTimePicker(),
              const SizedBox(height: 32),
              _buildSubmitButton(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildJudulField() {
    return TextFormField(
      controller: _judulController,
      decoration: InputDecoration(
        labelText: 'Judul Rapat',
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        filled: true,
        fillColor: Colors.white,
      ),
      style: const TextStyle(fontFamily: 'Poppins'),
      validator: (value) =>
          value == null || value.isEmpty ? 'Judul wajib diisi' : null,
    );
  }

  Widget _buildDeskripsiField() {
    return TextFormField(
      controller: _deskripsiController,
      decoration: InputDecoration(
        labelText: 'Deskripsi',
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        filled: true,
        fillColor: Colors.white,
      ),
      style: const TextStyle(fontFamily: 'Poppins'),
      maxLines: 3,
      validator: (value) =>
          value == null || value.isEmpty ? 'Deskripsi wajib diisi' : null,
    );
  }

  Widget _buildLokasiField() {
    return TextFormField(
      controller: _lokasiController,
      decoration: InputDecoration(
        labelText: 'Lokasi',
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        filled: true,
        fillColor: Colors.white,
      ),
      style: const TextStyle(fontFamily: 'Poppins'),
      validator: (value) =>
          value == null || value.isEmpty ? 'Lokasi wajib diisi' : null,
    );
  }

  Widget _buildLinkField() {
    return TextFormField(
      controller: _linkController,
      decoration: InputDecoration(
        labelText: 'Link Online (opsional)',
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        filled: true,
        fillColor: Colors.white,
      ),
      style: const TextStyle(fontFamily: 'Poppins'),
    );
  }

  Widget _buildDatePicker() {
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: Colors.grey[300]!),
      ),
      child: ListTile(
        title: Text(
          'Tanggal: ${DateFormat('dd MMM yyyy').format(_tanggal)}',
          style: const TextStyle(fontFamily: 'Poppins'),
        ),
        trailing: Icon(Icons.calendar_today, color: Colors.blue[800]),
        onTap: _pickDate,
      ),
    );
  }

  Widget _buildTimePicker() {
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: Colors.grey[300]!),
      ),
      child: ListTile(
        title: Text(
          'Waktu: ${_waktu.format(context)}',
          style: const TextStyle(fontFamily: 'Poppins'),
        ),
        trailing: Icon(Icons.access_time, color: Colors.blue[800]),
        onTap: _pickTime,
      ),
    );
  }

  Widget _buildSubmitButton() {
    return ElevatedButton(
      onPressed: _isSaving ? null : _submitForm,
      style: ElevatedButton.styleFrom(
        backgroundColor: Colors.blue[800],
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        padding: const EdgeInsets.symmetric(vertical: 16),
      ),
      child: _isSaving
          ? const SizedBox(
              width: 24,
              height: 24,
              child: CircularProgressIndicator(
                color: Colors.white,
                strokeWidth: 3,
              ),
            )
          : Text(
              widget.rapatToEdit == null ? 'Buat Rapat' : 'Simpan Perubahan',
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: Colors.white,
                fontFamily: 'Poppins',
              ),
            ),
    );
  }

  @override
  void dispose() {
    _judulController.dispose();
    _deskripsiController.dispose();
    _lokasiController.dispose();
    _linkController.dispose();
    super.dispose();
  }
}
