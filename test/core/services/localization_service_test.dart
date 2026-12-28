import 'package:flutter_test/flutter_test.dart';
import 'package:split_tasks_kids/core/services/localization_service.dart';

void main() {
  group('LocalizationService Tests', () {
    test('should translate keys to Slovak by default', () {
      // Act
      final title = LocalizationService.translate('login_title', 'sk');
      final scoreLabel = LocalizationService.translate('score_label', 'sk');

      // Assert
      expect(title, 'Vitaj späť');
      expect(scoreLabel, 'Skóre');
    });

    test('should translate keys to English correctly', () {
      // Act
      final title = LocalizationService.translate('login_title', 'en');
      final scoreLabel = LocalizationService.translate('score_label', 'en');

      // Assert
      expect(title, 'Welcome Back');
      expect(scoreLabel, 'Score');
    });

    test('should fallback to Slovak for invalid language code', () {
      // Act
      final title = LocalizationService.translate('login_title', 'invalid_code');

      // Assert
      expect(title, 'Vitaj späť');
    });

    test('should return the key itself if key does not exist', () {
      // Act
      final result = LocalizationService.translate('non_existent_key', 'sk');

      // Assert
      expect(result, 'non_existent_key');
    });
  });
}
