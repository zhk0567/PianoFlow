import '../../shared/models/song.dart';

/// Local scenic cover assets (Unsplash License — see assets/covers/ATTRIBUTION.md).
/// Prefer song-id hits; else theme keyword; else genre default. Never official album art.
abstract final class AlbumCoverCatalog {
  static const dir = 'assets/covers';

  static const starsNight = '$dir/stars_night.jpg';
  static const paintBrushes = '$dir/paint_brushes.jpg';
  static const classicalPiano = '$dir/classical_piano.jpg';
  static const windField = '$dir/wind_field.jpg';
  static const inkLetter = '$dir/ink_letter.jpg';
  static const moonNight = '$dir/moon_night.jpg';
  static const floralRose = '$dir/floral_rose.jpg';
  static const oceanWave = '$dir/ocean_wave.jpg';
  static const warmLights = '$dir/warm_lights.jpg';
  static const vinylClose = '$dir/vinyl_close.jpg';
  static const sheetMusic = '$dir/sheet_music.jpg';
  static const emberDusk = '$dir/ember_dusk.jpg';

  /// High-visibility catalog songs → dedicated scenic covers.
  static const Map<String, String> bySongId = {
    'xiao_xing_xing': starsNight,
    'when_you_wish_upon_a_star': starsNight,
    'fen_shua_jiang': paintBrushes,
    'pachelbel_canon_d': sheetMusic,
    'fur_elise_woo59': classicalPiano,
    'blowin_in_the_wind': windField,
    'jue_bie_shu': inkLetter,
    'beethoven_moonlight_sonata': moonNight,
    'bella_ciao': floralRose,
    'ju_hua_tai': floralRose,
    'ye_de_gang_qin_qu_5': classicalPiano,
    'clayderman_reve_damour': sheetMusic,
    'yorushika_roujin_to_umi': oceanWave,
    'merry_christmas_mr_lawrence': warmLights,
    'hisaishi_castle_in_the_sky': emberDusk,
    'hisaishi_always_with_me': emberDusk,
    'an_he_qiao': windField,
    'queen_bohemian_rhapsody': vinylClose,
    'jay_chou_qing_tian': vinylClose,
    'christina_perri_a_thousand_years': warmLights,
    'rimsky_flight_of_the_bumblebee': emberDusk,
    'toby_fox_megalovania': emberDusk,
    'whistle': vinylClose,
    'pure_imagination': warmLights,
  };

  static const Map<String, String> byGenre = {
    'Classical': sheetMusic,
    'Anime': emberDusk,
    'Pop': vinylClose,
    'Game': emberDusk,
  };

  /// Resolve cover asset path, or null to use procedural painter.
  static String? assetFor(SongSummary song) {
    final byId = bySongId[song.id];
    if (byId != null) return byId;

    final blob =
        '${song.title} ${song.genre} ${song.artist}'.toLowerCase();
    if (RegExp(r'星|star|twinkle|银河|夜空').hasMatch(blob)) return starsNight;
    if (RegExp(r'夜|nocturne|moon|月光|clair').hasMatch(blob)) {
      return moonNight;
    }
    if (RegExp(r'风|wind|blowin|breeze').hasMatch(blob)) return windField;
    if (RegExp(r'花|ciao|bella|玫瑰|poppy|春|菊').hasMatch(blob)) {
      return floralRose;
    }
    if (RegExp(r'canon|卡农|pachelbel|巴赫|bach|奏鸣|sonata|莫扎特|贝多芬|肖邦')
        .hasMatch(blob)) {
      return sheetMusic;
    }
    if (RegExp(r'圣诞|christmas|merry|铃').hasMatch(blob)) return warmLights;
    if (RegExp(r'琴|piano|练习曲|etude|婚礼').hasMatch(blob)) {
      return classicalPiano;
    }
    if (RegExp(r'海|river|水|雨|波').hasMatch(blob)) return oceanWave;
    if (RegExp(r'诀别|信|书|leave|kiss|告别').hasMatch(blob)) return inkLetter;
    if (RegExp(r'粉刷|paint|brush|画').hasMatch(blob)) return paintBrushes;

    return byGenre[song.genre];
  }
}
