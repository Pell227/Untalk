import 'dart:convert';
import 'package:http/http.dart' as http;

class EmailOtpService {
  // Tempel Service ID persis dari menu Email Services (contoh: 'service_untalk' atau 'service_xxxxxxx')
  static const String _serviceId = 'service_untalk';
  static const String _templateId = 'template_m6ocrz2';
  static const String _publicKey = 'HC31JyDX4-_-bgGvv';

  static Future<void> sendOtpEmail({
    required String toEmail,
    required String otpCode,
  }) async {
    final url = Uri.parse('https://api.emailjs.com/api/v1.0/email/send');

    final response = await http.post(
      url,
      headers: {
        'origin': 'http://localhost',
        'Content-Type': 'application/json',
      },
      body: jsonEncode({
        'service_id': _serviceId,
        'template_id': _templateId,
        'user_id': _publicKey,
        'template_params': {
          'to_email': toEmail,
          'otp_code': otpCode,
          'app_name': 'UNTALK',
        },
      }),
    );

    if (response.statusCode != 200) {
      throw Exception('EmailJS (${response.statusCode}): ${response.body}');
    }
  }
}