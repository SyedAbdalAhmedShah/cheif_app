import 'package:flutter/material.dart';
import 'package:iconsax/iconsax.dart';
import '../theme/app_colors.dart';

enum DecisionResult { good, regret, pending }

extension DecisionResultExt on DecisionResult {
  Color get color {
    switch (this) {
      case DecisionResult.good:
        return AppColors.teal;
      case DecisionResult.regret:
        return AppColors.red;
      case DecisionResult.pending:
        return AppColors.amber;
    }
  }

  Color get dimColor {
    switch (this) {
      case DecisionResult.good:
        return AppColors.tealDim;
      case DecisionResult.regret:
        return AppColors.redDim;
      case DecisionResult.pending:
        return AppColors.amberDim;
    }
  }

  IconData get icon {
    switch (this) {
      case DecisionResult.good:
        return Iconsax.tick_circle;
      case DecisionResult.regret:
        return Iconsax.close_circle;
      case DecisionResult.pending:
        return Iconsax.clock;
    }
  }

  String get label {
    switch (this) {
      case DecisionResult.good:
        return 'Good';
      case DecisionResult.regret:
        return 'Regret';
      case DecisionResult.pending:
        return 'Pending';
    }
  }
}

class Decision {
  const Decision({
    required this.id,
    required this.title,
    this.outcome = '',
    required this.category,
    required this.result,
    required this.createdAt,
    this.resolvedAt,
    this.aiAdvice,
  });

  final String id;
  final String title;
  final String outcome;
  final String category;
  final DecisionResult result;
  final DateTime createdAt;
  final DateTime? resolvedAt;
  final String? aiAdvice;

  String get formattedDate {
    const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
                    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    return '${createdAt.day} ${months[createdAt.month - 1]}';
  }

  Decision copyWith({
    String? title,
    String? outcome,
    String? category,
    DecisionResult? result,
    DateTime? resolvedAt,
    String? aiAdvice,
  }) {
    return Decision(
      id: id,
      title: title ?? this.title,
      outcome: outcome ?? this.outcome,
      category: category ?? this.category,
      result: result ?? this.result,
      createdAt: createdAt,
      resolvedAt: resolvedAt ?? this.resolvedAt,
      aiAdvice: aiAdvice ?? this.aiAdvice,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'outcome': outcome,
        'category': category,
        'result': result.name,
        'createdAt': createdAt.toIso8601String(),
        'resolvedAt': resolvedAt?.toIso8601String(),
        'aiAdvice': aiAdvice,
      };

  factory Decision.fromJson(Map<String, dynamic> json) => Decision(
        id: json['id'] as String,
        title: json['title'] as String,
        outcome: json['outcome'] as String? ?? '',
        category: json['category'] as String,
        result: DecisionResult.values.firstWhere(
          (r) => r.name == json['result'],
          orElse: () => DecisionResult.pending,
        ),
        createdAt: DateTime.parse(json['createdAt'] as String),
        resolvedAt: json['resolvedAt'] != null
            ? DateTime.parse(json['resolvedAt'] as String)
            : null,
        aiAdvice: json['aiAdvice'] as String?,
      );
}
