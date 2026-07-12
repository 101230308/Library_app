import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';

class KeywordsScreen extends StatefulWidget {
  final String? authToken; // Add token parameter

  const KeywordsScreen({Key? key, this.authToken}) : super(key: key);

  @override
  _KeywordsScreenState createState() => _KeywordsScreenState();
}

class _KeywordsScreenState extends State<KeywordsScreen> {
  List<Map<String, dynamic>> keywords = [];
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
    _fetchKeywords();
  }

  Future<void> _fetchKeywords() async {
    final url = Uri.parse('http://127.0.0.1:8000/api/keywords');
    try {
      final response = await http.get(url, headers: _getHeaders());
      if (response.statusCode == 200) {
        final jsonData = json.decode(response.body);
        if (jsonData['success'] == true) {
          if (mounted) {
            setState(() {
              keywords = List<Map<String, dynamic>>.from(jsonData['data']);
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
            print('Failed to fetch keywords: ${response.statusCode}');
          });
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          isLoading = false;
          print('Error fetching keywords: $e');
        });
      }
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

  Future<void> _deleteKeyword(int id) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('تأكيد الحذف (Confirm Delete)'),
          content: const Text('هل أنت متأكد من حذف هذه الكلمة المفتاحية؟'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text(
                'إلغاء (Cancel)',
                style: TextStyle(color: Colors.grey),
              ),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF1B4332),
              ),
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

    final url = Uri.parse('http://127.0.0.1:8000/api/keywords/$id');

    try {
      final response = await http.delete(url, headers: _getHeaders());
      if (response.statusCode == 200) {
        _fetchKeywords();
      } else if (response.statusCode == 401) {
        _handleUnauthorized();
      } else {
        setState(() => isLoading = false);
        print('Failed to delete: ${response.statusCode}');
      }
    } catch (e) {
      setState(() => isLoading = false);
      print('Error deleting keyword: $e');
    }
  }

  void _showKeywordDialog({Map<String, dynamic>? keyword}) {
    final isEditing = keyword != null;
    final TextEditingController nameController = TextEditingController(
      text: isEditing ? keyword['name'] : '',
    );

    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text(isEditing ? 'تعديل الكلمة (Edit)' : 'إضافة كلمة (Add)'),
          content: TextField(
            controller: nameController,
            decoration: const InputDecoration(
              labelText: 'الكلمة المفتاحية (Keyword Name)',
              border: OutlineInputBorder(),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('إلغاء', style: TextStyle(color: Colors.grey)),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF1B4332),
              ),
              onPressed: () async {
                final name = nameController.text.trim();
                if (name.isEmpty) return;

                Navigator.pop(context);
                setState(() => isLoading = true);

                final url = isEditing
                    ? Uri.parse(
                        'http://127.0.0.1:8000/api/keywords/${keyword['id']}',
                      )
                    : Uri.parse('http://127.0.0.1:8000/api/keywords');

                try {
                  final response = isEditing
                      ? await http.put(
                          url,
                          headers: _getHeaders(),
                          body: {'name': name},
                        )
                      : await http.post(
                          url,
                          headers: _getHeaders(),
                          body: {'name': name},
                        );

                  if (response.statusCode == 200 ||
                      response.statusCode == 201) {
                    _fetchKeywords();
                  } else if (response.statusCode == 401) {
                    _handleUnauthorized();
                  } else {
                    setState(() => isLoading = false);
                    print("Error: ${response.statusCode}");
                  }
                } catch (e) {
                  setState(() => isLoading = false);
                  print("Connection error: $e");
                }
              },
              child: const Text('حفظ', style: TextStyle(color: Colors.white)),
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
              icon: const Icon(Icons.vpn_key, color: Colors.white),
              label: const Text(
                'إضافة كلمة مفتاحية (Add Keyword)',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
              onPressed: () => _showKeywordDialog(),
            ),
          ),
        ),
        Expanded(
          child: keywords.isEmpty
              ? const Center(
                  child: Text(
                    'لا يوجد كلمات مفتاحية حالياً',
                    style: TextStyle(fontSize: 18),
                  ),
                )
              : ListView.builder(
                  itemCount: keywords.length,
                  itemBuilder: (context, index) {
                    final kw = keywords[index];
                    return Card(
                      margin: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 5,
                      ),
                      child: ListTile(
                        leading: const CircleAvatar(
                          backgroundColor: Color(0xFF1B4332),
                          child: Icon(
                            Icons.vpn_key,
                            color: Colors.white,
                            size: 20,
                          ),
                        ),
                        title: Text(
                          kw['name'],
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
                              onPressed: () => _showKeywordDialog(keyword: kw),
                            ),
                            IconButton(
                              icon: const Icon(Icons.delete, color: Colors.red),
                              onPressed: () => _deleteKeyword(kw['id']),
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
