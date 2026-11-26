import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nearbee/core/theme/nb_theme.dart';
import 'package:nearbee/features/relationships/domain/relationship_state.dart';

void main() {
  group('NearBee themes', () {
    test('expose exact Nocturne Signal palette and component extensions', () {
      expect(NbColors.dark.bgBase, const Color(0xFF050506));
      expect(NbColors.dark.bgCanvas, const Color(0xFF000000));
      expect(NbColors.dark.accent, const Color(0xFFFFB627));
      expect(NbColors.light.bgBase, const Color(0xFFF6F3EC));
      expect(NbColors.light.accent, const Color(0xFFF2A100));
      expect(NbColors.light.accentText, const Color(0xFF8A5700));

      for (final theme in [
        buildNbTheme(dark: true),
        buildNbTheme(dark: false),
      ]) {
        expect(theme.extension<NbColors>(), isNotNull);
        expect(theme.extension<NbSpacing>()!.lg, 16);
        expect(theme.extension<NbRadii>()!.md, 14);
        expect(theme.extension<NbMotion>()!.instant.inMilliseconds, 90);
        expect(theme.extension<NbMotion>()!.springMass, 1);
        expect(theme.extension<NbMotion>()!.springStiffness, 180);
        expect(theme.extension<NbMotion>()!.springDamping, 22);
        expect(theme.extension<NbText>()!.display.fontFamily, 'Sora');
      }
    });
  });

  group('relationship independence', () {
    test(
      'message is enabled only for mutual follows, never for friendship alone',
      () {
        for (final follow in FollowState.values) {
          for (final friend in FriendState.values) {
            final relationship = RelationshipState(
              follow: follow,
              friend: friend,
            );
            expect(
              relationship.canMessage,
              follow == FollowState.mutual,
              reason: '$follow with $friend',
            );
          }
        }
      },
    );

    test('button labels preserve independent follow and friend state', () {
      const state = RelationshipState(
        follow: FollowState.following,
        friend: FriendState.requestSent,
      );
      expect(state.followLabel, 'Following');
      expect(state.friendLabel, 'Request sent');
      expect(state.canMessage, isFalse);
    });
  });
}
