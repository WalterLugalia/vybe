class Interest {
  const Interest({
    required this.id,
    required this.slug,
    required this.name
  
  });
  factory Interest.fromJson(Map<String, dynamic> json) {
    return Interest(
      id: json['id'] as int,
      slug: json['slug'] as String,
      name: json['name'] as String,

    );
  }
  final int id;
  final String slug;
  final String name;
}