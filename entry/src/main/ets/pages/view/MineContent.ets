@Entry
@Component
export default struct MineContent {
  @Builder
  item(msg: string, onItem: () => void) {
    Row() {
      Text(msg)
        .fontSize(20)
        .fontWeight(500)
        .layoutWeight(1)

      Image($r('app.media.ic_right'))
        .objectFit(ImageFit.Contain)
        .height(12)
        .width(7)
    }
    .width('100%')
    .justifyContent(FlexAlign.Start)
    .margin({ top: 15, bottom: 15 })
    .onClick(() => {
      onItem()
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
      // 顶部用户信息区域
      Row() {
        Column() {
          Image($r('app.media.ic_user'))
            .height(66)
            .width(66)
            .objectFit(ImageFit.Contain)
            .margin({ top: 71 })

          Text('小猫')
            .fontSize(20)
            .margin({ bottom: 6 })
        }
        .width('100%')
      }
      .width('100%')
      .height('25%')
      .backgroundColor($r('app.color.silver_grey'))

      // 功能列表区域
      Column() {
        this.item('个人资料', () => {
          this.showInfo('个人资料', '昵称：小猫\n身份：家庭管理员\n已绑定设备：4 台')
        })
        Divider()
        this.item('语音控制', () => {
          this.showInfo('语音控制', '语音控制功能开发中，\n后续版本将支持语音开关灯、\n查询环境等指令。')
        })
        Divider()
        this.item('中枢与网关', () => {
          this.showInfo('中枢与网关', '网关地址：未配置\n连接状态：离线\n请前往各设备页配置网关 IP 与端口。')
        })
        Divider()
        this.item('密保问题', () => {
          this.showInfo('密保问题', '尚未设置密保问题。\n建议设置以保护账号与设备安全。')
        })
        Divider()
        this.item('设备管理', () => {
          this.showInfo('设备管理', '可在「设备」页查看和管理\n已接入的灯光、环境、门锁、\n烟雾报警设备。')
        })
        Divider()
        this.item('应用授权', () => {
          this.showInfo('应用授权', '已授权权限：\n网络访问（INTERNET）\n蓝牙（BLUETOOTH）')
        })
        Divider()
        this.item('检测更新', () => {
          this.showInfo('检测更新', '当前已是最新版本。')
        })
        Divider()
        this.item('关于', () => {
          this.showInfo('关于', 'Harmtwo 智能家居\n版本 v2.2.0\nHarmonyOS API 26')
        })
        Divider()
      }
      .width('100%')
      .flexGrow(1) // 使用剩余空间
    }
    .width('100%')
    .height('100%')
  }
}
