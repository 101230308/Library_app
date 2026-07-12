class Book {
  final int bookId;
  final String booktitle;
  final String bookDescription;
  final int quantity;
  final String image;
  final int bookPrice;
  final String author;
  final String category;
  final String keywords;
  final String publisher;
  final String status;

  Book({
    required this.bookId,
    required this.booktitle,
    required this.bookDescription,
    required this.quantity,
    required this.image,
    required this.bookPrice,
    required this.author,
    required this.category,
    required this.keywords,
    required this.publisher,
    required this.status,
  });

  factory Book.fromJson(Map<String, dynamic> json) {
    return Book(
      bookId: json['book_id'] as int? ?? 0,
      booktitle: json['book_title'] as String? ?? '',
      bookDescription: json['book_description'] as String? ?? '',
      quantity: json['quantity'] as int? ?? 0,
      image: json['image'] as String? ?? '',
      bookPrice: json['book_price'] as int? ?? 0,
      author: json['author'] as String? ?? '',
      category: json['category'] as String? ?? '',
      keywords: json['keywords'] as String? ?? '',
      publisher: json['publisher'] as String? ?? '',
      status: json['status'] as String? ?? '',
    );
  }
  String get formattedPrice {
    return '₹${bookPrice.toString()}';
  }

  String? get fullImageUrl {
    if (image == null || image.isEmpty) {
      return null;
    }
    return 'http://127.0.0.1:8000/storage/$image';
  }
}
