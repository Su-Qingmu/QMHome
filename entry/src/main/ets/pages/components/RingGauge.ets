// components/RingGauge.ets — 环形数据仪表（数据可视化）
// 用于温湿度、亮度等实时数值的可视化展示
import { AppTheme } from '../../tools/Theme';

@Component
export struct RingGauge {
  /** 当前值 */
  value: number = 0;
  /** 量程上限 */
  total: number = 100;
  /** 中心数值文案 */
  displayText: string = '';
  /** 中心说明文案 */
  caption: string = '';
  /** 环线颜色 */
  gaugeColor: ResourceColor = $r('app.color.brand_blue');
  /** 仪表直径 */
  gaugeSize: number = 108;

  build() {
    Stack() {
      Progress({ value: this.value, total: this.total, type: ProgressType.Ring })
        .width(this.gaugeSize)
        .height(this.gaugeSize)
        .color(this.gaugeColor)
        .style({ strokeWidth: 9 })

      Column() {
        Text(this.displayText)
          .fontSize(22)
          .fontWeight(FontWeight.Bold)
          .fontColor(AppTheme.TEXT_PRIMARY)

        Text(this.caption)
          .fontSize(11)
          .fontColor(AppTheme.TEXT_TERTIARY)
          .margin({ top: 2 })
      }
      .alignItems(HorizontalAlign.Center)
    }
    .width(this.gaugeSize)
    .height(this.gaugeSize)
    .alignContent(Alignment.Center)
  }
}
