// Monitor.ets — 门锁监控
// 摄像头区 + 开锁记录（TCP 回调动态刷新）
import { Server, TcpState, IoTDeviceData } from '../tools/server'
import { TcpConnectPanel } from './components/TcpConnectPanel'
import { AppTopBar } from './components/AppTopBar'
import { AppTheme } from '../tools/Theme'

const MAX_RECORDS = 50; // 最多保留 50 条开锁记录

interface LockRecord {
  method: string;
  result: string;
  time: string;
}

@Entry
@Component
export default struct Monitors {
  @State cameraImage: Resource = $r('app.media.ic_lock_closed') // 默认摄像头图片
  @State lockRecords: Array<LockRecord> = [] // 开锁记录
  @State rece: string = '未连接'

  private TCP: Server = new Server()
  private pollTimer: number = -1

  aboutToAppear(): void {
    this.TCP.setOnTcpData((raw: string, deviceData: IoTDeviceData) => {
      this.rece = raw
      this.addLockRecord(deviceData)
    })
  }

  aboutToDisappear(): void {
    this.stopPolling()
    this.TCP.setOnTcpData(null)
    this.TCP.disconnect()
  }

  // 根据上报数据生成开锁记录: "设备名,方式码,结果码,..."
  private addLockRecord(deviceData: IoTDeviceData): void {
    const methodCode = this.TCP.parseNumber(this.TCP.getDeviceData(deviceData, 0) ?? '') ?? -1
    const resultCode = this.TCP.parseNumber(this.TCP.getDeviceData(deviceData, 1) ?? '') ?? 1

    let method = '传感器上报'
    if (methodCode === 1) {
      method = 'NFC'
    } else if (methodCode === 2) {
      method = '人脸识别'
    } else if (methodCode === 3) {
      method = 'APP远程'
    } else if (methodCode === 4) {
      method = '密码'
    } else if (methodCode === 5) {
      method = '指纹'
    }

    const record: LockRecord = {
      method: method,
      result: resultCode === 1 ? '成功' : '失败',
      time: this.formatTime(Date.now())
    }
    this.lockRecords.unshift(record)
    if (this.lockRecords.length > MAX_RECORDS) {
      this.lockRecords.pop()
    }

    if (record.result === '成功') {
      this.cameraImage = $r('app.media.lock_open_fill')
    } else {
      this.cameraImage = $r('app.media.ic_lock_closed')
    }
  }

  private formatTime(ts: number): string {
    const d = new Date(ts)
    const pad = (n: number): string => (n < 10 ? '0' + n.toString() : n.toString())
    return `${d.getFullYear()}-${pad(d.getMonth() + 1)}-${pad(d.getDate())} ` +
      `${pad(d.getHours())}:${pad(d.getMinutes())}:${pad(d.getSeconds())}`
  }

  private startPolling(): void {
    this.stopPolling()
    this.pollTimer = setInterval(() => {
      if (this.TCP.connectionStatus === TcpState.CONNECTED) {
        this.TCP.sendData('1') // 查询门锁状态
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

  /** 门锁状态文案 */
  private lockStateText(): string {
    if (this.lockRecords.length === 0) {
      return '等待设备上报'
    }
    return this.lockRecords[0].result === '成功' ? '最近一次开锁成功' : '最近一次开锁失败'
  }

  build() {
    Column() {
      AppTopBar({
        title: '门锁监控',
        subtitle: '实时画面与开锁记录',
        onBack: () => {
          this.getUIContext().getRouter().back()
        }
      })

      Scroll() {
        Column() {
          // 顶部摄像头画面
          Stack() {
            Image(this.cameraImage)
              .width('100%')
              .height('100%')
              .objectFit(ImageFit.Cover)
              .fillColor(AppTheme.BRAND_BLUE)

            Row() {
              Row()
                .width(8)
                .height(8)
                .borderRadius(4)
                .backgroundColor(AppTheme.STATUS_ONLINE)
                .margin({ right: 6 })
              Text('实时监控中')
                .fontSize(12)
                .fontColor(Color.White)
            }
            .padding({ left: 10, right: 12, top: 6, bottom: 6 })
            .borderRadius(AppTheme.RADIUS_PILL)
            .backgroundColor('#66000000')
            .margin(10)
            .align(Alignment.TopStart)
          }
          .height(200)
          .width('100%')
          .borderRadius(AppTheme.RADIUS_LG)
          .clip(true)
          .shadow(AppTheme.CARD_SHADOW)

          // 开锁记录
          Column() {
            Row() {
              Text('开锁记录')
                .fontSize(16)
                .fontWeight(FontWeight.Bold)
                .fontColor(AppTheme.TEXT_PRIMARY)
                .layoutWeight(1)
              Text(this.lockRecords.length + ' 条')
                .fontSize(12)
                .fontColor(AppTheme.TEXT_TERTIARY)
            }
            .width('100%')
            .margin({ bottom: 10 })

            Text(this.lockStateText())
              .fontSize(12)
              .fontColor(AppTheme.TEXT_SECONDARY)
              .width('100%')
              .margin({ bottom: 10 })

            if (this.lockRecords.length === 0) {
              Text('暂无开锁记录，连接设备后自动刷新')
                .fontSize(13)
                .fontColor(AppTheme.TEXT_TERTIARY)
                .width('100%')
                .padding({ top: 24, bottom: 24 })
                .textAlign(TextAlign.Center)
            } else {
              List({ space: 8 }) {
                ForEach(this.lockRecords, (item: LockRecord, index: number) => {
                  ListItem() {
                    Row() {
                      // 开锁方式
                      Text(item.method)
                        .width('30%')
                        .textAlign(TextAlign.Start)
                        .fontSize(14)
                        .fontColor(AppTheme.TEXT_PRIMARY)

                      // 开锁结果
                      Text(item.result)
                        .width('30%')
                        .textAlign(TextAlign.Center)
                        .fontSize(14)
                        .fontWeight(FontWeight.Medium)
                        .fontColor(item.result === '成功' ? AppTheme.STATUS_ONLINE : AppTheme.STATUS_ERROR)

                      // 开锁时间
                      Text(item.time)
                        .width('40%')
                        .textAlign(TextAlign.End)
                        .fontSize(12)
                        .fontColor(AppTheme.TEXT_TERTIARY)
                    }
                    .width('100%')
                    .padding(10)
                    .backgroundColor(AppTheme.CARD_BG_ALT)
                    .borderRadius(AppTheme.RADIUS_SM)
                  }
                }, (item: LockRecord, index: number) => item.time + '_' + index.toString())
              }
              .width('100%')
              .height(220)
              .scrollBar(BarState.Off)
            }
          }
          .width('100%')
          .padding(16)
          .backgroundColor(AppTheme.CARD_BG)
          .borderRadius(AppTheme.RADIUS_LG)
          .shadow(AppTheme.CARD_SHADOW)
          .margin({ top: 12 })

          Text('最近上报: ' + this.rece)
            .fontSize(12)
            .fontColor(AppTheme.TEXT_TERTIARY)
            .width('100%')
            .margin({ top: 12 })

          // TCP 连接面板
          TcpConnectPanel({
            server: this.TCP,
            onConnected: () => {
              this.startPolling()
              this.TCP.sendData('1')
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
    }
    .width('100%')
    .height('100%')
    .backgroundColor(AppTheme.PAGE_BG)
  }
}
