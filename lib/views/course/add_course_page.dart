import 'package:flutter/material.dart';
import 'package:manajemen_kuliah/models/course_model.dart';
import 'package:manajemen_kuliah/controllers/course_controller.dart';

class AddCoursePage extends StatefulWidget {
  final CourseModel? course;
  final bool isCopy; // <--- Fitur Copy untuk Praktikum

  // Default isCopy adalah false
  const AddCoursePage({super.key, this.course, this.isCopy = false});

  @override
  State<AddCoursePage> createState() => _AddCoursePageState();
}

class _AddCoursePageState extends State<AddCoursePage> {
  // MVC: Panggil Controller di sini
  final CourseController _courseController = CourseController();

  final _formKey = GlobalKey<FormState>();
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _lecturerController = TextEditingController();
  final TextEditingController _roomController = TextEditingController();
  final TextEditingController _sksController = TextEditingController();

  Color _selectedColor = Colors.blue;
  bool _isLoading = false;
  bool _isEditMode = false;

  final List<Color> _colors = [
    Colors.blue, Colors.red, Colors.green, Colors.orange,
    Colors.purple, Colors.teal, Colors.pink, Colors.indigo
  ];

  @override
  void initState() {
    super.initState();

    // Jika ada data course yang dikirim (Edit atau Copy)
    if (widget.course != null) {
      // Jika mode Copy (Praktikum), kita TIDAK set _isEditMode jadi true
      // Karena kita mau simpan sebagai data BARU, bukan update yang lama.
      _isEditMode = !widget.isCopy;

      if (widget.isCopy) {
        // LOGIKA KHUSUS PRAKTIKUM
        _nameController.text = "${widget.course!.courseName} (Praktikum)";
        _lecturerController.text = widget.course!.lecturer; // Dosen biasanya sama/asisten
        _roomController.text = ""; // Kosongkan ruangan (biasanya beda, misal Lab)
        _sksController.text = "1"; // Default SKS Praktikum biasanya 1
      } else {
        // LOGIKA EDIT BIASA
        _nameController.text = widget.course!.courseName;
        _lecturerController.text = widget.course!.lecturer;
        _roomController.text = widget.course!.room;
        _sksController.text = widget.course!.sks.toString();
      }

      // Load warna dari database
      try {
        _selectedColor = Color(int.parse(widget.course!.colorCode));
      } catch (e) {
        _selectedColor = Colors.blue; // Fallback jika warna error
      }
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _lecturerController.dispose();
    _roomController.dispose();
    _sksController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    String title = "Tambah Mata Kuliah";
    if (_isEditMode) title = "Edit Mata Kuliah";
    if (widget.isCopy) title = "Tambah Praktikum";

    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            children: [
              _buildTextField("Nama Mata Kuliah", _nameController, Icons.book),
              const SizedBox(height: 15),
              _buildTextField("Nama Dosen / Asisten", _lecturerController, Icons.person),
              const SizedBox(height: 15),
              Row(
                children: [
                  Expanded(child: _buildTextField("Ruangan (Lab)", _roomController, Icons.room)),
                  const SizedBox(width: 15),
                  Expanded(child: _buildTextField("SKS", _sksController, Icons.numbers, isNumber: true)),
                ],
              ),
              const SizedBox(height: 20),

              // Color Picker Label
              const Align(
                alignment: Alignment.centerLeft,
                child: Text("Pilih Warna Kartu:", style: TextStyle(fontWeight: FontWeight.bold)),
              ),
              const SizedBox(height: 10),

              // Color Picker Grid
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: _colors.map((color) {
                  return GestureDetector(
                    onTap: () => setState(() => _selectedColor = color),
                    child: Container(
                      width: 40, height: 40,
                      decoration: BoxDecoration(
                          color: color, shape: BoxShape.circle,
                          border: _selectedColor == color ? Border.all(color: Colors.black, width: 3) : null,
                          boxShadow: [
                            BoxShadow(color: Colors.black.withOpacity(0.1), blurRadius: 4, offset: const Offset(0, 2))
                          ]
                      ),
                      child: _selectedColor == color ? const Icon(Icons.check, color: Colors.white) : null,
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 40),

              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  onPressed: _isLoading ? null : _saveCourse,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Theme.of(context).primaryColor,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  child: _isLoading
                      ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                      : Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                ),
              )
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTextField(String label, TextEditingController ctrl, IconData icon, {bool isNumber = false}) {
    return TextFormField(
      controller: ctrl,
      keyboardType: isNumber ? TextInputType.number : TextInputType.text,
      decoration: InputDecoration(
        labelText: label, prefixIcon: Icon(icon),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
        filled: true,
        fillColor: Theme.of(context).cardColor,
      ),
      validator: (val) => val!.isEmpty ? "$label wajib diisi" : null,
    );
  }

  Future<void> _saveCourse() async {
    if (_formKey.currentState!.validate()) {
      setState(() => _isLoading = true);

      // Konversi Color ke String Hex
      String colorString = '0x${_selectedColor.value.toRadixString(16).padLeft(8, '0')}';

      CourseModel course = CourseModel(
        // Jika Edit Mode: Pakai ID lama.
        // Jika Copy/Baru: ID Kosong (biar digenerate baru oleh Firebase di Controller)
        id: _isEditMode ? widget.course!.id : '',
        courseName: _nameController.text,
        lecturer: _lecturerController.text,
        room: _roomController.text,
        sks: int.tryParse(_sksController.text) ?? 1,
        colorCode: colorString,
      );

      try {
        if (_isEditMode) {
          await _courseController.updateCourse(course);
        } else {
          await _courseController.addCourse(course);
        }

        if (mounted) {
          setState(() => _isLoading = false);
          Navigator.pop(context); // Kembali ke halaman sebelumnya
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(widget.isCopy ? "Praktikum berhasil ditambahkan!" : "Mata kuliah disimpan!"),
              backgroundColor: Colors.green,
            ),
          );
        }
      } catch (e) {
        if (mounted) {
          setState(() => _isLoading = false);
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text("Error: ${e.toString()}"), backgroundColor: Colors.red),
          );
        }
      }
    }
  }
}