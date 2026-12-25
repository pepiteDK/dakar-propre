class Commune {
  final int id;
  final String nom;

  Commune({required this.id, required this.nom});

  factory Commune.fromJson(Map<String, dynamic> json) =>
      Commune(id: (json['id'] as num).toInt(), nom: json['nom'] as String);
}
