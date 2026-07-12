import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:library_app/screens/register.dart';

class LibraryDashboard extends StatefulWidget {
  final String? authToken; // Add token parameter

  const LibraryDashboard({super.key, this.authToken});

  @override
  State<LibraryDashboard> createState() => _LibraryDashboardState();
}

class _LibraryDashboardState extends State<LibraryDashboard> {
  List<Map<String, dynamic>> books = [];
  List<Map<String, dynamic>> filteredBooks = [];
  bool isLoading = true;
  bool isLoggedIn = false;
  String? _authToken;

  String? _pendingAction;
  int? _pendingBookIndex;

  String _searchQuery = '';
  String _authorFilter = '';
  String _categoryFilter = '';
  String _keywordFilter = '';
  final TextEditingController _searchController = TextEditingController();
  final TextEditingController _authorController = TextEditingController();
  final TextEditingController _categoryController = TextEditingController();
  final TextEditingController _keywordController = TextEditingController();

  DateTime? _borrowDate;
  DateTime? _returnDate;
  List<String> _availableKeywords = [];

  @override
  void initState() {
    super.initState();
    _authToken = widget.authToken; // Get token from constructor
    if (_authToken != null && _authToken!.isNotEmpty) {
      isLoggedIn = true;
    }
    _fetchBooks();
    _fetchKeywords();
  }

  // Helper method to get headers with token
  Map<String, String> _getHeaders() {
    return {
      "Accept": "application/json",
      "Content-Type": "application/json",
      if (_authToken != null && _authToken!.isNotEmpty)
        "Authorization": "Bearer $_authToken",
    };
  }

  Future<void> _fetchKeywords() async {
    try {
      final response = await http.get(
        Uri.parse('http://127.0.0.1:8000/api/keywords'),
        headers: _getHeaders(),
      );

      if (response.statusCode == 200) {
        final jsonData = json.decode(response.body);
        if (jsonData['success'] == true) {
          setState(() {
            _availableKeywords = List<String>.from(
              jsonData['data'].map((item) => item['keyword_name'] ?? ''),
            );
          });
        }
      }
    } catch (e) {
      print('Error fetching keywords: $e');
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    _authorController.dispose();
    _categoryController.dispose();
    _keywordController.dispose();
    super.dispose();
  }

  Future<void> _fetchBooks() async {
    setState(() => isLoading = true);

    final queryParams = <String, String>{};
    if (_searchQuery.isNotEmpty) queryParams['search'] = _searchQuery;
    if (_authorFilter.isNotEmpty) queryParams['author'] = _authorFilter;
    if (_categoryFilter.isNotEmpty) queryParams['category'] = _categoryFilter;
    if (_keywordFilter.isNotEmpty) queryParams['keyword'] = _keywordFilter;

    final uri = Uri.http('127.0.0.1:8000', '/api/books', queryParams);

    try {
      final response = await http.get(uri, headers: _getHeaders());

      if (response.statusCode == 200) {
        final jsonData = json.decode(response.body);

        if (jsonData['success'] == true) {
          setState(() {
            books = List<Map<String, dynamic>>.from(jsonData['data']);
            filteredBooks = books;
            isLoading = false;
          });
        } else {
          setState(() => isLoading = false);
          _showErrorSnackBar('Failed to load books');
        }
      } else if (response.statusCode == 401) {
        _handleUnauthorized();
      } else {
        setState(() => isLoading = false);
        _showErrorSnackBar('Server error: ${response.statusCode}');
      }
    } catch (e) {
      setState(() => isLoading = false);
      _showErrorSnackBar('Network error: Please check your connection');
    }
  }

  void _handleUnauthorized() {
    if (!mounted) return;
    setState(() {
      isLoggedIn = false;
      _authToken = null;
      isLoading = false;
    });
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('⚠️ جلسة منتهية. يرجى تسجيل الدخول مرة أخرى'),
        backgroundColor: Colors.orange,
        duration: Duration(seconds: 3),
      ),
    );
  }

  void _searchByKeyword(String query) {
    if (query.isEmpty) {
      setState(() {
        filteredBooks = books;
      });
      return;
    }

    setState(() {
      filteredBooks = books.where((book) {
        final keywords = book['keywords']?.toString().toLowerCase() ?? '';
        final title = book['title']?.toString().toLowerCase() ?? '';
        final author = book['author']?.toString().toLowerCase() ?? '';
        final searchLower = query.toLowerCase();

        return keywords.contains(searchLower) ||
            title.contains(searchLower) ||
            author.contains(searchLower);
      }).toList();
    });
  }

  void _showErrorSnackBar(String message) {
    if (!mounted) return; // ✅ ADD THIS
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red,
        duration: const Duration(seconds: 3),
      ),
    );
  }

  Future<void> _navigateToRegister() async {
    await Future.delayed(const Duration(milliseconds: 100));

    final result = await Navigator.push<Map<String, dynamic>>(
      context,
      MaterialPageRoute(builder: (context) => const RegisterPage()),
    );

    if (result != null && result['success'] == true) {
      final token = result['token'];
      if (token != null && token.isNotEmpty) {
        setState(() {
          isLoggedIn = true;
          _authToken = token;
        });

        await Future.delayed(const Duration(milliseconds: 200));

        if (_pendingAction == 'borrow' && _pendingBookIndex != null) {
          _showBorrowModal(_pendingBookIndex!);
        } else if (_pendingAction == 'buy' && _pendingBookIndex != null) {
          _showBuyConfirmation(_pendingBookIndex!);
        }

        _pendingAction = null;
        _pendingBookIndex = null;
      }
    } else {
      _pendingAction = null;
      _pendingBookIndex = null;
    }
  }

  void _handleBorrow(int index) {
    if (!isLoggedIn || _authToken == null) {
      _pendingAction = 'borrow';
      _pendingBookIndex = index;
      _navigateToRegister();
      return;
    }
    _showBorrowModal(index);
  }

  void _showBorrowModal(int index) {
    _borrowDate = DateTime.now();
    _returnDate = DateTime.now().add(const Duration(days: 30));

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => StatefulBuilder(
        builder: (modalContext, setModalState) {
          return AlertDialog(
            title: const Text(
              "تأكيد الاستعارة",
              textDirection: TextDirection.rtl,
            ),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    "📅 تاريخ الاستعارة:",
                    textDirection: TextDirection.rtl,
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  InkWell(
                    onTap: () async {
                      final pickedDate = await showDatePicker(
                        context: modalContext,
                        initialDate: _borrowDate!,
                        firstDate: DateTime.now(),
                        lastDate: DateTime.now().add(const Duration(days: 365)),
                      );
                      if (pickedDate != null) {
                        final pickedTime = await showTimePicker(
                          context: modalContext,
                          initialTime: TimeOfDay.fromDateTime(_borrowDate!),
                        );
                        if (pickedTime != null) {
                          setModalState(() {
                            _borrowDate = DateTime(
                              pickedDate.year,
                              pickedDate.month,
                              pickedDate.day,
                              pickedTime.hour,
                              pickedTime.minute,
                            );
                          });
                        }
                      }
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        border: Border.all(color: Colors.grey.shade300),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            _borrowDate != null
                                ? '${_borrowDate!.year}/${_borrowDate!.month.toString().padLeft(2, '0')}/${_borrowDate!.day.toString().padLeft(2, '0')} ${_borrowDate!.hour.toString().padLeft(2, '0')}:${_borrowDate!.minute.toString().padLeft(2, '0')}'
                                : 'اختر التاريخ والوقت',
                            textDirection: TextDirection.rtl,
                          ),
                          const Icon(Icons.calendar_today, size: 20),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  const Text(
                    "📅 موعد التسليم:",
                    textDirection: TextDirection.rtl,
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  InkWell(
                    onTap: () async {
                      final pickedDate = await showDatePicker(
                        context: modalContext,
                        initialDate: _returnDate!,
                        firstDate: _borrowDate!,
                        lastDate: _borrowDate!.add(const Duration(days: 365)),
                      );
                      if (pickedDate != null) {
                        final pickedTime = await showTimePicker(
                          context: modalContext,
                          initialTime: TimeOfDay.fromDateTime(_returnDate!),
                        );
                        if (pickedTime != null) {
                          setModalState(() {
                            _returnDate = DateTime(
                              pickedDate.year,
                              pickedDate.month,
                              pickedDate.day,
                              pickedTime.hour,
                              pickedTime.minute,
                            );
                          });
                        }
                      }
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        border: Border.all(color: Colors.grey.shade300),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            _returnDate != null
                                ? '${_returnDate!.year}/${_returnDate!.month.toString().padLeft(2, '0')}/${_returnDate!.day.toString().padLeft(2, '0')} ${_returnDate!.hour.toString().padLeft(2, '0')}:${_returnDate!.minute.toString().padLeft(2, '0')}'
                                : 'اختر التاريخ والوقت',
                            textDirection: TextDirection.rtl,
                          ),
                          const Icon(Icons.calendar_today, size: 20),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(modalContext),
                child: const Text("إلغاء"),
              ),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF1B4332),
                ),
                onPressed: () async {
                  final maxReturn = _borrowDate!.add(const Duration(days: 30));
                  if (_returnDate!.isAfter(maxReturn)) {
                    if (!mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text("⚠️ فترة الاستعارة لا تتجاوز شهر واحد"),
                        backgroundColor: Colors.red,
                      ),
                    );
                    return;
                  }

                  try {
                    final response = await http.post(
                      Uri.parse('http://127.0.0.1:8000/api/borrow-requests'),
                      headers: _getHeaders(),
                      body: json.encode({
                        'book_id': books[index]['book_id'],
                        'borrow_date': _borrowDate!.toIso8601String(),
                        'return_date': _returnDate!.toIso8601String(),
                      }),
                    );

                    if (!mounted) return;

                    if (response.statusCode == 200 ||
                        response.statusCode == 201) {
                      final responseData = json.decode(response.body);
                      if (responseData['success'] == true) {
                        setState(() {
                          books[index]['status'] = 'مستعار';
                          if (books[index]['quantity'] != null &&
                              books[index]['quantity'] > 0) {
                            books[index]['quantity'] =
                                books[index]['quantity'] - 1;
                          }
                        });

                        Navigator.pop(modalContext);
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text(
                              "✅ تمت الاستعارة بنجاح وتم تحديث الكمية المتاحة!",
                            ),
                            backgroundColor: Colors.green,
                          ),
                        );
                      } else {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              responseData['message'] ?? 'فشل الاستعارة',
                            ),
                            backgroundColor: Colors.red,
                          ),
                        );
                      }
                    } else if (response.statusCode == 401) {
                      _handleUnauthorized();
                    } else {
                      throw Exception('Server error: ${response.statusCode}');
                    }
                  } catch (e) {
                    if (!mounted) return;
                    print('Borrow error: $e');
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          "❌ فشل الاتصال بالسيرفر: ${e.toString()}",
                        ),
                        backgroundColor: Colors.red,
                      ),
                    );
                  }
                },
                child: const Text(
                  "تأكيد",
                  style: TextStyle(color: Colors.white),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  void _handleBuy(int index) {
    if (!isLoggedIn || _authToken == null) {
      _pendingAction = 'buy';
      _pendingBookIndex = index;
      _navigateToRegister();
      return;
    }
    _showBuyConfirmation(index);
  }

  void _showBuyConfirmation(int index) {
    final book = books[index];
    int availableStock = book['quantity'] ?? 0;
    int chosenQuantity = 1; // Default selector value

    showDialog(
      context: context,
      builder: (BuildContext dialogContext) => StatefulBuilder(
        builder: (dialogStateContext, setDialogState) {
          return AlertDialog(
            title: const Text("تأكيد الشراء", textDirection: TextDirection.rtl),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  "هل أنت متأكد من شراء كتاب:",
                  textDirection: TextDirection.rtl,
                ),
                const SizedBox(height: 8),
                Text(
                  "📚 ${book['title']}",
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                  textDirection: TextDirection.rtl,
                ),
                const SizedBox(height: 8),
                Text(
                  "💰 السعر الفردي: ${book['price']}",
                  textDirection: TextDirection.rtl,
                ),
                const SizedBox(height: 16),

                // ==================== NEW QUANTITY PICKER ELEMENT ====================
                const Text(
                  "اختر الكمية المراد شراؤها:",
                  textDirection: TextDirection.rtl,
                ),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    IconButton(
                      icon: const Icon(Icons.add_circle, color: Colors.green),
                      onPressed: chosenQuantity < availableStock
                          ? () => setDialogState(() => chosenQuantity++)
                          : null, // Disabled if exceeding physical inventory
                    ),
                    Text(
                      "$chosenQuantity",
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.remove_circle, color: Colors.red),
                      onPressed: chosenQuantity > 1
                          ? () => setDialogState(() => chosenQuantity--)
                          : null,
                    ),
                  ],
                ),
                Center(
                  child: Text(
                    "المخزون المتاح: $availableStock نسخ",
                    style: const TextStyle(fontSize: 12, color: Colors.grey),
                  ),
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext),
                child: const Text("إلغاء"),
              ),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF1B4332),
                ),
                onPressed: () async {
                  Navigator.pop(dialogContext);
                  await Future.delayed(const Duration(milliseconds: 150));

                  // ✅ CHECK IF WIDGET IS STILL MOUNTED
                  if (!mounted) return;

                  try {
                    final response = await http.post(
                      Uri.parse('http://127.0.0.1:8000/api/buy-requests'),
                      headers: _getHeaders(),
                      body: json.encode({
                        'book_id': book['book_id'],
                        'order_quantity': chosenQuantity,
                      }),
                    );

                    // ✅ CHECK AGAIN AFTER AWAIT
                    if (!mounted) return;

                    if (response.statusCode == 200 ||
                        response.statusCode == 201) {
                      final responseData = json.decode(response.body);
                      if (responseData['success'] == true) {
                        setState(() {
                          books[index]['quantity'] =
                              (books[index]['quantity'] ?? 0) - chosenQuantity;
                        });
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              "✅ تم إرسال طلب شراء $chosenQuantity نسخ بنجاح!",
                            ),
                            backgroundColor: Colors.green,
                          ),
                        );
                      } else {
                        _showErrorSnackBar(
                          responseData['message'] ?? 'فشل طلب الشراء',
                        );
                      }
                    } else if (response.statusCode == 401) {
                      _handleUnauthorized();
                    } else {
                      throw Exception('Server error: ${response.statusCode}');
                    }
                  } catch (e) {
                    if (!mounted) return; // ✅ CHECK BEFORE SHOWING ERROR
                    _showErrorSnackBar("❌ حدث خطأ: ${e.toString()}");
                  }
                },
                child: const Text(
                  "تأكيد الطلب",
                  style: TextStyle(color: Colors.white),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  void _toggleLogin() {
    if (!mounted) return; // ✅ ADD THIS
    setState(() {
      if (isLoggedIn) {
        isLoggedIn = false;
        _authToken = null;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('❌ تم تسجيل الخروج'),
            backgroundColor: Colors.red,
          ),
        );
      } else {
        _navigateToRegister();
      }
    });
  }

  // ... rest of your build method remains the same ...
  // (Keep all the build methods, _buildSearchBar, _buildBookCard, _showBookDetails, _infoRow as they are)

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: const Color(0xFFF5F5F0),
        appBar: AppBar(
          title: Column(
            children: [
              const Text(
                'مكتبة دار المعارف الحكمية',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
              if (isLoggedIn)
                Text(
                  '🔑 تم تسجيل الدخول',
                  style: const TextStyle(
                    fontSize: 10,
                    color: Colors.greenAccent,
                  ),
                ),
            ],
          ),
          centerTitle: true,
          backgroundColor: const Color(0xFF1B4332),
          elevation: 0,
          actions: [
            IconButton(
              icon: Icon(
                isLoggedIn ? Icons.logout : Icons.login,
                color: Colors.white,
              ),
              onPressed: _toggleLogin,
            ),
          ],
        ),
        body: Column(
          children: [
            _buildSearchBar(),
            Expanded(
              child: isLoading
                  ? const Center(
                      child: CircularProgressIndicator(
                        color: Color(0xFF1B4332),
                      ),
                    )
                  : (filteredBooks.isEmpty && _searchQuery.isNotEmpty)
                  ? const Center(
                      child: Text(
                        'لا توجد كتب تطابق كلمات البحث',
                        style: TextStyle(fontSize: 16),
                      ),
                    )
                  : books.isEmpty
                  ? const Center(
                      child: Text(
                        'لا توجد كتب متاحة حالياً',
                        style: TextStyle(fontSize: 16),
                      ),
                    )
                  : Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: GridView.builder(
                        gridDelegate:
                            const SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: 2,
                              childAspectRatio: 0.65,
                              crossAxisSpacing: 15,
                              mainAxisSpacing: 15,
                            ),
                        itemCount: filteredBooks.length,
                        itemBuilder: (context, index) =>
                            _buildBookCard(context, index),
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSearchBar() {
    return Container(
      padding: const EdgeInsets.all(16.0),
      color: Colors.white,
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _searchController,
                  decoration: InputDecoration(
                    hintText: 'بحث عن كتاب، مؤلف، أو كلمة مفتاحية...',
                    prefixIcon: const Icon(Icons.search),
                    suffixIcon: _searchQuery.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.clear),
                            onPressed: () {
                              setState(() {
                                _searchQuery = '';
                                _searchController.clear();
                                _keywordFilter = '';
                                filteredBooks = books;
                              });
                            },
                          )
                        : null,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    contentPadding: const EdgeInsets.symmetric(vertical: 0),
                  ),
                  onChanged: (value) {
                    setState(() {
                      _searchQuery = value;
                      _keywordFilter = value;
                    });
                    _searchByKeyword(value);
                  },
                  onSubmitted: (value) {
                    setState(() {
                      _searchQuery = value;
                      _keywordFilter = value;
                    });
                    _searchByKeyword(value);
                    _fetchBooks();
                  },
                ),
              ),
              const SizedBox(width: 10),
              Container(
                decoration: BoxDecoration(
                  color: const Color(0xFF1B4332),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: IconButton(
                  icon: const Icon(Icons.filter_list, color: Colors.white),
                  onPressed: _showFilterBottomSheet,
                ),
              ),
            ],
          ),

          if (_authorFilter.isNotEmpty ||
              _categoryFilter.isNotEmpty ||
              _keywordFilter.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 10),
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  if (_authorFilter.isNotEmpty)
                    Chip(
                      label: Text(
                        'المؤلف: $_authorFilter',
                        style: const TextStyle(fontSize: 12),
                      ),
                      onDeleted: () {
                        setState(() {
                          _authorFilter = '';
                          _authorController.clear();
                        });
                        _fetchBooks();
                      },
                    ),
                  if (_categoryFilter.isNotEmpty)
                    Chip(
                      label: Text(
                        'التصنيف: $_categoryFilter',
                        style: const TextStyle(fontSize: 12),
                      ),
                      onDeleted: () {
                        setState(() {
                          _categoryFilter = '';
                          _categoryController.clear();
                        });
                        _fetchBooks();
                      },
                    ),
                  if (_keywordFilter.isNotEmpty &&
                      _keywordFilter != _searchQuery)
                    Chip(
                      label: Text(
                        'الكلمة: $_keywordFilter',
                        style: const TextStyle(fontSize: 12),
                      ),
                      onDeleted: () {
                        setState(() {
                          _keywordFilter = '';
                          _keywordController.clear();
                        });
                        _fetchBooks();
                      },
                    ),
                  if (_searchQuery.isNotEmpty)
                    Chip(
                      label: Text(
                        'بحث: $_searchQuery',
                        style: const TextStyle(fontSize: 12),
                      ),
                      onDeleted: () {
                        setState(() {
                          _searchQuery = '';
                          _searchController.clear();
                          _keywordFilter = '';
                          filteredBooks = books;
                        });
                        _fetchBooks();
                      },
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  void _showFilterBottomSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(context).viewInsets.bottom,
          left: 20,
          right: 20,
          top: 20,
        ),
        child: Directionality(
          textDirection: TextDirection.rtl,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'تصفية النتائج',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 20),
              TextField(
                controller: _authorController,
                decoration: InputDecoration(
                  labelText: 'اسم المؤلف',
                  prefixIcon: const Icon(Icons.person),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
              const SizedBox(height: 15),
              TextField(
                controller: _categoryController,
                decoration: InputDecoration(
                  labelText: 'التصنيف',
                  prefixIcon: const Icon(Icons.category),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
              const SizedBox(height: 15),
              TextField(
                controller: _keywordController,
                decoration: InputDecoration(
                  labelText: 'كلمة مفتاحية',
                  prefixIcon: const Icon(Icons.vpn_key),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
              // Keyword suggestions in filter
              if (_availableKeywords.isNotEmpty) ...[
                const SizedBox(height: 15),
                const Text(
                  'الكلمات المفتاحية المتاحة:',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: _availableKeywords.take(10).map((keyword) {
                    return ActionChip(
                      label: Text(
                        keyword,
                        style: const TextStyle(fontSize: 12),
                      ),
                      onPressed: () {
                        setState(() {
                          _keywordController.text = keyword;
                        });
                      },
                      backgroundColor: Colors.grey[200],
                    );
                  }).toList(),
                ),
              ],
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.grey,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      onPressed: () {
                        setState(() {
                          _authorFilter = '';
                          _categoryFilter = '';
                          _keywordFilter = '';
                          _authorController.clear();
                          _categoryController.clear();
                          _keywordController.clear();
                        });
                        Navigator.pop(context);
                        _fetchBooks();
                      },
                      child: const Text(
                        'مسح الكل',
                        style: TextStyle(color: Colors.white, fontSize: 16),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF1B4332),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      onPressed: () {
                        setState(() {
                          _authorFilter = _authorController.text;
                          _categoryFilter = _categoryController.text;
                          _keywordFilter = _keywordController.text;
                        });
                        Navigator.pop(context);
                        _fetchBooks();
                      },
                      child: const Text(
                        'تطبيق',
                        style: TextStyle(color: Colors.white, fontSize: 16),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBookCard(BuildContext context, int index) {
    final book = filteredBooks[index];
    bool isBorrowed = (book['status'] ?? 'متوفر') == 'مستعار';
    int currentStock = book['quantity'] ?? 0;

    return GestureDetector(
      onTap: () => _showBookDetails(context, index),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 10,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Stack(
                children: [
                  ClipRRect(
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(12),
                    ),
                    child: Container(
                      width: double.infinity,
                      color: Colors.grey[200],
                      child: Image.network(
                        book['image'] ?? '',
                        fit: BoxFit.cover,
                        errorBuilder: (context, error, stackTrace) =>
                            const Icon(
                              Icons.book,
                              size: 50,
                              color: Colors.grey,
                            ),
                      ),
                    ),
                  ),
                  if (isBorrowed)
                    Positioned(
                      top: 0,
                      left: 0,
                      right: 0,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          vertical: 4,
                          horizontal: 8,
                        ),
                        color: Colors.red.withOpacity(0.8),
                        child: const Text(
                          "مُستعار",
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(10.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    book['title'] ?? 'بدون عنوان',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    book['author'] ?? 'مؤلف مجهول',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: Colors.grey[600], fontSize: 12),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    book['price'] ?? '0.00 \$',
                    style: TextStyle(
                      color: Colors.green[700],
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                    ),
                  ),
                  const SizedBox(height: 6),

                  // مؤشر عرض الكمية المتاحة أو نفاذ الكمية
                  Text(
                    currentStock == 0
                        ? "⚠️ غير متوفر (Out of Stock)"
                        : "المتاح: $currentStock نسخ",
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: currentStock == 0
                          ? Colors.red
                          : (currentStock <= 3
                                ? Colors.orange
                                : Colors.green[700]),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showBookDetails(BuildContext context, int index) {
    final book = filteredBooks[index];
    String status = book['status'] ?? 'متوفر';
    bool isAvailable = status == 'متوفر';

    showDialog(
      context: context,
      barrierDismissible: true,
      builder: (context) => Directionality(
        textDirection: TextDirection.rtl,
        child: Dialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ClipRRect(
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(20),
                  ),
                  child: Image.network(
                    book['image'] ?? '',
                    height: 250,
                    width: double.infinity,
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) => Container(
                      height: 200,
                      color: Colors.teal[100],
                      child: const Icon(
                        Icons.book,
                        size: 80,
                        color: Colors.teal,
                      ),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(20.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        book['title'] ?? 'العنوان',
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        'تأليف: ${book['author'] ?? 'غير معروف'}',
                        style: TextStyle(fontSize: 16, color: Colors.grey[700]),
                      ),
                      const Divider(height: 30),
                      _infoRow(
                        Icons.sell,
                        'السعر',
                        book['price'] ?? '0.00 \$',
                        isPrice: true,
                      ),
                      _infoRow(Icons.info_outline, 'الحالة', status),

                      _infoRow(
                        Icons.category,
                        'التصنيف',
                        book['category'] ?? 'عام',
                      ),
                      _infoRow(
                        Icons.tag,
                        'الكلمات المفتاحية',
                        book['keywords'] ?? 'لا يوجد',
                      ),
                      _infoRow(
                        Icons.inventory,
                        'الكمية المتاحة',
                        book['quantity']?.toString() ?? '0',
                      ),
                      const SizedBox(height: 20),
                      Row(
                        children: [
                          Expanded(
                            child: ElevatedButton(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: isAvailable
                                    ? const Color(0xFF1B4332)
                                    : Colors.grey,
                                padding: const EdgeInsets.symmetric(
                                  vertical: 12,
                                ),
                              ),
                              onPressed: isAvailable
                                  ? () {
                                      Navigator.pop(context);
                                      _handleBorrow(index);
                                    }
                                  : null,
                              child: const Text(
                                'استعارة',
                                style: TextStyle(color: Colors.white),
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: OutlinedButton(
                              style: OutlinedButton.styleFrom(
                                side: const BorderSide(
                                  color: Color(0xFF1B4332),
                                ),
                                padding: const EdgeInsets.symmetric(
                                  vertical: 12,
                                ),
                              ),
                              onPressed: () {
                                Navigator.pop(context);
                                _handleBuy(index);
                              },
                              child: const Text(
                                'طلب شراء',
                                style: TextStyle(color: Color(0xFF1B4332)),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Center(
                        child: TextButton(
                          onPressed: () => Navigator.pop(context),
                          child: const Text(
                            'إغلاق',
                            style: TextStyle(color: Colors.grey),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _infoRow(
    IconData icon,
    String label,
    String value, {
    bool isPrice = false,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: [
          Icon(icon, size: 18, color: Colors.grey[600]),
          const SizedBox(width: 10),
          Text('$label: ', style: const TextStyle(fontWeight: FontWeight.bold)),
          Expanded(
            child: Text(
              value,
              style: TextStyle(
                color: isPrice ? Colors.green[700] : Colors.black87,
                fontWeight: isPrice ? FontWeight.bold : FontWeight.normal,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
