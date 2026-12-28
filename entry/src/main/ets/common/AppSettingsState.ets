import { common, ConfigurationConstant } from '@kit.AbilityKit';
import { AppSettings } from '../model/AppSettings';

@ObservedV2
export class AppSettingsState {
  @Trace onlineEnabled: boolean = false;
  @Trace lyricEnabled: boolean = true;
  @Trace lyricOffsetMs: number = 0;
  @Trace theme: string = 'system';

  apply(context: common.Context, settings: AppSettings): void {
    this.onlineEnabled = settings.onlineEnabled;
    this.lyricEnabled = settings.lyricEnabled;
    this.lyricOffsetMs = settings.lyricOffsetMs;
    this.useTheme(context, settings.theme);
  }

  useTheme(context: common.Context, theme: string): void {
    this.theme = theme;
    const mode = theme === 'dark' ? ConfigurationConstant.ColorMode.COLOR_MODE_DARK :
      (theme === 'light' ? ConfigurationConstant.ColorMode.COLOR_MODE_LIGHT :
        ConfigurationConstant.ColorMode.COLOR_MODE_NOT_SET);
    context.getApplicationContext().setColorMode(mode);
  }
}

export const appSettingsState = new AppSettingsState();
