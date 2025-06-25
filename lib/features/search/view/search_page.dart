import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:lookcat_flutter/features/search/models/discover_post.dart';
import 'package:lookcat_flutter/features/search/models/trending_cat.dart';

class SearchPage extends StatefulWidget {
  const SearchPage({super.key});

  @override
  State<SearchPage> createState() => _SearchPageState();
}

class _SearchPageState extends State<SearchPage> {
  final _searchController = TextEditingController();
  bool _isSearching = false;

  final List<TrendingCat> _trendingCats = [
    TrendingCat(imageUrl: 'https://images.pexels.com/photos/45201/kitty-cat-kitten-pet-45201.jpeg', name: 'Whiskers', description: 'Loves chasing laser pointers'),
    TrendingCat(imageUrl: 'https://images.pexels.com/photos/1643457/pexels-photo-1643457.jpeg', name: 'Shadow', description: 'Master of stealth'),
    TrendingCat(imageUrl: 'https://images.pexels.com/photos/2071873/pexels-photo-2071873.jpeg', name: 'Oliver', description: 'Cuddle expert'),
  ];

  final List<DiscoverPost> _discoverPosts = [
    DiscoverPost(imageUrl: 'https://images.pexels.com/photos/1741205/pexels-photo-1741205.jpeg', title: 'Playful Kittens', userName: 'Oliver', userImageUrl: ''),
    DiscoverPost(imageUrl: 'https://images.pexels.com/photos/1170986/pexels-photo-1170986.jpeg', title: 'Sunny Playtime', userName: 'Mittens', userImageUrl: ''),
    DiscoverPost(imageUrl: 'https://images.pexels.com/photos/156934/pexels-photo-156934.jpeg', title: 'Purrfect Treats', userName: 'Luna', userImageUrl: ''),
    DiscoverPost(imageUrl: 'https://images.pexels.com/photos/730896/pexels-photo-730896.jpeg', title: 'Cat Meet-Up', userName: 'Charlie', userImageUrl: ''),
  ];

  final List<String> _searchResults = ['Whiskers', 'Mittens', 'Shadow', 'Luna'];

  @override
  void initState() {
    super.initState();
    _searchController.addListener(() {
      setState(() {
        _isSearching = _searchController.text.isNotEmpty;
      });
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        title: TextField(
          controller: _searchController,
          autofocus: true,
          decoration: const InputDecoration(
            hintText: 'Search cats, topics...',
            border: InputBorder.none,
            icon: Icon(Icons.search),
          ),
          style: const TextStyle(fontSize: 18),
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.black),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: _isSearching ? _buildSearchResults() : _buildDiscoveryContent(),
    );
  }

  Widget _buildDiscoveryContent() {
    return ListView(
      padding: const EdgeInsets.all(16.0),
      children: [
        _buildSectionTitle('Trending Cats'),
        const SizedBox(height: 16),
        _buildTrendingCatsList(),
        const SizedBox(height: 32),
        _buildSectionTitle('Discover Cats'),
        const SizedBox(height: 16),
        _buildDiscoverGrid(),
      ],
    );
  }

  Widget _buildSearchResults() {
    // Simple filtered list
    final filteredResults = _searchResults
        .where((name) => name.toLowerCase().contains(_searchController.text.toLowerCase()))
        .toList();

    return ListView.builder(
      itemCount: filteredResults.length,
      itemBuilder: (context, index) {
        return ListTile(
          leading: CircleAvatar(
            backgroundImage: CachedNetworkImageProvider(
                'https://images.pexels.com/photos/104827/cat-pet-animal-domestic-104827.jpeg?auto=compress&cs=tinysrgb&dpr=1&w=50'),
          ),
          title: Text(filteredResults[index]),
          onTap: () {
            // Navigate to cat profile
          },
        );
      },
    );
  }

  Widget _buildSectionTitle(String title) {
    return Text(
      title,
      style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
    );
  }

  Widget _buildTrendingCatsList() {
    return SizedBox(
      height: 180,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: _trendingCats.length,
        itemBuilder: (context, index) {
          final cat = _trendingCats[index];
          return _buildTrendingCatCard(cat);
        },
        separatorBuilder: (context, index) => const SizedBox(width: 16),
      ),
    );
  }

  Widget _buildTrendingCatCard(TrendingCat cat) {
    return Container(
      width: 150,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey[200]!),
      ),
      child: Column(
        children: [
          CircleAvatar(
            radius: 40,
            backgroundImage: CachedNetworkImageProvider(cat.imageUrl),
          ),
          const SizedBox(height: 8),
          Text(cat.name, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
          const SizedBox(height: 4),
          Text(
            cat.description,
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.grey[600], fontSize: 12),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }

  Widget _buildDiscoverGrid() {
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: _discoverPosts.length,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 16,
        mainAxisSpacing: 16,
        childAspectRatio: 0.75,
      ),
      itemBuilder: (context, index) {
        final post = _discoverPosts[index];
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: CachedNetworkImage(
                  imageUrl: post.imageUrl,
                  fit: BoxFit.cover,
                  width: double.infinity,
                ),
              ),
            ),
            const SizedBox(height: 8),
            Text(post.title, style: const TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 4),
            Row(
              children: [
                CircleAvatar(
                  radius: 10,
                  backgroundImage: CachedNetworkImageProvider(post.userImageUrl.isNotEmpty ? post.userImageUrl : 'https://i.pravatar.cc/30'),
                ),
                const SizedBox(width: 8),
                Text(post.userName, style: TextStyle(color: Colors.grey[700], fontSize: 12)),
              ],
            ),
          ],
        );
      },
    );
  }
} 