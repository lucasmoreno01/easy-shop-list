class ListModel {
  final String id;
  final String name;
  final int qtdItens;
  final double totalPrice;
  final DateTime? deletedAt;

  ListModel({
    required this.id,
    required this.name,
    this.qtdItens = 0,
    this.totalPrice = 0,
    this.deletedAt,
  });

  ListModel copyWith({
    String? id,
    String? name,
    int? qtdItens,
    double? totalPrice,
    DateTime? deletedAt,
    bool clearDeletedAt = false,
  }) {
    return ListModel(
      id: id ?? this.id,
      name: name ?? this.name,
      qtdItens: qtdItens ?? this.qtdItens,
      totalPrice: totalPrice ?? this.totalPrice,
      deletedAt: clearDeletedAt ? null : deletedAt ?? this.deletedAt,
    );
  }


  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'qtdItens': qtdItens,
      'totalPrice': totalPrice,
      'deletedAt': deletedAt?.toIso8601String(),
    };
  }

  factory ListModel.fromJson(Map<String, dynamic> json) {
    return ListModel(
      id: json['id'] as String,
      name: json['name'] as String,
      qtdItens: json['qtdItens'] as int? ?? 0,
      totalPrice: (json['totalPrice'] as num?)?.toDouble() ?? 0,
      deletedAt: json['deletedAt'] == null
          ? null
          : DateTime.tryParse(json['deletedAt'] as String),
    );
  }
}
