// Light.ets — 灯光控制（原 test2 功能合并，含 Socket 发送与频率控制）
// 亮度/色温/开关状态通过 Preferences 持久化，重新进入自动恢复
import { Server, TcpState } from '../tools/server';
import { TcpConnectPanel } from './components/TcpConnectPanel';
import { AppTopBar } from './components/AppTopBar';
import { RingGauge } from './components/RingGauge';
import { prefUtil, PrefKeys } from '../tools/PreferencesUtil';
import { AppTheme } from '../tools/Theme';

@Entry
@Component
struct Light {
  @State bright: number = 0; // 内部使用的亮度值
  @State lastBright: number = 80; // 存储最后一次修改的亮度值，首次打开默认 80
  @State temperature: number = 50; // 色温值 0-100 (冷到暖)
  @State isOn: boolean = false; // 开关状态
  @State TCP: Server = new Server();
  private lastSendTime: number = 0; // 记录上次发送数据的时间
  private sendInterval: number = 200; // 发送间隔，200ms 即每秒 5 次

  aboutToAppear(): void {
    this.restorePreferences();
  }

  /** 恢复上次的灯光偏好 */
  private async restorePreferences(): Promise<void> {
    const savedBright = await prefUtil.getNumber(PrefKeys.LIGHT_LAST_BRIGHTNESS, 80);
    const savedTemp = await prefUtil.getNumber(PrefKeys.LIGHT_LAST_TEMPERATURE, 50);
    const savedOn = await prefUtil.getBoolean(PrefKeys.LIGHT_POWER_STATE, false);
    this.lastBright = savedBright;
    this.temperature = savedTemp;
    this.isOn = savedOn;
    this.bright = savedOn ? savedBright : 0;
  }

  /** 持久化当前灯光偏好 */
  private persistPreferences(): void {
    prefUtil.setNumber(PrefKeys.LIGHT_LAST_BRIGHTNESS, this.lastBright);
    prefUtil.setNumber(PrefKeys.LIGHT_LAST_TEMPERATURE, this.temperature);
    prefUtil.setBoolean(PrefKeys.LIGHT_POWER_STATE, this.isOn);
  }

  /** 灯状态文案 */
  private statusText(): string {
    return this.isOn ? '灯光已开启' : '灯光已关闭';
  }

  /** 色温文案 */
  private temperatureText(): string {
    return this.temperature > 50 ? '暖光' : '冷光';
  }

  build() {
    Column() {
      AppTopBar({
        title: '灯光控制',
        subtitle: 'TCP 实时下发',
        onBack: () => {
          this.getUIContext().getRouter().back();
        }
      })

      Scroll() {
        Column() {
          // 顶部渐变控制区
          Column() {
            Row() {
              Row() {
                Image($r('app.media.ic_lamp'))
                  .width(28)
                  .height(28)
                  .fillColor(AppTheme.ON_BRAND)
              }
              .width(56)
              .height(56)
              .borderRadius(28)
              .backgroundColor('#33FFFFFF')
              .justifyContent(FlexAlign.Center)

              Column() {
                Text('客厅灯')
                  .fontSize(18)
                  .fontWeight(FontWeight.Bold)
                  .fontColor(AppTheme.ON_BRAND)

                Text(this.statusText())
                  .fontSize(12)
                  .fontColor(AppTheme.ON_BRAND_MUTED)
                  .margin({ top: 4 })
              }
              .alignItems(HorizontalAlign.Start)
              .layoutWeight(1)
              .margin({ left: 14 })

              Toggle({ type: ToggleType.Switch, isOn: this.isOn })
                .selectedColor(AppTheme.BRAND_GREEN)
                .switchPointColor(Color.White)
                .onChange((isOn: boolean) => {
                  this.isOn = isOn;
                  if (isOn) {
                    this.bright = this.lastBright;
                  } else {
                    this.lastBright = this.bright;
                    this.bright = 0;
                  }
                  this.persistPreferences();
                  this.sendBrightnessValueOverSocket(this.bright);
                })
            }
            .width('100%')
            .alignItems(VerticalAlign.Center)

            // 亮度环形仪表
            RingGauge({
              value: this.bright,
              total: 100,
              displayText: `${this.bright}%`,
              caption: '当前亮度',
              gaugeColor: AppTheme.BRAND_BLUE,
              gaugeSize: 120
            })
            .margin({ top: 18 })
          }
          .width('100%')
          .alignItems(HorizontalAlign.Start)
          .padding(20)
          .linearGradient(AppTheme.BRAND_GRADIENT)
          .borderRadius(AppTheme.RADIUS_LG)
          .shadow(AppTheme.CARD_SHADOW)

          // 亮度调节
          Column() {
            Row() {
              Image($r('app.media.ic_brightness_low'))
                .width(20)
                .height(20)
                .margin({ right: 4 })

              Slider({
                value: this.bright,
                min: 0,
                max: 100,
                step: 1,
                style: SliderStyle.OutSet
              })
                .layoutWeight(1)
                .blockColor(AppTheme.BRAND_BLUE)
                .trackColor(AppTheme.DIVIDER)
                .selectedColor(AppTheme.BRAND_BLUE)
                .onChange((value: number) => {
                  this.bright = value;
                  this.lastBright = value;
                  this.persistPreferences();
                  // 控制发送频率
                  const currentTime = Date.now();
                  if (currentTime - this.lastSendTime >= this.sendInterval) {
                    this.sendBrightnessValueOverSocket(value);
                    this.lastSendTime = currentTime;
                  }
                })

              Image($r('app.media.ic_brightness_high'))
                .width(20)
                .height(20)
                .margin({ left: 4 })
            }
            .width('100%')
            .alignItems(VerticalAlign.Center)

            Text('亮度: ' + this.bright + '%')
              .fontSize(13)
              .fontColor(AppTheme.TEXT_SECONDARY)
              .margin({ top: 10 })
          }
          .width('100%')
          .padding(16)
          .backgroundColor(AppTheme.CARD_BG)
          .borderRadius(AppTheme.RADIUS_LG)
          .shadow(AppTheme.CARD_SHADOW)
          .margin({ top: 12 })

          // 色温调节
          Column() {
            Row() {
              Image($r('app.media.ic_temp_cold'))
                .width(20)
                .height(20)
                .margin({ right: 4 })

              Slider({
                value: this.temperature,
                min: 0,
                max: 100,
                step: 1,
                style: SliderStyle.OutSet
              })
                .layoutWeight(1)
                .blockColor(AppTheme.BRAND_GREEN)
                .trackColor(AppTheme.DIVIDER)
                .selectedColor(AppTheme.BRAND_GREEN)
                .onChange((value: number) => {
                  this.temperature = value;
                  this.persistPreferences();
                })

              Image($r('app.media.ic_temp_warm'))
                .width(20)
                .height(20)
                .margin({ left: 4 })
            }
            .width('100%')
            .alignItems(VerticalAlign.Center)

            // 冷暖渐变指示条
            Row()
              .width('100%')
              .height(6)
              .borderRadius(3)
              .linearGradient({
                angle: 0,
                colors: [['#4DA3FF', 0.0], ['#FFB74D', 0.5], ['#FF7043', 1.0]]
              })
              .margin({ top: 14 })

            Text('色温: ' + this.temperatureText() + ' (' + this.temperature + '%)')
              .fontSize(13)
              .fontColor(AppTheme.TEXT_SECONDARY)
              .margin({ top: 10 })
          }
          .width('100%')
          .padding(16)
          .backgroundColor(AppTheme.CARD_BG)
          .borderRadius(AppTheme.RADIUS_LG)
          .shadow(AppTheme.CARD_SHADOW)
          .margin({ top: 12 })

          // 指令下发
          Column() {
            Text('发送自定义指令')
              .fontSize(15)
              .fontWeight(FontWeight.Medium)
              .fontColor(AppTheme.TEXT_PRIMARY)
              .width('100%')

            TextInput({ placeholder: '在这里输入要发送的信息' })
              .width('100%')
              .height(42)
              .fontSize(14)
              .backgroundColor(AppTheme.CARD_BG_ALT)
              .borderRadius(AppTheme.RADIUS_SM)
              .margin({ top: 12 })
              .onChange((value: string) => {
                this.TCP.inputText = value;
              })

            Button('发送')
              .width('100%')
              .height(42)
              .fontSize(15)
              .backgroundColor(AppTheme.BRAND_BLUE)
              .fontColor(Color.White)
              .borderRadius(AppTheme.RADIUS_SM)
              .margin({ top: 10 })
              .onClick(() => {
                this.TCP.sendData();
              })
          }
          .width('100%')
          .padding(16)
          .backgroundColor(AppTheme.CARD_BG)
          .borderRadius(AppTheme.RADIUS_LG)
          .shadow(AppTheme.CARD_SHADOW)
          .margin({ top: 12 })

          // TCP 连接面板
          TcpConnectPanel({
            server: this.TCP
          })
          .margin({ top: 12 })
        }
        .width('100%')
        .padding({ left: 16, right: 16, top: 16, bottom: 24 })
      }
      .layoutWeight(1)
      .width('100%')
    }
    .width('100%')
    .height('100%')
    .backgroundColor(AppTheme.PAGE_BG)
  }

  // 发送亮度值的 Socket 信息
  sendBrightnessValueOverSocket(value: number) {
    // 确保已经连接到服务器
    if (this.TCP.connectionStatus === TcpState.CONNECTED) {
      // 确保发送的值在 0 - 100 范围内
      const validValue = Math.min(100, Math.max(0, value));
      // 设置要发送的数据，这里将亮度值转换为字符串发送
      this.TCP.inputText = validValue.toString();
      // 调用 Server 类的 sendData 方法发送数据
      this.TCP.sendData();
    } else {
      console.log('尚未连接到服务器，无法发送数据');
    }
  }
}
