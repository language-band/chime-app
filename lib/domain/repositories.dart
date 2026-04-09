import 'package:chime/domain/chime_models.dart';

abstract class DictionaryRepository {
  Future<ChimeEntry?> fetchNextEntry(ChimeSettings settings);

  Future<void> reportInteraction(
    ChimeEntry entry,
    ChimeInteraction interaction,
    ChimeSettings settings,
  );
}

abstract class SettingsRepository {
  Future<ChimeSettings> load();

  Future<void> save(ChimeSettings settings);
}
