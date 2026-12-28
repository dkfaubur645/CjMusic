import { OnlineSource } from '../online/OnlineSource';
import { Theme } from '../common/Theme';
import { PlayMode, PlayModeHelper } from '../model/PlayModels';
import { SettingsStore } from '../data/SettingsStore';
import { appSettingsState } from '../common/AppSettingsState';
import { playerController } from '../player/PlayerController';

@Builder
export function settingsBuilder() {
  SettingsPage()
}

/**
 * 设置页：播放模式 / 歌词开关与偏移 / 在线音源（可选） / 关于。
 */
@ComponentV2
struct SettingsPage {
  @Local pathStack: NavPathStack = new NavPathStack();
  @Local playMode: PlayMode = PlayMode.REPEAT_ALL;
  @Local lyricEnabled: boolean = true;
  @Local lyricOffsetMs: number = 0;
  @Local onlineEnabled: boolean = false;
  @Local onlineQuality: string = '128k';
  @Local onlineApiUrl: string = '';
  @Local onlineApiKey: string = '';
  private apiUrlTimer: number = -1;
  private apiKeyTimer: number = -1;

  private async loadSettings(): Promise<void> {
    try {
      const settings = await SettingsStore.load(getContext(this));
      this.playMode = settings.playMode;
      this.lyricEnabled = settings.lyricEnabled;
      this.lyricOffsetMs = settings.lyricOffsetMs;
      this.onlineEnabled = settings.onlineEnabled;
      this.onlineQuality = settings.onlineQuality;
      this.onlineApiUrl = settings.onlineApiUrl;
      this.onlineApiKey = settings.onlineApiKey;
    } catch (error) {
    }
  }

  private selectTheme(theme: string): void {
    appSettingsState.useTheme(getContext(this), theme);
    SettingsStore.saveString(getContext(this), 'theme', theme);
  }

  @Builder
  themeChoice(value: string, label: string) {
    Text(label)
      .fontSize(13)
      .fontWeight(FontWeight.Medium)
      .fontColor(appSettingsState.theme === value ? Theme.ACCENT : Theme.TEXT_SUB)
      .backgroundColor(appSettingsState.theme === value ? Theme.TINT : Color.Transparent)
      .borderRadius(16)
      .padding({ left: 12, right: 12, top: 8, bottom: 8 })
      .onClick(() => this.selectTheme(value))
  }

  private adjustOffset(delta: number): void {
    const next = Math.max(-5000, Math.min(5000, this.lyricOffsetMs + delta));
    this.lyricOffsetMs = next;
    appSettingsState.lyricOffsetMs = next;
    SettingsStore.saveNumber(getContext(this), 'lyricOffsetMs', next);
  }

  private toast(message: string): void {
    this.getUIContext().getPromptAction().showToast({ message: message, duration: 2500 });
  }

  private setOnlineEnabled(enabled: boolean): void {
    this.onlineEnabled = enabled;
    if (!enabled) {
      playerController.disableOnline();
    }
    appSettingsState.onlineEnabled = enabled;
    SettingsStore.saveBoolean(getContext(this), 'onlineEnabled', enabled);
    if (enabled && this.onlineApiUrl.trim() === '') {
      this.toast('已开启。本应用不内置音源，请填写您自有的 API 地址后再使用在线搜索');
    }
  }

  private setQuality(quality: string): void {
    this.onlineQuality = quality;
    SettingsStore.saveString(getContext(this), 'onlineQuality', quality);
  }

  private onApiUrlChanged(value: string): void {
    OnlineSource.clearCache();
    this.onlineApiUrl = value;
    if (this.apiUrlTimer >= 0) {
      clearTimeout(this.apiUrlTimer);
    }
    this.apiUrlTimer = setTimeout(() => {
      this.apiUrlTimer = -1;
      SettingsStore.saveString(getContext(this), 'onlineApiUrl', this.onlineApiUrl);
    }, 500);
  }

  private onApiKeyChanged(value: string): void {
    OnlineSource.clearCache();
    this.onlineApiKey = value;
    if (this.apiKeyTimer >= 0) {
      clearTimeout(this.apiKeyTimer);
    }
    this.apiKeyTimer = setTimeout(() => {
      this.apiKeyTimer = -1;
      SettingsStore.saveString(getContext(this), 'onlineApiKey', this.onlineApiKey);
    }, 500);
  }

  aboutToDisappear(): void {
    if (this.apiUrlTimer >= 0) {
      clearTimeout(this.apiUrlTimer);
      SettingsStore.saveString(getContext(this), 'onlineApiUrl', this.onlineApiUrl);
    }
    if (this.apiKeyTimer >= 0) {
      clearTimeout(this.apiKeyTimer);
      SettingsStore.saveString(getContext(this), 'onlineApiKey', this.onlineApiKey);
    }
  }

  build() {
    NavDestination() {
      Scroll() {
        Column() {
          Text('播放')
            .fontSize(13)
            .fontColor(Theme.TEXT_SUB)
            .width('100%')
            .margin({ left: 8, top: 16, bottom: 8 })

          Row() {
            Text('播放模式')
              .fontSize(15)
              .fontColor(Theme.TEXT)
            Blank()
            SymbolGlyph(PlayModeHelper.icon(this.playMode))
              .fontSize(18)
              .fontColor([Theme.ACCENT])
              .margin({ right: 6 })
            Text(PlayModeHelper.label(this.playMode))
              .fontSize(14)
              .fontColor(Theme.TEXT_SUB)
          }
          .width('100%')
          .height(52)
          .padding({ left: 16, right: 16 })
          .alignItems(VerticalAlign.Center)
          .borderRadius(16)
          .backgroundColor(Theme.CARD)
          .onClick(() => {
            playerController.cycleMode();
            this.playMode = playerController.mode;
          })

          Row() {
            Text('外观')
              .fontSize(15)
              .fontColor(Theme.TEXT)
            Blank()
            this.themeChoice('system', '跟随系统')
            this.themeChoice('light', '浅色')
            this.themeChoice('dark', '深色')
          }
          .width('100%')
          .height(56)
          .padding({ left: 16, right: 12 })
          .borderRadius(16)
          .backgroundColor(Theme.CARD)
          .margin({ top: 10 })

          Text('歌词')
            .fontSize(13)
            .fontColor(Theme.TEXT_SUB)
            .width('100%')
            .margin({ left: 8, top: 24, bottom: 8 })

          Column() {
            Row() {
              Text('显示歌词')
                .fontSize(15)
                .fontColor(Theme.TEXT)
              Blank()
              Toggle({ type: ToggleType.Switch, isOn: this.lyricEnabled })
                .selectedColor(Theme.ACCENT)
                .onChange((isOn: boolean) => {
                  this.lyricEnabled = isOn;
                  appSettingsState.lyricEnabled = isOn;
                  SettingsStore.saveBoolean(getContext(this), 'lyricEnabled', isOn);
                })
            }
            .width('100%')
            .height(52)
            .padding({ left: 16, right: 16 })
            .alignItems(VerticalAlign.Center)

            Divider()
              .color(Theme.DIVIDER)
              .margin({ left: 16, right: 16 })
            Row() {
              Text('歌词时间偏移')
                .fontSize(15)
                .fontColor(Theme.TEXT)
                .layoutWeight(1)
              Stack() {
                Text('−')
                  .fontSize(18)
                  .fontColor(Theme.TEXT)
              }
              .width(32)
              .height(32)
              .borderRadius(16)
              .backgroundColor(Theme.INPUT)
              .onClick(() => {
                this.adjustOffset(-100);
              })
              Text(`${this.lyricOffsetMs} ms`)
                .fontSize(14)
                .fontColor(Theme.TEXT_SUB)
                .width(76)
                .textAlign(TextAlign.Center)
              Stack() {
                Text('+')
                  .fontSize(18)
                  .fontColor(Theme.TEXT)
              }
              .width(32)
              .height(32)
              .borderRadius(16)
              .backgroundColor(Theme.INPUT)
              .onClick(() => {
                this.adjustOffset(100);
              })
            }
            .width('100%')
            .height(56)
            .padding({ left: 16, right: 16 })
            .alignItems(VerticalAlign.Center)
          }
          .width('100%')
          .borderRadius(16)
          .backgroundColor(Theme.CARD)

          Text('在线音源（可选）')
            .fontSize(13)
            .fontColor(Theme.TEXT_SUB)
            .width('100%')
            .margin({ left: 8, top: 24, bottom: 8 })

          Column() {
            Row() {
              Text('启用在线音源')
                .fontSize(15)
                .fontColor(Theme.TEXT)
              Blank()
              Toggle({ type: ToggleType.Switch, isOn: this.onlineEnabled })
                .selectedColor(Theme.ACCENT)
                .onChange((isOn: boolean) => {
                  this.setOnlineEnabled(isOn);
                })
            }
            .width('100%')
            .height(52)
            .padding({ left: 16, right: 16 })
            .alignItems(VerticalAlign.Center)

            Divider()
              .color(Theme.DIVIDER)
              .margin({ left: 16, right: 16 })
            Row() {
              Text('音质')
                .fontSize(15)
                .fontColor(Theme.TEXT)
              Blank()
              Text('128k')
                .fontSize(12)
                .fontColor(this.onlineQuality === '128k' ? Color.White : Theme.TEXT_SUB)
                .height(28)
                .borderRadius(14)
                .padding({ left: 14, right: 14 })
                .textAlign(TextAlign.Center)
                .backgroundColor(this.onlineQuality === '128k' ? Theme.ACCENT : Theme.INPUT)
                .onClick(() => {
                  this.setQuality('128k');
                })
              Text('320k')
                .fontSize(12)
                .fontColor(this.onlineQuality === '320k' ? Color.White : Theme.TEXT_SUB)
                .height(28)
                .borderRadius(14)
                .padding({ left: 14, right: 14 })
                .textAlign(TextAlign.Center)
                .margin({ left: 8 })
                .backgroundColor(this.onlineQuality === '320k' ? Theme.ACCENT : Theme.INPUT)
                .onClick(() => {
                  this.setQuality('320k');
                })
            }
            .width('100%')
            .height(52)
            .padding({ left: 16, right: 16 })
            .alignItems(VerticalAlign.Center)

            Divider()
              .color(Theme.DIVIDER)
              .margin({ left: 16, right: 16 })
            Column() {
              Text('API 地址')
                .fontSize(13)
                .fontColor(Theme.TEXT_SUB)
                .width('100%')
              TextInput({ text: this.onlineApiUrl, placeholder: '请填写您自有的音源 API 地址' })
                .fontSize(13)
                .fontColor(Theme.TEXT)
                .placeholderColor(Theme.TEXT_SUB)
                .placeholderFont({ size: 13 })
                .backgroundColor(Theme.INPUT)
                .height(36)
                .borderRadius(10)
                .padding({ left: 10, right: 10 })
                .margin({ top: 8 })
                .width('100%')
                .onChange((value: string) => {
                  this.onApiUrlChanged(value);
                })
            }
            .width('100%')
            .padding({ left: 16, right: 16, top: 12, bottom: 12 })
            .alignItems(HorizontalAlign.Start)

            Divider()
              .color(Theme.DIVIDER)
              .margin({ left: 16, right: 16 })
            Column() {
              Text('访问密钥')
                .fontSize(13)
                .fontColor(Theme.TEXT_SUB)
                .width('100%')
              TextInput({ text: this.onlineApiKey, placeholder: '请输入访问密钥（没有可留空）' })
                .type(InputType.Password)
                .fontSize(13)
                .fontColor(Theme.TEXT)
                .placeholderColor(Theme.TEXT_SUB)
                .placeholderFont({ size: 13 })
                .backgroundColor(Theme.INPUT)
                .height(36)
                .borderRadius(10)
                .padding({ left: 10, right: 10 })
                .margin({ top: 8 })
                .width('100%')
                .onChange((value: string) => {
                  this.onApiKeyChanged(value);
                })
            }
            .width('100%')
            .padding({ left: 16, right: 16, top: 12, bottom: 12 })
            .alignItems(HorizontalAlign.Start)
          }
          .width('100%')
          .borderRadius(16)
          .backgroundColor(Theme.CARD)

          Text('本应用不提供、不内置任何音源或内容服务。在线音源需您自行填写自有第三方服务的 API 地址方可使用，默认关闭；关闭时应用完全离线。请遵守版权法律法规。')
            .fontSize(11)
            .fontColor(Theme.TEXT_SUB)
            .width('100%')
            .margin({ top: 8 })

          Text('关于')
            .fontSize(13)
            .fontColor(Theme.TEXT_SUB)
            .width('100%')
            .margin({ left: 8, top: 24, bottom: 8 })

          Column() {
            Row() {
              Text('版本')
                .fontSize(15)
                .fontColor(Theme.TEXT)
              Blank()
              Text('v1.0.0')
                .fontSize(14)
                .fontColor(Theme.TEXT_SUB)
            }
            .width('100%')
            .height(52)
            .padding({ left: 16, right: 16 })
            .alignItems(VerticalAlign.Center)

            Divider()
              .color(Theme.DIVIDER)
              .margin({ left: 16, right: 16 })
            Row() {
              Text('纯净承诺')
                .fontSize(15)
                .fontColor(Theme.TEXT)
              Blank()
              Text('无广告 · 默认离线 · 本机存储')
                .fontSize(12)
                .fontColor(Theme.TEXT_SUB)
            }
            .width('100%')
            .height(52)
            .padding({ left: 16, right: 16 })
            .alignItems(VerticalAlign.Center)
          }
          .width('100%')
          .borderRadius(16)
          .backgroundColor(Theme.CARD)
        }
        .width('100%').padding({ left: 16, right: 16, bottom: 32 })
      }
      .width('100%')
      .height('100%')
      .scrollBar(BarState.Off)
      .edgeEffect(EdgeEffect.Spring)
      .align(Alignment.Top)
    }
    .title('设置')
    .backgroundColor(Theme.BG)
    .onReady((context: NavDestinationContext) => {
      this.pathStack = context.pathStack;
      this.loadSettings();
    })
  }
}
