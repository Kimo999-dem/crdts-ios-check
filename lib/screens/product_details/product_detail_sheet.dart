import 'package:flutter/material.dart';
import '../../../main_widgets/themes/themes.dart';
import '../../../services/product_service.dart';
import 'widgets/product_detail_header.dart';
import 'widgets/product_detail_body.dart';
import 'widgets/product_detail_bottom_bar.dart';

class ProductDetailSheet extends StatelessWidget {
  final ProductItem product;
  final PointsSettingsItem? pointsSettings;
  final String businessId;
  final int? initialQuantity;

  const ProductDetailSheet({
    super.key,
    required this.product,
    this.pointsSettings,
    required this.businessId,
    this.initialQuantity,
  });

  @override
  Widget build(BuildContext context) {
    final maxHeight = MediaQuery.of(context).size.height * 0.92;
    return Container(
      constraints: BoxConstraints(maxHeight: maxHeight),
      decoration: const BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      child: Column(
        children: [
          const SizedBox(height: 10),
          Container(
            width: 42,
            height: 5,
            decoration: BoxDecoration(
              color: AppColors.grey300,
              borderRadius: BorderRadius.circular(3),
            ),
          ),
          ProductDetailHeader(product: product),
          Expanded(
            child: ProductDetailBody(
              product: product,
              pointsSettings: pointsSettings,
            ),
          ),
          ProductDetailBottomBar(
            product: product,
            businessId: businessId,
            initialQuantity: initialQuantity,
          ),
        ],
      ),
    );
  }
}
