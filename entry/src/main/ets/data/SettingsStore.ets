import { preferences } from '@kit.ArkData';
import { common } from '@kit.AbilityKit';
import { AppSettings } from '../model/AppSettings';
import { PlayMode, PlayModeHelper } from '../model/PlayModels';

export class SettingsStore {
  private static store: preferences.Preferences | null = null;

  private static async get(context: common.Context): Promise<preferences.Preferences> {
    if (SettingsStore.store !== null) {
      return SettingsStore.store;
    }
    const options: preferences.Options = { name: 'harmonymusic_settings' };
    SettingsStore.store = await preferences.getPreferences(context, options);
    return SettingsStore.store;
  }

  static async load(context: common.Context): Promise<AppSettings> {
    const p = await SettingsStore.get(context);
    const settings = new AppSettings();
    const mode = await p.get('playMode', PlayMode.REPEAT_ALL);
    if (typeof mode === 'number') {
      settings.playMode = PlayModeHelper.fromNumber(mode);
    }
    const volume = await p.get('volume', 1.0);
    if (typeof volume === 'number') {
      settings.volume = volume;
    }
    const theme = await p.get('theme', 'light');
    if (typeof theme === 'string') {
      settings.theme = theme;
    }
    const lyricEnabled = await p.get('lyricEnabled', true);
    if (typeof lyricEnabled === 'boolean') {
      settings.lyricEnabled = lyricEnabled;
    }
    const lyricOffset = await p.get('lyricOffsetMs', 0);
    if (typeof lyricOffset === 'number') {
      settings.lyricOffsetMs = lyricOffset;
    }
    const onlineEnabled = await p.get('onlineEnabled', false);
    if (typeof onlineEnabled === 'boolean') {
      settings.onlineEnabled = onlineEnabled;
    }
    const onlineQuality = await p.get('onlineQuality', '128k');
    if (typeof onlineQuality === 'string') {
      settings.onlineQuality = onlineQuality;
    }
    const onlineApiUrl = await p.get('onlineApiUrl', '');
    if (typeof onlineApiUrl === 'string') {
      settings.onlineApiUrl = onlineApiUrl;
    }
    const onlineApiKey = await p.get('onlineApiKey', '');
    if (typeof onlineApiKey === 'string') {
      settings.onlineApiKey = onlineApiKey;
    }
    return settings;
  }

  static async saveNumber(context: common.Context, key: string, value: number): Promise<void> {
    const p = await SettingsStore.get(context);
    await p.put(key, value);
    await p.flush();
  }

  static async saveBoolean(context: common.Context, key: string, value: boolean): Promise<void> {
    const p = await SettingsStore.get(context);
    await p.put(key, value);
    await p.flush();
  }

  static async saveString(context: common.Context, key: string, value: string): Promise<void> {
    const p = await SettingsStore.get(context);
    await p.put(key, value);
    await p.flush();
  }
}
