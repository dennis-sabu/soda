import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:shimmer/shimmer.dart';
import 'package:google_fonts/google_fonts.dart';
import 'dart:ui';
import '../models/photo.dart';
import '../services/gemini_service.dart';
import '../theme.dart';

class ImageDetailScreen extends StatefulWidget {
  final Photo photo;

  const ImageDetailScreen({
    super.key,
    required this.photo,
  });

  @override
  State<ImageDetailScreen> createState() => _ImageDetailScreenState();
}

class _ImageDetailScreenState extends State<ImageDetailScreen> {
  String? _aiDescription;
  bool _isAnalyzing = true;

  @override
  void initState() {
    super.initState();
    _analyzeImage();
  }

  Future<void> _analyzeImage() async {
    try {
      final gemini = context.read<GeminiService>();
      // We only want the description now, to keep it minimal
      final analysis = await gemini.analyzeImageDetails(
        query: 'artistic photography',
        photographer: widget.photo.photographer,
        alt: widget.photo.alt,
        avgColor: widget.photo.avgColor,
      );
      
      if (mounted) {
        setState(() {
          _aiDescription = analysis['description'] as String?;
          _isAnalyzing = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _aiDescription = "A captivating moment frozen in time.";
          _isAnalyzing = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black, // Immersive background
      body: Stack(
        fit: StackFit.expand,
        children: [
          // 1. Full Screen Image
          Hero(
            tag: widget.photo.id,
            child: CachedNetworkImage(
              imageUrl: widget.photo.large2x,
              fit: BoxFit.cover,
              placeholder: (context, url) => Container(
                color: Color(int.parse(widget.photo.avgColor.replaceFirst('#', '0xff'))),
              ),
            ),
          ),

          // 2. Subtle Gradient Overlay for Text Readability
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.black.withOpacity(0.0),
                    Colors.black.withOpacity(0.0),
                    Colors.black.withOpacity(0.4), // Fade in at bottom
                    Colors.black.withOpacity(0.8),
                  ],
                  stops: const [0.0, 0.6, 0.8, 1.0],
                ),
              ),
            ),
          ),

          // 3. Back Button (Minimal Glass)
          Positioned(
            top: MediaQuery.of(context).padding.top + 16,
            left: 20,
            child: GestureDetector(
              onTap: () => Navigator.pop(context),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(30),
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                  child: Container(
                    padding: const EdgeInsets.all(10),
                    color: Colors.white.withOpacity(0.1), // Glass effect
                    child: const Icon(Icons.arrow_back, color: Colors.white, size: 24),
                  ),
                ),
              ),
            ),
          ),

          // 4. Content (Bottom Aligned)
          Positioned(
            bottom: 40,
            left: 24,
            right: 24,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                // Photographer Name (Subtle)
                Row(
                  children: [
                    Container(
                      width: 24, height: 2, 
                      color: Colors.white.withOpacity(0.6)
                    ),
                    const SizedBox(width: 8),
                    Text(
                      widget.photo.photographer.toUpperCase(),
                      style: GoogleFonts.inter(
                        color: Colors.white.withOpacity(0.8),
                        fontSize: 12,
                        letterSpacing: 2.0,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ).animate().fadeIn(duration: 500.ms, delay: 200.ms),
                
                const SizedBox(height: 16),

                // AI Description
                if (_isAnalyzing)
                 Shimmer.fromColors(
                    baseColor: Colors.white24,
                    highlightColor: Colors.white54,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(height: 14, width: double.infinity, color: Colors.white),
                        const SizedBox(height: 8),
                         Container(height: 14, width: 200, color: Colors.white),
                      ],
                    ),
                  )
                else
                  Text(
                    _aiDescription ?? "",
                    style: GoogleFonts.interTight(
                      color: Colors.white,
                      fontSize: 24, // Editorial size
                      fontWeight: FontWeight.w300,
                      height: 1.3,
                      letterSpacing: -0.5,
                    ),
                  ).animate().fadeIn(duration: 800.ms).slideY(begin: 0.1, end: 0, curve: Curves.easeOutQuart),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
