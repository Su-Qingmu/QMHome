// Environment.ets — 环境监测
// TCP 实时数据联动 + 温湿度趋势图（Canvas 自绘）+ 场景自动化规则评估
import { Server, TcpState, IoTDeviceData } from '../tools/server'
import { TcpConnectPanel } from './components/TcpConnectPanel'
import { evaluateSceneRules } from '../tools/AppModels'

const MAX_HISTORY = 30; // 趋势图最多保留 30 个采样点

@Entry
@Component
export default struct Environment {
  @State indoorTemp: number = 0 // 室内温度
  @State indoorHumidity: number = 0 // 室内湿度
  @State outdoorTemp: number = 0 // 室外温度
  @State outdoorHumidity: number = 0 // 室外湿度
  @State rece: string = '未连接'
  @State historyTemp: number[] = [] // 温度历史
  @State historyHumidity: number[] = [] // 湿度历史

  private TCP: Server = new Server()
  private pollTimer: number = -1
  private chartCtx: CanvasRenderingContext2D = new CanvasRenderingContext2D(new RenderingContextSettings(true))

  aboutToAppear(): void {
    this.TCP.setOnTcpData((raw: string, deviceData: IoTDeviceData) => {
      this.rece = raw
      const temp = this.TCP.parseNumber(this.TCP.getDeviceData(deviceData, 0) ?? '')
      const humidity = this.TCP.parseNumber(this.TCP.getDeviceData(deviceData, 1) ?? '')
      if (temp !== null) {
        this.indoorTemp = temp
        this.pushHistory(this.historyTemp, temp)
      }
      if (humidity !== null) {
        this.indoorHumidity = humidity
        this.pushHistory(this.historyHumidity, humidity)
      }
      this.drawChart()
      // 评估场景自动化规则（温度/湿度条件触发动作指令）
      evaluateSceneRules(this.TCP, this.indoorTemp, this.indoorHumidity)
    })
  }

  aboutToDisappear(): void {
    this.stopPolling()
    this.TCP.setOnTcpData(null)
    this.TCP.disconnect()
  }

  private pushHistory(history: number[], sample: number): void {
    history.push(sample)
    if (history.length > MAX_HISTORY) {
      history.shift()
    }
  }

  private startPolling(): void {
    this.stopPolling()
    this.pollTimer = setInterval(() => {
      if (this.TCP.connectionStatus === TcpState.CONNECTED) {
        this.TCP.sendData('1') // 查询指令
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

  // ==================== 趋势图绘制 ====================

  private drawChart(): void {
    const ctx = this.chartCtx
    const width = ctx.width
    const height = ctx.height
    if (width <= 0 || height <= 0) {
      return
    }
    ctx.clearRect(0, 0, width, height)

    // 网格
    ctx.strokeStyle = '#33228B22'
    ctx.lineWidth = 0.5
    for (let i = 1; i < 4; i++) {
      const y = height * i / 4
      ctx.beginPath()
      ctx.moveTo(0, y)
      ctx.lineTo(width, y)
      ctx.stroke()
    }

    this.drawSeries(ctx, width, height, this.historyTemp, '#228B22')
    this.drawSeries(ctx, width, height, this.historyHumidity, '#1E90FF')
  }

  private drawSeries(ctx: CanvasRenderingContext2D, width: number, height: number,
    series: number[], color: string): void {
    if (series.length === 0) {
      return
    }
    let min = series[0]
    let max = series[0]
    for (const sample of series) {
      if (sample < min) {
        min = sample
      }
      if (sample > max) {
        max = sample
      }
    }
    if (max - min < 1) {
      max = min + 1 // 避免平线时除零
    }
    const top = height * 0.1
    const bottom = height * 0.9
    ctx.strokeStyle = color
    ctx.lineWidth = 2
    ctx.beginPath()
    for (let i = 0; i < series.length; i++) {
      const x = series.length === 1 ? width / 2 : width * i / (series.length - 1)
      const y = bottom - (series[i] - min) / (max - min) * (bottom - top)
      if (i === 0) {
        ctx.moveTo(x, y)
      } else {
        ctx.lineTo(x, y)
      }
    }
    ctx.stroke()
  }

  // ==================== 页面 ====================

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
        Text('环境监测')
          .fontSize(20)
          .fontWeight(FontWeight.Bold)
          .fontColor(Color.Black)
      }
      .width('100%')
      .padding(16)
      .justifyContent(FlexAlign.Start)

      Scroll() {
        Column() {
          // 温湿度卡片 - 居中占25%
          Column() {
            // 温度显示
            Row() {
              Image($r('app.media.ic_temperature'))
                .width(30)
                .height(30)
                .margin({ right: 8 })
              Column() {
                Text('实时温度')
                  .fontSize(14)
                  .fontColor($r('app.color.jet_black'))
                Text(`${this.indoorTemp}°C`)
                  .fontSize(20)
                  .fontWeight(FontWeight.Bold)
                  .fontColor($r('app.color.dark_green'))
              }
            }
            .margin({ bottom: 12 })

            // 湿度显示
            Row() {
              Image($r('app.media.ic_humidity'))
                .width(30)
                .height(30)
                .margin({ right: 8 })
              Column() {
                Text('实时湿度')
                  .fontSize(14)
                  .fontColor($r('app.color.jet_black'))
                Text(`${this.indoorHumidity}%`)
                  .fontSize(20)
                  .fontWeight(FontWeight.Bold)
                  .fontColor($r('app.color.dark_green'))
              }
            }
          }
          .width('90%')
          .height(160)
          .justifyContent(FlexAlign.Center)
          .alignItems(HorizontalAlign.Center)
          .backgroundColor(Color.White)
          .borderRadius(12)
          .margin({ top: 8 })

          // 温湿度趋势图
          Column() {
            Text('温湿度趋势（最近 ' + this.historyTemp.length + ' 次）')
              .fontSize(14)
              .fontWeight(FontWeight.Bold)
              .fontColor($r('app.color.jet_black'))
              .margin({ bottom: 8 })

            Canvas(this.chartCtx)
              .width('100%')
              .height(120)
              .onReady(() => {
                this.drawChart()
              })

            Row() {
              Row() {
                Row().width(8).height(8).borderRadius(4).backgroundColor('#228B22').margin({ right: 4 })
                Text('温度°C')
                  .fontSize(12)
                  .fontColor($r('app.color.jet_black'))
              }
              .margin({ right: 16 })

              Row() {
                Row().width(8).height(8).borderRadius(4).backgroundColor('#1E90FF').margin({ right: 4 })
                Text('湿度%')
                  .fontSize(12)
                  .fontColor($r('app.color.jet_black'))
              }
            }
            .margin({ top: 8 })
          }
          .width('90%')
          .padding(16)
          .backgroundColor(Color.White)
          .borderRadius(12)
          .margin({ top: 12 })

          // 环境数据列表
          Column() {
            // 室内环境
            Column() {
              Text('室内环境')
                .fontSize(18)
                .fontWeight(FontWeight.Bold)
                .fontColor(Color.White)
                .margin({ bottom: 8 })

              Row() {
                Text('温度:')
                  .fontSize(16)
                  .fontColor(Color.White)
                  .margin({ right: 8 })
                Text(`${this.indoorTemp}°C`)
                  .fontSize(16)
                  .fontWeight(FontWeight.Bold)
                  .fontColor(Color.White)
              }
              .margin({ bottom: 4 })

              Row() {
                Text('湿度:')
                  .fontSize(16)
                  .fontColor(Color.White)
                  .margin({ right: 8 })
                Text(`${this.indoorHumidity}%`)
                  .fontSize(16)
                  .fontWeight(FontWeight.Bold)
                  .fontColor(Color.White)
              }
            }
            .width('100%')
            .padding(16)
            .backgroundColor($r('app.color.dark_green'))
            .borderRadius(12)
            .margin({ top: 12 })

            // 室外环境
            Column() {
              Text('室外环境')
                .fontSize(18)
                .fontWeight(FontWeight.Bold)
                .fontColor(Color.White)
                .margin({ bottom: 8 })

              Row() {
                Text('温度:')
                  .fontSize(16)
                  .fontColor(Color.White)
                  .margin({ right: 8 })
                Text(`${this.outdoorTemp}°C`)
                  .fontSize(16)
                  .fontWeight(FontWeight.Bold)
                  .fontColor(Color.White)
              }
              .margin({ bottom: 4 })

              Row() {
                Text('湿度:')
                  .fontSize(16)
                  .fontColor(Color.White)
                  .margin({ right: 8 })
                Text(`${this.outdoorHumidity}%`)
                  .fontSize(16)
                  .fontWeight(FontWeight.Bold)
                  .fontColor(Color.White)
              }

              Row() {
                Text('空气质量:')
                  .fontSize(16)
                  .fontColor(Color.White)
                  .margin({ right: 8 })
                Text('良好')
                  .fontSize(16)
                  .fontWeight(FontWeight.Bold)
                  .fontColor(Color.Green)
              }
              .margin({ top: 4 })
            }
            .width('100%')
            .padding(16)
            .backgroundColor($r('app.color.dark_green'))
            .borderRadius(12)
            .margin({ top: 12 })
          }
          .width('90%')

          Text('最近上报: ' + this.rece)
            .fontSize(12)
            .fontColor($r('app.color.jet_black'))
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
      }
      .layoutWeight(1)
      .align(Alignment.Top)
    }
    .width('100%')
    .height('100%')
    .backgroundColor($r('app.color.olive_green'))
    .alignItems(HorizontalAlign.Center)
  }
}
