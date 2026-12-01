class ListModel {
  final String id;
  final String name;
  final int qtdItens;
  final double totalPrice;

  ListModel({
    required this.id,
    required this.name,
    this.qtdItens = 0,
    this.totalPrice = 0,
  });


  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'qtdItens': qtdItens,
      'totalPrice': totalPrice,
    };
  }

  factory ListModel.fromJson(Map<String, dynamic> json) {
    return ListModel(
      id: json['id'] as String,
      name: json['name'] as String,
      qtdItens: json['qtdItens'] as int? ?? 0,
      totalPrice: (json['totalPrice'] as num?)?.toDouble() ?? 0,
    );
  }
}
