import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:library_app/screens/AddEditScreen.dart';
import 'package:library_app/screens/KeywordsScreen.dart';
import 'package:library_app/screens/authorScreen.dart';
import 'dart:convert';
import 'package:library_app/screens/category.dart';

class AdminDashboard extends StatefulWidget {
  final String? authToken;
  const AdminDashboard({Key? key, this.authToken}) : super(key: key);

  @override
  _AdminDashboardState createState() => _AdminDashboardState();
}

class _AdminDashboardState extends State<AdminDashboard> {
  List<Map<String, dynamic>> books = [];
  List<Map<String, dynamic>> borrowRequests = [];
  List<Map<String, dynamic>> buyRequests = [];
  bool isLoading = true;
  bool isLoadingBorrow = false;
  bool isLoadingBuy = false;
  int _selectedIndex = 0;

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
    _fetchBooks();
    _fetchBorrowRequests();
    _fetchBuyRequests();
  }

  // ==================== BOOKS MANAGEMENT ====================
  Future<void> _fetchBooks() async {
    setState(() => isLoading = true);

    final url = Uri.parse('http://127.0.0.1:8000/api/books');

    try {
      final response = await http.get(url, headers: _getHeaders());
      print('Fetch books status: ${response.statusCode}');

      if (response.statusCode == 200) {
        final jsonData = json.decode(response.body);
        if (jsonData['success'] == true && jsonData['data'] != null) {
          setState(() {
            books = List<Map<String, dynamic>>.from(jsonData['data']);
            isLoading = false;
          });
        } else {
          setState(() => isLoading = false);
        }
      } else if (response.statusCode == 401) {
        _handleUnauthorized();
      } else {
        setState(() => isLoading = false);
      }
    } catch (e) {
      print('Error fetching books: $e');
      setState(() => isLoading = false);
    }
  }

  Future<void> _deleteBook(int id) async {
    final bool? confirm = await showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('تأكيد الحذف'),
        content: const Text('هل أنت متأكد من حذف هذا الكتاب؟'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('إلغاء'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('حذف', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    try {
      final url = Uri.parse('http://127.0.0.1:8000/api/books/$id');
      final response = await http.delete(url, headers: _getHeaders());

      if (response.statusCode == 200) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('تم حذف الكتاب بنجاح!'),
            backgroundColor: Colors.green,
          ),
        );
        _fetchBooks();
      } else if (response.statusCode == 401) {
        _handleUnauthorized();
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('فشل حذف الكتاب: ${response.statusCode}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } catch (e) {
      print('Error deleting book: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('تعذر الاتصال بالخادم'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> _updateBookQuantity(int id, int newQuantity) async {
    if (newQuantity < 0) return; // منع إنقاص الكمية تحت الصفر

    try {
      final url = Uri.parse('http://127.0.0.1:8000/api/books/$id');
      final response = await http.put(
        url,
        headers: _getHeaders(),
        body: json.encode({'quantity': newQuantity}),
      );

      if (response.statusCode == 200) {
        // تحديث البيانات محلياً فوراً لتجنب إعادة تحميل الصفحة بالكامل
        setState(() {
          final index = books.indexWhere((element) => element['book_id'] == id);
          if (index != -1) {
            books[index]['quantity'] = newQuantity;
          }
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('تم تحديث كمية الكتاب بنجاح!'),
            backgroundColor: Colors.green,
            duration: Duration(seconds: 1),
          ),
        );
      } else if (response.statusCode == 401) {
        _handleUnauthorized();
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('فشل تحديث الكمية: ${response.statusCode}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } catch (e) {
      print('Error updating quantity: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('تعذر الاتصال بالخادم'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> _navigateToAddEditScreen({Map<String, dynamic>? book}) async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => AddEditBookScreen(
          book: book,
          authToken: _authToken, // Pass token to AddEditScreen
        ),
      ),
    );

    if (result != null) {
      _fetchBooks();
    }
  }

  // ==================== BORROW MANAGEMENT ====================
  Future<void> _fetchBorrowRequests() async {
    setState(() => isLoadingBorrow = true);

    final url = Uri.parse('http://127.0.0.1:8000/api/borrow-requests');

    try {
      final response = await http.get(url, headers: _getHeaders());
      print('Fetch borrow status: ${response.statusCode}');
      print('Fetch borrow response: ${response.body}');

      if (response.statusCode == 200) {
        final jsonData = json.decode(response.body);
        if (jsonData['success'] == true && jsonData['data'] != null) {
          setState(() {
            borrowRequests = List<Map<String, dynamic>>.from(jsonData['data']);
            isLoadingBorrow = false;
          });
        } else {
          setState(() => isLoadingBorrow = false);
        }
      } else if (response.statusCode == 401) {
        _handleUnauthorized();
      } else {
        setState(() => isLoadingBorrow = false);
      }
    } catch (e) {
      print('Error fetching borrow requests: $e');
      setState(() => isLoadingBorrow = false);
    }
  }

  // ==================== BUY MANAGEMENT ====================
  Future<void> _fetchBuyRequests() async {
    setState(() => isLoadingBuy = true);

    final url = Uri.parse('http://127.0.0.1:8000/api/buy-requests');

    try {
      final response = await http.get(url, headers: _getHeaders());
      print('Fetch buy status: ${response.statusCode}');
      print('Fetch buy response: ${response.body}');

      if (response.statusCode == 200) {
        final jsonData = json.decode(response.body);
        if (jsonData['success'] == true && jsonData['data'] != null) {
          setState(() {
            buyRequests = List<Map<String, dynamic>>.from(jsonData['data']);
            isLoadingBuy = false;
          });
        } else {
          setState(() => isLoadingBuy = false);
        }
      } else if (response.statusCode == 401) {
        _handleUnauthorized();
      } else {
        setState(() => isLoadingBuy = false);
      }
    } catch (e) {
      print('Error fetching buy requests: $e');
      setState(() => isLoadingBuy = false);
    }
  }

  void _handleUnauthorized() {
    setState(() {
      isLoading = false;
      isLoadingBorrow = false;
      isLoadingBuy = false;
    });

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('⚠️ جلسة منتهية. يرجى تسجيل الدخول مرة أخرى'),
        backgroundColor: Colors.orange,
        duration: Duration(seconds: 3),
      ),
    );

    // Navigate back to login
    Future.delayed(const Duration(seconds: 2), () {
      if (mounted) {
        Navigator.pushReplacementNamed(context, '/login');
      }
    });
  }

  void _contactBuyer(String email, String buyerName, String bookTitle) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('معلومات المشتري'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('👤 الاسم: $buyerName'),
            const SizedBox(height: 10),
            Text('📧 البريد الإلكتروني: $email'),
            const SizedBox(height: 10),
            Text('📚 الكتاب: $bookTitle'),
            const SizedBox(height: 20),
            const Text(
              'سيتم التواصل مع المشتري عبر البريد الإلكتروني',
              style: TextStyle(color: Colors.blue, fontWeight: FontWeight.bold),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('إغلاق'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('تم نسخ البريد الإلكتروني: $email'),
                  backgroundColor: Colors.green,
                ),
              );
            },
            child: const Text('نسخ البريد الإلكتروني'),
          ),
        ],
      ),
    );
  }

  // ==================== DASHBOARD UI ====================
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('لوحة تحكم الإدارة (Admin)'),
        backgroundColor: const Color(0xFF1B4332),
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh, color: Colors.white),
            onPressed: () {
              _fetchBooks();
              _fetchBorrowRequests();
              _fetchBuyRequests();
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('جاري تحديث البيانات...'),
                  backgroundColor: Colors.blue,
                  duration: Duration(seconds: 1),
                ),
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.logout, color: Colors.white),
            onPressed: () {
              Navigator.pushReplacementNamed(context, '/login');
            },
          ),
        ],
      ),
      drawer: Drawer(
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            const DrawerHeader(
              decoration: BoxDecoration(color: Color(0xFF1B4332)),
              child: Center(
                child: Text(
                  'لوحة الإدارة',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
            ListTile(
              leading: const Icon(Icons.book, color: Color(0xFF1B4332)),
              title: const Text('إدارة الكتب (Books)'),
              selected: _selectedIndex == 0,
              onTap: () {
                setState(() => _selectedIndex = 0);
                Navigator.pop(context);
              },
            ),
            ListTile(
              leading: const Icon(Icons.category, color: Color(0xFF1B4332)),
              title: const Text('التصنيفات (Categories)'),
              selected: _selectedIndex == 1,
              onTap: () {
                setState(() => _selectedIndex = 1);
                Navigator.pop(context);
              },
            ),
            ListTile(
              leading: const Icon(Icons.person, color: Color(0xFF1B4332)),
              title: const Text('المؤلفين (Authors)'),
              selected: _selectedIndex == 2,
              onTap: () {
                setState(() => _selectedIndex = 2);
                Navigator.pop(context);
              },
            ),
            ListTile(
              leading: const Icon(Icons.vpn_key, color: Color(0xFF1B4332)),
              title: const Text('الكلمات المفتاحية (Keywords)'),
              selected: _selectedIndex == 3,
              onTap: () {
                setState(() => _selectedIndex = 3);
                Navigator.pop(context);
              },
            ),
            const Divider(thickness: 2),
            ListTile(
              leading: const Icon(Icons.assignment, color: Colors.orange),
              title: const Text('طلبات الاستعارة (Borrow)'),
              selected: _selectedIndex == 4,
              onTap: () {
                setState(() => _selectedIndex = 4);
                Navigator.pop(context);
              },
            ),
            ListTile(
              leading: const Icon(Icons.shopping_cart, color: Colors.green),
              title: const Text('طلبات الشراء (Buy)'),
              selected: _selectedIndex == 5,
              onTap: () {
                setState(() => _selectedIndex = 5);
                Navigator.pop(context);
              },
            ),
            const Divider(thickness: 2),
            ListTile(
              leading: const Icon(
                Icons.add_circle,
                color: Colors.green,
                size: 30,
              ),
              title: const Text(
                'إضافة كتاب جديد (Add Book)',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              onTap: () {
                Navigator.pop(context);
                _navigateToAddEditScreen();
              },
            ),
          ],
        ),
      ),
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    switch (_selectedIndex) {
      case 1:
        return CategoriesScreen(authToken: _authToken);
      case 2:
        return AuthorsScreen(authToken: _authToken);
      case 3:
        return KeywordsScreen(authToken: _authToken);
      case 4:
        return _buildBorrowManagement();
      case 5:
        return _buildBuyManagement();
      default:
        return _buildBooksManagement();
    }
  }

  // ==================== BOOKS MANAGEMENT UI ====================
  // ==================== BOOKS MANAGEMENT UI ====================
  Widget _buildBooksManagement() {
    return isLoading
        ? const Center(
            child: CircularProgressIndicator(color: Color(0xFF1B4332)),
          )
        : books.isEmpty
        ? const Center(
            child: Text('لا يوجد كتب حالياً', style: TextStyle(fontSize: 18)),
          )
        : ListView.builder(
            itemCount: books.length,
            itemBuilder: (context, index) {
              final book = books[index];
              int currentQty = book['quantity'] ?? 0;

              return Card(
                margin: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                child: ListTile(
                  leading: book['image'] != null && book['image'].isNotEmpty
                      ? Image.network(
                          book['image'],
                          width: 50,
                          height: 50,
                          fit: BoxFit.cover,
                          errorBuilder: (context, error, stackTrace) =>
                              const Icon(
                                Icons.book,
                                size: 50,
                                color: Colors.grey,
                              ),
                        )
                      : const Icon(Icons.book, size: 50, color: Colors.grey),
                  title: Text(
                    book['title'] ?? 'Unknown Title',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        '${book['author'] ?? 'Unknown Author'} | السعر: ${book['price'] ?? '0'}',
                      ),
                      const SizedBox(height: 4),
                      // تحكم سريع بالكمية للمسؤول
                      Row(
                        children: [
                          const Text(
                            'الكمية: ',
                            style: TextStyle(fontWeight: FontWeight.bold),
                          ),
                          IconButton(
                            padding: EdgeInsets.zero,
                            constraints: const BoxConstraints(),
                            icon: const Icon(
                              Icons.remove_circle,
                              color: Colors.orange,
                              size: 20,
                            ),
                            onPressed: currentQty > 0
                                ? () => _updateBookQuantity(
                                    book['book_id'],
                                    currentQty - 1,
                                  )
                                : null, // تعطيل الزر إذا كانت الكمية صفر
                          ),
                          Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8.0,
                            ),
                            child: Text(
                              '$currentQty',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                color: currentQty == 0
                                    ? Colors.red
                                    : Colors.black,
                              ),
                            ),
                          ),
                          IconButton(
                            padding: EdgeInsets.zero,
                            constraints: const BoxConstraints(),
                            icon: const Icon(
                              Icons.add_circle,
                              color: Colors.green,
                              size: 20,
                            ),
                            onPressed: () => _updateBookQuantity(
                              book['book_id'],
                              currentQty + 1,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        icon: const Icon(Icons.edit, color: Colors.blue),
                        onPressed: () => _navigateToAddEditScreen(book: book),
                      ),
                      IconButton(
                        icon: const Icon(Icons.delete, color: Colors.red),
                        onPressed: () => _deleteBook(book['book_id']),
                      ),
                    ],
                  ),
                ),
              );
            },
          );
  }

  // ==================== BORROW MANAGEMENT UI ====================
  Widget _buildBorrowManagement() {
    return isLoadingBorrow
        ? const Center(
            child: CircularProgressIndicator(color: Color(0xFF1B4332)),
          )
        : borrowRequests.isEmpty
        ? const Center(
            child: Text(
              'لا توجد طلبات استعارة حالياً',
              style: TextStyle(fontSize: 18),
            ),
          )
        : ListView.builder(
            itemCount: borrowRequests.length,
            itemBuilder: (context, index) {
              final request = borrowRequests[index];

              return Card(
                margin: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                child: Padding(
                  padding: const EdgeInsets.all(12.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '📚 ${request['book_title'] ?? 'N/A'}',
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text('👤 المستخدم: ${request['user_name'] ?? 'N/A'}'),
                      Text('📧 البريد: ${request['user_email'] ?? 'N/A'}'),
                      const Divider(),
                      Text(
                        '📅 تاريخ الاستعارة: ${request['borrow_date'] ?? ''} في ${request['borrow_time'] ?? ''}',
                      ),
                      Text(
                        '📆 موعد التسليم: ${request['return_date'] ?? 'غير محدد'} ${request['return_time'] ?? ''}',
                      ),
                    ],
                  ),
                ),
              );
            },
          );
  }

  // ==================== BUY MANAGEMENT UI ====================
  Widget _buildBuyManagement() {
    return isLoadingBuy
        ? const Center(
            child: CircularProgressIndicator(color: Color(0xFF1B4332)),
          )
        : buyRequests.isEmpty
        ? const Center(
            child: Text(
              'لا توجد طلبات شراء حالياً',
              style: TextStyle(fontSize: 18),
            ),
          )
        : ListView.builder(
            itemCount: buyRequests.length,
            itemBuilder: (context, index) {
              final request = buyRequests[index];

              return Card(
                margin: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                child: Padding(
                  padding: const EdgeInsets.all(12.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Text(
                              '📚 ${request['book_title'] ?? 'Unknown Book'}',
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.blue,
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: const Text(
                              'جديد',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text('👤 المشتري: ${request['buyer_name'] ?? 'Unknown'}'),
                      Text(
                        '📧 البريد الإلكتروني: ${request['buyer_email'] ?? 'Unknown'}',
                      ),
                      Text('📞 الهاتف: ${request['phone'] ?? 'N/A'}'),
                      Text('💰 السعر: ${request['price'] ?? 'N/A'}'),
                      Text(
                        '📅 تاريخ الطلب: ${request['created_at'] ?? 'Unknown'}',
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: ElevatedButton.icon(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.blue,
                              ),
                              onPressed: () => _contactBuyer(
                                request['buyer_email'] ?? '',
                                request['buyer_name'] ?? 'Unknown',
                                request['book_title'] ?? 'Unknown Book',
                              ),
                              icon: const Icon(
                                Icons.email,
                                color: Colors.white,
                              ),
                              label: const Text('التواصل مع المشتري'),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: Colors.grey[200],
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Row(
                          children: [
                            Icon(Icons.info, color: Colors.blue, size: 16),
                            SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'سيتم التواصل مع المشتري عبر البريد الإلكتروني',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Colors.grey,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          );
  }
}
