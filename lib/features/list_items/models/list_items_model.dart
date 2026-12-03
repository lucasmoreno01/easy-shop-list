class ListItemsModel {
  final String id;
  final String name;
  final int qtdItens;
  final double? price;
  final bool bought;

  const ListItemsModel({
    required this.id,
    required this.name,
    required this.qtdItens,
    this.price,
    this.bought = false,
  });

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'qtdItens': qtdItens,
      'price': price,
      'bought': bought,
    };
  }

  factory ListItemsModel.fromJson(Map<String, dynamic> json) {
    return ListItemsModel(
      id: json['id'] as String,
      name: json['name'] as String,
      qtdItens: json['qtdItens'] as int,
      price: (json['price'] as num?)?.toDouble(),
      bought: json['bought'] as bool? ?? false,
    );
  }
}
