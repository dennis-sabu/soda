class Photo {
  final int id;
  final String url;
  final String photographer;
  final String photographerUrl;
  final String alt;
  final int width;
  final int height;
  final String avgColor;
  
  // Different image size variants
  final String original;
  final String large2x;
  final String large;
  final String medium;
  final String small;
  final String portrait;
  final String landscape;
  final String tiny;

  Photo({
    required this.id,
    required this.url,
    required this.photographer,
    required this.photographerUrl,
    required this.alt,
    required this.width,
    required this.height,
    required this.avgColor,
    required this.original,
    required this.large2x,
    required this.large,
    required this.medium,
    required this.small,
    required this.portrait,
    required this.landscape,
    required this.tiny,
  });

  // Helper method to get the best src for display
  String get src => large2x;

  // Helper method to calculate aspect ratio
  double get aspectRatio => width > 0 ? width / height : 1.0;

  // Helper method to format resolution
  String get resolution => '${width}x$height';

  factory Photo.fromJson(Map<String, dynamic> json) {
    final src = json['src'] as Map<String, dynamic>;
    
    return Photo(
      id: json['id'] as int,
      url: json['url'] as String,
      photographer: json['photographer'] as String,
      photographerUrl: json['photographer_url'] as String? ?? '',
      alt: json['alt'] as String? ?? 'Beautiful image',
      width: json['width'] as int,
      height: json['height'] as int,
      avgColor: json['avg_color'] as String? ?? '#808080',
      original: src['original'] as String,
      large2x: src['large2x'] as String,
      large: src['large'] as String,
      medium: src['medium'] as String,
      small: src['small'] as String,
      portrait: src['portrait'] as String,
      landscape: src['landscape'] as String,
      tiny: src['tiny'] as String,
    );
  }
}
