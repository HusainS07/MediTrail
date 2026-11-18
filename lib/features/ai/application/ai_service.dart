import 'package:firebase_auth/firebase_auth.dart';
import 'package:meditrial/core/config/app_config.dart';
import 'package:meditrial/models/medical_profile.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class AiChatMessage {
  AiChatMessage({
    required this.isUser,
    required this.text,
    required this.timestamp,
  });

  final bool isUser;
  final String text;
  final DateTime timestamp;
}

Map<String, Object?> buildAiProfileContext(MedicalProfile profile) {
  return {
    if (profile.age != null) 'ageYears': profile.age,
    if (profile.gender?.trim().isNotEmpty == true) 'gender': profile.gender,
    if (profile.bloodGroup.trim().isNotEmpty) 'bloodGroup': profile.bloodGroup,
    if (profile.height != null) 'heightCm': profile.height,
    if (profile.weight != null) 'weightKg': profile.weight,
    'allergies': profile.allergies,
    'conditions': profile.conditions,
    'medications': profile.medications,
    if (profile.dietaryPreferences.trim().isNotEmpty)
      'dietaryPreferences': profile.dietaryPreferences.trim(),
  };
}

class AiService {
  Future<String> askQuestion({
    required String question,
    required MedicalProfile profile,
  }) async {
    final safeQuestion = question.trim();
    if (safeQuestion.isEmpty) {
      throw ArgumentError('Question cannot be empty.');
    }
    if (!AppConfig.hasSupabaseConfig) {
      throw StateError('The AI backend is not configured.');
    }

    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      throw StateError('Sign in before using MediTrail AI.');
    }
    final idToken = await user.getIdToken();
    if (idToken == null || idToken.isEmpty) {
      throw StateError('Could not authenticate the AI request.');
    }

    late final FunctionResponse response;
    try {
      response = await Supabase.instance.client.functions.invoke(
        'ai-chat',
        body: {
          'question': safeQuestion,
          'profile': buildAiProfileContext(profile),
        },
        headers: {'Authorization': 'Bearer $idToken'},
      );
    } on FunctionException catch (error) {
      if (error.status == 404) {
        throw StateError(
          'The ai-chat Edge Function is not deployed to the configured '
          'Supabase project. Deploy it with: supabase functions deploy '
          'ai-chat --project-ref mmmfzbdszuvggyrolewj --no-verify-jwt',
        );
      }
      rethrow;
    }
    if (response.status < 200 || response.status >= 300) {
      throw StateError('AI request failed (${response.status}).');
    }
    if (response.data is! Map || response.data['answer'] is! String) {
      throw const FormatException(
        'The AI service returned an invalid response.',
      );
    }

    final answer = (response.data['answer'] as String).trim();
    if (answer.isEmpty) {
      throw const FormatException('The AI service returned an empty answer.');
    }
    return answer;
  }
}
