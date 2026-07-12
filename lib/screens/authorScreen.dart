import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';

class AuthorsScreen extends StatefulWidget {
  final String? authToken; // Add token parameter

  const AuthorsScreen({Key? key, this.authToken}) : super(key: key);

  @override
  _AuthorsScreenState createState() => _AuthorsScreenState();
}

class _AuthorsScreenState extends State<AuthorsScreen> {
  List<Map<String, dynamic>> authors = [];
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
    _fetchAuthors();
  }

  Future<void> _fetchAuthors() async {
    final url = Uri.parse('http://127.0.0.1:8000/api/authors');

    try {
      final response = await http.get(url, headers: _getHeaders());

      if (response.statusCode == 200) {
        final jsonData = json.decode(response.body);

        if (jsonData['success'] == true) {
          if (mounted) {
            setState(() {
              authors = List<Map<String, dynamic>>.from(jsonData['data']);
              isLoading = false;
            });
          }
        }
      } else if (response.statusCode == 401) {
        _handleUnauthorized();
      } else {
        if (mounted) {
          setState(() {
            isLoading = false;
          });
        }
        print("failed to load authors, status code: ${response.statusCode}");
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          isLoading = false;
        });
      }
      print("Error fetching authors: $e");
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

  void _showAuthorDialog({Map<String, dynamic>? author}) {
    final isEditing = author != null;

    final TextEditingController nameController = TextEditingController(
      text: isEditing ? author['author_name'] : '',
    );

    final TextEditingController descController = TextEditingController(
      text: isEditing ? (author['author_description'] ?? '') : '',
    );

    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text(isEditing ? 'تعديل المؤلف (Edit)' : 'إضافة مؤلف (Add)'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameController,
                decoration: const InputDecoration(
                  labelText: 'اسم المؤلف (Author Name)',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 15),
              TextField(
                controller: descController,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'وصف المؤلف (Description)',
                  border: OutlineInputBorder(),
                ),
              ),
            ],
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
                final authorname = nameController.text.trim();
                final authordesc = descController.text.trim();

                if (authorname.isEmpty) return;

                Navigator.pop(context);
                setState(() => isLoading = true);

                final url = isEditing
                    ? Uri.parse(
                        'http://127.0.0.1:8000/api/authors/${author['author_id']}',
                      )
                    : Uri.parse('http://127.0.0.1:8000/api/authors');

                try {
                  final requestBody = {
                    'author_name': authorname,
                    'author_description': authordesc,
                  };

                  final response = isEditing
                      ? await http.put(
                          url,
                          headers: _getHeaders(),
                          body: requestBody,
                        )
                      : await http.post(
                          url,
                          headers: _getHeaders(),
                          body: requestBody,
                        );

                  if (response.statusCode == 200 ||
                      response.statusCode == 201) {
                    await Future.delayed(const Duration(milliseconds: 300));
                    await _fetchAuthors();
                  } else if (response.statusCode == 401) {
                    _handleUnauthorized();
                  } else {
                    setState(() => isLoading = false);
                    print(
                      "Failed to save author: ${response.statusCode} - ${response.body}",
                    );
                  }
                } catch (e) {
                  setState(() => isLoading = false);
                  print("Could not connect: $e");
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

  Future<void> _deleteAuthor(int id) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('تأكيد الحذف (Confirm Delete)'),
          content: const Text('هل أنت متأكد من حذف هذا المؤلف؟'),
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

    final url = Uri.parse('http://127.0.0.1:8000/api/authors/$id');

    try {
      final response = await http.delete(url, headers: _getHeaders());

      if (response.statusCode == 200) {
        print("Deleted! Refreshing list...");
        _fetchAuthors();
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
              icon: const Icon(Icons.person_add, color: Colors.white),
              label: const Text(
                'إضافة مؤلف جديد (Add Author)',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
              onPressed: () => _showAuthorDialog(),
            ),
          ),
        ),
        Expanded(
          child: authors.isEmpty
              ? const Center(
                  child: Text(
                    'لا يوجد مؤلفين حالياً',
                    style: TextStyle(fontSize: 18),
                  ),
                )
              : ListView.builder(
                  itemCount: authors.length,
                  itemBuilder: (context, index) {
                    final author = authors[index];
                    return Card(
                      margin: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 5,
                      ),
                      child: ListTile(
                        leading: const CircleAvatar(
                          backgroundColor: Color(0xFF1B4332),
                          child: Icon(Icons.person, color: Colors.white),
                        ),
                        title: Text(
                          author['author_name'],
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),
                        subtitle:
                            author['author_description'] != null &&
                                author['author_description']
                                    .toString()
                                    .isNotEmpty
                            ? Text(
                                author['author_description'],
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              )
                            : null,
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              icon: const Icon(Icons.edit, color: Colors.blue),
                              onPressed: () =>
                                  _showAuthorDialog(author: author),
                            ),
                            IconButton(
                              icon: const Icon(Icons.delete, color: Colors.red),
                              onPressed: () {
                                _deleteAuthor(author['author_id']);
                              },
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
