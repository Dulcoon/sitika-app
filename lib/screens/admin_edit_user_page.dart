import 'package:flutter/material.dart';
import 'package:sitika_app/core/services/user_service.dart';
import 'package:sitika_app/models/user_model.dart';

class AdminEditUserPage extends StatefulWidget {
  final AppUser user;
  const AdminEditUserPage({super.key, required this.user});

  @override
  State<AdminEditUserPage> createState() => _AdminEditUserPageState();
}

class _AdminEditUserPageState extends State<AdminEditUserPage> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _nameController;
  late TextEditingController _emailController;
  late TextEditingController _divisiController;
  late TextEditingController _angkatanController;
  late TextEditingController _npmController;
  late String _selectedRole;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.user.name);
    _emailController = TextEditingController(text: widget.user.email);
    _divisiController = TextEditingController(text: widget.user.divisi);
    _angkatanController = TextEditingController(text: widget.user.angkatan);
    _npmController = TextEditingController(text: widget.user.npm); // <- NPM
    _selectedRole = widget.user.role;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Edit Pengguna'),
        actions: [
          IconButton(
            icon: const Icon(Icons.save),
            onPressed: _saveChanges,
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              children: [
                _buildTextField(
                  controller: _nameController,
                  label: 'Nama',
                  icon: Icons.person,
                  validator: (v) => v!.isEmpty ? 'Wajib diisi' : null,
                ),
                const SizedBox(height: 16),
                _buildTextField(
                  controller: _emailController,
                  label: 'Email',
                  icon: Icons.email,
                  validator: (v) {
                    if (v!.isEmpty) return 'Wajib diisi';
                    if (!v.contains('@')) return 'Email tidak valid';
                    return null;
                  },
                ),
                const SizedBox(height: 16),
                _buildTextField(
                  controller: _npmController, // <- NPM
                  label: 'NPM',
                  icon: Icons.badge,
                  validator: (v) => v!.isEmpty ? 'NPM wajib diisi' : null,
                ),
                const SizedBox(height: 16),
                _buildTextField(
                  controller: _divisiController,
                  label: 'Divisi',
                  icon: Icons.work,
                ),
                const SizedBox(height: 16),
                _buildTextField(
                  controller: _angkatanController,
                  label: 'Angkatan',
                  icon: Icons.numbers,
                ),
                const SizedBox(height: 16),
                _buildRoleDropdown(),
                const SizedBox(height: 20),
                ElevatedButton(
                  onPressed: _saveChanges,
                  child: const Text('Simpan Perubahan'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: controller,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon),
        border: const OutlineInputBorder(),
      ),
      validator: validator,
    );
  }

  Widget _buildRoleDropdown() {
    return DropdownButtonFormField<String>(
      value: _selectedRole,
      decoration: const InputDecoration(
        labelText: 'Role',
        border: OutlineInputBorder(),
        prefixIcon: Icon(Icons.security),
      ),
      items: const [
        DropdownMenuItem(value: 'user', child: Text('User (Member Biasa)')),
        DropdownMenuItem(
            value: 'admin', child: Text('Admin (Manajemen Sistem)')),
      ],
      onChanged: (value) {
        if (value != null) {
          setState(() => _selectedRole = value);
        }
      },
    );
  }

  Future<void> _saveChanges() async {
    if (_formKey.currentState!.validate()) {
      final updatedUser = widget.user.copyWith(
        name: _nameController.text,
        email: _emailController.text,
        divisi: _divisiController.text,
        angkatan: _angkatanController.text,
        npm: _npmController.text, // <- NPM
        role: _selectedRole,
      );

      await UserService.updateUser(updatedUser);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Perubahan berhasil disimpan')),
        );
        Navigator.pop(context);
      }
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _divisiController.dispose();
    _angkatanController.dispose();
    _npmController.dispose(); // <- NPM
    super.dispose();
  }
}
