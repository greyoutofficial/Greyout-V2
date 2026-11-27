import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:cached_network_image/cached_network_image.dart';

class CustomAvatar extends StatelessWidget {
  final String? imageUrl;
  final String fallbackStr;
  final double radius;
  final double fontSize;
  final List<Color>? gradientColors;
  final Color? solidColor;

  const CustomAvatar({
    super.key,
    this.imageUrl,
    required this.fallbackStr,
    this.radius = 22,
    this.fontSize = 18,
    this.gradientColors,
    this.solidColor,
  });

  @override
  Widget build(BuildContext context) {
    final size = radius * 2;

    if (imageUrl != null && imageUrl!.trim().isNotEmpty) {
      if (imageUrl!.contains('assets/')) {
        int startIndex = imageUrl!.indexOf('assets/');
        String assetPath = imageUrl!.substring(startIndex);
        return ClipOval(
          child: Image.asset(
            assetPath,
            width: size,
            height: size,
            fit: BoxFit.cover,
            errorBuilder: (_, _, _) => _buildFallback(size),
          ),
        );
      } else {
        return ClipOval(
          child: CachedNetworkImage(
            imageUrl: imageUrl!,
            width: size,
            height: size,
            fit: BoxFit.cover,
            errorWidget: (_, _, _) => _buildFallback(size),
          ),
        );
      }
    }

    return _buildFallback(size);
  }

  Widget _buildFallback(double size) {
    final initial = (fallbackStr.isEmpty ? 'A' : fallbackStr)[0].toUpperCase();

    BoxDecoration decoration;
    if (gradientColors != null && gradientColors!.length > 1) {
      decoration = BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: gradientColors!,
        ),
      );
    } else {
      decoration = BoxDecoration(
        shape: BoxShape.circle,
        color: solidColor ?? const Color(0xFF2C7568),
      );
    }

    return Container(
      width: size,
      height: size,
      decoration: decoration,
      alignment: Alignment.center,
      child: Text(
        initial,
        style: GoogleFonts.syne(
          fontSize: fontSize,
          fontWeight: FontWeight.w800,
          color: Colors.white,
        ),
      ),
    );
  }
}
