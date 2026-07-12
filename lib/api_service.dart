import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:library_app/models/book_model.dart';

class ApiService {
  // IMPORTANT: 10.0.2.2 connects an Android Emulator to your Windows 127.0.0.1
  // If you are testing on Chrome/Web instead, change this to 127.0.0.1
  static const String baseUrl = 'http://127.0.0.1:8000/api';

  Future<Map<String, dynamic>> fetchBooks(int page, {String search = '', String category = '', String author = ''}) async {
    // Calls the Laravel route with filters
    String url = '$baseUrl/books?page=$page';
    if (search.isNotEmpty) url += '&search=$search';
    if (category.isNotEmpty) url += '&category=$category';
    if (author.isNotEmpty) url += '&author=$author';
    
    final response = await http.get(Uri.parse(url));

    if (response.statusCode == 200) {
      final Map<String, dynamic> responseData = json.decode(response.body);

      // Laravel wraps the actual books inside a 'data' array during pagination
      List<dynamic> booksJson = responseData['data'];

      // Convert the JSON list into Dart Book objects
      List<Book> books = booksJson.map((json) => Book.fromJson(json)).toList();

      return {
        'books': books,
        'last_page': responseData['last_page'] ?? 1, // Tells Flutter when to stop scrolling
      };
    } else {
      throw Exception('Failed to load books from Laravel');
    }
  }
}
