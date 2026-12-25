import { EndingDef, Flag, GameState } from '../model/GameTypes';
import { CLUES, ENDINGS, findEnding } from '../data/StoryData';
import { Theme } from '../common/Theme';

@Component
export struct EndingView {
  @Prop state: GameState = new GameState();
  onRestart: () => void = () => {};
  onHome: () => void = () => {};
  @State reveal: boolean = false;
  private revealTimer: number = -1;

  aboutToAppear(): void {
    this.revealTimer = setTimeout(() => {
      this.reveal = true;
    }, 120);
  }

  aboutToDisappear(): void {
    if (this.revealTimer >= 0) {
      clearTimeout(this.revealTimer);
      this.revealTimer = -1;
    }
  }

  private endingDef(): EndingDef {
    const ending = findEnding(this.state.endingId);
    if (ending !== null) {
      return ending;
    }
    return ENDINGS[1];
  }

  private epilogueLines(): string[] {
    const lines: string[] = [];
    const endingId = this.endingDef().id;
    if (endingId === 'truth') {
      if (this.state.flags.includes(Flag.LIN_INFORMED)) {
        lines.push('由于你提前向林老师说明了怀疑，凌晨收网时值班室及时通知了保安。');
      }
      if (this.state.flags.includes(Flag.ZHOU_ALERTED)) {
        lines.push('你曾当面质问周明远；他虽然有所警觉，却没来得及销毁全部证据。');
      }
      if (this.state.flags.includes(Flag.SU_OFFENDED)) {
        lines.push('苏晚晴没有等到你的道歉——被无端质问的伤害，并不会随结案一起消失。');
      }
    } else if (endingId === 'wrong' && this.state.flags.includes(Flag.SU_OFFENDED)) {
      lines.push('你先前对苏晚晴的质问，让这场错位的指控显得更加刺眼。');
    }
    return lines;
  }

  private foundClueTitles(): string[] {
    const titles: string[] = [];
    for (let i = 0; i < CLUES.length; i++) {
      if (this.state.clues.includes(CLUES[i].id)) {
        titles.push(CLUES[i].title);
      }
    }
    return titles;
  }

  @Builder
  StatCell(value: string, label: string) {
    Column() {
      Text(value)
        .fontSize(24)
        .fontWeight(FontWeight.Bold)
        .fontColor(this.endingDef().accent)
      Text(label)
        .fontSize(10)
        .fontColor(Theme.TEXT_DIM)
        .margin({ top: 4 })
        .letterSpacing(1)
    }
    .layoutWeight(1)
  }

  build() {
    Stack() {
      Scroll() {
        Column() {
          Row() {
            Text('CASE 1107 · 结案卷宗')
              .fontSize(10)
              .fontColor(Theme.GOLD_SOFT)
              .letterSpacing(2)
            Blank()
            Text('结局 ' + this.endingDef().index.toString() + ' / ' + ENDINGS.length.toString())
              .fontSize(10)
              .fontColor(Theme.TEXT_FAINT)
              .letterSpacing(1)
          }
          .width('100%')
          .padding({ top: 18 })

          Text(this.endingDef().badge)
            .fontSize(11)
            .fontColor(this.endingDef().accent)
            .letterSpacing(2)
            .padding({ left: 14, right: 14, top: 6, bottom: 6 })
            .margin({ top: 26 })
            .backgroundColor('#14FFFFFF')
            .border({ width: 1, color: this.endingDef().accent })
            .borderRadius(14)

          Text(this.endingDef().title)
            .fontSize(26)
            .fontWeight(FontWeight.Bold)
            .fontColor(Theme.CREAM)
            .letterSpacing(1)
            .textAlign(TextAlign.Center)
            .margin({ top: 16 })

          Text(this.endingDef().subtitle)
            .fontSize(14)
            .lineHeight(22)
            .fontColor(Theme.TEXT_DIM)
            .textAlign(TextAlign.Center)
            .margin({ top: 10 })

          Row() {
            Row()
              .width(30)
              .height(2)
              .backgroundColor(this.endingDef().accent)
              .borderRadius(1)
            Row()
              .width(6)
              .height(6)
              .borderRadius(3)
              .backgroundColor(this.endingDef().accent)
              .margin({ left: 8, right: 8 })
            Row()
              .width(30)
              .height(2)
              .backgroundColor(this.endingDef().accent)
              .borderRadius(1)
          }
          .margin({ top: 16, bottom: 18 })

          Column() {
            ForEach(this.endingDef().paragraphs, (paragraph: string, index: number) => {
              Text(paragraph)
                .fontSize(14)
                .lineHeight(25)
                .fontColor(Theme.TEXT)
                .width('100%')
                .margin({ bottom: 12 })
            }, (paragraph: string, index: number) => index.toString())
          }
          .width('100%')
          .padding(18)
          .backgroundColor('#141E32')
          .borderRadius(18)
          .border({ width: 1, color: '#26FFFFFF' })
          .alignItems(HorizontalAlign.Start)
          .opacity(this.reveal ? 1 : 0)
          .translate({ y: this.reveal ? 0 : 14 })
          .animation({ duration: 650, curve: Curve.EaseOut })

          Row() {
            this.StatCell(this.state.clues.length.toString() + '/9', '归档线索')
            this.StatCell(this.state.verifiedDeductions.length.toString() + '/3', '推理验证')
            this.StatCell(this.state.actionCount.toString(), '调查行动')
          }
          .width('100%')
          .padding({ top: 16, bottom: 16 })
          .margin({ top: 14 })
          .backgroundColor('#111A2C')
          .borderRadius(18)
          .border({ width: 1, color: Theme.PANEL_BORDER })

          Column() {
            Text('结案判定')
              .fontSize(10)
              .fontColor(this.endingDef().accent)
              .letterSpacing(2)
              .width('100%')
            Text(this.state.endingReason)
              .fontSize(13)
              .lineHeight(22)
              .fontColor(Theme.CREAM)
              .width('100%')
              .margin({ top: 6 })

            if (this.epilogueLines().length > 0) {
              Divider()
                .color('#1FFFFFFF')
                .margin({ top: 12, bottom: 10 })
              Text('卷宗附记')
                .fontSize(10)
                .fontColor(Theme.TEXT_DIM)
                .letterSpacing(2)
                .width('100%')
              ForEach(this.epilogueLines(), (line: string) => {
                Text('· ' + line)
                  .fontSize(12)
                  .lineHeight(20)
                  .fontColor(Theme.TEXT_DIM)
                  .width('100%')
                  .margin({ top: 6 })
              }, (line: string) => line)
            }

            if (this.endingDef().id !== 'truth') {
              Divider()
                .color('#1FFFFFFF')
                .margin({ top: 12, bottom: 10 })
              Text('调查提示')
                .fontSize(10)
                .fontColor(Theme.GOLD)
                .letterSpacing(2)
                .width('100%')
              Text(this.endingDef().hint)
                .fontSize(12)
                .lineHeight(20)
                .fontColor(Theme.TEXT_DIM)
                .width('100%')
                .margin({ top: 6 })
            }
          }
          .width('100%')
          .padding(16)
          .margin({ top: 12 })
          .backgroundColor('#111A2C')
          .borderRadius(18)
          .border({ width: 1, color: '#1FFFFFFF' })
          .alignItems(HorizontalAlign.Start)

          Column() {
            Text('已归档线索 · ' + this.foundClueTitles().length.toString() + '/9')
              .fontSize(10)
              .fontColor(Theme.TEXT_DIM)
              .letterSpacing(2)
              .width('100%')
            Flex({ wrap: FlexWrap.Wrap }) {
              ForEach(this.foundClueTitles(), (title: string) => {
                Text('◆ ' + title)
                  .fontSize(11)
                  .fontColor(Theme.GOLD)
                  .padding({ left: 8, right: 8, top: 4, bottom: 4 })
                  .margin({ right: 6, bottom: 6 })
                  .backgroundColor('#241F14')
                  .border({ width: 1, color: '#55E2B65B' })
                  .borderRadius(10)
              }, (title: string) => title)
            }
            .width('100%')
            .margin({ top: 8 })
          }
          .width('100%')
          .padding(16)
          .margin({ top: 12 })
          .backgroundColor('#111A2C')
          .borderRadius(18)
          .border({ width: 1, color: '#1FFFFFFF' })
          .alignItems(HorizontalAlign.Start)

          Button('重新调查')
            .width('100%')
            .height(52)
            .fontSize(16)
            .fontWeight(FontWeight.Bold)
            .fontColor('#151006')
            .backgroundColor(this.endingDef().accent)
            .borderRadius(26)
            .margin({ top: 22 })
            .onClick(() => {
              this.onRestart();
            })

          Button('返回首页')
            .width('100%')
            .height(46)
            .fontSize(14)
            .fontWeight(FontWeight.Medium)
            .fontColor(Theme.CREAM)
            .backgroundColor('#16213A')
            .border({ width: 1, color: Theme.PANEL_BORDER })
            .borderRadius(23)
            .margin({ top: 10, bottom: 36 })
            .onClick(() => {
              this.onHome();
            })
        }
        .width('100%')
        .padding({ left: 24, right: 24 })
        .alignItems(HorizontalAlign.Center)
      }
      .width('100%')
      .height('100%')
      .scrollBar(BarState.Off)
      .edgeEffect(EdgeEffect.Spring)
    }
    .width('100%')
    .height('100%')
    .linearGradient({
      angle: 168,
      colors: [[this.endingDef().colors[0], 0.0], [this.endingDef().colors[1], 1.0]]
    })
  }
}
