import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_fonts/google_fonts.dart';
import 'gallery_screen.dart';
import '../theme.dart';

class LandingScreen extends StatefulWidget {
  const LandingScreen({super.key});

  @override
  State<LandingScreen> createState() => _LandingScreenState();
}

class _LandingScreenState extends State<LandingScreen> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black, // Dark start
      body: Stack(
        fit: StackFit.expand,
        children: [
          // 1. Dynamic Background (CSS-like mesh or simple gradient for now, possibly an image)
          // Using a high-quality abstract / moody image for the background
          Image.network(
            'https://images.pexels.com/photos/1629236/pexels-photo-1629236.jpeg?auto=compress&cs=tinysrgb&w=1260&h=750&dpr=2', // Abstract BW/Architecture
            fit: BoxFit.cover,
          ).animate(onPlay: (controller) => controller.repeat(reverse: true))
           .scale(begin: const Offset(1.0, 1.0), end: const Offset(1.1, 1.1), duration: 10.seconds, curve: Curves.easeInOut),

          // Overlay Gradient
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Colors.black.withOpacity(0.3),
                  Colors.black.withOpacity(0.6),
                ],
              ),
            ),
          ),

          // 2. Main Content
          Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  "INSPIRE",
                  style: GoogleFonts.interTight(
                    fontSize: 64,
                    fontWeight: FontWeight.w900,
                    color: Colors.white,
                    letterSpacing: -2.0,
                    height: 0.9,
                  ),
                ).animate().fadeIn(duration: 1000.ms, delay: 200.ms).slideY(begin: 0.2, end: 0, curve: Curves.easeOutQuart),
                
                Text(
                  "The Art of Photography",
                  style: GoogleFonts.inter(
                    fontSize: 16,
                    fontWeight: FontWeight.w300,
                    color: Colors.white70,
                    letterSpacing: 4.0,
                  ),
                ).animate().fadeIn(duration: 800.ms, delay: 600.ms),

                const SizedBox(height: 60),

                // Enter Button
                GestureDetector(
                  onTap: () {
                    Navigator.pushReplacement(
                      context,
                      PageRouteBuilder(
                        transitionDuration: 1500.ms, // Slower transition
                        pageBuilder: (_, __, ___) => const GalleryScreen(),
                        transitionsBuilder: (_, animation, __, child) {
                          return FadeTransition(
                            opacity: CurvedAnimation(parent: animation, curve: Curves.easeOutQuart), 
                            child: child
                          );
                        },
                      ),
                    );
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 16),
                    decoration: BoxDecoration(
                      border: Border.all(color: Colors.white.withOpacity(0.5), width: 1),
                      borderRadius: BorderRadius.circular(100),
                      color: Colors.white.withOpacity(0.1),
                    ),
                    child: Text(
                      "ENTER GALLERY",
                      style: GoogleFonts.inter(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: Colors.white,
                        letterSpacing: 1.0,
                      ),
                    ),
                  ),
                ).animate().fadeIn(duration: 800.ms, delay: 1000.ms).shimmer(delay: 2000.ms, duration: 1500.ms),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
