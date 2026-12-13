import 'dart:convert';
import 'package:flutter/material.dart';
import 'article.dart';
import 'news_api_service.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  runApp(NewsApp());
}

class NewsApp extends StatefulWidget {
  @override
  State<NewsApp> createState() => _NewsAppAppState();
}

class _NewsAppAppState extends State<NewsApp> {
  // Theme State Controller
  ThemeMode _themeMode = ThemeMode.light;

  void toggleTheme(bool isDark) {
    setState(() {
      _themeMode = isDark ? ThemeMode.dark : ThemeMode.light;
    });
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'News App Lab',
      debugShowCheckedModeBanner: false,
      // Extension: Configured light and dark branding environments
      theme: ThemeData(
        brightness: Brightness.light,
        primarySwatch: Colors.blue,
        useMaterial3: true,
      ),
      darkTheme: ThemeData(
        brightness: Brightness.dark,
        useMaterial3: true,
      ),
      themeMode: _themeMode,
      home: NewsHomePage(onThemeChanged: toggleTheme, currentMode: _themeMode),
    );
  }
}

class NewsHomePage extends StatefulWidget {
  final Function(bool) onThemeChanged;
  final ThemeMode currentMode;

  const NewsHomePage({Key? key, required this.onThemeChanged, required this.currentMode}) : super(key: key);

  @override
  _NewsHomePageState createState() => _NewsHomePageState();
}

class _NewsHomePageState extends State<NewsHomePage> {
  final NewsApiService newsApiService = NewsApiService();
  final TextEditingController _searchController = TextEditingController();
  final ScrollController _scrollController = ScrollController();

  List<Article> _articles = [];
  bool _isLoading = false;
  bool _isLoadMoreRunning = false;
  String _errorMessage = '';

  // Pagination State Trackers
  int _currentPage = 1;
  bool _hasNextPage = true;

  @override
  void initState() {
    super.initState();
    _loadLocalCacheAndFetch();

    // Extension: List scroll position event listener to handle lazy-load pagination
    _scrollController.addListener(() {
      if (_scrollController.position.pixels >= _scrollController.position.maxScrollExtent - 200) {
        _loadMoreArticles();
      }
    });
  }

  // Extension: Local Storage Initializer (Loads immediate cached layout when offline)
  Future<void> _loadLocalCacheAndFetch() async {
    setState(() { _isLoading = true; _errorMessage = ''; });

    final prefs = await SharedPreferences.getInstance();
    final String? cachedData = prefs.getString('news_cache');

    if (cachedData != null) {
      final List<dynamic> decodedJson = json.decode(cachedData);
      setState(() {
        _articles = decodedJson.map((item) => Article.fromJson(item)).toList();
        _isLoading = false;
      });
    }

    // Simultaneously request updated dynamic data stream from server
    _fetchInitialArticles();
  }

  Future<void> _fetchInitialArticles() async {
    try {
      _currentPage = 1;
      _hasNextPage = true;
      String query = _searchController.text.trim().isEmpty ? 'Malaysia' : _searchController.text.trim();

      final fetchedArticles = await newsApiService.fetchTopHeadlines(query: query, page: _currentPage);

      setState(() {
        _articles = fetchedArticles;
        _isLoading = false;
      });

      // Write newly retrieved remote updates down to disk for future offline cache launches
      final prefs = await SharedPreferences.getInstance();
      final serializedList = _articles.map((a) => {
        'title': a.title,
        'description': a.description,
        'urlToImage': a.urlToImage,
        'url': a.url,
      }).toList();
      await prefs.setString('news_cache', json.encode(serializedList));

    } catch (e) {
      if (_articles.isEmpty) {
        setState(() {
          _errorMessage = "Network Error. Check internet connection.";
          _isLoading = false;
        });
      }
    }
  }

  // Extension: Incremental Page Fetcher (Pagination execution)
  Future<void> _loadMoreArticles() async {
    if (_isLoadMoreRunning || _isLoading || !_hasNextPage) return;

    setState(() { _isLoadMoreRunning = true; });
    _currentPage++;

    try {
      String query = _searchController.text.trim().isEmpty ? 'Malaysia' : _searchController.text.trim();
      final extraArticles = await newsApiService.fetchTopHeadlines(query: query, page: _currentPage);

      if (extraArticles.isNotEmpty) {
        setState(() {
          _articles.addAll(extraArticles);
        });
      } else {
        setState(() { _hasNextPage = false; });
      }
    } catch (e) {
      debugPrint("No more pages available or connection timed out.");
    }

    setState(() { _isLoadMoreRunning = false; });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Malaysia News Hub'),
        actions: [
          // Extension: Quick Theme Selector Icon Switch inside the bar
          IconButton(
            icon: Icon(widget.currentMode == ThemeMode.dark ? Icons.light_mode : Icons.dark_mode),
            onPressed: () {
              widget.onThemeChanged(widget.currentMode == ThemeMode.light);
            },
          )
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(60.0),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 8.0),
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'Search keywords...',
                prefixIcon: const Icon(Icons.search),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(30.0)),
                filled: true,
                contentPadding: const EdgeInsets.symmetric(vertical: 0),
              ),
              onSubmitted: (_) => _fetchInitialArticles(),
            ),
          ),
        ),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _errorMessage.isNotEmpty && _articles.isEmpty
          ? Center(child: Text(_errorMessage))
          : Column(
        children: [
          Expanded(
            child: ListView.builder(
              controller: _scrollController, // List links to positions controller
              itemCount: _articles.length,
              itemBuilder: (context, index) {
                return NewsArticleTile(article: _articles[index]);
              },
            ),
          ),
          // Visual indicator at the bottom edge while fetching trailing pages
          if (_isLoadMoreRunning)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 10),
              child: Center(child: CircularProgressIndicator()),
            ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _searchController.dispose();
    super.dispose();
  }
}

class NewsArticleTile extends StatelessWidget {
  final Article article;
  const NewsArticleTile({Key? key, required this.article}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 6.0),
      child: ListTile(
        contentPadding: const EdgeInsets.all(10.0),
        leading: ClipRRect(
          borderRadius: BorderRadius.circular(8.0),
          child: CachedNetworkImage(
            imageUrl: article.urlToImage,
            width: 90,
            height: 90,
            fit: BoxFit.cover,
            placeholder: (context, url) => const SizedBox(width: 90, child: Center(child: CircularProgressIndicator())),
            errorWidget: (context, url, error) => const SizedBox(width: 90, child: Center(child: Icon(Icons.broken_image))),
          ),
        ),
        title: Text(article.title, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.bold)),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 4.0),
          child: Text(article.description, maxLines: 2, overflow: TextOverflow.ellipsis),
        ),
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => DetailedArticleScreen(article: article)),
          );
        },
      ),
    );
  }
}

class DetailedArticleScreen extends StatelessWidget {
  final Article article;
  const DetailedArticleScreen({Key? key, required this.article}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Article Details')),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            CachedNetworkImage(
              imageUrl: article.urlToImage,
              width: double.infinity,
              height: 230,
              fit: BoxFit.cover,
              errorWidget: (context, url, error) => Container(color: Colors.grey, height: 230, child: Icon(Icons.broken_image, size: 50, color: Colors.white)),
            ),
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(article.title, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                  const Divider(height: 24),
                  Text(article.description, style: const TextStyle(fontSize: 16, height: 1.5)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}