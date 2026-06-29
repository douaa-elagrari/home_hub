class Offer {
  final int? id;
  final String title;
  final double reduction;
  final String? image; // optional
  final String username;
  final DateTime? expiryDate;

  Offer({
    this.id,
    required this.title,
    required this.reduction,
    this.image,
    required this.username,
    this.expiryDate,
  });

  factory Offer.fromMap(Map<String, dynamic> map) {
    return Offer(
      id: map['id'],
      title: map['title'],
      reduction: map['reduction'],
      image: map['image'],
      username: map['username'],
      expiryDate: map['expiryDate'] != null
          ? DateTime.parse(map['expiryDate'])
          : null,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'reduction': reduction,
      'image': image,
      'username': username,
      'expiryDate': expiryDate?.toIso8601String(),
    };
  }
}
