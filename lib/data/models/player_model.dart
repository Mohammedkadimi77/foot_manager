class Player {
  final String id;
  final String name;
  final String position; // GB, DC, MC, AT, etc.
  final String? photoUrl;
  final int age;
  final String strongFoot;
  final int endurance; // 1-100
  final double rating;

  Player({
    required this.id,
    required this.name,
    required this.position,
    this.photoUrl,
    this.age = 20,
    this.strongFoot = 'Droit',
    this.endurance = 70,
    this.rating = 5.0,
  });

  factory Player.fromMap(Map<String, dynamic> data, String id) {
    return Player(
      id: id,
      name: data['name'] ?? '',
      position: data['position'] ?? 'Inconnu',
      photoUrl: data['photoUrl'],
      age: data['age'] ?? 20,
      strongFoot: data['strongFoot'] ?? 'Droit',
      endurance: data['endurance'] ?? 70,
      rating: (data['rating'] ?? 5.0).toDouble(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'position': position,
      'photoUrl': photoUrl,
      'age': age,
      'strongFoot': strongFoot,
      'endurance': endurance,
      'rating': rating,
    };
  }
}