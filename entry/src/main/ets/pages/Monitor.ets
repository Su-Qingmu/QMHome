// Monitor.ets — 门锁监控
// 摄像头区 + 开锁记录（TCP 回调动态刷新）
import { Server, TcpState, IoTDeviceData } from '../tools/server'
import { TcpConnectPanel } from './components/TcpConnectPanel'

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

  build() {
    Column() {
      // 顶部标题栏
      Row() {
        Image($r('app.media.ic_back'))
          .width(24)
          .height(24)
          .margin({ right: 12 })
          .onClick(() => {
            this.getUIContext().getRouter().back()
          })
        Text('门锁监控')
          .fontSize(20)
          .fontWeight(FontWeight.Bold)
          .fontColor(Color.Black)
      }
      .width('100%')
      .padding(16)
      .justifyContent(FlexAlign.Start)

      // 顶部摄像头画面
      Stack() {
        Image(this.cameraImage)
          .width('100%')
          .height('100%')
          .objectFit(ImageFit.Cover)

        Text('实时监控中...')
          .fontSize(12)
          .fontColor(Color.White)
          .backgroundColor('#66000000')
          .padding(5)
          .borderRadius(10)
          .margin(10)
          .align(Alignment.TopStart)
      }
      .height('20%')
      .width('100%')
      .margin({ bottom: 10 })

      // 开锁记录
      Column() {
        Row() {
          Text('开锁记录')
            .fontSize(16)
            .fontWeight(FontWeight.Bold)
            .fontColor($r('app.color.jet_black'))
            .layoutWeight(1)
          Text(this.lockRecords.length + ' 条')
            .fontSize(12)
            .fontColor($r('app.color.jet_black'))
        }
        .width('100%')
        .margin({ bottom: 8 })

        if (this.lockRecords.length === 0) {
          Text('暂无开锁记录，连接设备后自动刷新')
            .fontSize(13)
            .fontColor(Color.Gray)
            .margin({ top: 20, bottom: 20 })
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
                    .fontColor($r('app.color.jet_black'))

                  // 开锁结果
                  Text(item.result)
                    .width('30%')
                    .textAlign(TextAlign.Center)
                    .fontSize(14)
                    .fontColor(item.result === '成功' ? '#00A000' : '#E00000')

                  // 开锁时间
                  Text(item.time)
                    .width('40%')
                    .textAlign(TextAlign.End)
                    .fontSize(12)
                    .fontColor($r('app.color.jet_black'))
                }
                .width('100%')
                .padding(10)
                .backgroundColor('#F5F5F5')
                .borderRadius(8)
              }
            }, (item: LockRecord, index: number) => item.time + '_' + index.toString())
          }
          .width('100%')
          .height(200)
          .scrollBar(BarState.Off)
        }
      }
      .width('90%')
      .padding(12)
      .backgroundColor(Color.White)
      .borderRadius(12)

      Text('最近上报: ' + this.rece)
        .fontSize(12)
        .fontColor($r('app.color.jet_black'))
        .margin({ top: 10 })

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
      .margin({ top: 10, bottom: 20 })
    }
    .width('100%')
    .height('100%')
    .backgroundColor($r('app.color.olive_green'))
    .alignItems(HorizontalAlign.Center)
  }
}
