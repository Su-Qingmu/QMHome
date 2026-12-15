import Dailylife from '../pages/view/Dailylife'
import Facility from '../pages/view/Facility'
import MineContent from '../pages/view/MineContent'
import { AppTheme } from '../tools/Theme'

@Entry
@Component
struct Homepage {
  @State selectIndex: number = 0
  /** 启动屏是否可见 */
  @State splashVisible: boolean = true
  /** 启动屏透明度（用于淡出动画） */
  @State splashOpacity: number = 1

  aboutToAppear(): void {
    // 自定义启动屏：展示品牌信息后淡出
    setTimeout(() => {
      this.splashOpacity = 0
    }, 1400)
    setTimeout(() => {
      this.splashVisible = false
    }, 1950)
  }

  /** 底部导航单项：图标 + 选中指示条 + 文案 */
  @Builder
  tabItem(index: number, icon: Resource, text: string) {
    Column() {
      Row() {
        Image(icon)
          .width(22)
          .height(22)
          .fillColor(this.selectIndex === index ? AppTheme.BRAND_BLUE : AppTheme.TEXT_TERTIARY)
        if (this.selectIndex === index) {
          Row()
            .width(14)
            .height(3)
            .borderRadius(2)
            .backgroundColor(AppTheme.BRAND_BLUE)
            .margin({ left: 6 })
        }
      }
      .height(24)
      .justifyContent(FlexAlign.Center)

      Text(text)
        .fontSize(11)
        .fontWeight(this.selectIndex === index ? FontWeight.Medium : FontWeight.Normal)
        .fontColor(this.selectIndex === index ? AppTheme.BRAND_BLUE : AppTheme.TEXT_TERTIARY)
        .margin({ top: 3 })
    }
    .layoutWeight(1)
    .height(56)
    .justifyContent(FlexAlign.Center)
    .onClick(() => {
      this.selectIndex = index
    })
  }

  build() {
    Stack() {
      Column() {
        // 内容区：使用系统 Tabs 保留左右滑动切换，隐藏系统标签栏
        Tabs({
          barPosition: BarPosition.End,
          index: this.selectIndex
        }) {
          TabContent() {
            Facility()
          }

          TabContent() {
            Dailylife()
          }

          TabContent() {
            MineContent()
          }
        }
        .barHeight(0)
        .divider({ strokeWidth: 1, color: Color.Transparent })
        .animationDuration(280)
        .layoutWeight(1)
        .width('100%')
        .onChange((index: number) => {
          this.selectIndex = index
        })

        // 自定义底部导航栏
        Row() {
          this.tabItem(0, $r('app.media.ic_scene_home'), '设备')
          this.tabItem(1, $r('app.media.ic_public_favor_filled'), '生活')
          this.tabItem(2, $r('app.media.ic_public_contacts_filled'), '我的')
        }
        .width('100%')
        .height(60)
        .backgroundColor(AppTheme.TAB_BAR_BG)
        .border({ width: { top: 0.5 }, color: AppTheme.DIVIDER })
      }
      .width('100%')
      .height('100%')
      .backgroundColor(AppTheme.PAGE_BG)

      // 自定义启动屏（品牌 Logo + 加载动画）
      if (this.splashVisible) {
        Column() {
          Image($r('app.media.startIcon'))
            .width(92)
            .height(92)
            .borderRadius(24)

          Text('Harmtwo 智能家居')
            .fontSize(22)
            .fontWeight(FontWeight.Bold)
            .fontColor(AppTheme.ON_BRAND)
            .margin({ top: 18 })

          Text('全屋设备 · 场景联动 · 安全网关')
            .fontSize(13)
            .fontColor(AppTheme.ON_BRAND_MUTED)
            .margin({ top: 8 })

          LoadingProgress()
            .width(36)
            .height(36)
            .color(AppTheme.ON_BRAND)
            .margin({ top: 28 })
        }
        .width('100%')
        .height('100%')
        .justifyContent(FlexAlign.Center)
        .alignItems(HorizontalAlign.Center)
        .linearGradient(AppTheme.BRAND_GRADIENT)
        .opacity(this.splashOpacity)
        .animation({ duration: 450, curve: Curve.EaseOut })
      }
    }
    .width('100%')
    .height('100%')
  }
}
