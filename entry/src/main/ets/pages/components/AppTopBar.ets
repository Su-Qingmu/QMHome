// components/AppTopBar.ets — 统一的功能页顶部导航栏
// 返回按钮 + 标题 + 副标题，样式与设计令牌保持一致
import { AppTheme } from '../../tools/Theme';

@Component
export struct AppTopBar {
  /** 主标题 */
  title: string = '';
  /** 副标题（可为空） */
  subtitle: string = '';
  /** 是否显示返回按钮 */
  showBack: boolean = true;
  /** 返回回调 */
  onBack: () => void = () => {
  };

  build() {
    Row() {
      if (this.showBack) {
        Image($r('app.media.ic_back'))
          .width(22)
          .height(22)
          .fillColor(AppTheme.TEXT_PRIMARY)
          .onClick(() => {
            this.onBack();
          })
      }

      Column() {
        Text(this.title)
          .fontSize(20)
          .fontWeight(FontWeight.Bold)
          .fontColor(AppTheme.TEXT_PRIMARY)

        if (this.subtitle.length > 0) {
          Text(this.subtitle)
            .fontSize(12)
            .fontColor(AppTheme.TEXT_TERTIARY)
            .margin({ top: 2 })
        }
      }
      .alignItems(HorizontalAlign.Start)
      .layoutWeight(1)
      .margin({ left: 12 })
    }
    .width('100%')
    .padding({ left: 16, right: 16, top: 14, bottom: 14 })
    .backgroundColor(AppTheme.CARD_BG)
  }
}
