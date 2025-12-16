/**
 * 设置页面
 * 提供个性化设置和系统功能配置
 */

import { AppInitService } from '../service/AppInitService';
import { AutoBackupService } from '../service/AutoBackupService';
import { ThemeService } from '../service/ThemeService';
import { ReminderNotificationService } from '../service/ReminderNotificationService';
import { CloudBackupService } from '../service/CloudBackupService';
import { ThemeConstants } from '../common/ThemeConstants';
import { FontSizeConstants, FontSizeConfig } from '../common/FontSizeConstants';
import { DarkModeConstants } from '../common/DarkModeConstants';
import { AppSettings, ViewMode, RecordType, ThemeColor, CustomEventType } from '../model/DataModels';
import { router } from '@kit.ArkUI';
// import { Blank } from '@ohos.arkui.advanced';
import { promptAction } from '@kit.ArkUI';
import { window } from '@kit.ArkUI';
import { common } from '@kit.AbilityKit';
import { Want } from '@kit.AbilityKit';
import { BusinessError } from '@kit.BasicServicesKit';

@Entry
@Component
struct SettingsPage {
  @State settings: AppSettings = {
    theme: 'auto',
    themeColorId: 'red',
    fontSize: 'medium',
    viewMode: ViewMode.LIST,
    defaultRecordType: RecordType.SENT,
    customAmounts: [100, 200, 500, 600, 1000],
    customEventTypes: [],
    autoBackup: true,
    autoBackupFrequency: 'daily',
    maxBackupCount: 7,
    lastBackupTime: 0,
    biometricAuth: false,
    notificationEnabled: true,
    syncEnabled: false
  };
  @State showThemeDialog: boolean = false;
  @State showFontSizeDialog: boolean = false;
  @State showViewModeDialog: boolean = false;
  @State showBackupFrequencyDialog: boolean = false;
  @State showMaxBackupCountDialog: boolean = false;
  @State showThemeColorDialog: boolean = false;
  @State showCustomAmountsDialog: boolean = false;
  @State showCustomEventTypesDialog: boolean = false;
  @State isBackingUp: boolean = false;
  @State newCustomAmount: string = '';
  @State newEventTypeName: string = '';
  @State newEventTypeIcon: string = '📝';
  @State newEventTypeColor: string = '#1890FF';
  @State currentTheme: ThemeColor = {
    id: 'red',
    name: '中国红',
    primaryColor: '#CA3A32',
    backgroundColor: '#FFFFFF',
    textColor: '#262626',
    accentColor: '#F5222D'
  };
  @StorageLink('darkMode') isDarkMode: boolean = false;

  private appInitService: AppInitService = AppInitService.getInstance();
  private autoBackupService: AutoBackupService = AutoBackupService.getInstance();
  private themeService: ThemeService = ThemeService.getInstance();
  private reminderService: ReminderNotificationService = ReminderNotificationService.getInstance();
  private cloudBackupService: CloudBackupService = CloudBackupService.getInstance();

  aboutToAppear() {
    this.loadSettings();
    this.setStatusBarColor();
  }

  /**
   * 设置状态栏颜色 - 使用动态主题颜色
   */
  private async setStatusBarColor() {
    try {
      const context = getContext(this) as common.UIAbilityContext;
      const windowClass = await window.getLastWindow(context);
      if (windowClass) {
        windowClass.setWindowSystemBarProperties({
          statusBarContentColor: '#FFFFFF',
          statusBarColor: this.currentTheme.primaryColor
        });
      }
    } catch (error) {
      console.error('设置状态栏颜色失败:', JSON.stringify(error));
    }
  }

  /**
   * 加载设置
   */
  private async loadSettings() {
    try {
      const context = getContext(this) as common.UIAbilityContext;
      await this.autoBackupService.init(context);
      const savedSettings = this.autoBackupService.getSettings();
      if (savedSettings) {
        // 先加载主题，避免闪屏
        const themeId = savedSettings.themeColorId || 'red';
        const theme = this.themeService.getThemeById(themeId);
        if (theme) {
          this.currentTheme = theme;
        }
        
        // 再加载其他设置
        this.settings = savedSettings;
        
        // 初始化字体大小
        const fontSize = savedSettings.fontSize || 'medium';
        FontSizeConstants.setCurrentConfig(fontSize);
        
        // 应用主题颜色
        this.applyThemeColor(this.currentTheme);
      }
    } catch (error) {
      console.error('加载设置失败:', JSON.stringify(error));
    }
  }

  /**
   * 保存设置
   */
  private async saveSettings() {
    try {
      await this.autoBackupService.saveSettings(this.settings);
      promptAction.showToast({
        message: '设置已保存',
        duration: 2000
      });
    } catch (error) {
      console.error('保存设置失败:', JSON.stringify(error));
    }
  }

  /**
   * 立即备份
   */
  private async backupNow() {
    try {
      this.isBackingUp = true;
      const context = getContext(this) as common.UIAbilityContext;
      const backupPath = await this.autoBackupService.triggerBackup(context);
      
      // 更新设置中的最后备份时间
      await this.loadSettings();
      
      const fileName = backupPath.substring(backupPath.lastIndexOf('/') + 1);
      promptAction.showDialog({
        title: '✅ 备份成功',
        message: `备份文件：${fileName}\n\n备份时间：${this.autoBackupService.formatTime(Date.now())}`,
        buttons: [
          {
            text: '知道了',
            color: '#1890FF'
          }
        ]
      });
    } catch (error) {
      console.error('备份失败:', error);
      promptAction.showToast({
        message: '备份失败',
        duration: 2000
      });
    } finally {
      this.isBackingUp = false;
    }
  }

  /**
   * 切换主题
   */
  private switchTheme(theme: 'light' | 'dark' | 'auto') {
    this.settings.theme = theme;
    this.saveSettings();
  }

  /**
   * 切换字体大小
   */
  private switchFontSize(fontSize: 'small' | 'medium' | 'large') {
    this.settings.fontSize = fontSize;
    this.saveSettings();
    // 更新全局字体大小配置
    FontSizeConstants.setCurrentConfig(fontSize);
    promptAction.showToast({
      message: `字体大小已设置为：${FontSizeConstants.getConfigById(fontSize)?.name}`,
      duration: 2000
    });
  }

  /**
   * 切换视图模式
   */
  private switchViewMode(viewMode: ViewMode) {
    this.settings.viewMode = viewMode;
    this.saveSettings();
  }

  /**
   * 切换自动备份
   */
  private toggleAutoBackup() {
    this.settings.autoBackup = !this.settings.autoBackup;
    this.saveSettings();
  }

  /**
   * 切换主题颜色
   */
  private switchThemeColor(themeId: string) {
    this.settings.themeColorId = themeId;
    const theme = this.themeService.getThemeById(themeId);
    if (theme) {
      this.currentTheme = theme;
      // 更新全局主题
      ThemeConstants.setCurrentTheme(theme);
      // 应用主题颜色
      this.applyThemeColor(theme);
    }
    this.saveSettings();
    
    promptAction.showToast({
      message: `已切换到${theme?.name}主题`,
      duration: 2000
    });
  }

  /**
   * 应用主题颜色
   */
  private async applyThemeColor(theme: ThemeColor) {
    try {
      const context = getContext(this) as common.UIAbilityContext;
      const windowClass = await window.getLastWindow(context);
      if (windowClass) {
        windowClass.setWindowSystemBarProperties({
          statusBarContentColor: '#FFFFFF',
          statusBarColor: theme.primaryColor
        });
      }
    } catch (error) {
      console.error('应用主题颜色失败:', error);
    }
  }

  /**
   * 切换生物识别
   */
  private toggleBiometricAuth() {
    this.settings.biometricAuth = !this.settings.biometricAuth;
    this.saveSettings();
  }

  /**
   * 切换通知
   */
  private toggleNotification() {
    this.settings.notificationEnabled = !this.settings.notificationEnabled;
    this.saveSettings();
  }

  /**
   * 切换同步
   */
  private toggleSync() {
    this.settings.syncEnabled = !this.settings.syncEnabled;
    this.saveSettings();
  }

  /**
   * 清除所有数据
   */
  private async clearAllData() {
    try {
      promptAction.showDialog({
        title: '确认清除',
        message: '此操作将删除所有数据，且无法恢复。确定要继续吗？',
        buttons: [
          { text: '取消', color: '#666666' },
          { text: '确定', color: '#F44336' }
        ]
      }).then((result) => {
        if (result.index === 1) {
          // 执行清除操作
          promptAction.showToast({
            message: '数据清除功能开发中',
            duration: 2000
          });
        }
      });
    } catch (error) {
      console.error('清除数据失败:', JSON.stringify(error));
    }
  }

  build() {
    Column() {
      // 顶部导航栏
      this.buildHeader()

      Scroll() {
        Column() {
          // 外观设置
          this.buildAppearanceSection()

          // 功能设置
          this.buildFunctionSection()

          // 安全设置
          // this.buildSecuritySection()

          // 数据设置
          // this.buildDataSection()

          // 更多功能
          this.buildMoreSection()

          // 云端备份
          // this.buildCloudBackupSection()

          // 开发者选项
          // this.buildDeveloperSection()

          // 关于
          this.buildAboutSection()
        }
        .padding(16)
      }
      .layoutWeight(1)

      // 主题颜色选择对话框
      if (this.showThemeColorDialog) {
        this.buildThemeColorDialog()
      }

      // 字体大小选择对话框
      if (this.showFontSizeDialog) {
        this.buildFontSizeDialog()
      }

      // 自定义金额对话框
      if (this.showCustomAmountsDialog) {
        this.buildCustomAmountsDialog()
      }

      // 自定义事件类型对话框
      if (this.showCustomEventTypesDialog) {
        this.buildCustomEventTypesDialog()
      }
    }
    .width('100%')
    .height('100%')
    .backgroundColor(DarkModeConstants.getBackgroundPrimary(this.isDarkMode))
  }

  /**
   * 构建顶部导航栏 - 使用动态主题颜色
   */
  @Builder
  buildHeader() {
    Row() {
      Image($r('app.media.ic_back'))
        .width(24)
        .height(24)
        .fillColor('#FFFFFF')
        .onClick(() => {
          router.back();
        })

      Text('设置')
        .fontSize(18)
        .fontWeight(FontWeight.Bold)
        .fontColor('#FFFFFF')
        .margin({ left: 16 })

        Blank()
    }
    .width('100%')
    .height(60)
    .padding({ left: 20, right: 20 })
    .backgroundColor(this.currentTheme.primaryColor)
    .shadow({
      radius: 8,
      color: 'rgba(0, 0, 0, 0.1)',
      offsetX: 0,
      offsetY: 2
    })
  }

  /**
   * 构建外观设置区域
   */
  @Builder
  buildAppearanceSection() {
    Column() {
      Text('外观设置')
        .fontSize(18)
        .fontWeight(FontWeight.Bold)
        .fontColor(DarkModeConstants.getTextPrimary(this.isDarkMode))
        .alignSelf(ItemAlign.Start)
        .margin({ bottom: 16 })

      // 主题设置
      // Row() {
      //   Text('主题')
      //     .fontSize(16)
      //     .fontColor('#333333')
      //     .layoutWeight(1)
      //
      //   Text(this.getThemeName())
      //     .fontSize(14)
      //     .fontColor('#666666')
      //     .margin({ right: 8 })
      //
      //   Image($r('app.media.ic_back'))
      //     .width(16)
      //     .height(16)
      //     .fillColor('#999999')
      //     .rotate({ angle: 90 })
      //     .onClick(() => {
      //       this.showThemeDialog = true;
      //     })
      // }
      // .width('100%')
      // .height(48)
      // .padding({ left: 16, right: 16 })
      // .backgroundColor('#FFFFFF')
      // .borderRadius(8)
      // .alignItems(VerticalAlign.Center)
      // .margin({ bottom: 8 })

      // 主题颜色设置
      Row() {
        Text('主题颜色')
          .fontSize(16)
          .fontColor(DarkModeConstants.getTextPrimary(this.isDarkMode))
          .layoutWeight(1)

        Row() {
          // 颜色预览圆点
          Circle({ width: 16, height: 16 })
            .fill(this.currentTheme.primaryColor)
            .margin({ right: 8 })

          Text(this.currentTheme.name)
            .fontSize(14)
            .fontColor(DarkModeConstants.getTextSecondary(this.isDarkMode))
            .margin({ right: 8 })

          Image($r('app.media.ic_back'))
            .width(16)
            .height(16)
            .fillColor(DarkModeConstants.getIconSecondary(this.isDarkMode))
            .rotate({ angle: 90 })
        }
      }
      .width('100%')
      .height(48)
      .padding({ left: 16, right: 16 })
      .backgroundColor(DarkModeConstants.getBackgroundCard(this.isDarkMode))
      .borderRadius(8)
      .alignItems(VerticalAlign.Center)
      .margin({ bottom: 8 })
      .onClick(() => {
        this.showThemeColorDialog = true;
      })

      // 字体大小设置
      Row() {
        Text('字体大小')
          .fontSize(16)
          .fontColor('#333333')
          .layoutWeight(1)

        Text(this.getFontSizeName())
          .fontSize(14)
          .fontColor('#666666')
          .margin({ right: 8 })

        Image($r('app.media.ic_back'))
          .width(16)
          .height(16)
          .fillColor('#999999')
          .rotate({ angle: 90 })
      }
      .width('100%')
      .height(48)
      .padding({ left: 16, right: 16 })
      .backgroundColor('#FFFFFF')
      .borderRadius(8)
      .alignItems(VerticalAlign.Center)
      .margin({ bottom: 8 })
      .onClick(() => {
        this.showFontSizeDialog = true;
      })

      // 视图模式设置
      // Row() {
      //   Text('默认视图')
      //     .fontSize(16)
      //     .fontColor('#333333')
      //     .layoutWeight(1)
      //
      //   Text(this.getViewModeName())
      //     .fontSize(14)
      //     .fontColor('#666666')
      //     .margin({ right: 8 })
      //
      //   Image($r('app.media.ic_back'))
      //     .width(16)
      //     .height(16)
      //     .fillColor('#999999')
      //     .rotate({ angle: 90 })
      //     .onClick(() => {
      //       this.showViewModeDialog = true;
      //     })
      // }
      // .width('100%')
      // .height(48)
      // .padding({ left: 16, right: 16 })
      // .backgroundColor('#FFFFFF')
      // .borderRadius(8)
      // .alignItems(VerticalAlign.Center)
    }
    .width('100%')
    .backgroundColor(DarkModeConstants.getBackgroundCard(this.isDarkMode))
    .borderRadius(12)
    .padding(20)
    .margin({ bottom: 16 })
  }

  /**
   * 构建功能设置区域
   */
  @Builder
  buildFunctionSection() {
    Column() {
      Text('功能设置')
        .fontSize(18)
        .fontWeight(FontWeight.Bold)
        .fontColor(DarkModeConstants.getTextPrimary(this.isDarkMode))
        .alignSelf(ItemAlign.Start)
        .margin({ bottom: 16 })

      // 默认记录类型
      Row() {
        Text('默认记录类型')
          .fontSize(16)
          .fontColor('#333333')
          .layoutWeight(1)

        Text(this.settings.defaultRecordType === RecordType.SENT ? '送出' : '收到')
          .fontSize(14)
          .fontColor('#666666')
          .margin({ right: 8 })

        Toggle({ type: ToggleType.Switch, isOn: this.settings.defaultRecordType === RecordType.SENT })
          .onChange((isOn: boolean) => {
            this.settings.defaultRecordType = isOn ? RecordType.SENT : RecordType.RECEIVED;
            this.saveSettings();
          })
      }
      .width('100%')
      .height(48)
      .padding({ left: 16, right: 16 })
      .backgroundColor('#FFFFFF')
      .borderRadius(8)
      .alignItems(VerticalAlign.Center)
      .margin({ bottom: 8 })

      // 自动备份开关
      Row() {
        Column() {
          Text('自动备份')
            .fontSize(16)
            .fontColor('#333333')
            .alignSelf(ItemAlign.Start)
          
          Text(this.getBackupFrequencyText())
            .fontSize(12)
            .fontColor('#999999')
            .alignSelf(ItemAlign.Start)
            .margin({ top: 2 })
        }
        .alignItems(HorizontalAlign.Start)
        .layoutWeight(1)

        Toggle({ type: ToggleType.Switch, isOn: this.settings.autoBackup })
          .onChange(() => {
            this.toggleAutoBackup();
          })
      }
      .width('100%')
      .padding({ left: 16, right: 16, top: 12, bottom: 12 })
      .backgroundColor('#FFFFFF')
      .borderRadius(8)
      .alignItems(VerticalAlign.Center)
      .margin({ bottom: 8 })

      // 备份频率（仅在自动备份开启时显示）
      if (this.settings.autoBackup) {
        Row() {
          Text('备份频率')
            .fontSize(14)
            .fontColor('#666666')
            .layoutWeight(1)

          Text(this.getBackupFrequencyName())
            .fontSize(14)
            .fontColor('#333333')
            .margin({ right: 8 })

          Image($r('app.media.ic_back'))
            .width(14)
            .height(14)
            .fillColor('#999999')
            .rotate({ angle: 90 })
        }
        .width('100%')
        .height(44)
        .padding({ left: 32, right: 16 })
        .backgroundColor('#F8F9FA')
        .borderRadius(8)
        .alignItems(VerticalAlign.Center)
        .margin({ bottom: 8 })
        .onClick(() => {
          this.showBackupFrequencyDialog = true;
        })

        // 最大备份数
        Row() {
          Text('保留备份')
            .fontSize(14)
            .fontColor('#666666')
            .layoutWeight(1)

          Text(`最多${this.settings.maxBackupCount}个`)
            .fontSize(14)
            .fontColor('#333333')
            .margin({ right: 8 })

          Image($r('app.media.ic_back'))
            .width(14)
            .height(14)
            .fillColor('#999999')
            .rotate({ angle: 90 })
        }
        .width('100%')
        .height(44)
        .padding({ left: 32, right: 16 })
        .backgroundColor('#F8F9FA')
        .borderRadius(8)
        .alignItems(VerticalAlign.Center)
        .margin({ bottom: 8 })
        .onClick(() => {
          this.showMaxBackupCountDialog = true;
        })

        // 最后备份时间
        Row() {
          Text('最后备份')
            .fontSize(14)
            .fontColor('#666666')
            .layoutWeight(1)

          Text(this.autoBackupService.formatTime(this.settings.lastBackupTime || 0))
            .fontSize(13)
            .fontColor('#999999')
        }
        .width('100%')
        .height(40)
        .padding({ left: 32, right: 16 })
        .backgroundColor('#F8F9FA')
        .borderRadius(8)
        .alignItems(VerticalAlign.Center)
        .margin({ bottom: 8 })

        // 立即备份按钮
        Button(this.isBackingUp ? '备份中...' : '立即备份')
          .fontSize(14)
          .fontColor('#FFFFFF')
          .backgroundColor(this.isBackingUp ? '#999999' : '#1890FF')
          .borderRadius(8)
          .width('100%')
          .height(40)
          .enabled(!this.isBackingUp)
          .onClick(() => {
            this.backupNow();
          })
          .margin({ left: 16, bottom: 8 })
      }

      // 通知设置
      Row() {
        Text('消息通知')
          .fontSize(16)
          .fontColor('#333333')
          .layoutWeight(1)

        Text('接收提醒和通知')
          .fontSize(12)
          .fontColor('#999999')
          .margin({ right: 8 })

        Toggle({ type: ToggleType.Switch, isOn: this.settings.notificationEnabled })
          .onChange(() => {
            this.toggleNotification();
          })
      }
      .width('100%')
      .height(48)
      .padding({ left: 16, right: 16 })
      .backgroundColor('#FFFFFF')
      .borderRadius(8)
      .alignItems(VerticalAlign.Center)
      .margin({ bottom: 8 })

      // 自定义金额
      Row() {
        Text('自定义金额')
          .fontSize(16)
          .fontColor('#333333')
          .layoutWeight(1)

        Text(`${this.settings.customAmounts?.length || 0}个快捷金额`)
          .fontSize(12)
          .fontColor('#999999')
          .margin({ right: 8 })

        Image($r('app.media.ic_back'))
          .width(16)
          .height(16)
          .fillColor('#999999')
          .rotate({ angle: 90 })
      }
      .width('100%')
      .height(48)
      .padding({ left: 16, right: 16 })
      .backgroundColor('#FFFFFF')
      .borderRadius(8)
      .alignItems(VerticalAlign.Center)
      .margin({ bottom: 8 })
      .onClick(() => {
        this.showCustomAmountsDialog = true;
      })

      // 待回礼比例
      Row() {
        Column() {
          Text('待回礼比例')
            .fontSize(16)
            .fontColor('#333333')
            .alignSelf(ItemAlign.Start)
          
          Text('建议回礼金额 = 收到金额 × 比例')
            .fontSize(11)
            .fontColor('#999999')
            .alignSelf(ItemAlign.Start)
            .margin({ top: 2 })
        }
        .layoutWeight(1)
        .alignItems(HorizontalAlign.Start)

        Row() {
          Text('−')
            .fontSize(20)
            .fontColor('#999999')
            .width(36)
            .height(36)
            .textAlign(TextAlign.Center)
            .backgroundColor('#F5F5F5')
            .borderRadius(8)
            .onClick(() => {
              const currentRate = this.settings.reciprocationGrowthRate ?? 1.0;
              if (currentRate > 0.5) {
                this.settings.reciprocationGrowthRate = Math.round((currentRate - 0.1) * 10) / 10;
                this.saveSettings();
              }
            })

          Text(`${(this.settings.reciprocationGrowthRate ?? 1.0).toFixed(1)}`)
            .fontSize(18)
            .fontWeight(FontWeight.Bold)
            .fontColor(this.currentTheme.primaryColor)
            .width(60)
            .textAlign(TextAlign.Center)
            .margin({ left: 12, right: 12 })

          Text('+')
            .fontSize(20)
            .fontColor('#FFFFFF')
            .width(36)
            .height(36)
            .textAlign(TextAlign.Center)
            .backgroundColor(this.currentTheme.primaryColor)
            .borderRadius(8)
            .onClick(() => {
              const currentRate = this.settings.reciprocationGrowthRate ?? 1.0;
              if (currentRate < 3.0) {
                this.settings.reciprocationGrowthRate = Math.round((currentRate + 0.1) * 10) / 10;
                this.saveSettings();
              }
            })
        }
      }
      .width('100%')
      .padding({ left: 16, right: 16, top: 12, bottom: 12 })
      .backgroundColor('#FFFFFF')
      .borderRadius(8)
      .alignItems(VerticalAlign.Center)
      .margin({ bottom: 8 })

      // 自定义事件类型
      Row() {
        Text('自定义事件类型')
          .fontSize(16)
          .fontColor(DarkModeConstants.getTextPrimary(this.isDarkMode))
          .layoutWeight(1)

        Text(`${this.settings.customEventTypes?.length || 0}个自定义类型`)
          .fontSize(12)
          .fontColor(DarkModeConstants.getTextTertiary(this.isDarkMode))
          .margin({ right: 8 })

        Image($r('app.media.ic_back'))
          .width(16)
          .height(16)
          .fillColor(DarkModeConstants.getIconSecondary(this.isDarkMode))
          .rotate({ angle: 90 })
      }
      .width('100%')
      .height(48)
      .padding({ left: 16, right: 16 })
      .backgroundColor(DarkModeConstants.getBackgroundCard(this.isDarkMode))
      .borderRadius(8)
      .alignItems(VerticalAlign.Center)
      .onClick(() => {
        this.showCustomEventTypesDialog = true;
      })
    }
    .width('100%')
    .backgroundColor(DarkModeConstants.getBackgroundCard(this.isDarkMode))
    .borderRadius(12)
    .padding(20)
    .margin({ bottom: 16 })
  }

  /**
   * 构建安全设置区域
   */
  @Builder
  buildSecuritySection() {
    Column() {
      Text('安全设置')
        .fontSize(18)
        .fontWeight(FontWeight.Bold)
        .fontColor('#333333')
        .alignSelf(ItemAlign.Start)
        .margin({ bottom: 16 })

      // 生物识别
      Row() {
        Text('生物识别')
          .fontSize(16)
          .fontColor('#333333')
          .layoutWeight(1)

        Text('指纹或面部识别')
          .fontSize(12)
          .fontColor('#999999')
          .margin({ right: 8 })

        Toggle({ type: ToggleType.Switch, isOn: this.settings.biometricAuth })
          .onChange(() => {
            this.toggleBiometricAuth();
          })
      }
      .width('100%')
      .height(48)
      .padding({ left: 16, right: 16 })
      .backgroundColor('#FFFFFF')
      .borderRadius(8)
      .alignItems(VerticalAlign.Center)
    }
    .width('100%')
    .backgroundColor('#FFFFFF')
    .borderRadius(12)
    .padding(20)
    .margin({ bottom: 16 })
  }

  /**
   * 构建数据设置区域
   */
  @Builder
  buildDataSection() {
    Column() {
      Text('数据设置')
        .fontSize(18)
        .fontWeight(FontWeight.Bold)
        .fontColor('#333333')
        .alignSelf(ItemAlign.Start)
        .margin({ bottom: 16 })

      // 云端同步
      Row() {
        Text('云端同步')
          .fontSize(16)
          .fontColor('#333333')
          .layoutWeight(1)

        Text('多设备数据同步')
          .fontSize(12)
          .fontColor('#999999')
          .margin({ right: 8 })

        Toggle({ type: ToggleType.Switch, isOn: this.settings.syncEnabled })
          .onChange(() => {
            this.toggleSync();
          })
      }
      .width('100%')
      .height(48)
      .padding({ left: 16, right: 16 })
      .backgroundColor('#FFFFFF')
      .borderRadius(8)
      .alignItems(VerticalAlign.Center)
      .margin({ bottom: 8 })

      // 数据管理
      Button('数据管理')
        .fontSize(16)
        .fontColor('#CA3A32')
        .backgroundColor('#F0F8FF')
        .borderRadius(8)
        .width('100%')
        .height(48)
        .onClick(() => {
          router.pushUrl({
            url: 'pages/DataManagementPage'
          });
        })
    }
    .width('100%')
    .backgroundColor('#FFFFFF')
    .borderRadius(12)
    .padding(20)
    .margin({ bottom: 16 })
  }

  /**
   * 构建云端备份区域
   */
  @Builder
  buildCloudBackupSection() {
    Column() {
      Text('云端备份')
        .fontSize(18)
        .fontWeight(FontWeight.Bold)
        .fontColor('#333333')
        .alignSelf(ItemAlign.Start)
        .margin({ bottom: 16, top: 16 })

      // 备份到云端
      this.buildMenuItem('☁️', '备份到华为云空间', () => {
        this.backupToCloud();
      })

      // 从云端恢复
      this.buildMenuItem('📥', '从云端恢复数据', () => {
        this.restoreFromCloud();
      })

      // 云端备份信息
      this.buildMenuItem('ℹ️', '查看云端备份信息', () => {
        this.showCloudBackupInfo();
      })

      // 删除云端备份
      this.buildMenuItem('🗑️', '删除云端备份', () => {
        this.deleteCloudBackup();
      })
    }
    .width('100%')
  }

  /**
   * 构建开发者选项区域
   */
  @Builder
  buildDeveloperSection() {
    Column() {
      Text('开发者选项')
        .fontSize(18)
        .fontWeight(FontWeight.Bold)
        .fontColor('#333333')
        .alignSelf(ItemAlign.Start)
        .margin({ bottom: 16, top: 16 })

      // 测试提醒通知
      this.buildMenuItem('🔔', '测试提醒通知', () => {
        this.testReminderNotification();
      })

      // 清除已通知记录
      this.buildMenuItem('🔄', '清除通知记录', () => {
        this.clearNotificationRecords();
      })

      // 手动检查提醒
      this.buildMenuItem('🔍', '手动检查提醒', () => {
        this.manualCheckReminders();
      })
    }
    .width('100%')
  }

  /**
   * 构建关于区域
   */
  @Builder
  buildAboutSection() {
    Column() {
      Text('关于')
        .fontSize(18)
        .fontWeight(FontWeight.Bold)
        .fontColor(DarkModeConstants.getTextPrimary(this.isDarkMode))
        .alignSelf(ItemAlign.Start)
        .margin({ bottom: 16 })

      // 发送反馈
      this.buildMenuItemWithStatus('💬', '提交反馈', 'waeng@aliyun.com', () => {
        this.sendFeedback();
      })

      // 应用信息
      Row() {
        Text('应用版本')
          .fontSize(16)
          .fontColor(DarkModeConstants.getTextPrimary(this.isDarkMode))
          .layoutWeight(1)

        Text('1.0.2')
          .fontSize(14)
          .fontColor(DarkModeConstants.getTextSecondary(this.isDarkMode))
      }
      .width('100%')
      .height(48)
      .padding({ left: 16, right: 16 })
      .backgroundColor(DarkModeConstants.getBackgroundCard(this.isDarkMode))
      .borderRadius(8)
      .alignItems(VerticalAlign.Center)
      .margin({ bottom: 8 })

      // 清除数据
      // Button('清除所有数据')
      //   .fontSize(16)
      //   .fontColor('#F44336')
      //   .backgroundColor('#FFEBEE')
      //   .borderRadius(8)
      //   .width('100%')
      //   .height(48)
      //   .onClick(() => {
      //     this.clearAllData();
      //   })
    }
    .width('100%')
    .backgroundColor(DarkModeConstants.getBackgroundCard(this.isDarkMode))
    .borderRadius(12)
    .padding(20)
  }

  /**
   * 获取主题名称
   */
  // private getThemeName(): string {
  //   switch (this.settings.theme) {
  //     case 'light': return '浅色';
  //     case 'dark': return '深色';
  //     case 'auto': return '跟随系统';
  //     default: return '跟随系统';
  //   }
  // }
  //
  // /**
  //  * 获取字体大小名称
  //  */
  // private getFontSizeName(): string {
  //   switch (this.settings.fontSize) {
  //     case 'small': return '小';
  //     case 'medium': return '中';
  //     case 'large': return '大';
  //     default: return '中';
  //   }
  // }

  /**
   * 构建更多功能区域
   */
  @Builder
  buildMoreSection() {
    // Column() {
    //   Text('更多功能')
    //     .fontSize(18)
    //     .fontWeight(FontWeight.Bold)
    //     .fontColor('#333333')
    //     .alignSelf(ItemAlign.Start)
    //     .margin({ bottom: 16 })
    //
    //   // // 发送反馈
    //   // this.buildMenuItem('💬', '发送反馈', () => {
    //   //   this.sendFeedback();
    //   // })
    //   //
    //   // // 自定义关系
    //   // this.buildMenuItem('🌐', '自定义关系', () => {
    //   //   this.customRelationship();
    //   // })
    //   //
    //   // // 自定义事由
    //   // this.buildMenuItem('📋', '自定义事由', () => {
    //   //   this.customReason();
    //   // })
    //   //
    //   // // 自定义账簿
    //   // this.buildMenuItem('📄', '自定义账簿', () => {
    //   //   this.customLedger();
    //   // })
    //   //
    //   // // 自定义金额
    //   // this.buildMenuItem('¥', '自定义金额', () => {
    //   //   this.customAmount();
    //   // })
    //   //
    //   // // 导入数据
    //   // this.buildMenuItem('📥', '导入数据', () => {
    //   //   this.importData();
    //   // })
    //   //
    //   // // 导出数据
    //   // this.buildMenuItem('📤', '导出数据', () => {
    //   //   this.exportData();
    //   // })
    //   //
    //   // // 密码锁定
    //   // this.buildMenuItemWithStatus('🔒', '密码锁定', '未开启', () => {
    //   //   this.passwordLock();
    //   // })
    //   //
    //   // // 金额样式
    //   // this.buildMenuItem('💰', '金额样式', () => {
    //   //   this.amountStyle();
    //   // })
    //   //
    //   // // 更多App
    //   // this.buildMenuItem('☕', '更多App', () => {
    //   //   this.moreApps();
    //   // })
    //   //
    //   // // 评价此App
    //   // this.buildMenuItem('⭐', '评价此App', () => {
    //   //   this.rateApp();
    //   // })
    //   //
    //   // // 分享此App给朋友
    //   // this.buildMenuItem('🔗', '分享此App给朋友', () => {
    //   //   this.shareApp();
    //   // })
    // }
    // .width('100%')
    // .backgroundColor('#FFFFFF')
    // .borderRadius(12)
    // .padding(20)
    // .margin({ bottom: 16 })
  }

  /**
   * 构建菜单项
   */
  @Builder
  buildMenuItem(icon: string, text: string, onClick: () => void) {
    Row() {
      Text(icon)
        .fontSize(20)
        .fontColor('#FF6B35')
        .margin({ right: 12 })

      Text(text)
        .fontSize(16)
        .fontColor('#333333')
        .layoutWeight(1)

      Text('>')
        .fontSize(16)
        .fontColor('#999999')
    }
    .width('100%')
    .height(48)
    .padding({ left: 16, right: 16 })
    .alignItems(VerticalAlign.Center)
    .onClick(onClick)
    .margin({ bottom: 1 })
  }

  /**
   * 构建带状态的菜单项
   */
  @Builder
  buildMenuItemWithStatus(icon: string, text: string, status: string, onClick: () => void) {
    Row() {
      Text(icon)
        .fontSize(20)
        .fontColor('#FF6B35')
        .margin({ right: 12 })

      Text(text)
        .fontSize(16)
        .fontColor('#333333')
        .layoutWeight(1)

      Text(status)
        .fontSize(12)
        .fontColor('#999999')
        .margin({ right: 8 })

      Text('>')
        .fontSize(16)
        .fontColor('#999999')
    }
    .width('100%')
    .height(48)
    .padding({ left: 16, right: 16 })
    .alignItems(VerticalAlign.Center)
    .onClick(onClick)
    .margin({ bottom: 1 })
  }

  /**
   * 发送反馈 - 唤起系统邮件应用
   */
  private async sendFeedback() {
    try {
      const context = getContext(this) as common.UIAbilityContext;
      
      // 创建邮件 Want
      const want: Want = {
        action: 'ohos.want.action.sendToData',
        uri: 'mailto:waeng@aliyun.com',
        parameters: {
          subject: '往来记 - 用户反馈',
          body: '\n\n\n---\n应用版本：1.0.2\n设备信息：HarmonyOS'
        }
      };

      // 启动邮件应用
      await context.startAbility(want);
      console.info('成功唤起邮件应用');
    } catch (error) {
      const err = error as BusinessError;
      console.error('唤起邮件应用失败:', err.code, err.message);
      
      // 如果无法唤起邮件应用，显示邮箱地址让用户手动复制
      promptAction.showDialog({
        title: '联系我们',
        message: '反馈邮箱：waeng@aliyun.com\n\n请手动复制邮箱地址到您的邮件应用中',
        buttons: [
          {
            text: '复制邮箱',
            color: '#1890FF'
          },
          {
            text: '关闭',
            color: '#8C8C8C'
          }
        ]
      }).then((data) => {
        if (data.index === 0) {
          // 用户点击了"复制邮箱"
          // HarmonyOS 暂不支持直接复制到剪贴板，提示用户手动复制
          promptAction.showToast({
            message: '邮箱：waeng@aliyun.com',
            duration: 3000
          });
        }
      });
    }
  }

  /**
   * 自定义关系
   */
  private customRelationship() {
    promptAction.showToast({
      message: '自定义关系功能开发中',
      duration: 2000
    });
  }

  /**
   * 自定义事由
   */
  private customReason() {
    promptAction.showToast({
      message: '自定义事由功能开发中',
      duration: 2000
    });
  }

  /**
   * 自定义账簿
   */
  private customLedger() {
    promptAction.showToast({
      message: '自定义账簿功能开发中',
      duration: 2000
    });
  }

  /**
   * 自定义金额
   */
  private customAmount() {
    promptAction.showToast({
      message: '自定义金额功能开发中',
      duration: 2000
    });
  }

  /**
   * 导入数据
   */
  private importData() {
    promptAction.showToast({
      message: '导入数据功能开发中',
      duration: 2000
    });
  }

  /**
   * 导出数据
   */
  private exportData() {
    promptAction.showToast({
      message: '导出数据功能开发中',
      duration: 2000
    });
  }

  /**
   * 密码锁定
   */
  private passwordLock() {
    promptAction.showToast({
      message: '密码锁定功能开发中',
      duration: 2000
    });
  }

  /**
   * 金额样式
   */
  private amountStyle() {
    promptAction.showToast({
      message: '金额样式功能开发中',
      duration: 2000
    });
  }

  /**
   * 更多App
   */
  private moreApps() {
    promptAction.showToast({
      message: '更多App功能开发中',
      duration: 2000
    });
  }

  /**
   * 评价此App
   */
  private rateApp() {
    promptAction.showToast({
      message: '评价此App功能开发中',
      duration: 2000
    });
  }

  /**
   * 分享此App给朋友
   */
  private shareApp() {
    promptAction.showToast({
      message: '分享此App功能开发中',
      duration: 2000
    });
  }

  /**
   * 获取主题名称
   */
  private getThemeName(): string {
    switch (this.settings.theme) {
      case 'light': return '浅色';
      case 'dark': return '深色';
      case 'auto': return '跟随系统';
      default: return '跟随系统';
    }
  }

  /**
   * 获取字体大小名称
   */
  private getFontSizeName(): string {
    switch (this.settings.fontSize) {
      case 'small': return '小';
      case 'medium': return '中';
      case 'large': return '大';
      default: return '中';
    }
  }

  /**
   * 获取视图模式名称
   */
  private getViewModeName(): string {
    switch (this.settings.viewMode) {
      case 'list': return '列表';
      case 'card': return '卡片';
      case 'timeline': return '时间轴';
      case 'grid': return '网格';
      default: return '列表';
    }
  }

  /**
   * 获取备份频率名称
   */
  private getBackupFrequencyName(): string {
    switch (this.settings.autoBackupFrequency) {
      case 'daily': return '每天';
      case 'weekly': return '每周';
      case 'monthly': return '每月';
      default: return '每天';
    }
  }

  /**
   * 获取备份频率描述文本
   */
  private getBackupFrequencyText(): string {
    const frequency = this.getBackupFrequencyName();
    return `${frequency}自动备份数据`;
  }

  /**
   * 添加自定义金额
   */
  private addCustomAmount() {
    const amount = parseFloat(this.newCustomAmount);
    if (isNaN(amount) || amount <= 0) {
      promptAction.showToast({
        message: '请输入有效的金额',
        duration: 2000
      });
      return;
    }

    if (!this.settings.customAmounts) {
      this.settings.customAmounts = [];
    }

    if (this.settings.customAmounts.includes(amount)) {
      promptAction.showToast({
        message: '该金额已存在',
        duration: 2000
      });
      return;
    }

    this.settings.customAmounts.push(amount);
    this.settings.customAmounts.sort((a, b) => a - b);
    this.saveSettings();
    this.newCustomAmount = '';
  }

  /**
   * 删除自定义金额
   */
  private deleteCustomAmount(amount: number) {
    if (this.settings.customAmounts) {
      const index = this.settings.customAmounts.indexOf(amount);
      if (index > -1) {
        this.settings.customAmounts.splice(index, 1);
        this.saveSettings();
      }
    }
  }

  /**
   * 添加自定义事件类型
   */
  private addCustomEventType() {
    if (!this.newEventTypeName.trim()) {
      promptAction.showToast({
        message: '请输入事件类型名称',
        duration: 2000
      });
      return;
    }

    if (!this.settings.customEventTypes) {
      this.settings.customEventTypes = [];
    }

    // 检查是否重复
    const exists = this.settings.customEventTypes.some(eventType => 
      eventType.name === this.newEventTypeName.trim()
    );

    if (exists) {
      promptAction.showToast({
        message: '该事件类型已存在',
        duration: 2000
      });
      return;
    }

    // 添加新的事件类型
    const newEventType: CustomEventType = {
      id: `custom_${Date.now()}`,
      name: this.newEventTypeName.trim(),
      icon: this.newEventTypeIcon,
      color: this.newEventTypeColor
    };

    this.settings.customEventTypes.push(newEventType);
    this.saveSettings();

    // 重置输入
    this.newEventTypeName = '';
    this.newEventTypeIcon = '📝';
    this.newEventTypeColor = '#1890FF';

    promptAction.showToast({
      message: `已添加事件类型：${newEventType.name}`,
      duration: 2000
    });
  }

  /**
   * 删除自定义事件类型
   */
  private deleteCustomEventType(eventTypeId: string) {
    if (!this.settings.customEventTypes) {
      return;
    }

    const index = this.settings.customEventTypes.findIndex(eventType => eventType.id === eventTypeId);
    if (index > -1) {
      const eventTypeName = this.settings.customEventTypes[index].name;
      this.settings.customEventTypes.splice(index, 1);
      this.saveSettings();
      promptAction.showToast({
        message: `已删除事件类型：${eventTypeName}`,
        duration: 2000
      });
    }
  }

  /**
   * 获取常用事件图标
   */
  private getCommonEventIcons(): string[] {
    return ['🎂', '💍', '🎓', '🏠', '🚗', '🎁', '💐', '🍰', '🎊', '🎉', '📝', '💼', '🏥', '✈️', '🎭'];
  }

  /**
   * 获取常用颜色
   */
  private getCommonColors(): string[] {
    return ['#1890FF', '#52C41A', '#FA8C16', '#F5222D', '#722ED1', '#13C2C2', '#EB2F96', '#2F54EB'];
  }

  /**
   * 构建主题颜色选择对话框
   */
  @Builder
  buildThemeColorDialog() {
    Stack() {
      // 遮罩层
      Column()
        .width('100%')
        .height('100%')
        .backgroundColor('rgba(0, 0, 0, 0.5)')
        .onClick(() => {
          this.showThemeColorDialog = false;
        })

      // 对话框内容
      Column() {
        // 标题
        Row() {
          Text('选择主题颜色')
            .fontSize(18)
            .fontWeight(FontWeight.Bold)
            .fontColor(DarkModeConstants.getDialogTitle(this.isDarkMode))

          Blank()

          Image($r('app.media.ic_back'))
            .width(24)
            .height(24)
            .fillColor(DarkModeConstants.getIconSecondary(this.isDarkMode))
            .rotate({ angle: 90 })
            .onClick(() => {
              this.showThemeColorDialog = false;
            })
        }
        .width('100%')
        .padding(20)
        .borderRadius({ topLeft: 16, topRight: 16 })
        .backgroundColor(DarkModeConstants.getDialogBackground(this.isDarkMode))

        // 主题颜色网格
        Scroll() {
          Column() {
            Grid() {
              ForEach(this.themeService.getPresetThemes(), (theme: ThemeColor) => {
                GridItem() {
                  this.buildThemeColorItem(theme)
                }
              })
            }
            .columnsTemplate('1fr 1fr 1fr')
            .rowsGap(12)
            .columnsGap(12)
            .padding(20)
          }
        }
        .layoutWeight(1)
        .backgroundColor('#F8F9FA')

        // 底部说明
        Column() {
          Text('💡 提示')
            .fontSize(14)
            .fontWeight(FontWeight.Bold)
            .fontColor('#8C8C8C')
            .alignSelf(ItemAlign.Start)
            .margin({ bottom: 8 })

          Text('选择主题颜色后，应用界面的主色调会立即更新')
            .fontSize(13)
            .fontColor('#8C8C8C')
            .lineHeight(20)
        }
        .width('100%')
        .padding(20)
        .backgroundColor('#FFFFFF')
        .borderRadius({ bottomLeft: 16, bottomRight: 16 })
      }
      .width('90%')
      .height('70%')
      .backgroundColor('#FFFFFF')
      .borderRadius(16)
      .shadow({
        radius: 24,
        color: 'rgba(0, 0, 0, 0.15)',
        offsetX: 0,
        offsetY: 4
      })
    }
    .width('100%')
    .height('100%')
    .position({ x: 0, y: 0 })
    .alignContent(Alignment.Center)
  }

  /**
   * 构建字体大小选择对话框
   */
  @Builder
  buildFontSizeDialog() {
    Stack() {
      // 遮罩层
      Column()
        .width('100%')
        .height('100%')
        .backgroundColor('rgba(0, 0, 0, 0.5)')
        .onClick(() => {
          this.showFontSizeDialog = false;
        })

      // 对话框内容
      Column() {
        // 标题
        Row() {
          Text('选择字体大小')
            .fontSize(18)
            .fontWeight(FontWeight.Bold)
            .fontColor(DarkModeConstants.getDialogTitle(this.isDarkMode))

          Blank()

          Image($r('app.media.ic_back'))
            .width(24)
            .height(24)
            .fillColor('#262626')
            .rotate({ angle: 90 })
            .onClick(() => {
              this.showFontSizeDialog = false;
            })
        }
        .width('100%')
        .padding(20)
        .backgroundColor('#FFFFFF')

        // 字体大小选项
        Column() {
          ForEach(FontSizeConstants.getAllConfigs(), (config: FontSizeConfig) => {
            Column() {
              // 示例文字
              Column() {
                Text('示例文字')
                  .fontSize(config.titleSize)
                  .fontWeight(FontWeight.Bold)
                  .fontColor('#262626')
                  .margin({ bottom: 4 })

                Text('这是一段示例文字，用于预览字体大小效果')
                  .fontSize(config.baseSize)
                  .fontColor('#666666')
                  .textAlign(TextAlign.Center)
              }
              .width('100%')
              .padding(20)

              // 大小标签
              Row() {
                Text(config.name)
                  .fontSize(16)
                  .fontWeight(FontWeight.Medium)
                  .fontColor(this.settings.fontSize === config.id ? this.currentTheme.primaryColor : '#333333')
                  .layoutWeight(1)

                if (this.settings.fontSize === config.id) {
                  Image($r('app.media.ic_check'))
                    .width(20)
                    .height(20)
                    .fillColor(this.currentTheme.primaryColor)
                }
              }
              .width('100%')
              .padding({ left: 20, right: 20, bottom: 16 })
            }
            .width('100%')
            .backgroundColor(this.settings.fontSize === config.id ? '#F0F8FF' : '#FFFFFF')
            .borderRadius(12)
            .border({
              width: this.settings.fontSize === config.id ? 2 : 1,
              color: this.settings.fontSize === config.id ? this.currentTheme.primaryColor : '#E8E8E8'
            })
            .margin({ bottom: 12 })
            .onClick(() => {
              this.switchFontSize(config.id);
              this.showFontSizeDialog = false;
            })
          })
        }
        .width('100%')
        .padding(20)

        // 底部说明
        Column() {
          Text('💡 提示')
            .fontSize(14)
            .fontWeight(FontWeight.Bold)
            .fontColor('#8C8C8C')
            .alignSelf(ItemAlign.Start)
            .margin({ bottom: 8 })

          Text('字体大小设置后将立即生效，部分页面可能需要重新进入才能看到效果')
            .fontSize(13)
            .fontColor('#8C8C8C')
            .lineHeight(20)
        }
        .width('100%')
        .padding(20)
        .backgroundColor(DarkModeConstants.getBackgroundSecondary(this.isDarkMode))
        .borderRadius({ bottomLeft: 16, bottomRight: 16 })
      }
      .width('85%')
      .backgroundColor(DarkModeConstants.getDialogBackground(this.isDarkMode))
      .borderRadius(16)
      .shadow({
        radius: 24,
        color: 'rgba(0, 0, 0, 0.15)',
        offsetX: 0,
        offsetY: 4
      })
    }
    .width('100%')
    .height('100%')
    .position({ x: 0, y: 0 })
    .alignContent(Alignment.Center)
  }

  /**
   * 构建主题颜色项
   */
  @Builder
  buildThemeColorItem(theme: ThemeColor) {
    Column() {
      // 颜色圆圈
      Stack() {
        Circle({ width: 60, height: 60 })
          .fill(theme.primaryColor)

        // 选中标记
        if (this.currentTheme.id === theme.id) {
          Image($r('app.media.ic_check'))
            .width(24)
            .height(24)
            .fillColor('#FFFFFF')
        }
      }
      .margin({ bottom: 8 })

      // 颜色名称
      Text(theme.name)
        .fontSize(13)
        .fontColor(this.currentTheme.id === theme.id ? theme.primaryColor : '#666666')
        .fontWeight(this.currentTheme.id === theme.id ? FontWeight.Bold : FontWeight.Normal)
        .maxLines(1)
        .textOverflow({ overflow: TextOverflow.Ellipsis })
    }
    .width('100%')
    .padding(12)
    .backgroundColor(this.currentTheme.id === theme.id ? '#F0F8FF' : '#FFFFFF')
    .borderRadius(12)
    .border({
      width: this.currentTheme.id === theme.id ? 2 : 1,
      color: this.currentTheme.id === theme.id ? theme.primaryColor : '#E8E8E8'
    })
    .onClick(() => {
      this.switchThemeColor(theme.id);
      this.showThemeColorDialog = false;
    })
  }

  /**
   * 构建自定义金额对话框
   */
  @Builder
  buildCustomAmountsDialog() {
    Stack() {
      // 遮罩层
      Column()
        .width('100%')
        .height('100%')
        .backgroundColor('rgba(0, 0, 0, 0.5)')
        .onClick(() => {
          this.showCustomAmountsDialog = false;
        })

      // 对话框内容
      Column() {
        // 标题
        Row() {
          Text('自定义快捷金额')
            .fontSize(18)
            .fontWeight(FontWeight.Bold)
            .fontColor('#262626')

          Blank()

          Image($r('app.media.ic_back'))
            .width(24)
            .height(24)
            .fillColor('#262626')
            .rotate({ angle: 90 })
            .onClick(() => {
              this.showCustomAmountsDialog = false;
            })
        }
        .width('100%')
        .padding(20)
        .backgroundColor('#FFFFFF')

        // 添加金额输入区
        Column() {
          Text('添加快捷金额')
            .fontSize(14)
            .fontWeight(FontWeight.Bold)
            .fontColor('#333333')
            .alignSelf(ItemAlign.Start)
            .margin({ bottom: 12 })

          Row() {
            TextInput({ placeholder: '请输入金额', text: this.newCustomAmount })
              .fontSize(16)
              .fontColor('#000000')
              .placeholderColor('#999999')
              .type(InputType.Number)
              .layoutWeight(1)
              .height(44)
              .backgroundColor('#F8F9FA')
              .borderRadius(8)
              .padding({ left: 16, right: 16 })
              .onChange((value: string) => {
                this.newCustomAmount = value;
              })

            Button('添加')
              .fontSize(14)
              .fontColor('#FFFFFF')
              .backgroundColor(this.currentTheme.primaryColor)
              .borderRadius(8)
              .height(44)
              .padding({ left: 20, right: 20 })
              .margin({ left: 12 })
              .onClick(() => {
                this.addCustomAmount();
              })
          }
          .width('100%')
        }
        .width('100%')
        .padding(20)
        .backgroundColor('#F8F9FA')

        // 金额列表
        Scroll() {
          Column() {
            if (!this.settings.customAmounts || this.settings.customAmounts.length === 0) {
              Column() {
                Image($r('app.media.ic_empty'))
                  .width(48)
                  .height(48)
                  .fillColor('#D9D9D9')
                  .margin({ bottom: 12 })

                Text('暂无自定义金额')
                  .fontSize(16)
                  .fontColor('#999999')

                Text('添加常用金额，快速录入记录')
                  .fontSize(13)
                  .fontColor('#BFBFBF')
                  .margin({ top: 8 })
              }
              .width('100%')
              .height(200)
              .justifyContent(FlexAlign.Center)
            } else {
              Column() {
                ForEach(this.settings.customAmounts, (amount: number, index: number) => {
                  Row() {
                    Text(`¥${amount}`)
                      .fontSize(18)
                      .fontWeight(FontWeight.Bold)
                      .fontColor('#262626')
                      .layoutWeight(1)

                    Button('删除')
                      .fontSize(12)
                      .fontColor('#FF4D4F')
                      .backgroundColor('#FFF2F0')
                      .borderRadius(6)
                      .height(32)
                      .padding({ left: 16, right: 16 })
                      .onClick(() => {
                        this.deleteCustomAmount(amount);
                      })
                  }
                  .width('100%')
                  .padding(16)
                  .backgroundColor(index % 2 === 0 ? '#FFFFFF' : '#FAFAFA')
                  .borderRadius(8)
                  .margin({ bottom: 8 })
                  .alignItems(VerticalAlign.Center)
                })
              }
              .padding(20)
            }
          }
        }
        .layoutWeight(1)
        .backgroundColor('#F8F9FA')

        // 底部说明
        Column() {
          Text('💡 提示')
            .fontSize(14)
            .fontWeight(FontWeight.Bold)
            .fontColor('#8C8C8C')
            .alignSelf(ItemAlign.Start)
            .margin({ bottom: 8 })

          Text('设置常用金额后，在添加记录时可快速选择')
            .fontSize(13)
            .fontColor('#8C8C8C')
            .lineHeight(20)
        }
        .width('100%')
        .padding(20)
        .backgroundColor('#FFFFFF')
        .borderRadius({ bottomLeft: 16, bottomRight: 16 })
      }
      .width('90%')
      .height('70%')
      .backgroundColor('#FFFFFF')
      .borderRadius(16)
      .shadow({
        radius: 24,
        color: 'rgba(0, 0, 0, 0.15)',
        offsetX: 0,
        offsetY: 4
      })
    }
    .width('100%')
    .height('100%')
    .position({ x: 0, y: 0 })
    .alignContent(Alignment.Center)
  }

  /**
   * 构建自定义事件类型对话框
   */
  @Builder
  buildCustomEventTypesDialog() {
    Stack() {
      // 遮罩层
      Column()
        .width('100%')
        .height('100%')
        .backgroundColor('rgba(0, 0, 0, 0.5)')
        .onClick(() => {
          this.showCustomEventTypesDialog = false;
        })

      // 对话框内容
      Column() {
        // 标题
        Row() {
          Text('自定义事件类型')
            .fontSize(18)
            .fontWeight(FontWeight.Bold)
            .fontColor(DarkModeConstants.getDialogTitle(this.isDarkMode))

          Blank()

          Image($r('app.media.ic_back'))
            .width(24)
            .height(24)
            .fillColor('#262626')
            .rotate({ angle: 90 })
            .onClick(() => {
              this.showCustomEventTypesDialog = false;
            })
        }
        .width('100%')
        .padding(20)
        .backgroundColor('#FFFFFF')

        // 添加事件类型输入区
        Column() {
          Text('添加事件类型')
            .fontSize(14)
            .fontWeight(FontWeight.Bold)
            .fontColor('#000000')
            .alignSelf(ItemAlign.Start)
            .margin({ bottom: 12 })

          // 名称输入
          TextInput({ placeholder: '请输入事件名称，如：乔迁、升学', text: this.newEventTypeName })
            .fontSize(14)
            .fontColor(DarkModeConstants.getInputText(this.isDarkMode))
            .placeholderColor(DarkModeConstants.getInputPlaceholder(this.isDarkMode))
            .backgroundColor(DarkModeConstants.getInputBackground(this.isDarkMode))
            .onChange((value: string) => {
              this.newEventTypeName = value;
            })
            .width('100%')
            .height(40)
            .borderRadius(8)
            .margin({ bottom: 12 })

          // 图标选择
          Column() {
            Text('选择图标')
              .fontSize(13)
              .fontColor(DarkModeConstants.getTextPrimary(this.isDarkMode))
              .alignSelf(ItemAlign.Start)
              .margin({ bottom: 8 })

            Scroll() {
              Row() {
                ForEach(this.getCommonEventIcons(), (icon: string) => {
                  Text(icon)
                    .fontSize(24)
                    .width(48)
                    .height(48)
                    .textAlign(TextAlign.Center)
                    .backgroundColor(this.newEventTypeIcon === icon ? '#E6F7FF' : '#F5F5F5')
                    .borderRadius(8)
                    .border({
                      width: this.newEventTypeIcon === icon ? 2 : 1,
                      color: this.newEventTypeIcon === icon ? '#1890FF' : '#E8E8E8'
                    })
                    .margin({ right: 8 })
                    .onClick(() => {
                      this.newEventTypeIcon = icon;
                    })
                })
              }
              .padding({ left: 2, right: 2 })
            }
            .width('100%')
            .scrollable(ScrollDirection.Horizontal)
            .scrollBar(BarState.Auto)
          }
          .width('100%')
          .margin({ bottom: 12 })

          // 颜色选择
          Column() {
            Text('选择颜色')
              .fontSize(13)
              .fontColor(DarkModeConstants.getTextPrimary(this.isDarkMode))
              .alignSelf(ItemAlign.Start)
              .margin({ bottom: 8 })

            Flex({ wrap: FlexWrap.Wrap, justifyContent: FlexAlign.Start }) {
              ForEach(this.getCommonColors(), (color: string) => {
                Stack() {
                  Circle({ width: 36, height: 36 })
                    .fill(color)

                  if (this.newEventTypeColor === color) {
                    Image($r('app.media.ic_check'))
                      .width(16)
                      .height(16)
                      .fillColor('#FFFFFF')
                  }
                }
                .width(40)
                .height(40)
                .border({
                  width: this.newEventTypeColor === color ? 2 : 0,
                  color: '#000000'
                })
                .borderRadius(20)
                .margin({ right: 12, bottom: 12 })
                .onClick(() => {
                  this.newEventTypeColor = color;
                })
              })
            }
            .width('100%')
          }
          .width('100%')
          .margin({ bottom: 12 })

          // 添加按钮
          Button('添加事件类型')
            .fontSize(14)
            .fontColor('#FFFFFF')
            .backgroundColor(this.currentTheme.primaryColor)
            .borderRadius(8)
            .width('100%')
            .height(44)
            .onClick(() => {
              this.addCustomEventType();
            })
        }
        .width('100%')
        .padding(20)
        .backgroundColor('#FFFFFF')

        // 事件类型列表
        Column() {
          Scroll() {
            if (!this.settings.customEventTypes || this.settings.customEventTypes.length === 0) {
              Column() {
                Image($r('app.media.ic_empty'))
                  .width(80)
                  .height(80)
                  .fillColor('#BFBFBF')
                  .margin({ bottom: 16 })

                Text('暂无自定义事件类型')
                  .fontSize(14)
                  .fontColor('#8C8C8C')
              }
              .width('100%')
              .height(200)
              .justifyContent(FlexAlign.Center)
            } else {
              Column() {
                ForEach(this.settings.customEventTypes, (eventType: CustomEventType, index: number) => {
                  Row() {
                    Text(eventType.icon)
                      .fontSize(24)
                      .width(40)
                      .height(40)
                      .textAlign(TextAlign.Center)
                      .backgroundColor(eventType.color + '20')
                      .borderRadius(8)
                      .margin({ right: 12 })

                    Column() {
                      Text(eventType.name)
                        .fontSize(16)
                        .fontWeight(FontWeight.Bold)
                        .fontColor(DarkModeConstants.getTextPrimary(this.isDarkMode))
                        .maxLines(1)
                        .textOverflow({ overflow: TextOverflow.Ellipsis })
                    }
                    .layoutWeight(1)
                    .alignItems(HorizontalAlign.Start)

                    Button('删除')
                      .fontSize(12)
                      .fontColor('#FF4D4F')
                      .backgroundColor('#FFF2F0')
                      .borderRadius(6)
                      .height(32)
                      .padding({ left: 16, right: 16 })
                      .onClick(() => {
                        this.deleteCustomEventType(eventType.id);
                      })
                  }
                  .width('100%')
                  .padding(16)
                  .backgroundColor(index % 2 === 0 ? '#FFFFFF' : '#FAFAFA')
                  .borderRadius(8)
                  .margin({ bottom: 8 })
                  .alignItems(VerticalAlign.Center)
                })
              }
              .padding(20)
            }
          }
        }
        .layoutWeight(1)
        .backgroundColor('#F8F9FA')

        // 底部说明
        Column() {
          Text('💡 提示')
            .fontSize(14)
            .fontWeight(FontWeight.Bold)
            .fontColor('#8C8C8C')
            .alignSelf(ItemAlign.Start)
            .margin({ bottom: 8 })

          Text('自定义事件类型后，在添加记录时可快速选择')
            .fontSize(13)
            .fontColor('#8C8C8C')
            .lineHeight(20)
        }
        .width('100%')
        .padding(20)
        .backgroundColor(DarkModeConstants.getDialogBackground(this.isDarkMode))
        .borderRadius({ bottomLeft: 16, bottomRight: 16 })
      }
      .width('90%')
      .height('75%')
      .backgroundColor(DarkModeConstants.getDialogBackground(this.isDarkMode))
      .borderRadius(16)
      .shadow({
        radius: 24,
        color: 'rgba(0, 0, 0, 0.15)',
        offsetX: 0,
        offsetY: 4
      })
    }
    .width('100%')
    .height('100%')
    .position({ x: 0, y: 0 })
    .alignContent(Alignment.Center)
  }

  /**
   * 测试提醒通知
   */
  private async testReminderNotification() {
    try {
      // 请求通知权限
      const hasPermission = await this.reminderService.requestNotificationPermission();
      
      if (!hasPermission) {
        promptAction.showToast({
          message: '通知权限未授予，请在系统设置中开启',
          duration: 3000
        });
        return;
      }

      // 显示测试对话框
      promptAction.showDialog({
        title: '🍺 测试提醒通知',
        message: '这是一个测试提醒！\n\n用于测试提醒通知功能是否正常工作。',
        buttons: [
          {
            text: '关闭',
            color: '#8C8C8C'
          },
          {
            text: '确定',
            color: '#52C41A'
          }
        ]
      });

      promptAction.showToast({
        message: '测试通知已发送',
        duration: 2000
      });
    } catch (error) {
      console.error('测试提醒通知失败:', JSON.stringify(error));
      promptAction.showToast({
        message: '测试失败',
        duration: 2000
      });
    }
  }

  /**
   * 清除通知记录
   */
  private clearNotificationRecords() {
    try {
      this.reminderService.clearNotifiedRecords();
      promptAction.showToast({
        message: '已清除所有通知记录',
        duration: 2000
      });
    } catch (error) {
      console.error('清除通知记录失败:', JSON.stringify(error));
      promptAction.showToast({
        message: '清除失败',
        duration: 2000
      });
    }
  }

  /**
   * 手动检查提醒
   */
  private async manualCheckReminders() {
    try {
      await this.reminderService.manualCheck();
      promptAction.showToast({
        message: '已完成提醒检查',
        duration: 2000
      });
    } catch (error) {
      console.error('手动检查提醒失败:', JSON.stringify(error));
      promptAction.showToast({
        message: '检查失败',
        duration: 2000
      });
    }
  }

  /**
   * 备份到云端
   */
  private async backupToCloud() {
    try {
      // 初始化云端备份服务
      const context = getContext(this) as common.UIAbilityContext;
      await this.cloudBackupService.init(context);

      promptAction.showToast({
        message: '正在备份到云端...',
        duration: 2000
      });

      const success = await this.cloudBackupService.backupToCloud();
      
      if (success) {
        promptAction.showDialog({
          title: '备份成功',
          message: '数据已成功备份到华为云空间\n\n注意：当前为模拟实现，实际云端备份需要华为云空间SDK',
          buttons: [
            {
              text: '确定',
              color: '#52C41A'
            }
          ]
        });
      } else {
        throw new Error('备份失败');
      }
    } catch (error) {
      console.error('云端备份失败:', JSON.stringify(error));
      promptAction.showToast({
        message: '备份失败，请稍后重试',
        duration: 2000
      });
    }
  }

  /**
   * 从云端恢复
   */
  private async restoreFromCloud() {
    try {
      // 先检查云端是否有备份
      const hasBackup = await this.cloudBackupService.hasCloudBackup();
      
      if (!hasBackup) {
        promptAction.showToast({
          message: '云端暂无备份数据',
          duration: 2000
        });
        return;
      }

      // 确认对话框
      promptAction.showDialog({
        title: '确认恢复',
        message: '从云端恢复数据将覆盖当前所有本地数据，是否继续？',
        buttons: [
          {
            text: '取消',
            color: '#8C8C8C'
          },
          {
            text: '确认恢复',
            color: '#FF4D4F'
          }
        ]
      }).then(async (data) => {
        if (data.index === 1) {
          // 用户确认恢复
          try {
            const context = getContext(this) as common.UIAbilityContext;
            await this.cloudBackupService.init(context);

            promptAction.showToast({
              message: '正在从云端恢复...',
              duration: 2000
            });

            const success = await this.cloudBackupService.restoreFromCloud();
            
            if (success) {
              promptAction.showDialog({
                title: '恢复成功',
                message: '数据已从云端恢复，建议重启应用以确保数据完全生效',
                buttons: [
                  {
                    text: '确定',
                    color: '#52C41A'
                  }
                ]
              });
            }
          } catch (error) {
            console.error('云端恢复失败:', JSON.stringify(error));
            promptAction.showToast({
              message: '恢复失败，请稍后重试',
              duration: 2000
            });
          }
        }
      });
    } catch (error) {
      console.error('检查云端备份失败:', JSON.stringify(error));
      promptAction.showToast({
        message: '操作失败',
        duration: 2000
      });
    }
  }

  /**
   * 查看云端备份信息
   */
  private async showCloudBackupInfo() {
    try {
      const context = getContext(this) as common.UIAbilityContext;
      await this.cloudBackupService.init(context);

      const backupInfo = await this.cloudBackupService.getCloudBackupInfo();
      
      if (!backupInfo) {
        promptAction.showDialog({
          title: '云端备份信息',
          message: '暂无云端备份数据',
          buttons: [
            {
              text: '确定',
              color: '#1890FF'
            }
          ]
        });
        return;
      }

      const timeStr = this.cloudBackupService.formatTimestamp(backupInfo.timestamp);
      
      promptAction.showDialog({
        title: '云端备份信息',
        message: `备份时间：${timeStr}\n\n` +
          `记录数量：${backupInfo.recordCount} 条\n` +
          `人物数量：${backupInfo.personCount} 人\n` +
          `版本：${backupInfo.version}\n\n` +
          `注意：当前为模拟实现`,
        buttons: [
          {
            text: '确定',
            color: '#1890FF'
          }
        ]
      });
    } catch (error) {
      console.error('获取云端备份信息失败:', JSON.stringify(error));
      promptAction.showToast({
        message: '获取信息失败',
        duration: 2000
      });
    }
  }

  /**
   * 删除云端备份
   */
  private async deleteCloudBackup() {
    try {
      // 确认对话框
      promptAction.showDialog({
        title: '确认删除',
        message: '删除云端备份后将无法恢复，是否继续？',
        buttons: [
          {
            text: '取消',
            color: '#8C8C8C'
          },
          {
            text: '确认删除',
            color: '#FF4D4F'
          }
        ]
      }).then(async (data) => {
        if (data.index === 1) {
          // 用户确认删除
          try {
            const success = await this.cloudBackupService.deleteCloudBackup();
            
            if (success) {
              promptAction.showToast({
                message: '云端备份已删除',
                duration: 2000
              });
            }
          } catch (error) {
            console.error('删除云端备份失败:', JSON.stringify(error));
            promptAction.showToast({
              message: '删除失败',
              duration: 2000
            });
          }
        }
      });
    } catch (error) {
      console.error('删除云端备份失败:', JSON.stringify(error));
      promptAction.showToast({
        message: '操作失败',
        duration: 2000
      });
    }
  }
}
