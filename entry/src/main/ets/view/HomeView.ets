import { SlotInfo } from '../model/GameTypes';
import { CASE_BRIEF, CASE_NO, CASE_SUBTITLE, CASE_TITLE } from '../data/StoryData';
import { formatTimestamp } from '../service/SaveManager';
import { Theme } from '../common/Theme';

@Component
export struct HomeView {
  @Prop hasAuto: boolean = false;
  @Prop autoSummary: string = '';
  @Prop autoTime: string = '';
  @Prop slots: SlotInfo[] = [];
  @Prop bootError: string = '';
  onStartNew: () => void = () => {};
  onContinue: () => void = () => {};
  onLoadSlot: (slot: number) => void = () => {};
  onDeleteSlot: (slot: number) => void = () => {};
  @State showNewConfirm: boolean = false;
  @State glow: boolean = false;
  private glowTimer: number = -1;

  aboutToAppear(): void {
    this.glowTimer = setInterval(() => {
      this.glow = !this.glow;
    }, 1600);
  }

  aboutToDisappear(): void {
    if (this.glowTimer >= 0) {
      clearInterval(this.glowTimer);
      this.glowTimer = -1;
    }
  }

  private startNewClicked(): void {
    if (this.hasAuto) {
      this.showNewConfirm = true;
    } else {
      this.onStartNew();
    }
  }

  @Builder
  TagPill(text: string, color: string) {
    Text(text)
      .fontSize(11)
      .fontColor(color)
      .padding({ left: 10, right: 10, top: 4, bottom: 4 })
      .backgroundColor('#14FFFFFF')
      .border({ width: 1, color: color })
      .borderRadius(12)
      .opacity(0.9)
  }

  build() {
    Stack() {
      Column() {
        Row() {
          Text(CASE_NO)
            .fontSize(10)
            .fontColor(Theme.GOLD)
            .letterSpacing(2)
          Blank()
          Text('青岚大学 · 校史馆')
            .fontSize(10)
            .fontColor(Theme.TEXT_FAINT)
            .letterSpacing(1)
        }
        .width('100%')
        .padding({ left: 24, right: 24, top: 18, bottom: 4 })

        Scroll() {
          Column() {
            Stack() {
              Column()
                .width(88)
                .height(88)
                .borderRadius(44)
                .border({ width: 1.5, color: '#AAE2B65B' })
              Column()
                .width(72)
                .height(72)
                .borderRadius(36)
                .border({ width: 1, color: '#44E2B65B' })
              Text('档')
                .fontSize(34)
                .fontWeight(FontWeight.Bold)
                .fontColor(Theme.GOLD)
            }
            .margin({ top: 18 })
            .opacity(this.glow ? 1 : 0.72)
            .scale({ x: this.glow ? 1.03 : 1, y: this.glow ? 1.03 : 1 })
            .animation({ duration: 1600, curve: Curve.EaseInOut })

            Text('MISTY FILES')
              .fontSize(11)
              .fontColor(Theme.GOLD_SOFT)
              .letterSpacing(6)
              .margin({ top: 16 })

            Text(CASE_TITLE)
              .fontSize(46)
              .fontWeight(FontWeight.Bold)
              .fontColor(Theme.CREAM)
              .letterSpacing(8)
              .margin({ top: 4 })

            Text(CASE_SUBTITLE)
              .fontSize(14)
              .fontColor(Theme.TEXT_DIM)
              .letterSpacing(2)
              .margin({ top: 6 })

            Row({ space: 8 }) {
              this.TagPill('失窃谜案', Theme.RED)
              this.TagPill('4 个场景', Theme.GREEN)
              this.TagPill('3 种结局', Theme.GOLD)
              this.TagPill('本地存档', Theme.BLUE)
            }
            .margin({ top: 16 })

            Column() {
              Row() {
                Row()
                  .width(3)
                  .height(16)
                  .backgroundColor(Theme.GOLD)
                  .borderRadius(2)
                  .margin({ right: 8 })
                Text('委托简报')
                  .fontSize(13)
                  .fontWeight(FontWeight.Bold)
                  .fontColor(Theme.GOLD)
                  .letterSpacing(2)
                Blank()
                Text('CASE 1107')
                  .fontSize(10)
                  .fontColor(Theme.TEXT_FAINT)
                  .letterSpacing(1)
              }
              .width('100%')
              .margin({ bottom: 10 })

              Text(CASE_BRIEF)
                .fontSize(14)
                .lineHeight(24)
                .fontColor(Theme.TEXT)
                .width('100%')
            }
            .width('100%')
            .padding(18)
            .margin({ top: 20 })
            .backgroundColor('#131D31')
            .borderRadius(18)
            .border({ width: 1, color: Theme.PANEL_BORDER })
            .alignItems(HorizontalAlign.Start)

            if (this.bootError !== '') {
              Text(this.bootError)
                .fontSize(12)
                .fontColor(Theme.RED)
                .margin({ top: 12 })
            }

            if (this.hasAuto) {
              Text('上次自动存档：' + this.autoSummary + (this.autoTime !== '' ? ' · ' + this.autoTime : ''))
                .fontSize(12)
                .fontColor(Theme.TEXT_DIM)
                .margin({ top: 18 })
                .width('100%')
                .textAlign(TextAlign.Center)

              Button('继续调查 · ' + this.autoSummary)
                .width('100%')
                .height(52)
                .fontSize(16)
                .fontWeight(FontWeight.Bold)
                .fontColor('#151006')
                .backgroundColor(Theme.GOLD)
                .borderRadius(26)
                .margin({ top: 10 })
                .onClick(() => {
                  this.onContinue();
                })

              Button('开始新调查')
                .width('100%')
                .height(48)
                .fontSize(15)
                .fontWeight(FontWeight.Medium)
                .fontColor(Theme.CREAM)
                .backgroundColor('#16213A')
                .border({ width: 1, color: Theme.PANEL_BORDER })
                .borderRadius(24)
                .margin({ top: 10 })
                .onClick(() => {
                  this.startNewClicked();
                })
            } else {
              Button('开始调查 · 签下委托书')
                .width('100%')
                .height(52)
                .fontSize(16)
                .fontWeight(FontWeight.Bold)
                .fontColor('#151006')
                .backgroundColor(Theme.GOLD)
                .borderRadius(26)
                .margin({ top: 22 })
                .onClick(() => {
                  this.onStartNew();
                })
            }

            Row() {
              Text('档案柜')
                .fontSize(14)
                .fontWeight(FontWeight.Bold)
                .fontColor(Theme.CREAM)
                .letterSpacing(1)
              Blank()
              Text('手动存档位')
                .fontSize(11)
                .fontColor(Theme.TEXT_FAINT)
            }
            .width('100%')
            .margin({ top: 28, bottom: 10 })

            ForEach(this.slots, (item: SlotInfo) => {
              Row() {
                Column() {
                  Text('档案位 0' + item.slot.toString())
                    .fontSize(10)
                    .fontColor(Theme.GOLD_SOFT)
                    .letterSpacing(1)
                  Text(item.empty ? '空存档位' : item.summary)
                    .fontSize(13)
                    .fontColor(item.empty ? Theme.TEXT_FAINT : Theme.CREAM)
                    .margin({ top: 4 })
                  if (!item.empty) {
                    Text('更新于 ' + formatTimestamp(item.updatedAt))
                      .fontSize(10)
                      .fontColor(Theme.TEXT_FAINT)
                      .margin({ top: 3 })
                  }
                }
                .alignItems(HorizontalAlign.Start)
                .layoutWeight(1)

                if (!item.empty) {
                  Row({ space: 8 }) {
                    Text('读取')
                      .fontSize(12)
                      .fontColor(Theme.GOLD)
                      .padding({ left: 12, right: 12, top: 6, bottom: 6 })
                      .backgroundColor('#1B2942')
                      .borderRadius(12)
                      .border({ width: 1, color: Theme.PANEL_BORDER })
                      .onClick(() => {
                        this.onLoadSlot(item.slot);
                      })
                    Text('删除')
                      .fontSize(12)
                      .fontColor(Theme.RED)
                      .padding({ left: 12, right: 12, top: 6, bottom: 6 })
                      .backgroundColor('#1B2942')
                      .borderRadius(12)
                      .border({ width: 1, color: '#4DD07A72' })
                      .onClick(() => {
                        this.onDeleteSlot(item.slot);
                      })
                  }
                }
              }
              .width('100%')
              .padding({ left: 14, right: 14, top: 12, bottom: 12 })
              .margin({ bottom: 8 })
              .backgroundColor(Theme.PANEL)
              .borderRadius(14)
              .border({ width: 1, color: '#1FFFFFFF' })
            }, (item: SlotInfo) => item.slot.toString() + '_' + item.empty.toString() + '_' +
              item.updatedAt.toString() + '_' + item.summary)

            Text('全程离线运行 · 进度与线索保存在本机 Preferences · 关闭进程后可恢复')
              .fontSize(10)
              .fontColor(Theme.TEXT_FAINT)
              .textAlign(TextAlign.Center)
              .width('100%')
              .margin({ top: 18, bottom: 28 })
          }
          .width('100%')
          .padding({ left: 24, right: 24 })
          .alignItems(HorizontalAlign.Center)
        }
        .scrollBar(BarState.Off)
        .layoutWeight(1)
        .edgeEffect(EdgeEffect.Spring)
      }
      .width('100%')
      .height('100%')

      if (this.showNewConfirm) {
        Column() {
          Column() {
            Text('开始新的调查？')
              .fontSize(18)
              .fontWeight(FontWeight.Bold)
              .fontColor(Theme.CREAM)
            Text('当前自动存档将被新的调查覆盖，手动存档位不受影响。')
              .fontSize(13)
              .lineHeight(22)
              .fontColor(Theme.TEXT_DIM)
              .margin({ top: 10 })
              .textAlign(TextAlign.Center)
            Row({ space: 12 }) {
              Button('取消')
                .layoutWeight(1)
                .height(44)
                .fontSize(14)
                .fontColor(Theme.CREAM)
                .backgroundColor('#1B2942')
                .border({ width: 1, color: Theme.PANEL_BORDER })
                .borderRadius(22)
                .onClick(() => {
                  this.showNewConfirm = false;
                })
              Button('开始新调查')
                .layoutWeight(1)
                .height(44)
                .fontSize(14)
                .fontWeight(FontWeight.Bold)
                .fontColor('#151006')
                .backgroundColor(Theme.GOLD)
                .borderRadius(22)
                .onClick(() => {
                  this.showNewConfirm = false;
                  this.onStartNew();
                })
            }
            .width('100%')
            .margin({ top: 18 })
          }
          .width('84%')
          .padding(22)
          .backgroundColor('#121B2D')
          .borderRadius(20)
          .border({ width: 1, color: Theme.PANEL_BORDER })
        }
        .width('100%')
        .height('100%')
        .backgroundColor(Theme.SCRIM)
        .justifyContent(FlexAlign.Center)
      }
    }
    .width('100%')
    .height('100%')
    .linearGradient({
      angle: 170,
      colors: [['#101B31', 0.0], [Theme.BG, 0.45], ['#04070E', 1.0]]
    })
  }
}
