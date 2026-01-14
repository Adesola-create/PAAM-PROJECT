// import 'package:flutter/material.dart';
// import 'package:paam/constants.dart';
// import 'package:youtube_player_flutter/youtube_player_flutter.dart';

// class ResourcesScreen extends StatefulWidget {
//   const ResourcesScreen({super.key});

//   @override
//   _ResourcesScreenState createState() => _ResourcesScreenState();
// }

// class _ResourcesScreenState extends State<ResourcesScreen> with TickerProviderStateMixin {
//   late TabController _tabController;

//   final List<Map<String, String>> freeBooks = [
//   {
//     "title": "Pride and Prejudice",
//     "cover": "https://www.gutenberg.org/cache/epub/1342/pg1342.cover.medium.jpg",
//     "pdf": "https://www.gutenberg.org/files/1342/1342-pdf.pdf"
//   },
//   {
//     "title": "The Adventures of Sherlock Holmes",
//     "cover": "https://www.gutenberg.org/cache/epub/1661/pg1661.cover.medium.jpg",
//     "pdf": "https://www.gutenberg.org/files/1661/1661-pdf.pdf"
//   },
//   {
//     "title": "Frankenstein",
//     "cover": "https://www.gutenberg.org/cache/epub/84/pg84.cover.medium.jpg",
//     "pdf": "https://www.gutenberg.org/files/84/84-pdf.pdf"
//   },
//   {
//     "title": "Moby Dick",
//     "cover": "https://www.gutenberg.org/cache/epub/2701/pg2701.cover.medium.jpg",
//     "pdf": "https://www.gutenberg.org/files/2701/2701-pdf.pdf"
//   },
//   {
//     "title": "A Tale of Two Cities",
//     "cover": "https://www.gutenberg.org/cache/epub/98/pg98.cover.medium.jpg",
//     "pdf": "https://www.gutenberg.org/files/98/98-pdf.pdf"
//   },
//   {
//     "title": "The Picture of Dorian Gray",
//     "cover": "https://www.gutenberg.org/cache/epub/174/pg174.cover.medium.jpg",
//     "pdf": "https://www.gutenberg.org/files/174/174-pdf.pdf"
//   },
//   {
//     "title": "The Time Machine",
//     "cover": "https://www.gutenberg.org/cache/epub/35/pg35.cover.medium.jpg",
//     "pdf": "https://www.gutenberg.org/files/35/35-pdf.pdf"
//   },
//   {
//     "title": "Dracula",
//     "cover": "https://www.gutenberg.org/cache/epub/345/pg345.cover.medium.jpg",
//     "pdf": "https://www.gutenberg.org/files/345/345-pdf.pdf"
//   },
//   {
//     "title": "Les Misérables (Vol. 1)",
//     "cover": "https://www.gutenberg.org/cache/epub/135/pg135.cover.medium.jpg",
//     "pdf": "https://www.gutenberg.org/files/135/135-pdf.pdf"
//   },
//   {
//     "title": "The Count of Monte Cristo",
//     "cover": "https://www.gutenberg.org/cache/epub/1184/pg1184.cover.medium.jpg",
//     "pdf": "https://www.gutenberg.org/files/1184/1184-pdf.pdf"
//   },
// ];

// final List<Map<String, String>> freeVideos = [
//   {
//     "title": "How to Read More Books",
//     "cover": "https://img.youtube.com/vi/lxM8h3P2vJc/0.jpg",
//     "youtubeId": "lxM8h3P2vJc"
//   },
//   {
//     "title": "Top 10 Must-Read Classics",
//     "cover": "https://img.youtube.com/vi/1xV8z5kU5Ew/0.jpg",
//     "youtubeId": "1xV8z5kU5Ew"
//   },
//   {
//     "title": "How to Build a Reading Habit",
//     "cover": "https://img.youtube.com/vi/Gt9O4l3jz9s/0.jpg",
//     "youtubeId": "Gt9O4l3jz9s"
//   },
//   {
//     "title": "10 Books You Must Read Before You Die",
//     "cover": "https://img.youtube.com/vi/ABFJ5v0o0yM/0.jpg",
//     "youtubeId": "ABFJ5v0o0yM"
//   },
//   {
//     "title": "Speed Reading Techniques",
//     "cover": "https://img.youtube.com/vi/Vn38O5NfD7s/0.jpg",
//     "youtubeId": "Vn38O5NfD7s"
//   },
//   {
//     "title": "Why You Should Read Every Day",
//     "cover": "https://img.youtube.com/vi/t2gc8XEqS3E/0.jpg",
//     "youtubeId": "t2gc8XEqS3E"
//   },
//   {
//     "title": "5 Books That Changed My Life",
//     "cover": "https://img.youtube.com/vi/j2qkg0Lbn14/0.jpg",
//     "youtubeId": "j2qkg0Lbn14"
//   },
//   {
//     "title": "Best Book Summaries",
//     "cover": "https://img.youtube.com/vi/5zYI1Xo4RzE/0.jpg",
//     "youtubeId": "5zYI1Xo4RzE"
//   },
//   {
//     "title": "How to Choose Books You'll Love",
//     "cover": "https://img.youtube.com/vi/KkbT1VQ2D2A/0.jpg",
//     "youtubeId": "KkbT1VQ2D2A"
//   },
//   {
//     "title": "Books vs Audiobooks",
//     "cover": "https://img.youtube.com/vi/4rY5dXzj0kE/0.jpg",
//     "youtubeId": "4rY5dXzj0kE"
//   },
// ];

// final List<Map<String, String>> marketBooks = [
//   {
//     "title": "Atomic Habits",
//     "cover": "https://m.media-amazon.com/images/I/81bGKUa1e0L._AC_UF1000,1000_QL80_.jpg",
//     "pdf": "assets/atomic_habits.pdf",
//     "price": "₦4500"
//   },
//   {
//     "title": "Rich Dad Poor Dad",
//     "cover": "https://m.media-amazon.com/images/I/81bsw6fnUiL._AC_UF1000,1000_QL80_.jpg",
//     "pdf": "assets/rich_dad_poor_dad.pdf",
//     "price": "₦5000"
//   },
//   {
//     "title": "The 48 Laws of Power",
//     "cover": "https://m.media-amazon.com/images/I/71aG+xDKSYL._AC_UF1000,1000_QL80_.jpg",
//     "pdf": "assets/48_laws_of_power.pdf",
//     "price": "₦6000"
//   },
//   {
//     "title": "Think and Grow Rich",
//     "cover": "https://m.media-amazon.com/images/I/71UypkUjStL._AC_UF1000,1000_QL80_.jpg",
//     "pdf": "assets/think_and_grow_rich.pdf",
//     "price": "₦3500"
//   },
//   {
//     "title": "The Subtle Art of Not Giving a F*ck",
//     "cover": "https://m.media-amazon.com/images/I/71QKQ9mwV7L._AC_UF1000,1000_QL80_.jpg",
//     "pdf": "assets/subtle_art.pdf",
//     "price": "₦4000"
//   },
//   {
//     "title": "Can't Hurt Me",
//     "cover": "https://m.media-amazon.com/images/I/71dqA3v1L7L._AC_UF1000,1000_QL80_.jpg",
//     "pdf": "assets/cant_hurt_me.pdf",
//     "price": "₦5500"
//   },
//   {
//     "title": "Deep Work",
//     "cover": "https://m.media-amazon.com/images/I/71g2ednj0JL._AC_UF1000,1000_QL80_.jpg",
//     "pdf": "assets/deep_work.pdf",
//     "price": "₦4200"
//   },
//   {
//     "title": "The Psychology of Money",
//     "cover": "https://m.media-amazon.com/images/I/71g2ednj0JL._AC_UF1000,1000_QL80_.jpg",
//     "pdf": "assets/psychology_of_money.pdf",
//     "price": "₦4800"
//   },
//   {
//     "title": "Start With Why",
//     "cover": "https://m.media-amazon.com/images/I/71g2ednj0JL._AC_UF1000,1000_QL80_.jpg",
//     "pdf": "assets/start_with_why.pdf",
//     "price": "₦4300"
//   },
//   {
//     "title": "The 7 Habits of Highly Effective People",
//     "cover": "https://m.media-amazon.com/images/I/71g2ednj0JL._AC_UF1000,1000_QL80_.jpg",
//     "pdf": "assets/7_habits.pdf",
//     "price": "₦5000"
//   },
// ];

//   @override
//   void initState() {
//     super.initState();
//     _tabController = TabController(length: 2, vsync: this);
//   }

//   void _openPdfModal(String title, String pdfPath) {
//     showDialog(
//       context: context,
//       builder: (context) => Dialog(
//         insetPadding: EdgeInsets.zero,
//         child: Scaffold(
//           appBar: AppBar(
//             backgroundColor: primaryColor,
//             title: Text(title, style: const TextStyle(color: Colors.white)),
//             iconTheme: const IconThemeData(color: Colors.white),
//           ),
//           body: Center(child: Text('PDF Viewer for $title (Sample)')),
//         ),
//       ),
//     );
//   }

//   void _openVideoModal(String title, String youtubeId) {
//     showDialog(
//       context: context,
//       builder: (context) => Dialog(
//         insetPadding: EdgeInsets.zero,
//         child: Scaffold(
//           appBar: AppBar(
//             backgroundColor: primaryColor,
//             title: Text(title, style: const TextStyle(color: Colors.white)),
//             iconTheme: const IconThemeData(color: Colors.white),
//           ),
//           body: YoutubePlayer(
//             controller: YoutubePlayerController(
//               initialVideoId: youtubeId,
//               flags: const YoutubePlayerFlags(autoPlay: true, mute: false),
//             ),
//             showVideoProgressIndicator: true,
//           ),
//         ),
//       ),
//     );
//   }

//   Widget _buildBookGrid(List<Map<String, String>> books, {bool showPrice = false}) {
//     return GridView.builder(
//       padding: const EdgeInsets.all(16),
//       gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
//         crossAxisCount: 2,
//         childAspectRatio: 0.65,
//         crossAxisSpacing: 16,
//         mainAxisSpacing: 16,
//       ),
//       itemCount: books.length,
//       itemBuilder: (context, idx) {
//         final book = books[idx];
//         return GestureDetector(
//           onTap: () => _openPdfModal(book["title"]!, book["pdf"]!),
//           child: Card(
//             elevation: 3,
//             shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
//             child: Column(
//               crossAxisAlignment: CrossAxisAlignment.stretch,
//               children: [
//                 ClipRRect(
//                   borderRadius: const BorderRadius.vertical(top: Radius.circular(12)),
//                   child: Image.network(book["cover"]!, height: 140, fit: BoxFit.cover),
//                 ),
//                 Padding(
//                   padding: const EdgeInsets.all(8.0),
//                   child: Column(
//                     crossAxisAlignment: CrossAxisAlignment.start,
//                     children: [
//                       Text(book["title"]!, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
//                       if (showPrice && book["price"] != null)
//                         Padding(
//                           padding: const EdgeInsets.only(top: 4.0),
//                           child: Text(book["price"]!, style: const TextStyle(color: Colors.green, fontWeight: FontWeight.bold)),
//                         ),
//                     ],
//                   ),
//                 ),
//                 if (showPrice)
//                   Padding(
//                     padding: const EdgeInsets.symmetric(horizontal: 8.0),
//                     child: ElevatedButton(
//                       style: primaryButtonStyle,
//                       onPressed: () {},
//                       child: const Text('Buy & Read'),
//                     ),
//                   ),
//               ],
//             ),
//           ),
//         );
//       },
//     );
//   }

//   Widget _buildVideoGrid(List<Map<String, String>> videos) {
//     return GridView.builder(
//       padding: const EdgeInsets.all(16),
//       gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
//         crossAxisCount: 2,
//         childAspectRatio: 0.85,
//         crossAxisSpacing: 16,
//         mainAxisSpacing: 16,
//       ),
//       itemCount: videos.length,
//       itemBuilder: (context, idx) {
//         final video = videos[idx];
//         return GestureDetector(
//           onTap: () => _openVideoModal(video["title"]!, video["youtubeId"]!),
//           child: Card(
//             elevation: 3,
//             shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
//             child: Column(
//               crossAxisAlignment: CrossAxisAlignment.stretch,
//               children: [
//                 ClipRRect(
//                   borderRadius: const BorderRadius.vertical(top: Radius.circular(12)),
//                   child: Image.network(video["cover"]!, height: 140, fit: BoxFit.cover),
//                 ),
//                 Padding(
//                   padding: const EdgeInsets.all(8.0),
//                   child: Text(video["title"]!, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
//                 ),
//                 Padding(
//                   padding: const EdgeInsets.symmetric(horizontal: 8.0),
//                   child: ElevatedButton(
//                     style: primaryButtonStyle,
//                     onPressed: () => _openVideoModal(video["title"]!, video["youtubeId"]!),
//                     child: const Text('Watch'),
//                   ),
//                 ),
//               ],
//             ),
//           ),
//         );
//       },
//     );
//   }

//   @override
//   Widget build(BuildContext context) {
//     return DefaultTabController(
//       length: 2,
//       child: Scaffold(
//         appBar: AppBar(
//           backgroundColor: primaryColor,
//           title: const Text('Resources', style: TextStyle(color: Colors.white)),
//           bottom: TabBar(
//             controller: _tabController,
//             indicatorColor: Colors.white,
//             labelColor: Colors.white,
//             unselectedLabelColor: Colors.white70,
//             tabs: const [
//               Tab(text: 'Free Resources'),
//               Tab(text: 'Marketplace'),
//             ],
//           ),
//         ),
//         body: TabBarView(
//           controller: _tabController,
//           children: [
//             // Free Resources Tab
//             Column(
//               children: [
//                 const SizedBox(height: 16),
//                 const Text('PDF Ebooks', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
//                 Expanded(child: _buildBookGrid(freeBooks)),
//                 const Divider(),
//                 const Text('YouTube Videos', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
//                 Expanded(child: _buildVideoGrid(freeVideos)),
//               ],
//             ),
//             // Marketplace Tab
//             _buildBookGrid(marketBooks, showPrice: true),
//           ],
//         ),
//       ),
//     );
//   }
// }
