/**
 * 需要跨页面响应的全局设置状态（与 preferences 持久化保持同步）。
 */
@ObservedV2
export class AppSettingsState {
  @Trace onlineEnabled: boolean = false;
}

export const appSettingsState = new AppSettingsState();
