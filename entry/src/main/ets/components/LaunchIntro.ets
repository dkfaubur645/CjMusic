import { Theme } from '../common/Theme';

@ComponentV2
export struct LaunchIntro {
  @Event finish: () => void = () => {};
  @Local revealed: boolean = false;
  @Local pulse: boolean = false;
  @Local leaving: boolean = false;
  private startTimer: number = -1;
  private pulseTimer: number = -1;
  private endTimer: number = -1;
  private doneTimer: number = -1;

  aboutToAppear(): void {
    this.startTimer = setTimeout(() => {
      this.getUIContext().animateTo({ duration: 500, curve: Curve.EaseOut }, () => {
        this.revealed = true;
      });
    }, 110);
    this.pulseTimer = setTimeout(() => {
      this.getUIContext().animateTo({ duration: 280, curve: Curve.EaseInOut }, () => {
        this.pulse = true;
      });
    }, 430);
    this.endTimer = setTimeout(() => {
      this.getUIContext().animateTo({ duration: 240, curve: Curve.EaseInOut }, () => {
        this.leaving = true;
      });
    }, 785);
    this.doneTimer = setTimeout(() => { this.finish(); }, 1040);
  }

  aboutToDisappear(): void {
    clearTimeout(this.startTimer);
    clearTimeout(this.pulseTimer);
    clearTimeout(this.endTimer);
    clearTimeout(this.doneTimer);
  }

  @Builder
  ring(size: number, alpha: number) {
    Circle().width(size).height(size).fill(Color.Transparent).stroke(Theme.BRAND).strokeWidth(1)
      .opacity(this.revealed ? alpha : 0)
      .scale({ x: this.revealed ? 1 : 0.52, y: this.revealed ? 1 : 0.52 })
  }

  @Builder
  bar(high: number, low: number) {
    Row().width(4).height(this.revealed ? (this.pulse ? low : high) : 4)
      .borderRadius(2).backgroundColor(Theme.BRAND)
  }

  build() {
    Stack() {
      Stack() {
        this.ring(280, 0.07)
        this.ring(222, 0.13)
        Circle().width(166).height(166).fill(Theme.BRAND).opacity(this.revealed ? 0.08 : 0)
        Image($r('app.media.startIcon')).width(98).height(98).borderRadius(23)
          .shadow({ radius: 26, color: '#3834A853', offsetY: 12 })
          .scale({ x: this.revealed ? 1.1 : 1, y: this.revealed ? 1.1 : 1 })
      }
      .translate({ y: this.revealed ? -40 : 0 })
      Column({ space: 16 }) {
        Text('纯净音乐').fontWeight(FontWeight.Bold).fontColor(Theme.TEXT)
          .fontSize(25).letterSpacing(4)
        Row({ space: 5 }) {
          this.bar(8, 13)
          this.bar(20, 9)
          this.bar(12, 23)
          this.bar(25, 14)
          this.bar(9, 7)
        }.height(26)
      }
      .opacity(this.revealed ? 1 : 0)
      .translate({ y: this.revealed ? 125 : 146 })
    }
    .width('100%').height('100%')
    .expandSafeArea([SafeAreaType.SYSTEM], [SafeAreaEdge.TOP, SafeAreaEdge.BOTTOM])
    .backgroundColor(Theme.BG).opacity(this.leaving ? 0 : 1)
    .onClick(() => this.finish())
  }
}
