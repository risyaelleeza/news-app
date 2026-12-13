import 'dart:convert';
import 'package:http/http.dart' as http;
import 'article.dart';

class NewsApiService {
  final String apiKey = '1d5aaa1cb2dc44ceaef75c94b0a2e548';
  final String baseUrl = 'https://newsapi.org/v2/everything';

  // Added 'page' and 'pageSize' parameters to support pagination logic
  Future<List<Article>> fetchTopHeadlines({String query = 'Malaysia', int page = 1}) async {
    final String url = '$baseUrl?q=$query&page=$page&pageSize=10&apiKey=$apiKey';

    final response = await http.get(Uri.parse(url));

    if (response.statusCode == 200) {
      final Map<String, dynamic> jsonData = json.decode(response.body);
      final List<dynamic> articlesJson = jsonData['articles'];

      return articlesJson
          .map((jsonItem) => Article.fromJson(jsonItem))
          .toList();
    } else {
      throw Exception('Failed to load news');
    }
  }
}