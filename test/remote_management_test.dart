import 'package:flutter_test/flutter_test.dart';
import 'package:greyoutapp/services/app_version_utils.dart';
import 'package:greyoutapp/services/remote_config_service.dart';
import 'package:greyoutapp/services/feature_flag_service.dart';
import 'package:greyoutapp/services/sdui_service.dart';
import 'package:greyoutapp/services/remote_asset_service.dart';

void main() {
  group('AppVersionUtils', () {
    test('compares semver and build numbers accurately', () {
      expect(AppVersionUtils.compareVersions('1.0.0+4', '1.0.0+4'), 0);
      expect(AppVersionUtils.compareVersions('1.0.0+4', '1.0.0+3') > 0, isTrue);
      expect(AppVersionUtils.compareVersions('1.0.0+4', '1.0.1+1') < 0, isTrue);
      expect(AppVersionUtils.compareVersions('2.0.0+1', '1.9.9+99') > 0, isTrue);
    });

    test('validates minVersion and maxVersion compatibility', () {
      expect(
        AppVersionUtils.isVersionCompatible(
          currentVersion: '1.0.0+4',
          minVersion: '1.0.0+2',
          maxVersion: '1.0.0+10',
        ),
        isTrue,
      );
      expect(
        AppVersionUtils.isVersionCompatible(
          currentVersion: '1.0.0+4',
          minVersion: '1.0.0+5',
        ),
        isFalse,
      );
      expect(
        AppVersionUtils.isVersionCompatible(
          currentVersion: '1.0.0+4',
          maxVersion: '1.0.0+3',
        ),
        isFalse,
      );
    });

    test('rollout bucketing is deterministic and respects 0% / 100%', () {
      expect(AppVersionUtils.isInRollout('user_1', 0), isFalse);
      expect(AppVersionUtils.isInRollout('user_1', 100), isTrue);
      final first = AppVersionUtils.isInRollout('flag:user_abc', 50);
      final second = AppVersionUtils.isInRollout('flag:user_abc', 50);
      expect(first, equals(second));
    });
  });

  group('RemoteConfigService', () {
    test('applies runtime overrides and detects force update', () {
      final rc = RemoteConfigService();
      rc.setTestOverrides({
        'maintenance_mode': true,
        'maintenance_message': 'Scheduled upgrade',
        'min_supported_version': '1.0.0+5',
        'shorebird_auto_check_enabled': false,
      });

      expect(rc.maintenanceMode, isTrue);
      expect(rc.maintenanceMessage, 'Scheduled upgrade');
      expect(rc.isForceUpdateRequired, isTrue);
      expect(rc.shorebirdAutoCheckEnabled, isFalse);

      rc.setTestOverrides({
        'maintenance_mode': false,
        'min_supported_version': '1.0.0+1',
      });
      expect(rc.maintenanceMode, isFalse);
      expect(rc.isForceUpdateRequired, isFalse);
    });
  });

  group('FeatureFlagService', () {
    test('evaluates enabled, version gating, and kill switches', () {
      final ff = FeatureFlagService();
      ff.setTestFlags({
        'feature_atrium_enabled': const RemoteFeatureFlag(
          key: 'feature_atrium_enabled',
          enabled: false,
        ),
        'feature_future_only': const RemoteFeatureFlag(
          key: 'feature_future_only',
          enabled: true,
          minAppVersion: '2.0.0+1',
        ),
      });

      expect(ff.isAtriumEnabled, isFalse);
      expect(ff.isEnabled('feature_future_only'), isFalse);
      expect(ff.isVentOutEnabled, isTrue);
    });
  });

  group('SduiService', () {
    test('sanitizes unsafe routes/urls and filters by placement & schemaVersion', () {
      FeatureFlagService().setTestFlags({
        'feature_sdui_banners_enabled': const RemoteFeatureFlag(
          key: 'feature_sdui_banners_enabled',
          enabled: true,
        ),
      });

      final valid = SduiBlock.tryFromMap('b1', {
        'placement': 'home_top',
        'type': 'announcement_banner',
        'title': 'Welcome to Atrium',
        'ctaRoute': '/heart',
        'ctaUrl': 'javascript:alert(1)',
        'priority': 1,
        'schemaVersion': 1,
      });
      final unsafeRoute = SduiBlock.tryFromMap('b2', {
        'placement': 'home_top',
        'type': 'promo_card',
        'title': 'Card',
        'ctaRoute': '/admin-secret',
        'priority': 2,
      });
      final futureSchema = SduiBlock.tryFromMap('b3', {
        'placement': 'home_top',
        'type': 'banner',
        'title': 'Future',
        'schemaVersion': 99,
      });

      expect(valid, isNotNull);
      expect(valid!.ctaRoute, '/heart');
      expect(valid.ctaUrl, isNull); // non-https rejected
      expect(unsafeRoute!.ctaRoute, isNull); // non-allowlisted route rejected

      SduiService().setTestBlocks([valid, unsafeRoute, futureSchema!]);
      final homeBlocks = SduiService().blocksForPlacement('home_top', userId: 'u1');
      expect(homeBlocks.map((b) => b.id).toList(), ['b1', 'b2']);
    });
  });

  group('RemoteAssetService', () {
    test('resolves versioned HTTPS CDN URLs and rejects insecure URLs', () {
      FeatureFlagService().setTestFlags({
        'feature_remote_assets_enabled': const RemoteFeatureFlag(
          key: 'feature_remote_assets_enabled',
          enabled: true,
        ),
      });

      final insecure = RemoteAssetEntry.tryFromMap('bad', {
        'type': 'image',
        'cdnUrl': 'http://example.com/a.png',
      });
      final valid = RemoteAssetEntry.tryFromMap('hero', {
        'type': 'image',
        'cdnUrl': 'https://firebasestorage.googleapis.com/v0/b/demo/o/hero.png?alt=media',
        'version': 3,
      });

      expect(insecure, isNull);
      expect(valid, isNotNull);

      RemoteAssetService().setTestAssets({'hero': valid!});
      final resolved = RemoteAssetService().resolveImageUrl(assetKey: 'hero');
      expect(resolved, contains('v=3'));
    });
  });
}
