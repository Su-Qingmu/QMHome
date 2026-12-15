import { AppTheme } from '../../tools/Theme';

@Entry
@Component
export default struct MineContent {
  /** 已展开显示的条目数量（入场动画错峰） */
  @State revealCount: number = 0;
  /** 当前按压态条目标识 */
  @State pressedKey: string = '';

  aboutToAppear(): void {
    for (let i = 1; i <= 8; i++) {
      setTimeout(() => {
        this.revealCount = i;
      }, 50 * i);
    }
  }

  /** 设置项入场透明度 */
  private rowOpacity(index: number): number {
    return index < this.revealCount ? 1 : 0;
  }

  /** 设置项入场位移 */
  private rowOffset(index: number): number {
    return index < this.revealCount ? 0 : 14;
  }

  /** 按压反馈处理 */
  private handleTouch(key: string, event: TouchEvent): void {
    if (event.type === TouchType.Down) {
      this.pressedKey = key;
    } else if (event.type === TouchType.Up || event.type === TouchType.Cancel) {
      this.pressedKey = '';
    }
  }

  /** 设置项 */
  @Builder
  item(icon: Resource, msg: string, key: string, index: number, onItem: () => void) {
    Row() {
      Row() {
        Image(icon)
          .width(18)
          .height(18)
          .fillColor(AppTheme.BRAND_BLUE)
      }
      .width(34)
      .height(34)
      .borderRadius(AppTheme.RADIUS_SM)
      .backgroundColor(AppTheme.ICON_TILE_BG)
      .justifyContent(FlexAlign.Center)

      Text(msg)
        .fontSize(16)
        .fontColor(AppTheme.TEXT_PRIMARY)
        .layoutWeight(1)
        .margin({ left: 12 })

      Image($r('app.media.ic_right'))
        .objectFit(ImageFit.Contain)
        .height(12)
        .width(7)
        .fillColor(AppTheme.TEXT_TERTIARY)
    }
    .width('100%')
    .padding({ left: 14, right: 14, top: 13, bottom: 13 })
    .scale({ x: this.pressedKey === key ? 0.98 : 1, y: this.pressedKey === key ? 0.98 : 1 })
    .opacity(this.rowOpacity(index))
    .translate({ y: this.rowOffset(index) })
    .animation({ duration: 220, curve: Curve.EaseOut })
    .onTouch((event: TouchEvent) => {
      this.handleTouch(key, event);
    })
    .onClick(() => {
      onItem();
    })
  }

  private showInfo(title: string, message: string): void {
    this.getUIContext().showAlertDialog({
      title: title,
      message: message,
      alignment: DialogAlignment.Center,
      confirm: {
        value: '知道了',
        action: () => {
        }
      }
    })
  }

  build() {
    Column() {
      // 顶部用户信息区域（品牌渐变）
      Column() {
        Row() {
          Row() {
            Image($r('app.media.ic_user'))
              .height(38)
              .width(38)
              .objectFit(ImageFit.Contain)
              .fillColor(AppTheme.BRAND_BLUE)
          }
          .width(66)
          .height(66)
          .borderRadius(33)
          .backgroundColor(AppTheme.ON_BRAND)
          .justifyContent(FlexAlign.Center)

          Column() {
            Text('小猫')
              .fontSize(20)
              .fontWeight(FontWeight.Bold)
              .fontColor(AppTheme.ON_BRAND)
            Text('家庭管理员 · 4 台设备已接入')
              .fontSize(12)
              .fontColor(AppTheme.ON_BRAND_MUTED)
              .margin({ top: 4 })
          }
          .alignItems(HorizontalAlign.Start)
          .layoutWeight(1)
          .margin({ left: 14 })
        }
        .width('100%')
        .alignItems(VerticalAlign.Center)

        Row({ space: 10 }) {
          Row() {
            Text('4')
              .fontSize(16)
              .fontWeight(FontWeight.Bold)
              .fontColor(AppTheme.ON_BRAND)
            Text('设备')
              .fontSize(12)
              .fontColor(AppTheme.ON_BRAND_MUTED)
              .margin({ left: 4 })
          }
          .padding({ left: 12, right: 14, top: 7, bottom: 7 })
          .borderRadius(AppTheme.RADIUS_PILL)
          .backgroundColor('#33FFFFFF')

          Row() {
            Text('6')
              .fontSize(16)
              .fontWeight(FontWeight.Bold)
              .fontColor(AppTheme.ON_BRAND)
            Text('场景')
              .fontSize(12)
              .fontColor(AppTheme.ON_BRAND_MUTED)
              .margin({ left: 4 })
          }
          .padding({ left: 12, right: 14, top: 7, bottom: 7 })
          .borderRadius(AppTheme.RADIUS_PILL)
          .backgroundColor('#33FFFFFF')
        }
        .width('100%')
        .margin({ top: 18 })
      }
      .width('100%')
      .alignItems(HorizontalAlign.Start)
      .padding({ left: 20, right: 20, top: 26, bottom: 22 })
      .linearGradient(AppTheme.BRAND_GRADIENT)
      .borderRadius({ bottomLeft: AppTheme.RADIUS_XL, bottomRight: AppTheme.RADIUS_XL })

      // 功能列表区域
      Column() {
        this.item($r('app.media.ic_user'), '个人资料', 'profile', 1, () => {
          this.showInfo('个人资料', '昵称：小猫\n身份：家庭管理员\n已绑定设备：4 台')
        })
        Divider().color(AppTheme.DIVIDER).margin({ left: 60 })
        this.item($r('app.media.ic_somkebell'), '语音控制', 'voice', 2, () => {
          this.showInfo('语音控制', '语音控制功能开发中，\n后续版本将支持语音开关灯、\n查询环境等指令。')
        })
        Divider().color(AppTheme.DIVIDER).margin({ left: 60 })
        this.item($r('app.media.ic_gateway_online'), '中枢与网关', 'gateway', 3, () => {
          this.showInfo('中枢与网关', '网关地址：未配置\n连接状态：离线\n请前往各设备页配置网关 IP 与端口。')
        })
        Divider().color(AppTheme.DIVIDER).margin({ left: 60 })
        this.item($r('app.media.ic_lock_closed'), '密保问题', 'security', 4, () => {
          this.showInfo('密保问题', '尚未设置密保问题。\n建议设置以保护账号与设备安全。')
        })
        Divider().color(AppTheme.DIVIDER).margin({ left: 60 })
        this.item($r('app.media.ic_sensor'), '设备管理', 'devices', 5, () => {
          this.showInfo('设备管理', '可在「设备」页查看和管理\n已接入的灯光、环境、门锁、\n烟雾报警设备。')
        })
        Divider().color(AppTheme.DIVIDER).margin({ left: 60 })
        this.item($r('app.media.ic_link'), '应用授权', 'auth', 6, () => {
          this.showInfo('应用授权', '已授权权限：\n网络访问（INTERNET）\n蓝牙（BLUETOOTH）')
        })
        Divider().color(AppTheme.DIVIDER).margin({ left: 60 })
        this.item($r('app.media.ic_auto_mode'), '检测更新', 'update', 7, () => {
          this.showInfo('检测更新', '当前已是最新版本。')
        })
        Divider().color(AppTheme.DIVIDER).margin({ left: 60 })
        this.item($r('app.media.ic_more'), '关于', 'about', 8, () => {
          this.showInfo('关于', 'Harmtwo 智能家居\n版本 v2.2.0\nHarmonyOS API 26')
        })
      }
      .width('100%')
      .margin({ left: 16, right: 16, top: 16 })
      .padding({ top: 4, bottom: 4 })
      .borderRadius(AppTheme.RADIUS_LG)
      .backgroundColor(AppTheme.CARD_BG)
      .shadow(AppTheme.CARD_SHADOW)
      .clip(true)
    }
    .width('100%')
    .height('100%')
    .backgroundColor(AppTheme.PAGE_BG)
  }
}
