export enum PlayMode {
  SEQUENCE = 0,
  REPEAT_ALL = 1,
  REPEAT_ONE = 2,
  SHUFFLE = 3
}

export class PlayModeHelper {
  static fromNumber(value: number): PlayMode {
    switch (value) {
      case PlayMode.SEQUENCE:
        return PlayMode.SEQUENCE;
      case PlayMode.REPEAT_ONE:
        return PlayMode.REPEAT_ONE;
      case PlayMode.SHUFFLE:
        return PlayMode.SHUFFLE;
      case PlayMode.REPEAT_ALL:
        return PlayMode.REPEAT_ALL;
      default:
        return PlayMode.REPEAT_ALL;
    }
  }

  static label(mode: PlayMode): string {
    switch (mode) {
      case PlayMode.SEQUENCE:
        return '顺序播放';
      case PlayMode.REPEAT_ALL:
        return '列表循环';
      case PlayMode.REPEAT_ONE:
        return '单曲循环';
      case PlayMode.SHUFFLE:
        return '随机播放';
      default:
        return '列表循环';
    }
  }

  static icon(mode: PlayMode): Resource {
    switch (mode) {
      case PlayMode.SEQUENCE:
        return $r('sys.symbol.arrow_right');
      case PlayMode.REPEAT_ONE:
        return $r('sys.symbol.repeat_1');
      case PlayMode.SHUFFLE:
        return $r('sys.symbol.shuffle');
      case PlayMode.REPEAT_ALL:
      default:
        return $r('sys.symbol.repeat');
    }
  }
}
