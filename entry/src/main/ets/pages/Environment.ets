// Environment.ets — 环境监测
// TCP 实时数据联动 + 温湿度趋势图（Canvas 自绘）+ 场景自动化规则评估
import { Server, TcpState, IoTDeviceData } from '../tools/server'
import { TcpConnectPanel } from './components/TcpConnectPanel'
import { AppTopBar } from './components/AppTopBar'
import { RingGauge } from './components/RingGauge'
import { evaluateSceneRules } from '../tools/AppModels'
import { AppTheme } from '../tools/Theme'

const MAX_HISTORY = 30; // 趋势图最多保留 30 个采样点
const COLOR_TEMP = '#00C853'; // 温度曲线色（与主题一致）
const COLOR_HUMIDITY = '#007AFF'; // 湿度曲线色（与主题一致）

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

  /** 温度环的量程（-20 ~ 60 摄氏度） */
  private tempGaugeValue(): number {
    const shifted = this.indoorTemp + 20
    return Math.min(80, Math.max(0, shifted))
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
    ctx.strokeStyle = '#22228844'
    ctx.lineWidth = 0.5
    for (let i = 1; i < 4; i++) {
      const y = height * i / 4
      ctx.beginPath()
      ctx.moveTo(0, y)
      ctx.lineTo(width, y)
      ctx.stroke()
    }

    this.drawSeries(ctx, width, height, this.historyTemp, COLOR_TEMP)
    this.drawSeries(ctx, width, height, this.historyHumidity, COLOR_HUMIDITY)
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
      AppTopBar({
        title: '环境监测',
        subtitle: '温湿度实时上报',
        onBack: () => {
          this.getUIContext().getRouter().back()
        }
      })

      Scroll() {
        Column() {
          // 温湿度环形仪表
          Row() {
            RingGauge({
              value: this.tempGaugeValue(),
              total: 80,
              displayText: `${this.indoorTemp}°C`,
              caption: '实时温度',
              gaugeColor: AppTheme.BRAND_GREEN
            })

            RingGauge({
              value: this.indoorHumidity,
              total: 100,
              displayText: `${this.indoorHumidity}%`,
              caption: '实时湿度',
              gaugeColor: AppTheme.BRAND_BLUE
            })
          }
          .width('100%')
          .justifyContent(FlexAlign.SpaceEvenly)
          .padding(16)
          .backgroundColor(AppTheme.CARD_BG)
          .borderRadius(AppTheme.RADIUS_LG)
          .shadow(AppTheme.CARD_SHADOW)
          .margin({ top: 16 })

          // 温湿度趋势图
          Column() {
            Row() {
              Text('温湿度趋势')
                .fontSize(15)
                .fontWeight(FontWeight.Bold)
                .fontColor(AppTheme.TEXT_PRIMARY)
                .layoutWeight(1)

              Text(`${this.historyTemp.length} 次采样`)
                .fontSize(12)
                .fontColor(AppTheme.TEXT_TERTIARY)
            }
            .width('100%')
            .margin({ bottom: 10 })

            Canvas(this.chartCtx)
              .width('100%')
              .height(130)
              .onReady(() => {
                this.drawChart()
              })

            Row() {
              Row() {
                Row().width(8).height(8).borderRadius(4).backgroundColor(COLOR_TEMP).margin({ right: 4 })
                Text('温度°C')
                  .fontSize(12)
                  .fontColor(AppTheme.TEXT_SECONDARY)
              }
              .margin({ right: 16 })

              Row() {
                Row().width(8).height(8).borderRadius(4).backgroundColor(COLOR_HUMIDITY).margin({ right: 4 })
                Text('湿度%')
                  .fontSize(12)
                  .fontColor(AppTheme.TEXT_SECONDARY)
              }
            }
            .width('100%')
            .margin({ top: 10 })
          }
          .width('100%')
          .padding(16)
          .backgroundColor(AppTheme.CARD_BG)
          .borderRadius(AppTheme.RADIUS_LG)
          .shadow(AppTheme.CARD_SHADOW)
          .margin({ top: 12 })

          // 环境数据列表
          Row() {
            Column() {
              Text('室内环境')
                .fontSize(15)
                .fontWeight(FontWeight.Bold)
                .fontColor(AppTheme.TEXT_PRIMARY)
                .width('100%')
                .margin({ bottom: 10 })

              Row() {
                Text('温度')
                  .fontSize(13)
                  .fontColor(AppTheme.TEXT_SECONDARY)
                  .layoutWeight(1)
                Text(`${this.indoorTemp}°C`)
                  .fontSize(15)
                  .fontWeight(FontWeight.Bold)
                  .fontColor(AppTheme.BRAND_GREEN)
              }
              .width('100%')
              .margin({ bottom: 8 })

              Row() {
                Text('湿度')
                  .fontSize(13)
                  .fontColor(AppTheme.TEXT_SECONDARY)
                  .layoutWeight(1)
                Text(`${this.indoorHumidity}%`)
                  .fontSize(15)
                  .fontWeight(FontWeight.Bold)
                  .fontColor(AppTheme.BRAND_BLUE)
              }
              .width('100%')
            }
            .layoutWeight(1)
            .padding(14)
            .backgroundColor(AppTheme.CARD_BG)
            .borderRadius(AppTheme.RADIUS_LG)
            .shadow(AppTheme.CARD_SHADOW)

            Blank().width(10)

            Column() {
              Text('室外环境')
                .fontSize(15)
                .fontWeight(FontWeight.Bold)
                .fontColor(AppTheme.TEXT_PRIMARY)
                .width('100%')
                .margin({ bottom: 10 })

              Row() {
                Text('温度')
                  .fontSize(13)
                  .fontColor(AppTheme.TEXT_SECONDARY)
                  .layoutWeight(1)
                Text(`${this.outdoorTemp}°C`)
                  .fontSize(15)
                  .fontWeight(FontWeight.Bold)
                  .fontColor(AppTheme.TEXT_PRIMARY)
              }
              .width('100%')
              .margin({ bottom: 8 })

              Row() {
                Text('空气质量')
                  .fontSize(13)
                  .fontColor(AppTheme.TEXT_SECONDARY)
                  .layoutWeight(1)
                Text('良好')
                  .fontSize(15)
                  .fontWeight(FontWeight.Bold)
                  .fontColor(AppTheme.STATUS_ONLINE)
              }
              .width('100%')
            }
            .layoutWeight(1)
            .padding(14)
            .backgroundColor(AppTheme.CARD_BG)
            .borderRadius(AppTheme.RADIUS_LG)
            .shadow(AppTheme.CARD_SHADOW)
          }
          .width('100%')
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
        .padding({ left: 16, right: 16 })
      }
      .layoutWeight(1)
      .width('100%')
    }
    .width('100%')
    .height('100%')
    .backgroundColor(AppTheme.PAGE_BG)
  }
}
