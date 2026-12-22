import 'package:flutter/material.dart';

/// Represents a transaction category with icon, color, and type (income/expense).
class CategoryModel {
  final String id;
  final String name;
  final IconData icon;
  final Color color;
  final bool isIncome;

  const CategoryModel({
    required this.id,
    required this.name,
    required this.icon,
    required this.color,
    required this.isIncome,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'iconCodePoint': icon.codePoint,
      'colorValue': color.toARGB32(),
      'isIncome': isIncome,
    };
  }

  factory CategoryModel.fromMap(Map<String, dynamic> map) {
    final codePoint = map['iconCodePoint'] as int?;
    return CategoryModel(
      id: map['id'] as String,
      name: map['name'] as String,
      icon: _iconFromCodePoint(codePoint),
      color: Color(map['colorValue'] as int),
      isIncome: map['isIncome'] as bool,
    );
  }

  static IconData _iconFromCodePoint(int? codePoint) {
    return _supportedIcons[codePoint] ?? Icons.category_rounded;
  }

  static final Map<int, IconData> _supportedIcons = {
    Icons.restaurant_rounded.codePoint: Icons.restaurant_rounded,
    Icons.directions_car_rounded.codePoint: Icons.directions_car_rounded,
    Icons.shopping_bag_rounded.codePoint: Icons.shopping_bag_rounded,
    Icons.receipt_long_rounded.codePoint: Icons.receipt_long_rounded,
    Icons.movie_rounded.codePoint: Icons.movie_rounded,
    Icons.medical_services_rounded.codePoint: Icons.medical_services_rounded,
    Icons.school_rounded.codePoint: Icons.school_rounded,
    Icons.more_horiz_rounded.codePoint: Icons.more_horiz_rounded,
    Icons.account_balance_wallet_rounded.codePoint:
        Icons.account_balance_wallet_rounded,
    Icons.laptop_mac_rounded.codePoint: Icons.laptop_mac_rounded,
    Icons.storefront_rounded.codePoint: Icons.storefront_rounded,
    Icons.trending_up_rounded.codePoint: Icons.trending_up_rounded,
    Icons.card_giftcard_rounded.codePoint: Icons.card_giftcard_rounded,
    Icons.attach_money_rounded.codePoint: Icons.attach_money_rounded,
    Icons.category_rounded.codePoint: Icons.category_rounded,
  };

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is CategoryModel && other.id == id;
  }

  @override
  int get hashCode => id.hashCode;
}
