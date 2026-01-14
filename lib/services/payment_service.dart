import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'api_service.dart';

// Payment methods enum
enum PaymentMethod { stripe, paypal, flutterwave, razorpay }

class PaymentService {
  // Process donation with selected payment method
  static Future<Map<String, dynamic>> processDonation({
    required BuildContext context,
    required double amount,
    required String currency,
    required PaymentMethod paymentMethod,
    required String donorEmail,
    String? campaignId,
  }) async {
    try {
      // Record donation in database first
      final donationResult = await ApiService.processDonation(
        amount: amount,
        currency: currency,
        paymentMethod: paymentMethod.name,
        donorEmail: donorEmail,
        campaignId: campaignId,
      );

      if (donationResult['status'] != 'success') {
        return {'success': false, 'message': 'Failed to record donation'};
      }

      // Process payment based on method
      switch (paymentMethod) {
        case PaymentMethod.stripe:
          return await _processStripePayment(amount, currency);
        case PaymentMethod.paypal:
          return await _processPayPalPayment(amount, currency);
        case PaymentMethod.flutterwave:
          return await _processFlutterwavePayment(amount, currency, donorEmail);
        case PaymentMethod.razorpay:
          return await _processRazorpayPayment(amount, currency);
      }
    } catch (e) {
      return {'success': false, 'message': 'Payment processing failed: $e'};
    }
  }

  // Stripe payment processing
  static Future<Map<String, dynamic>> _processStripePayment(
    double amount,
    String currency,
  ) async {
    try {
      final result = await ApiService.initializeStripePayment(
        amount: amount,
        currency: currency,
      );
      
      if (result['client_secret'] != null) {
        // In a real app, you would use flutter_stripe package here
        // For now, return success for demo
        return {'success': true, 'payment_intent': result['client_secret']};
      }
      
      return {'success': false, 'message': 'Failed to initialize Stripe payment'};
    } catch (e) {
      return {'success': false, 'message': 'Stripe error: $e'};
    }
  }

  // PayPal payment processing
  static Future<Map<String, dynamic>> _processPayPalPayment(
    double amount,
    String currency,
  ) async {
    try {
      final result = await ApiService.initializePayPalPayment(
        amount: amount,
        currency: currency,
      );
      
      if (result['approval_url'] != null) {
        // Launch PayPal web checkout
        final uri = Uri.parse(result['approval_url']);
        if (await canLaunchUrl(uri)) {
          await launchUrl(uri, mode: LaunchMode.externalApplication);
          return {'success': true, 'order_id': result['order_id']};
        }
      }
      
      return {'success': false, 'message': 'Failed to initialize PayPal payment'};
    } catch (e) {
      return {'success': false, 'message': 'PayPal error: $e'};
    }
  }

  // Flutterwave payment (for African markets)
  static Future<Map<String, dynamic>> _processFlutterwavePayment(
    double amount,
    String currency,
    String email,
  ) async {
    try {
      // Generate payment link
      final paymentUrl = 'https://checkout.flutterwave.com/v3/hosted/pay'
          '?public_key=FLWPUBK_TEST-your-public-key'
          '&amount=$amount'
          '&currency=$currency'
          '&customer_email=$email'
          '&tx_ref=${DateTime.now().millisecondsSinceEpoch}';
      
      final uri = Uri.parse(paymentUrl);
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
        return {'success': true, 'payment_url': paymentUrl};
      }
      
      return {'success': false, 'message': 'Failed to launch Flutterwave payment'};
    } catch (e) {
      return {'success': false, 'message': 'Flutterwave error: $e'};
    }
  }

  // Razorpay payment (for Indian market)
  static Future<Map<String, dynamic>> _processRazorpayPayment(
    double amount,
    String currency,
  ) async {
    try {
      // In a real app, you would use razorpay_flutter package
      // For demo, return success
      return {'success': true, 'payment_id': 'razorpay_${DateTime.now().millisecondsSinceEpoch}'};
    } catch (e) {
      return {'success': false, 'message': 'Razorpay error: $e'};
    }
  }

  // Get available payment methods based on region
  static List<PaymentMethod> getAvailablePaymentMethods(String countryCode) {
    switch (countryCode.toUpperCase()) {
      case 'NG':
      case 'GH':
      case 'KE':
        return [PaymentMethod.flutterwave, PaymentMethod.stripe];
      case 'IN':
        return [PaymentMethod.razorpay, PaymentMethod.stripe];
      default:
        return [PaymentMethod.stripe, PaymentMethod.paypal];
    }
  }

  // Format payment method name for display
  static String getPaymentMethodName(PaymentMethod method) {
    switch (method) {
      case PaymentMethod.stripe:
        return 'Credit/Debit Card';
      case PaymentMethod.paypal:
        return 'PayPal';
      case PaymentMethod.flutterwave:
        return 'Flutterwave';
      case PaymentMethod.razorpay:
        return 'Razorpay';
    }
  }

  // Get payment method icon
  static IconData getPaymentMethodIcon(PaymentMethod method) {
    switch (method) {
      case PaymentMethod.stripe:
        return Icons.credit_card;
      case PaymentMethod.paypal:
        return Icons.account_balance_wallet;
      case PaymentMethod.flutterwave:
        return Icons.payment;
      case PaymentMethod.razorpay:
        return Icons.currency_rupee;
    }
  }
}