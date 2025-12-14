import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter_staggered_grid_view/flutter_staggered_grid_view.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:shimmer/shimmer.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'dart:async';
import 'dart:math'; // Added for Random page selection
import '../services/pexels_service.dart';
import '../models/photo.dart';
import '../theme.dart';
import 'image_detail_screen.dart';

class GalleryScreen extends StatefulWidget {
  const GalleryScreen({super.key});

  @override
  State<GalleryScreen> createState() => _GalleryScreenState();
}

class _GalleryScreenState extends State<GalleryScreen> {
  final TextEditingController _searchController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final FocusNode _searchFocus = FocusNode();
  
  List<Photo> _photos = [];
  bool _isLoading = false;
  bool _isLoadingMore = false;
  bool _hasMore = true;
  int _currentPage = 1;
  String _currentQuery = '';
  Timer? _debounce;
  bool _isSearchFocused = false;

  final List<String> _searchSuggestions = [
    "Nature", "Architecture", "Minimal", "Abstract", 
    "Neon", "Portrait", "Cyberpunk", "Ocean", 
    "Urban", "Space", "Texture", "Dark"
  ];

  @override
  void initState() {
    super.initState();
    _loadInitialPhotos(randomize: true); // Randomize on startup
    _searchController.addListener(_onSearchChanged);
    _scrollController.addListener(_onScroll);
    _searchFocus.addListener(() {
      setState(() {
        _isSearchFocused = _searchFocus.hasFocus;
      });
    });
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.dispose();
    _scrollController.dispose();
    _searchFocus.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_scrollController.position.pixels >= 
        _scrollController.position.maxScrollExtent - 800) {
      if (!_isLoadingMore && _hasMore) {
        _loadMorePhotos();
      }
    }
  }

  void _onSearchChanged() {
    if (_debounce?.isActive ?? false) _debounce!.cancel();
    
    _debounce = Timer(const Duration(milliseconds: 600), () {
      final query = _searchController.text.trim();
      if (query != _currentQuery && query.isNotEmpty) { 
         _searchImages(query);
      }
    });
  }

  Future<void> _loadInitialPhotos({bool randomize = false}) async {
    setState(() {
      _isLoading = true;
      _currentQuery = '';
      // Random page 1-50 for variety, default 1 strictly if not random
      _currentPage = randomize ? Random().nextInt(50) + 1 : 1; 
      _hasMore = true;
    });

    try {
      final photos = await context.read<PexelsService>().getCuratedPhotos(page: _currentPage, perPage: 30);
      if (mounted) {
        setState(() {
          _photos = photos;
          _isLoading = false;
          _hasMore = photos.length >= 30;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _searchImages(String query) async {
    setState(() {
      _isLoading = true;
      _currentQuery = query;
      _currentPage = 1;
      _hasMore = true;
    });

    try {
      final photos = query.isEmpty
          ? await context.read<PexelsService>().getCuratedPhotos(page: 1, perPage: 30)
          : await context.read<PexelsService>().searchPhotos(query, page: 1, perPage: 30);
      
      if (mounted) {
        setState(() {
          _photos = photos;
          _isLoading = false;
          _hasMore = photos.length >= 30;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _loadMorePhotos() async {
    if (_isLoadingMore || !_hasMore) return;
    setState(() => _isLoadingMore = true);

    try {
      final nextPage = _currentPage + 1;
      final photos = _currentQuery.isEmpty
          ? await context.read<PexelsService>().getCuratedPhotos(page: nextPage, perPage: 30)
          : await context.read<PexelsService>().searchPhotos(_currentQuery, page: nextPage, perPage: 30);
      
      if (mounted) {
        setState(() {
          _photos.addAll(photos);
          _currentPage = nextPage;
          _isLoadingMore = false;
          _hasMore = photos.length >= 30;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _isLoadingMore = false);
    }
  }

  Future<void> _onRefresh() async {
    context.read<PexelsService>().clearCache();
    if (_currentQuery.isNotEmpty) {
       _searchController.clear();
       FocusScope.of(context).unfocus(); // Close keyboard
    }
    // Randomize again on refresh
    await _loadInitialPhotos(randomize: true);
  }

  void _onSuggestionTap(String suggestion) {
    setState(() {
      _searchController.text = suggestion;
      _isSearchFocused = false; 
    });
    _searchFocus.unfocus();
    _searchImages(suggestion);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.background,
      body: SafeArea(
        bottom: false,
        child: NestedScrollView(
          floatHeaderSlivers: true,
          headerSliverBuilder: (context, innerBoxIsScrolled) => [
            SliverAppBar(
              floating: true,
              snap: true,
              backgroundColor: Colors.transparent,
              elevation: 0,
              toolbarHeight: 80,
              flexibleSpace: Center(child: _buildSearchBar()),
            ),
          ],
          body: Stack(
            children: [
              RefreshIndicator(
                onRefresh: _onRefresh,
                color: AppTheme.accentColor,
                child: _buildGallery(),
              ),
              if (_isSearchFocused && _searchController.text.isEmpty)
                _buildSearchSuggestions(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSearchBar() {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: [
          Expanded(
            child: AnimatedContainer(
              duration: AppTheme.durationFast,
              decoration: BoxDecoration(
                color: AppTheme.surface,
                borderRadius: BorderRadius.circular(100),
                boxShadow: _isSearchFocused 
                    ? [BoxShadow(color: Colors.black.withOpacity(0.08), blurRadius: 20, offset: const Offset(0, 10))] 
                    : [],
              ),
              child: TextField(
                controller: _searchController,
                focusNode: _searchFocus,
                textAlignVertical: TextAlignVertical.center,
                style: const TextStyle(fontWeight: FontWeight.w500, fontSize: 16),
                decoration: InputDecoration(
                  filled: false, // Prevents theme's square fill from overriding container's rounded corners
                  hintText: 'Search inspiration...',
                  prefixIcon: const Icon(Icons.search, color: Colors.black45),
                  suffixIcon: _searchController.text.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.close, size: 20, color: Colors.black45),
                          onPressed: () {
                            _searchController.clear();
                            // Reset explicitly falls back to random/refresh behavior in UI flow if needed
                            // But here we likely just want to clear text. 
                            // User can hit refresh button to shuffle.
                            _onRefresh();
                          },
                        )
                      : null,
                  contentPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          // Refresh Button
          Container(
            decoration: BoxDecoration(
              color: AppTheme.surface,
              shape: BoxShape.circle,
              boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10, offset: const Offset(0, 4))],
            ),
            child: IconButton(
              onPressed: _onRefresh,
              icon: const Icon(Icons.refresh, color: Colors.black),
              tooltip: 'Shuffle Images',
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchSuggestions() {
    return Container(
      color: AppTheme.background.withOpacity(0.95),
      child: ListView(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
        children: [
          Padding(
            padding: const EdgeInsets.only(bottom: 16, left: 4),
            child: Text(
              "SUGGESTED",
              style: Theme.of(context).textTheme.bodySmall?.copyWith(fontWeight: FontWeight.bold),
            ),
          ),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: _searchSuggestions.map((suggestion) {
              return GestureDetector(
                onTap: () => _onSuggestionTap(suggestion),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                  decoration: BoxDecoration(
                    color: AppTheme.surface,
                    borderRadius: BorderRadius.circular(100),
                    border: Border.all(color: Colors.black.withOpacity(0.05)),
                  ),
                  child: Text(
                    suggestion,
                    style: const TextStyle(fontWeight: FontWeight.w500),
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      ).animate().fadeIn(duration: 200.ms).slideY(begin: 0.1, end: 0),
    );
  }

  Widget _buildGallery() {
    if (_isLoading && _photos.isEmpty) {
      return _buildLoadingGrid();
    }

    if (_photos.isEmpty) {
      return Center(
        child: Text("Nothing found.", style: Theme.of(context).textTheme.bodyMedium),
      );
    }

    return MasonryGridView.count(
      controller: _scrollController,
      physics: const BouncingScrollPhysics(),
      crossAxisCount: 2,
      mainAxisSpacing: 2,
      crossAxisSpacing: 2,
      padding: const EdgeInsets.fromLTRB(2, 0, 2, 100),
      itemCount: _photos.length + (_isLoadingMore ? 1 : 0),
      itemBuilder: (context, index) {
        if (index == _photos.length) {
          return const Padding(
            padding: EdgeInsets.all(24.0),
            child: Center(
              child: SizedBox(
                width: 24, height: 24, 
                child: CircularProgressIndicator(strokeWidth: 2, color: Colors.black)
              )
            ),
          );
        }
        return _buildPhotoCard(_photos[index], index);
      },
    );
  }

  Widget _buildPhotoCard(Photo photo, int index) {
    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          PageRouteBuilder(
            transitionDuration: AppTheme.durationNormal,
            reverseTransitionDuration: AppTheme.durationNormal,
            pageBuilder: (_, animation, __) => FadeTransition(opacity: animation, child: ImageDetailScreen(photo: photo)),
          ),
        );
      },
      child: Hero(
        tag: photo.id,
        child: Container(
          child: CachedNetworkImage(
            imageUrl: photo.medium,
            fit: BoxFit.cover,
            placeholder: (context, url) => AspectRatio(
              aspectRatio: photo.width / photo.height,
              child: Container(color: AppTheme.surface),
            ),
            errorWidget: (context, url, error) => Container(height: 200, color: AppTheme.surface),
          ),
        ),
      ),
    ).animate().fadeIn(duration: 600.ms, delay: (50 * (index % 10)).ms).scale(begin: const Offset(0.95, 0.95), end: const Offset(1, 1), curve: Curves.easeOutQuart);
  }

  Widget _buildLoadingGrid() {
    return MasonryGridView.count(
      crossAxisCount: 2,
      mainAxisSpacing: 2,
      crossAxisSpacing: 2,
       padding: const EdgeInsets.symmetric(horizontal: 2),
      itemCount: 12,
      itemBuilder: (context, index) {
        return AspectRatio(
          aspectRatio: (index % 3 == 0) ? 0.7 : 1.2,
          child: Shimmer.fromColors(
            baseColor: AppTheme.surface,
            highlightColor: Colors.white,
            child: Container(color: Colors.white),
          ),
        );
      },
    );
  }
}
