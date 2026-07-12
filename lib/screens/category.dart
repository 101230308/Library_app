import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';

class CategoriesScreen extends StatefulWidget {
  final String? authToken; // Add token parameter

  const CategoriesScreen({Key? key, this.authToken}) : super(key: key);

  @override
  _CategoriesScreenState createState() => _CategoriesScreenState();
}

class _CategoriesScreenState extends State<CategoriesScreen> {
  List<Map<String, dynamic>> categories = [];
  bool isLoading = true;

  String? get _authToken => widget.authToken;

  // Helper method to get headers with token
  Map<String, String> _getHeaders() {
    return {
      "Accept": "application/json",
      "Content-Type": "application/json",
      if (_authToken != null) "Authorization": "Bearer $_authToken",
    };
  }

  @override
  void initState() {
    super.initState();
    _fetchCategories();
  }

  Future<void> _fetchCategories() async {
    final url = Uri.parse('http://127.0.0.1:8000/api/categories');

    try {
      final response = await http.get(url, headers: _getHeaders());

      if (response.statusCode == 200) {
        final jsonData = json.decode(response.body);

        if (jsonData['success'] == true) {
          if (mounted) {
            setState(() {
              categories = List<Map<String, dynamic>>.from(jsonData['data']);
              isLoading = false;
            });
          }
        }
      } else if (response.statusCode == 401) {
        _handleUnauthorized();
      } else {
        if (mounted) setState(() => isLoading = false);
        print("Failed to fetch data: ${response.statusCode}");
      }
    } catch (e) {
      if (mounted) setState(() => isLoading = false);
      print('Error fetching categories: $e');
    }
  }

  void _handleUnauthorized() {
    setState(() => isLoading = false);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('⚠️ جلسة منتهية. يرجى تسجيل الدخول مرة أخرى'),
        backgroundColor: Colors.orange,
        duration: Duration(seconds: 3),
      ),
    );
  }

  Future<void> _deleteCategory(int id) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('تأكيد الحذف (Confirm Delete)'),
          content: const Text('هل أنت متأكد من حذف هذا التصنيف؟'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('إلغاء', style: TextStyle(color: Colors.grey)),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
              onPressed: () => Navigator.pop(context, true),
              child: const Text(
                'حذف (Delete)',
                style: TextStyle(color: Colors.white),
              ),
            ),
          ],
        );
      },
    );

    if (confirm != true) return;

    setState(() => isLoading = true);

    final url = Uri.parse('http://127.0.0.1:8000/api/categories/$id');

    try {
      final response = await http.delete(url, headers: _getHeaders());

      if (response.statusCode == 200) {
        print("Deleted! Refreshing list...");
        _fetchCategories();
      } else if (response.statusCode == 401) {
        _handleUnauthorized();
      } else {
        setState(() => isLoading = false);
        print("Failed to delete: ${response.statusCode}");
      }
    } catch (e) {
      setState(() => isLoading = false);
      print("Error deleting: $e");
    }
  }

  void _showCategoryDialog({Map<String, dynamic>? category}) {
    final isEditing = category != null;
    final TextEditingController nameController = TextEditingController(
      text: isEditing ? category['name'] : '',
    );

    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text(isEditing ? 'تعديل التصنيف (Edit)' : 'إضافة تصنيف (Add)'),
          content: TextField(
            controller: nameController,
            decoration: const InputDecoration(
              labelText: 'اسم التصنيف (Category Name)',
              border: OutlineInputBorder(),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text(
                'إلغاء (Cancel)',
                style: TextStyle(color: Colors.grey),
              ),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF1B4332),
              ),
              onPressed: () async {
                final newName = nameController.text.trim();
                if (newName.isEmpty) return;

                Navigator.pop(context);
                setState(() => isLoading = true);

                final url = isEditing
                    ? Uri.parse(
                        'http://127.0.0.1:8000/api/categories/${category['id']}',
                      )
                    : Uri.parse('http://127.0.0.1:8000/api/categories');

                try {
                  final response = isEditing
                      ? await http.put(
                          url,
                          headers: _getHeaders(),
                          body: {'name': newName},
                        )
                      : await http.post(
                          url,
                          headers: _getHeaders(),
                          body: {'name': newName},
                        );

                  if (response.statusCode == 200 ||
                      response.statusCode == 201) {
                    print("Success! Refreshing list...");
                    _fetchCategories();
                  } else if (response.statusCode == 401) {
                    _handleUnauthorized();
                  } else {
                    setState(() => isLoading = false);
                    print("Server rejected it! Status: ${response.statusCode}");
                    print("Error details: ${response.body}");
                  }
                } catch (e) {
                  setState(() => isLoading = false);
                  print("Could not reach server: $e");
                }
              },
              child: const Text(
                'حفظ (Save)',
                style: TextStyle(color: Colors.white),
              ),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return const Center(
        child: CircularProgressIndicator(color: Color(0xFF1B4332)),
      );
    }

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(16.0),
          child: SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF1B4332),
                padding: const EdgeInsets.symmetric(vertical: 15),
              ),
              icon: const Icon(Icons.add, color: Colors.white),
              label: const Text(
                'إضافة تصنيف جديد (Add Category)',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
              onPressed: () => _showCategoryDialog(),
            ),
          ),
        ),
        Expanded(
          child: categories.isEmpty
              ? const Center(
                  child: Text(
                    'لا يوجد تصنيفات حالياً',
                    style: TextStyle(fontSize: 18),
                  ),
                )
              : ListView.builder(
                  itemCount: categories.length,
                  itemBuilder: (context, index) {
                    final cat = categories[index];
                    return Card(
                      margin: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 5,
                      ),
                      child: ListTile(
                        leading: const CircleAvatar(
                          backgroundColor: Color(0xFF1B4332),
                          child: Icon(Icons.category, color: Colors.white),
                        ),
                        title: Text(
                          cat['name'],
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              icon: const Icon(Icons.edit, color: Colors.blue),
                              onPressed: () =>
                                  _showCategoryDialog(category: cat),
                            ),
                            IconButton(
                              icon: const Icon(Icons.delete, color: Colors.red),
                              onPressed: () => _deleteCategory(cat['id']),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }
}
