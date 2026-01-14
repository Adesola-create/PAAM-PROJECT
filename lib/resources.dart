import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:http/http.dart' as http;
import 'package:youtube_player_flutter/youtube_player_flutter.dart';
import 'constants.dart';
import 'services/api_service.dart';
import 'services/data_manager.dart';
import 'book_reader_screen.dart';
import 'pdf_reader_screen.dart';

class ResourcesScreen extends StatelessWidget {
  final bool showBackButton;
  const ResourcesScreen({super.key, this.showBackButton = false});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: showBackButton
          ? AppBar(
              title: const Text("Resources"),
              leading: IconButton(
                icon: const Icon(Icons.arrow_back),
                onPressed: () => Navigator.pop(context),
              ),
            )
          : null,
      body: SafeArea(
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 8),
                Text(
                  "Resources",
                  style: TextStyle(
                    fontSize: 32,
                    fontWeight: FontWeight.bold,
                    color: Colors.black,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  "Access and discover new resources provided by Gallery of Revelation",
                  style: TextStyle(fontSize: 16, color: Colors.grey[600]),
                ),
                const SizedBox(height: 24),

                Container(
                  margin: const EdgeInsets.only(bottom: 16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.1),
                        blurRadius: 8,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: ListTile(
                    contentPadding: const EdgeInsets.all(20),
                    leading: Icon(
                      Icons.library_books,
                      color: primaryColor,
                      size: 36,
                    ),
                    title: const Text(
                      "Library",
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: Colors.black,
                      ),
                    ),
                    subtitle: Text(
                      "Books provided by Gallery of revelation",
                      style: TextStyle(color: Colors.grey[600], fontSize: 14),
                    ),
                    trailing: Icon(
                      Icons.arrow_forward_ios,
                      color: primaryColor,
                    ),
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const LibraryScreen(),
                      ),
                    ),
                  ),
                ),

                Container(
                  margin: const EdgeInsets.only(bottom: 16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.1),
                        blurRadius: 8,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: ListTile(
                    contentPadding: const EdgeInsets.all(20),
                    leading: Icon(
                      Icons.video_library,
                      color: primaryColor,
                      size: 36,
                    ),
                    title: const Text(
                      "Videos",
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: Colors.black,
                      ),
                    ),
                    subtitle: Text(
                      "video contents by Gallery of revelation",
                      style: TextStyle(color: Colors.grey[600], fontSize: 14),
                    ),
                    trailing: Icon(
                      Icons.arrow_forward_ios,
                      color: primaryColor,
                    ),
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const VideosScreen(),
                      ),
                    ),
                  ),
                ),

                Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.1),
                        blurRadius: 8,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  // child: ListTile(
                  //   contentPadding: const EdgeInsets.all(20),
                  //   leading: Icon(Icons.store, color: primaryColor, size: 36),
                  //   title: const Text("Marketplace", style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.black)),
                  //   subtitle: Text("Available content for download", style: TextStyle(color: Colors.grey[600], fontSize: 14)),
                  //   trailing: Icon(Icons.arrow_forward_ios, color: primaryColor),
                  //   onTap: () => Navigator.push(context, MaterialPageRoute(builder: (context) => const MarketplaceScreen())),
                  // ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class LibraryScreen extends StatefulWidget {
  const LibraryScreen({super.key});

  @override
  State<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends State<LibraryScreen> {
  final TextEditingController _searchController = TextEditingController();
  List<Map<String, dynamic>> _allBooks = [];
  List<Map<String, dynamic>> _filteredBooks = [];
  bool _isLoading = true;
  bool _hasError = false;
  String _errorMessage = '';

  @override
  void initState() {
    super.initState();
    _fetchFreeBooks();
  }

  Future<void> _fetchFreeBooks() async {
    // Load cached books first, then fetch fresh data
    await _loadCachedBooks();
    _fetchBooksFromAPI();
  }

  Future<void> _loadCachedBooks() async {
    final prefs = await SharedPreferences.getInstance();
    final cachedData = prefs.getString('cached_books');

    if (cachedData != null) {
      try {
        final data = jsonDecode(cachedData);
        if (data['data'] != null) {
          final books = List<Map<String, dynamic>>.from(data['data']);
          // Filter only free books (type = '0') and add base URL to cover images and file URLs
          final freeBooks = books.where((book) => book['type'] == '0').map((
            book,
          ) {
            if (book['cover_image'] != null &&
                !book['cover_image'].toString().startsWith('http')) {
              book['cover_image'] =
                  'https://portal.paamintl.org/${book['cover_image']}';
            }
            if (book['file_url'] != null &&
                !book['file_url'].toString().startsWith('http')) {
              book['file_url'] =
                  'https://portal.paamintl.org/${book['file_url']}';
            }
            return book;
          }).toList();

          setState(() {
            _allBooks = freeBooks;
            _filteredBooks = freeBooks;
            _isLoading = false;
          });
        }
      } catch (e) {
      }
    }

    // If no cached data, show loading
    if (_allBooks.isEmpty) {
      setState(() {
        _isLoading = true;
      });
    }
  }

  Future<void> _fetchBooksFromAPI() async {
    try {
      final response = await ApiService.fetchFreeBooks();

      if (response['status'] == 'success' && response['data'] != null) {
        final books = List<Map<String, dynamic>>.from(response['data']);
        // Filter only free books (type = '0') and add base URL to cover images and file URLs
        final freeBooks = books.where((book) => book['type'] == '0').map((
          book,
        ) {
          if (book['cover_image'] != null &&
              !book['cover_image'].toString().startsWith('http')) {
            book['cover_image'] =
                'https://portal.paamintl.org/${book['cover_image']}';
          }
          if (book['file_url'] != null &&
              !book['file_url'].toString().startsWith('http')) {
            book['file_url'] =
                'https://portal.paamintl.org/${book['file_url']}';
          }
          return book;
        }).toList();

        // Save to cache with processed URLs
        final prefs = await SharedPreferences.getInstance();
        final processedResponse = {
          'status': response['status'],
          'data': freeBooks,
        };
        await prefs.setString('cached_books', jsonEncode(processedResponse));

        // Update UI silently
        if (mounted) {
          setState(() {
            _allBooks = freeBooks;
            _filteredBooks = freeBooks;
            _isLoading = false;
            _hasError = false;
          });
        }
      } else {
        // API returned error
        if (_allBooks.isEmpty && mounted) {
          setState(() {
            _isLoading = false;
            _hasError = true;
            _errorMessage = 'Unable to load books. Please try again later.';
          });
        }
      }
    } catch (e) {
      // If API fails and we have no cached data, show error state
      if (_allBooks.isEmpty && mounted) {
        setState(() {
          _isLoading = false;
          _hasError = true;
          _errorMessage =
              'Network error. Please check your connection and try again.';
        });
      }
    }
  }

  void _filterBooks(String query) {
    setState(() {
      _filteredBooks = _allBooks
          .where(
            (book) =>
                (book['title'] ?? '').toLowerCase().contains(
                  query.toLowerCase(),
                ) ||
                (book['subtitle'] ?? '').toLowerCase().contains(
                  query.toLowerCase(),
                ),
          )
          .toList();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            title: const Text("Library"),
            bottom: PreferredSize(
              preferredSize: const Size.fromHeight(60),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: TextField(
                  controller: _searchController,
                  onChanged: _filterBooks,
                  decoration: InputDecoration(
                    hintText: "Search books...",
                    prefixIcon: const Icon(Icons.search),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    filled: true,
                    fillColor: Colors.white,
                  ),
                ),
              ),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.all(16),
            sliver: _isLoading
                ? SliverFillRemaining(
                    child: Center(
                      child: CircularProgressIndicator(color: primaryColor),
                    ),
                  )
                : _hasError
                ? SliverFillRemaining(child: _buildErrorState())
                : _filteredBooks.isEmpty
                ? SliverFillRemaining(child: _buildEmptyState())
                : SliverGrid(
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          childAspectRatio: 0.7,
                          crossAxisSpacing: 16,
                          mainAxisSpacing: 16,
                        ),
                    delegate: SliverChildBuilderDelegate((context, index) {
                      final book = _filteredBooks[index];
                      return _buildBookCard(
                        book['title'] ?? 'Unknown Title',
                        book['subtitle'] ?? 'No description',
                        book['cover_image'] ?? '',
                        () => _openBook(context, book),
                      );
                    }, childCount: _filteredBooks.length),
                  ),
          ),
        ],
      ),
    );
  }

  void _showBookOptions(BuildContext context, Map<String, dynamic> book) {
    showModalBottomSheet(
      context: context,
      builder: (context) => Container(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              book['title'] ?? 'Unknown Title',
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text(
              'by ${book['author'] ?? 'Unknown Author'}',
              style: TextStyle(color: Colors.grey[600]),
            ),
            const SizedBox(height: 20),
            ListTile(
              leading: Icon(Icons.book_online, color: primaryColor),
              title: const Text("Read Book"),
              onTap: () {
                Navigator.pop(context);
                try {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => PDFReaderScreen(book: book),
                    ),
                  );
                } catch (e) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Error opening book: $e')),
                  );
                }
              },
            ),
          ],
        ),
      ),
    );
  }

  void _openBook(BuildContext context, Map<String, dynamic> book) {
    // Decide reader based on available file URL or content
    final fileUrl = (book['file_url'] ?? book['pdf_url'] ?? '').toString();

    if (fileUrl.toLowerCase().endsWith('.pdf')) {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (context) => PDFReaderScreen(book: book)),
      );
    } else {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (context) => BookReaderScreen(book: book)),
      );
    }
  }

  Widget _buildBookCard(
    String title,
    String subtitle,
    String coverImage,
    VoidCallback onTap,
  ) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.1),
              blurRadius: 8,
              offset: Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              flex: 3,
              child: Container(
                width: double.infinity,
                decoration: BoxDecoration(
                  color: Colors.grey[200],
                  borderRadius: BorderRadius.vertical(top: Radius.circular(12)),
                ),
                child: coverImage.isNotEmpty
                    ? ClipRRect(
                        borderRadius: BorderRadius.vertical(
                          top: Radius.circular(12),
                        ),
                        child: Image.network(
                          coverImage,
                          fit: BoxFit.cover,
                          errorBuilder: (context, error, stackTrace) {
                            return Icon(
                              Icons.book,
                              size: 50,
                              color: Colors.grey,
                            );
                          },
                        ),
                      )
                    : Icon(Icons.book, size: 50, color: Colors.grey),
              ),
            ),
            Expanded(
              flex: 2,
              child: Padding(
                padding: EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: Colors.black87,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    SizedBox(height: 4),
                    Text(
                      subtitle,
                      style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.library_books_outlined, size: 80, color: Colors.grey[400]),
          SizedBox(height: 16),
          Text(
            'No Books Available',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: Colors.grey[600],
            ),
          ),
          SizedBox(height: 8),
          Text(
            'There are currently no books in the library.\nCheck back later for new additions.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 14, color: Colors.grey[500]),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.error_outline, size: 80, color: Colors.grey[400]),
          SizedBox(height: 16),
          Text(
            'Oops! Something went wrong',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: Colors.grey[600],
            ),
          ),
          SizedBox(height: 8),
          Text(
            _errorMessage,
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 14, color: Colors.grey[500]),
          ),
          SizedBox(height: 20),
          ElevatedButton(
            onPressed: () {
              setState(() {
                _isLoading = true;
                _hasError = false;
              });
              _fetchBooksFromAPI();
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: primaryColor,
              padding: EdgeInsets.symmetric(horizontal: 24, vertical: 12),
            ),
            child: Text('Try Again', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }
}

class VideosScreen extends StatefulWidget {
  const VideosScreen({super.key});

  @override
  State<VideosScreen> createState() => _VideosScreenState();
}

class _VideosScreenState extends State<VideosScreen> {
  final TextEditingController _searchController = TextEditingController();
  List<Map<String, dynamic>> _allVideos = [];
  List<Map<String, dynamic>> _filteredVideos = [];
  bool _isLoading = true;
  bool _hasError = false;
  late DataManager _dataManager;

  @override
  void initState() {
    super.initState();
    _initializeData();
  }

  Future<void> _initializeData() async {
    _dataManager = DataManager.instance;
    await _fetchVideos();
  }

  Future<void> _fetchVideos() async {
    // Load cached data first
    await _loadCachedVideos();

    // Then fetch fresh data silently
    _fetchVideosFromAPI();
  }

  Future<void> _loadCachedVideos() async {
    final prefs = await SharedPreferences.getInstance();
    final cachedData = prefs.getString('cached_videos');

    if (cachedData != null) {
      try {
        final data = jsonDecode(cachedData);
        if (data['data'] != null) {
          final List<dynamic> videosData = data['data'];
          _allVideos = videosData
              .map(
                (video) => {
                  'id': video['id'],
                  'title': video['title'] ?? 'Unknown Title',
                  'subtitle': video['subtitle'] ?? '',
                  'file_url': video['file_url'] ?? '',
                  'author': video['author'] ?? 'Unknown',
                  'cover_image': video['cover_image'],
                },
              )
              .toList();
          _filteredVideos = List.from(_allVideos);

          if (mounted) {
            setState(() {
              _isLoading = false;
            });
          }
        }
      } catch (e) {
      }
    }

    // If no cached data, keep loading state
    if (_allVideos.isEmpty) {
      if (mounted) setState(() => _isLoading = true);
    }
  }

  Future<void> _fetchVideosFromAPI() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final apiKey = prefs.getString('apikey');
      
      final uri = Uri.parse('https://v1.paamintl.org/user').replace(
        queryParameters: {
          'endpoint': 'selectentry',
          'table': 'videos',
        },
      );
      final response = await http.get(
        uri,
        headers: {
          'Authorization': apiKey ?? '',
        },
      ).timeout(Duration(seconds: 10));
      
      // print('Videos API Response Status: ${response.statusCode}');
      // print('Videos API Response Body: ${response.body}');
      
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['status'] == 'success' && data['data'] != null) {
          final List<dynamic> videosData = data['data'];
          final newVideos = videosData.map((video) => {
            'id': video['id'],
            'title': video['title'] ?? 'Unknown Title',
            'subtitle': video['subtitle'] ?? '',
            'file_url': video['file_url'] ?? '',
            'author': video['author'] ?? 'Unknown',
            'cover_image': video['cover_image'] != null ? 'https://portal.paamintl.org/${video['cover_image']}' : '',
          }).toList();
          
          // Save to cache with processed URLs and timestamp
          final processedData = {
            'status': data['status'],
            'data': newVideos
          };
          await prefs.setString('cached_videos', jsonEncode(processedData));
          await prefs.setString('cached_videos_time', DateTime.now().toIso8601String());
          
          // Update silently if UI is already loaded
          if (mounted) {
            setState(() {
              _allVideos = newVideos;
              _filteredVideos = List.from(_allVideos);
              _isLoading = false;
            });
          }
        }
      }
    } catch (e) {
      // If API fails and we have no cached data, show error state
      if (_allVideos.isEmpty && mounted) {
        setState(() {
          _isLoading = false;
          _hasError = true;
        });
      }
    }
  }

  Future<void> _loadCachedVideosOnly() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final cachedData = prefs.getString('cached_videos');

      if (cachedData != null) {
        final data = jsonDecode(cachedData);
        if (data['data'] != null) {
          final List<dynamic> videosData = data['data'];
          final videos = videosData
              .map(
                (video) => {
                  'id': video['id'],
                  'title': video['title'] ?? 'Unknown Title',
                  'subtitle': video['subtitle'] ?? '',
                  'file_url': video['file_url'] ?? '',
                  'author': video['author'] ?? 'Unknown',
                  'cover_image': video['cover_image'] ?? '',
                },
              )
              .toList();

          if (mounted) {
            setState(() {
              _allVideos = videos;
              _filteredVideos = List.from(videos);
              _isLoading = false;
              _hasError = false;
            });
          }
          return;
        }
      }

      // No cached data — end loading state
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoading = false;
          _hasError = true;
        });
      }
    }
  }

  void _filterVideos(String query) {
    setState(() {
      _filteredVideos = _allVideos
          .where(
            (video) =>
                (video['title'] ?? '').toLowerCase().contains(
                  query.toLowerCase(),
                ) ||
                (video['subtitle'] ?? '').toLowerCase().contains(
                  query.toLowerCase(),
                ),
          )
          .toList();
    });
  }

  void _playVideo(Map<String, dynamic> video) {
    showDialog(
      context: context,
      builder: (context) => VideoPlayerModal(video: video),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            title: const Text("Videos"),
            bottom: PreferredSize(
              preferredSize: const Size.fromHeight(60),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: TextField(
                  controller: _searchController,
                  onChanged: _filterVideos,
                  decoration: InputDecoration(
                    hintText: "Search videos...",
                    prefixIcon: const Icon(Icons.search),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    filled: true,
                    fillColor: Colors.white,
                  ),
                ),
              ),
            ),
          ),
          _isLoading
              ? SliverFillRemaining(
                  child: Center(
                    child: CircularProgressIndicator(color: primaryColor),
                  ),
                )
              : _filteredVideos.isEmpty
              ? SliverFillRemaining(
                  child: Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.video_library_outlined,
                          size: 80,
                          color: Colors.grey[400],
                        ),
                        SizedBox(height: 16),
                        Text(
                          'No Videos Available',
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                            color: Colors.grey[600],
                          ),
                        ),
                        SizedBox(height: 8),
                        Text(
                          'Unable to load videos. Please check your connection and try again.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 14,
                            color: Colors.grey[500],
                          ),
                        ),
                        SizedBox(height: 20),
                        ElevatedButton(
                          onPressed: () {
                            setState(() {
                              _isLoading = true;
                            });
                            _fetchVideosFromAPI();
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: primaryColor,
                            padding: EdgeInsets.symmetric(
                              horizontal: 24,
                              vertical: 12,
                            ),
                          ),
                          child: Text(
                            'Try Again',
                            style: TextStyle(color: Colors.white),
                          ),
                        ),
                      ],
                    ),
                  ),
                )
              : SliverList(
                  delegate: SliverChildBuilderDelegate((context, index) {
                    final video = _filteredVideos[index];
                    return Container(
                      margin: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.1),
                            blurRadius: 4,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: ListTile(
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 8,
                        ),
                        leading: Container(
                          width: 80,
                          height: 60,
                          decoration: BoxDecoration(
                            color: primaryColor.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Icon(
                            Icons.video_library,
                            color: primaryColor,
                            size: 30,
                          ),
                        ),
                        title: Text(
                          video['title'] ?? 'Unknown Title',
                          style: const TextStyle(
                            fontWeight: FontWeight.w600,
                            fontSize: 16,
                          ),
                        ),
                        subtitle: Text(
                          video['subtitle'] ??
                              'by ${video['author'] ?? 'Unknown'}',
                          style: TextStyle(color: Colors.grey[600]),
                        ),
                        trailing: Icon(
                          Icons.play_circle_fill,
                          color: primaryColor,
                          size: 32,
                        ),
                        onTap: () => _playVideo(video),
                      ),
                    );
                  }, childCount: _filteredVideos.length),
                ),
        ],
      ),
    );
  }
}
class VideoPlayerModal extends StatefulWidget {
  final Map<String, dynamic> video;

  const VideoPlayerModal({super.key, required this.video});

  @override
  State<VideoPlayerModal> createState() => _VideoPlayerModalState();
}

class _VideoPlayerModalState extends State<VideoPlayerModal> {
  String? _getYouTubeVideoId(String url) {
    final regex = RegExp(
      r'(?:youtube\.com\/watch\?v=|youtu\.be\/)([a-zA-Z0-9_-]+)',
    );
    final match = regex.firstMatch(url);
    return match?.group(1);
  }

  @override
  Widget build(BuildContext context) {
    final videoId = _getYouTubeVideoId(widget.video['file_url'] ?? '');

    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: Column(
          children: [
            Container(
              padding: EdgeInsets.all(16),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      widget.video['title'] ?? 'Video',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: Icon(Icons.close, color: Colors.white),
                  ),
                ],
              ),
            ),
            Expanded(
              child: videoId != null
                  ? YoutubePlayer(
                      controller: YoutubePlayerController(
                        initialVideoId: videoId,
                        flags: YoutubePlayerFlags(
                          autoPlay: true,
                          mute: false,
                          enableCaption: true,
                          loop: false,
                        ),
                      ),
                      showVideoProgressIndicator: true,
                      progressIndicatorColor: primaryColor,
                      progressColors: ProgressBarColors(
                        playedColor: primaryColor,
                        handleColor: primaryColor,
                      ),
                    )
                  : Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.error_outline,
                            size: 60,
                            color: Colors.grey,
                          ),
                          SizedBox(height: 16),
                          Text(
                            'Video not available',
                            style: TextStyle(
                              fontSize: 16,
                              color: Colors.grey[400],
                            ),
                          ),
                        ],
                      ),
                    ),
            ),
            if (widget.video['subtitle']?.isNotEmpty == true)
              Container(
                width: double.infinity,
                padding: EdgeInsets.all(16),
                child: Text(
                  widget.video['subtitle'],
                  style: TextStyle(fontSize: 14, color: Colors.grey[400]),
                  textAlign: TextAlign.center,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class FullScreenVideoPlayer extends StatelessWidget {
  final Map<String, dynamic> video;

  const FullScreenVideoPlayer({super.key, required this.video});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      video['title'] ?? 'Unknown Title',
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close, color: Colors.white),
                  ),
                ],
              ),
            ),
            Expanded(
              child: Container(
                color: Colors.grey[900],
                child: Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.play_circle_fill,
                        color: primaryColor,
                        size: 120,
                      ),
                      const SizedBox(height: 16),
                      const Text(
                        "Full Screen Video Player",
                        style: TextStyle(color: Colors.white, fontSize: 18),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class MarketplaceScreen extends StatefulWidget {
  const MarketplaceScreen({super.key});

  @override
  State<MarketplaceScreen> createState() => _MarketplaceScreenState();
}

class _MarketplaceScreenState extends State<MarketplaceScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final TextEditingController _searchController = TextEditingController();

  List<Map<String, dynamic>> _allBooks = [];
  List<Map<String, dynamic>> _filteredBooks = [];
  bool _isLoading = true;
  late DataManager _dataManager;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _initializeData();
  }

  Future<void> _initializeData() async {
    _dataManager = DataManager.instance;
    await _fetchPremiumBooks();
  }

  Future<void> _fetchPremiumBooks() async {
    // Only show empty state to prevent rate limiting
    setState(() {
      _allBooks = [];
      _filteredBooks = [];
      _isLoading = false;
    });
  }

  void _filterBooks(String query) {
    setState(() {
      _filteredBooks = _allBooks
          .where(
            (book) =>
                (book['title'] ?? '').toLowerCase().contains(
                  query.toLowerCase(),
                ) ||
                (book['subtitle'] ?? '').toLowerCase().contains(
                  query.toLowerCase(),
                ),
          )
          .toList();
    });
  }

  @override
  Widget build(BuildContext context) {
    final purchasedBooks = <Map<String, dynamic>>[];
    final availableBooks = _filteredBooks;

    return Scaffold(
      body: NestedScrollView(
        headerSliverBuilder: (context, innerBoxIsScrolled) => [
          SliverAppBar(
            title: const Text("Marketplace"),
            bottom: PreferredSize(
              preferredSize: const Size.fromHeight(110),
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: TextField(
                      controller: _searchController,
                      onChanged: _filterBooks,
                      decoration: InputDecoration(
                        hintText: "Search marketplace...",
                        prefixIcon: const Icon(Icons.search),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        filled: true,
                        fillColor: Colors.white,
                      ),
                    ),
                  ),
                  TabBar(
                    controller: _tabController,
                    tabs: const [
                      Tab(text: "Available"),
                      Tab(text: "Purchased"),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
        body: _isLoading
            ? Center(child: CircularProgressIndicator(color: primaryColor))
            : TabBarView(
                controller: _tabController,
                children: [
                  _buildBookGrid(availableBooks, false),
                  _buildBookGrid(purchasedBooks, true),
                ],
              ),
      ),
    );
  }

  Widget _buildBookGrid(List<Map<String, dynamic>> books, bool isPurchased) {
    return GridView.builder(
      padding: const EdgeInsets.all(16),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        childAspectRatio: 0.7,
        crossAxisSpacing: 16,
        mainAxisSpacing: 16,
      ),
      itemCount: books.length,
      itemBuilder: (context, index) {
        final book = books[index];
        return Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: primaryColor, width: 2),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.1),
                blurRadius: 4,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                flex: 3,
                child: Container(
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(12),
                    ),
                  ),
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      (book['cover_image'] ?? '').isNotEmpty
                          ? ClipRRect(
                              borderRadius: BorderRadius.vertical(
                                top: Radius.circular(12),
                              ),
                              child: Image.network(
                                book['cover_image'],
                                fit: BoxFit.cover,
                                width: double.infinity,
                                height: double.infinity,
                                errorBuilder: (context, error, stackTrace) {
                                  return Icon(
                                    Icons.book,
                                    size: 60,
                                    color: primaryColor,
                                  );
                                },
                              ),
                            )
                          : Icon(Icons.book, size: 60, color: primaryColor),
                      if (isPurchased)
                        Positioned(
                          top: 8,
                          right: 8,
                          child: Container(
                            padding: const EdgeInsets.all(4),
                            decoration: BoxDecoration(
                              color: primaryColor,
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.check,
                              color: Colors.white,
                              size: 16,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              Expanded(
                flex: 2,
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        book['title'] ?? 'Unknown Title',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const Spacer(),
                      if (isPurchased)
                        GestureDetector(
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) =>
                                    BookReaderScreen(book: book),
                              ),
                            );
                          },
                          child: Container(
                            width: double.infinity,
                            padding: const EdgeInsets.symmetric(vertical: 8),
                            decoration: BoxDecoration(
                              color: primaryColor,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: const Text(
                              "Read",
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        )
                      else
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              "\$${book['price'] ?? '0.00'}",
                              style: TextStyle(
                                color: primaryColor,
                                fontWeight: FontWeight.bold,
                                fontSize: 16,
                              ),
                            ),
                            GestureDetector(
                              onTap: () {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      '${book['title']} purchased!',
                                    ),
                                  ),
                                );
                              },
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: primaryColor,
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: const Text(
                                  "Buy",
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
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
