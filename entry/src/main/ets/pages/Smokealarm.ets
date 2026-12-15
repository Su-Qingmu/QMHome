// Smokealarm.ets — 烟雾报警传感器
import { SmokePrivacy } from './components/SmokePrivacy';
import { TcpConnectPanel } from './components/TcpConnectPanel';
import { AppTopBar } from './components/AppTopBar';
import { AppTheme } from '../tools/Theme';
import { Server, TcpState } from '../tools/server';

@Entry
@Component
export default struct Smokealarm {
  @State showSmokeAlert: boolean = false; // 控制弹窗显示
  @State rece: string = '未连接'
  @State TCP: Server = new Server()
  private pollTimer: number = -1

  aboutToDisappear(): void {
    this.stopPolling()
    this.TCP.setOnStatusChange(null)
    this.TCP.disconnect()
  }

  private startPolling(): void {
    this.stopPolling()
    this.pollTimer = setInterval(() => {
      if (this.TCP.connectionStatus === TcpState.CONNECTED) {
        this.TCP.inputText = '1'
        this.TCP.sendData()
        this.rece = this.TCP.mass
        if (this.TCP.mass === '超标') {
          this.showSmokeAlert = true
        }
      } else {
        this.stopPolling()
      }
    }, 5000)
  }

  private stopPolling(): void {
    if (this.pollTimer !== -1) {
      clearInterval(this.pollTimer)
      this.pollTimer = -1
    }
  }

  /** 传感器状态文案 */
  private statusText(): string {
    if (this.rece === '未连接') {
      return '未连接传感器'
    }
    if (this.rece === '超标') {
      return '检测到烟雾超标'
    }
    return '监测正常'
  }

  build() {
    Stack() { // 使用Stack叠加弹窗
      Column() {
        AppTopBar({
          title: '烟雾报警传感器',
          subtitle: '实时烟雾浓度监测',
          onBack: () => {
            this.getUIContext().getRouter().back();
          }
        })

        // 主要内容区域
        Scroll() {
          Column() {
            // 传感器状态卡片
            Column() {
              Row() {
                Image($r('app.media.ic_somkebell'))
                  .width(56)
                  .height(56)
                  .fillColor(AppTheme.ON_BRAND)

                Column() {
                  Text('烟雾传感器')
                    .fontSize(18)
                    .fontWeight(FontWeight.Bold)
                    .fontColor(AppTheme.ON_BRAND)

                  Text(this.statusText())
                    .fontSize(13)
                    .fontColor(AppTheme.ON_BRAND_MUTED)
                    .margin({ top: 4 })
                }
                .alignItems(HorizontalAlign.Start)
                .layoutWeight(1)
                .margin({ left: 14 })
              }
              .width('100%')
              .alignItems(VerticalAlign.Center)

              Row() {
                Text('实时上报')
                  .fontSize(13)
                  .fontColor(AppTheme.ON_BRAND_MUTED)
                  .layoutWeight(1)

                Text(this.rece)
                  .fontSize(14)
                  .fontWeight(FontWeight.Bold)
                  .fontColor(AppTheme.ON_BRAND)
              }
              .width('100%')
              .margin({ top: 16 })
            }
            .width('100%')
            .alignItems(HorizontalAlign.Start)
            .padding(20)
            .linearGradient(AppTheme.BRAND_GRADIENT)
            .borderRadius(AppTheme.RADIUS_LG)
            .shadow(AppTheme.CARD_SHADOW)

            // 测试报警按钮
            Button('模拟烟雾报警')
              .width('100%')
              .height(48)
              .fontSize(16)
              .backgroundColor(AppTheme.BRAND_BLUE)
              .fontColor(Color.White)
              .borderRadius(AppTheme.RADIUS_MD)
              .margin({ top: 16 })
              .onClick(() => {
                this.showSmokeAlert = true;
              })

            // 连接面板
            TcpConnectPanel({
              server: this.TCP,
              onConnected: () => {
                this.startPolling()
              },
              onDisconnected: () => {
                this.stopPolling()
              }
            })
            .margin({ top: 12, bottom: 20 })
          }
          .width('100%')
          .padding({ left: 16, right: 16, top: 16 })
        }
        .layoutWeight(1)
        .width('100%')

        // 弹窗组件（条件渲染）
        if (this.showSmokeAlert) {
          SmokePrivacy({ showAlert: this.showSmokeAlert })
        }
      }
      .width('100%')
      .height('100%')
    }
    .width('100%')
    .height('100%')
    .backgroundColor(AppTheme.PAGE_BG)
  }
}
