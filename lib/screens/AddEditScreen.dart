import 'package:flutter/material.dart';
import 'dart:io';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';

class AddEditBookScreen extends StatefulWidget {
  final Map<String, dynamic>? book;
  final String? authToken; // Add token parameter

  const AddEditBookScreen({Key? key, this.book, this.authToken})
    : super(key: key);

  @override
  State<AddEditBookScreen> createState() => _AddEditBookScreenState();
}

class _AddEditBookScreenState extends State<AddEditBookScreen> {
  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _authorController = TextEditingController();
  final TextEditingController _categoryController = TextEditingController();
  final TextEditingController _keywordsController = TextEditingController();
  final TextEditingController _priceController = TextEditingController();
  final TextEditingController _quantityController = TextEditingController();

  final ImagePicker _picker = ImagePicker();

  File? _selectedImageFile;
  String? _existingImageUrl;

  bool _isSaving = false;

  @override
  void initState() {
    super.initState();

    if (widget.book != null) {
      _titleController.text = widget.book!['title'] ?? '';
      _authorController.text = widget.book!['author'] ?? '';
      _categoryController.text = widget.book!['category'] ?? '';
      _keywordsController.text = widget.book!['keywords'] ?? '';

      _priceController.text =
          widget.book!['price']?.toString().replaceAll(
            RegExp(r'[^0-9.]'),
            '',
          ) ??
          '';

      _quantityController.text = widget.book!['quantity']?.toString() ?? '1';

      _existingImageUrl = widget.book!['image'];
    } else {
      _quantityController.text = "1";
    }
  }

  // Helper method to get headers with token
  Map<String, String> _getHeaders() {
    return {
      "Accept": "application/json",
      if (widget.authToken != null)
        "Authorization": "Bearer ${widget.authToken}",
    };
  }

  Future<void> _pickImage() async {
    final XFile? pickedImage = await _picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 85,
    );

    if (pickedImage != null) {
      setState(() {
        _selectedImageFile = File(pickedImage.path);
      });
    }
  }

  Future<void> _saveBookToServer() async {
    if (_titleController.text.trim().isEmpty ||
        _authorController.text.trim().isEmpty ||
        _categoryController.text.trim().isEmpty ||
        _priceController.text.trim().isEmpty ||
        _quantityController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('الرجاء ملء كافة الحقول الأساسية'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    setState(() {
      _isSaving = true;
    });

    final bool isEditing = widget.book != null;

    final Uri url = isEditing
        ? Uri.parse(
            "http://127.0.0.1:8000/api/books/${widget.book!['book_id']}",
          )
        : Uri.parse("http://127.0.0.1:8000/api/books");

    try {
      final request = http.MultipartRequest("POST", url);

      if (isEditing) {
        request.fields["_method"] = "PUT";
      }

      // Add headers with token
      request.headers.addAll(_getHeaders());

      request.fields["title"] = _titleController.text.trim();
      request.fields["author"] = _authorController.text.trim();
      request.fields["category"] = _categoryController.text.trim();
      request.fields["keywords"] = _keywordsController.text.trim();
      request.fields["price"] = _priceController.text.trim();
      request.fields["quantity"] = _quantityController.text.trim();

      if (_selectedImageFile != null) {
        request.files.add(
          await http.MultipartFile.fromPath("image", _selectedImageFile!.path),
        );
      }
      final streamedResponse = await request.send();

      final response = await http.Response.fromStream(streamedResponse);

      print("Status Code: ${response.statusCode}");
      print("Response: ${response.body}");

      if (response.statusCode == 200 || response.statusCode == 201) {
        final data = json.decode(response.body);

        if (data["success"] == true) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                isEditing ? 'تم تعديل الكتاب بنجاح!' : 'تم إضافة الكتاب بنجاح!',
              ),
              backgroundColor: Colors.green,
            ),
          );

          Navigator.pop(context, data["data"]);
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(data["message"] ?? 'حدث خطأ غير معروف'),
              backgroundColor: Colors.red,
            ),
          );
        }
      } else if (response.statusCode == 401) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('⚠️ جلسة منتهية. يرجى تسجيل الدخول مرة أخرى'),
            backgroundColor: Colors.orange,
          ),
        );
        // Optionally navigate back to login
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'فشل الحفظ في قاعدة البيانات: ${response.statusCode}',
            ),
            backgroundColor: Colors.red,
          ),
        );
      }
    } catch (e) {
      print(e);

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('تعذر الاتصال بخادم الـ Localhost الخاص بك'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      setState(() {
        _isSaving = false;
      });
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _authorController.dispose();
    _categoryController.dispose();
    _keywordsController.dispose();
    _priceController.dispose();
    _quantityController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bool isEditing = widget.book != null;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          isEditing ? 'تعديل الكتاب (Edit Book)' : 'إضافة كتاب جديد (Add Book)',
        ),
        backgroundColor: const Color(0xFF1B4332),
        foregroundColor: Colors.white,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Title Field
            TextField(
              controller: _titleController,
              decoration: const InputDecoration(
                labelText: 'اسم الكتاب (Title)',
                border: OutlineInputBorder(),
                filled: true,
              ),
            ),
            const SizedBox(height: 15),

            // Author Field
            TextField(
              controller: _authorController,
              decoration: const InputDecoration(
                labelText: 'المؤلف (Author)',
                border: OutlineInputBorder(),
                filled: true,
              ),
            ),
            const SizedBox(height: 15),

            // Category Field
            TextField(
              controller: _categoryController,
              decoration: const InputDecoration(
                labelText: 'التصنيف (Category)',
                hintText: 'اكتب تصنيفاً جديداً أو حالياً',
                border: OutlineInputBorder(),
                filled: true,
              ),
            ),
            const SizedBox(height: 15),

            // Keywords Field
            TextField(
              controller: _keywordsController,
              decoration: const InputDecoration(
                labelText: 'الكلمات المفتاحية (Keywords)',
                hintText: 'افصل بين الكلمات بفاصلة',
                border: OutlineInputBorder(),
                filled: true,
              ),
            ),
            const SizedBox(height: 15),

            // Price Field
            TextField(
              controller: _priceController,
              decoration: const InputDecoration(
                labelText: 'السعر (Price)',
                hintText: 'مثال: 29.99',
                border: OutlineInputBorder(),
                filled: true,
                prefixIcon: Icon(Icons.attach_money),
              ),
              keyboardType: TextInputType.number,
            ),
            const SizedBox(height: 15),

            // Quantity Field
            TextField(
              controller: _quantityController,
              decoration: const InputDecoration(
                labelText: 'الكمية (Quantity)',
                hintText: 'عدد النسخ المتاحة',
                border: OutlineInputBorder(),
                filled: true,
                prefixIcon: Icon(Icons.inventory),
              ),
              keyboardType: TextInputType.number,
            ),
            const SizedBox(height: 20),

            // Image Selection Button
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.grey[200],
                  foregroundColor: Colors.black,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                ),
                icon: const Icon(Icons.image_search),
                label: const Text('اختر صورة للكتاب (Choose Image)'),
                onPressed: _pickImage,
              ),
            ),
            const SizedBox(height: 10),

            // Image Preview
            if (_selectedImageFile != null)
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: Image.file(
                  _selectedImageFile!,
                  height: 150,
                  width: double.infinity,
                  fit: BoxFit.cover,
                ),
              )
            else if (_existingImageUrl != null && _existingImageUrl!.isNotEmpty)
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: Image.network(
                  _existingImageUrl!,
                  height: 150,
                  width: double.infinity,
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) {
                    print('Image load error: $error');
                    return Container(
                      height: 150,
                      width: double.infinity,
                      color: Colors.grey[300],
                      child: const Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.broken_image,
                            size: 50,
                            color: Colors.grey,
                          ),
                          SizedBox(height: 8),
                          Text(
                            'فشل تحميل الصورة',
                            style: TextStyle(color: Colors.grey),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),

            const SizedBox(height: 30),

            // Save Button
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF1B4332),
                  padding: const EdgeInsets.symmetric(vertical: 15),
                ),
                onPressed: _isSaving ? null : _saveBookToServer,
                child: _isSaving
                    ? const CircularProgressIndicator(color: Colors.white)
                    : Text(
                        isEditing ? 'حفظ التعديلات' : 'إضافة الكتاب',
                        style: const TextStyle(
                          fontSize: 18,
                          color: Colors.white,
                        ),
                      ),
              ),
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }
}
