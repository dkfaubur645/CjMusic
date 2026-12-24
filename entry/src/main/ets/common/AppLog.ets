import { hilog } from '@kit.PerformanceAnalysisKit';

/**
 * 日志封装：仅输出必要信息，不包含用户文件路径等敏感内容。
 */
export class AppLog {
  private static readonly DOMAIN: number = 0x0880;
  private static readonly TAG: string = 'HarmonyMusic';

  static info(message: string): void {
    hilog.info(AppLog.DOMAIN, AppLog.TAG, '%{public}s', message);
  }

  static warn(message: string): void {
    hilog.warn(AppLog.DOMAIN, AppLog.TAG, '%{public}s', message);
  }

  static error(message: string): void {
    hilog.error(AppLog.DOMAIN, AppLog.TAG, '%{public}s', message);
  }
}
