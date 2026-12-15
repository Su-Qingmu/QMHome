// SceneConfig.ets — 场景自动化配置页（Phase 3.2）
// 创建 条件-动作 自动化规则（如 "温度 > 30°C 时关灯"）
// 规则由 Environment 页收到温湿度数据时经 evaluateSceneRules 评估执行
import { SceneRule, loadSceneRules, saveSceneRules, nextSceneRuleId, SceneCondType, SceneActionType } from '../tools/AppModels';
import { AppTheme } from '../tools/Theme';

/** 条件选项显示文本 */
const COND_LABELS: string[] = ['温度高于', '温度低于', '湿度高于', '湿度低于'];
/** 条件选项值 */
const COND_VALUES: string[] = [
  SceneCondType.TEMP_ABOVE,
  SceneCondType.TEMP_BELOW,
  SceneCondType.HUMI_ABOVE,
  SceneCondType.HUMI_BELOW,
];
/** 动作选项显示文本 */
const ACTION_LABELS: string[] = ['开灯', '关灯', '发送自定义指令'];
/** 动作选项值 */
const ACTION_VALUES: string[] = [
  SceneActionType.LIGHT_ON,
  SceneActionType.LIGHT_OFF,
  SceneActionType.SEND,
];

/** 构造 Select 组件的选项数组 */
function buildSelectOptions(labels: string[]): SelectOption[] {
  const options: SelectOption[] = [];
  for (const label of labels) {
    const option: SelectOption = { value: label };
    options.push(option);
  }
  return options;
}

/** 条件下拉选项 */
const COND_SELECT_OPTIONS: SelectOption[] = buildSelectOptions(COND_LABELS);
/** 动作下拉选项 */
const ACTION_SELECT_OPTIONS: SelectOption[] = buildSelectOptions(ACTION_LABELS);

@Entry
@Component
struct SceneConfig {
  @State rules: SceneRule[] = [];
  // 新规则表单
  @State newName: string = '';
  @State newCondIndex: number = 0;
  @State newCondValue: string = '30';
  @State newActionIndex: number = 1;
  @State newActionValue: string = '';
  @State isAdding: boolean = false;

  aboutToAppear(): void {
    this.refreshRules();
  }

  private async refreshRules(): Promise<void> {
    this.rules = await loadSceneRules();
  }

  private condLabel(rule: SceneRule): string {
    for (let i = 0; i < COND_VALUES.length; i++) {
      if (COND_VALUES[i] === rule.condType) {
        return COND_LABELS[i] + ' ' + rule.condValue + (rule.condType === SceneCondType.TEMP_ABOVE || rule.condType === SceneCondType.TEMP_BELOW ? '°C' : '%');
      }
    }
    return rule.condType;
  }

  private actionLabel(rule: SceneRule): string {
    for (let i = 0; i < ACTION_VALUES.length; i++) {
      if (ACTION_VALUES[i] === rule.actionType) {
        if (rule.actionType === SceneActionType.SEND) {
          return ACTION_LABELS[i] + ' "' + rule.actionValue + '"';
        }
        return ACTION_LABELS[i];
      }
    }
    return rule.actionType;
  }

  // ==================== 规则增删改 ====================

  private async addRule(): Promise<void> {
    const name = this.newName.trim();
    const condValue = parseFloat(this.newCondValue);
    if (!name) {
      this.getUIContext().getPromptAction().showToast({ message: '请输入规则名称' });
      return;
    }
    if (isNaN(condValue)) {
      this.getUIContext().getPromptAction().showToast({ message: '请输入有效的条件阈值' });
      return;
    }
    if (ACTION_VALUES[this.newActionIndex] === SceneActionType.SEND && !this.newActionValue.trim()) {
      this.getUIContext().getPromptAction().showToast({ message: '请输入自定义指令内容' });
      return;
    }

    const rule = new SceneRule();
    rule.id = nextSceneRuleId(this.rules);
    rule.name = name;
    rule.condType = COND_VALUES[this.newCondIndex];
    rule.condValue = condValue;
    rule.actionType = ACTION_VALUES[this.newActionIndex];
    rule.actionValue = this.newActionValue.trim();
    rule.enabled = true;

    this.rules.push(rule);
    await saveSceneRules(this.rules);
    // 重置表单
    this.newName = '';
    this.newCondValue = '30';
    this.newActionValue = '';
    this.isAdding = false;
    this.getUIContext().getPromptAction().showToast({ message: '规则已创建' });
  }

  private async toggleRule(rule: SceneRule, enabled: boolean): Promise<void> {
    rule.enabled = enabled;
    await saveSceneRules(this.rules);
  }

  private async deleteRule(rule: SceneRule): Promise<void> {
    const remain: SceneRule[] = [];
    for (const item of this.rules) {
      if (item.id !== rule.id) {
        remain.push(item);
      }
    }
    this.rules = remain;
    await saveSceneRules(this.rules);
    this.getUIContext().getPromptAction().showToast({ message: '已删除 ' + rule.name });
  }

  // ==================== UI ====================

  build() {
    Column() {
      // 顶部标题栏
      Row() {
        Image($r('app.media.ic_back'))
          .width(24)
          .height(24)
          .onClick(() => {
            this.getUIContext().getRouter().back();
          })

        Text('场景自动化')
          .fontSize(20)
          .fontWeight(FontWeight.Bold)
          .layoutWeight(1)
          .textAlign(TextAlign.Center)

        Image($r('app.media.ic_add'))
          .width(24)
          .height(24)
          .onClick(() => {
            this.isAdding = !this.isAdding;
          })
      }
      .width('100%')
      .padding(16)

      Scroll() {
        Column() {
          // 新建规则表单
          if (this.isAdding) {
            Column() {
              Text('新建自动化规则')
                .fontSize(16)
                .fontWeight(FontWeight.Bold)
                .fontColor(AppTheme.TEXT_PRIMARY)
                .width('100%')

              TextInput({ placeholder: '规则名称（如：温度过高自动关灯）' })
                .height(40)
                .fontSize(14)
                .margin({ top: 12 })
                .onChange((value: string) => {
                  this.newName = value;
                })

              Text('当...')
                .fontSize(13)
                .fontColor($r('app.color.graphite_grey'))
                .margin({ top: 12 })
                .width('100%')

              Row() {
                Select(COND_SELECT_OPTIONS)
                  .selected(this.newCondIndex)
                  .value(COND_LABELS[this.newCondIndex])
                  .fontColor(AppTheme.TEXT_PRIMARY)
                  .font({ size: 14 })
                  .layoutWeight(1)
                  .onSelect((index: number) => {
                    this.newCondIndex = index;
                  })

                TextInput({ text: this.newCondValue })
                  .layoutWeight(1)
                  .height(40)
                  .fontSize(14)
                  .margin({ left: 8 })
                  .type(InputType.Number)
                  .onChange((value: string) => {
                    this.newCondValue = value;
                  })
              }
              .width('100%')
              .margin({ top: 8 })

              Text('执行动作...')
                .fontSize(13)
                .fontColor($r('app.color.graphite_grey'))
                .margin({ top: 12 })
                .width('100%')

              Select(ACTION_SELECT_OPTIONS)
                .selected(this.newActionIndex)
                .value(ACTION_LABELS[this.newActionIndex])
                .fontColor(AppTheme.TEXT_PRIMARY)
                .font({ size: 14 })
                .width('100%')
                .margin({ top: 8 })
                .onSelect((index: number) => {
                  this.newActionIndex = index;
                })

              if (ACTION_VALUES[this.newActionIndex] === SceneActionType.SEND) {
                TextInput({ placeholder: '输入要发送的指令内容' })
                  .height(40)
                  .fontSize(14)
                  .margin({ top: 10 })
                  .onChange((value: string) => {
                    this.newActionValue = value;
                  })
              }

              Row() {
                Button('取消')
                  .fontSize(14)
                  .height(38)
                  .layoutWeight(1)
                  .backgroundColor(AppTheme.TEXT_SECONDARY)
                  .onClick(() => {
                    this.isAdding = false;
                  })

                Button('创建规则')
                  .fontSize(14)
                  .height(38)
                  .layoutWeight(1)
                  .margin({ left: 12 })
                  .backgroundColor(AppTheme.BRAND_GREEN)
                  .onClick(() => {
                    this.addRule();
                  })
              }
              .width('100%')
              .margin({ top: 14 })
            }
            .padding(16)
            .backgroundColor(AppTheme.CARD_BG)
            .borderRadius(AppTheme.RADIUS_LG)
            .width('100%')
          }

          // 规则列表
          if (this.rules.length === 0 && !this.isAdding) {
            Column() {
              Text('暂无自动化规则')
                .fontSize(15)
                .fontColor($r('app.color.graphite_grey'))
              Text('点击右上角 + 创建，如 "温度高于 30°C 时关灯"')
                .fontSize(12)
                .fontColor($r('app.color.graphite_grey'))
                .margin({ top: 6 })
            }
            .width('100%')
            .padding(40)
            .backgroundColor(AppTheme.CARD_BG)
            .borderRadius(AppTheme.RADIUS_LG)
          }

          ForEach(this.rules, (rule: SceneRule) => {
            Column() {
              Row() {
                Column() {
                  Text(rule.name)
                    .fontSize(15)
                    .fontWeight(FontWeight.Bold)
                    .fontColor(AppTheme.TEXT_PRIMARY)
                    .maxLines(1)
                    .textOverflow({ overflow: TextOverflow.Ellipsis })
                  Text('当 ' + this.condLabel(rule) + ' → ' + this.actionLabel(rule))
                    .fontSize(12)
                    .fontColor($r('app.color.graphite_grey'))
                    .margin({ top: 4 })
                }
                .alignItems(HorizontalAlign.Start)
                .layoutWeight(1)

                Toggle({ type: ToggleType.Switch, isOn: rule.enabled })
                  .onChange((isOn: boolean) => {
                    this.toggleRule(rule, isOn);
                  })
              }
              .width('100%')

              Row() {
                Blank()

                Button('删除')
                  .fontSize(12)
                  .height(28)
                  .backgroundColor(AppTheme.TEXT_SECONDARY)
                  .onClick(() => {
                    this.deleteRule(rule);
                  })
              }
              .width('100%')
              .margin({ top: 4 })
            }
            .padding(16)
            .backgroundColor(AppTheme.CARD_BG)
            .borderRadius(AppTheme.RADIUS_LG)
            .width('100%')
            .margin({ top: 12 })
          }, (rule: SceneRule) => rule.id.toString() + (rule.enabled ? '1' : '0'))
        }
        .width('100%')
        .padding(16)
      }
      .layoutWeight(1)
      .width('100%')
    }
    .width('100%')
    .height('100%')
    .backgroundColor(AppTheme.PAGE_BG)
  }
}
