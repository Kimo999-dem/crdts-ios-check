import 'package:flutter/material.dart';
import '../../../../main_widgets/themes/themes.dart';

class OrderStatusFilter {
  final String value;
  final String trKey;

  const OrderStatusFilter(this.value, this.trKey);
}

/// The four chips shown on the redesigned orders screen.
const List<OrderStatusFilter> orderStatusFilters = [
  OrderStatusFilter('', 'orders_filter_all'),
  OrderStatusFilter('pending', 'order_status_pending'),
  OrderStatusFilter('approved', 'order_status_approved'),
  OrderStatusFilter('preparing', 'order_status_preparing'),
  OrderStatusFilter('out_for_delivery', 'order_status_out_for_delivery'),
  OrderStatusFilter('on_the_way', 'order_status_on_the_way'),
  OrderStatusFilter('delivered', 'order_status_delivered'),
  OrderStatusFilter('payment_pending', 'order_status_payment_pending'),
  OrderStatusFilter('rejected', 'order_status_rejected'),
];

/// Short list used by the home-style orders screen: All / In progress /
/// Delivered / Cancelled. In-progress collapses the four open states into
/// one chip because they are mutually exclusive server-side.
const List<OrderStatusFilter> orderStatusFiltersShort = [
  OrderStatusFilter('', 'orders_filter_all'),
  OrderStatusFilter('in_progress', 'orders_filter_progress'),
  OrderStatusFilter('delivered', 'orders_filter_delivered'),
  OrderStatusFilter('rejected', 'orders_filter_cancelled'),
];

Color statusColor(String status) {
  switch (status) {
    case 'pending':
      return AppColors.accent;
    case 'approved':
      return AppColors.info;
    case 'preparing':
      return AppColors.indigo;
    case 'out_for_delivery':
      return AppColors.purple;
    case 'on_the_way':
      return AppColors.deepPurple;
    case 'delivered':
      return AppColors.success;
    case 'rejected':
      return AppColors.error;
    case 'payment_pending':
      return AppColors.accentLight;
    default:
      return AppColors.textHint;
  }
}
