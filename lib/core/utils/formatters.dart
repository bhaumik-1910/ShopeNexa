import 'package:intl/intl.dart';

class AppFormatters {
  AppFormatters._();

  static final _currencyFormatter = NumberFormat.currency(
    locale: 'en_IN',
    symbol: '₹',
    decimalDigits: 0,
  );

  static final _decimalFormatter = NumberFormat.currency(
    locale: 'en_IN',
    symbol: '₹',
    decimalDigits: 2,
  );

  static String formatCurrency(double amount) {
    return _currencyFormatter.format(amount);
  }

  static String formatCurrencyDecimal(double amount) {
    return _decimalFormatter.format(amount);
  }

  static String formatDate(DateTime date) {
    return DateFormat('dd MMM yyyy').format(date);
  }

  static String formatDateTime(DateTime date) {
    return DateFormat('dd MMM yyyy, hh:mm a').format(date);
  }

  static String formatTime(DateTime date) {
    return DateFormat('hh:mm a').format(date);
  }

  static String formatRelativeTime(DateTime date) {
    final now = DateTime.now();
    final difference = now.difference(date);

    if (difference.inSeconds < 60) {
      return 'Just now';
    } else if (difference.inMinutes < 60) {
      return '${difference.inMinutes}m ago';
    } else if (difference.inHours < 24) {
      return '${difference.inHours}h ago';
    } else if (difference.inDays < 7) {
      return '${difference.inDays}d ago';
    } else {
      return formatDate(date);
    }
  }

  static String formatDiscount(double originalPrice, double discountPrice) {
    if (originalPrice <= 0) return '0%';
    final discount =
        ((originalPrice - discountPrice) / originalPrice * 100).round();
    return '$discount% OFF';
  }

  static int calculateDiscountPercent(
      double originalPrice, double discountPrice) {
    if (originalPrice <= 0) return 0;
    return ((originalPrice - discountPrice) / originalPrice * 100).round();
  }

  static String formatRating(double rating) {
    return rating.toStringAsFixed(1);
  }

  static String formatCount(int count) {
    if (count >= 1000000) {
      return '${(count / 1000000).toStringAsFixed(1)}M';
    } else if (count >= 1000) {
      return '${(count / 1000).toStringAsFixed(1)}K';
    }
    return count.toString();
  }

  static String formatOrderId(String orderId) {
    if (orderId.length > 12) {
      return '#${orderId.substring(0, 12).toUpperCase()}';
    }
    return '#${orderId.toUpperCase()}';
  }

  static String formatPhoneNumber(String phone) {
    final cleaned = phone.replaceAll(RegExp(r'[^\d]'), '');
    if (cleaned.length == 10) {
      return '+91 ${cleaned.substring(0, 5)} ${cleaned.substring(5)}';
    }
    return phone;
  }

  static String formatFileSize(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1048576) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    return '${(bytes / 1048576).toStringAsFixed(1)} MB';
  }

  static String pluralize(int count, String singular, String plural) {
    return count == 1 ? '$count $singular' : '$count $plural';
  }

  static String formatDeliveryDate(int daysFromNow) {
    final deliveryDate = DateTime.now().add(Duration(days: daysFromNow));
    return 'Estimated delivery: ${DateFormat('EEE, dd MMM').format(deliveryDate)}';
  }

  static String statusToDisplayText(String status) {
    switch (status) {
      case 'pending':
        return 'Pending';
      case 'confirmed':
        return 'Confirmed';
      case 'packed':
        return 'Packed';
      case 'shipped':
        return 'Shipped';
      case 'out_for_delivery':
        return 'Out for Delivery';
      case 'delivered':
        return 'Delivered';
      case 'cancelled':
        return 'Cancelled';
      case 'returned':
        return 'Returned';
      default:
        return status.replaceAll('_', ' ').toUpperCase();
    }
  }

  static String paymentMethodToText(String method) {
    switch (method) {
      case 'cod':
        return 'Cash on Delivery';
      case 'upi':
        return 'UPI';
      case 'card':
        return 'Credit/Debit Card';
      case 'online':
        return 'Online Payment';
      case 'stripe':
        return 'Stripe';
      default:
        return method.toUpperCase();
    }
  }
}
