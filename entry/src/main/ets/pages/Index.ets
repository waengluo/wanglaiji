/**
 * 人情管理系统主页面
 * 提供首页概览和主要功能入口
 */

import { AppInitService } from '../service/AppInitService';
import { DataService } from '../service/DataService';
import { DrinkReminderService } from '../service/DrinkReminderService';
import { InsightService, DataInsight, MonthlyTrendInsight, RecipocationItem, RelationshipSuggestion } from '../service/InsightService';
import { StatisticsData, HumanRecord, Person, RecordType, EventType, DrinkReminder, DrinkReminderStatus } from '../model/DataModels';
import { ThemeConstants } from '../common/ThemeConstants';
import { FontSizeConstants } from '../common/FontSizeConstants';
import { router, promptAction } from '@kit.ArkUI';
import { common } from '@kit.AbilityKit';
import { window } from '@kit.ArkUI';

@Entry
@Component
struct Index {
  @State statistics: StatisticsData | null = null;
  @State recentRecords: HumanRecord[] = [];
  @State drinkReminders: DrinkReminder[] = [];
  @State loading: boolean = true;
  @State currentTime: string = '';
  @State uiUpdateTrigger: number = 0;
  @State primaryColor: string = '#FA8C16';  // 主题主色调（活力橙）
  @State lightBgColor: string = '#FFF7E6';  // 主题浅色背景（活力橙）
  @StorageLink('reminderUpdateFlag') @Watch('onReminderUpdate') reminderUpdateFlag: number = 0;  // 监听提醒更新标志
  
  // 智能洞察数据
  @State dataInsight: DataInsight | null = null;
  @State showInsightPanel: boolean = true;  // 是否显示洞察面板

  private appInitService: AppInitService = AppInitService.getInstance();
  private dataService: DataService = DataService.getInstance();
  private drinkReminderService: DrinkReminderService = DrinkReminderService.getInstance();
  private insightService: InsightService = InsightService.getInstance();
  private personNameCache: Map<string, string> = new Map();
  private loadingPersonIds: Set<string> = new Set();

  /**
   * 触发UI更新
   */
  private updateUI(): void {
    this.uiUpdateTrigger++;
  }

  aboutToAppear() {
    console.info('===== Index页面初始化 =====');
    this.loadThemeColor();
    console.info('初始化后 - primaryColor:', this.primaryColor);
    console.info('初始化后 - lightBgColor:', this.lightBgColor);
    this.initData();
    this.updateCurrentTime();
    this.setStatusBarColor();
    // 每分钟更新一次时间（因为只显示日期）
    setInterval(() => {
      this.updateCurrentTime();
    }, 60000);
  }

  onPageShow() {
    // 页面显示时刷新数据（包括提醒列表）
    this.refreshData();
    // 重新加载主题颜色
    this.loadThemeColor();
    // 强制刷新主题缓存
    ThemeConstants.refreshTheme();
    console.info('首页主题刷新 - 主题色:', ThemeConstants.getPrimaryColor());
    console.info('首页主题刷新 - 浅色背景:', ThemeConstants.getLightBackgroundColor());
    // 刷新字体大小配置
    FontSizeConstants.refreshConfig();
    // 重新设置状态栏颜色（主题可能已更改）
    this.setStatusBarColor();
    // 强制刷新提醒列表
    this.loadDrinkReminders();
    // 触发UI更新
    this.updateUI();
  }

  /**
   * 加载请酒提醒列表
   */
  private async loadDrinkReminders() {
    try {
      this.drinkReminders = await this.drinkReminderService.getAllReminders(DrinkReminderStatus.PENDING, 5);
      this.updateUI();
    } catch (error) {
      console.error('加载提醒列表失败:', JSON.stringify(error));
    }
  }

  /**
   * 提醒更新回调
   */
  private onReminderUpdate() {
    console.info('检测到提醒更新，刷新列表...');
    this.loadDrinkReminders();
  }

  /**
   * 加载主题颜色
   */
  private loadThemeColor() {
    ThemeConstants.refreshTheme();
    this.primaryColor = ThemeConstants.getPrimaryColor();
    this.lightBgColor = ThemeConstants.getLightBackgroundColor();
    console.info('Index: 加载主题颜色 - 主题色:', this.primaryColor, '浅色背景:', this.lightBgColor);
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
          statusBarColor: this.primaryColor
        });
      }
    } catch (error) {
      console.error('设置状态栏颜色失败:', JSON.stringify(error));
    }
  }

  /**
   * 刷新数据
   */
  private async refreshData() {
    try {
      // 加载统计数据
      const dataService = this.appInitService.getDataService();
      this.statistics = await dataService.getStatistics();
      
      // 加载最近记录
      this.recentRecords = await dataService.getAllRecords(undefined, { field: 'eventTime', order: 'desc' });
      
      // 加载请酒提醒（只显示待处理的，最多5条）
      this.drinkReminders = await this.drinkReminderService.getAllReminders(DrinkReminderStatus.PENDING, 5);
      
      // 加载智能洞察数据
      await this.loadInsightData();
      
      // 预加载人物名称
      await this.preloadPersonNames();
    } catch (error) {
      console.error('刷新数据失败:', JSON.stringify(error));
    }
  }

  /**
   * 加载智能洞察数据
   */
  private async loadInsightData() {
    try {
      this.dataInsight = await this.insightService.getDataInsight();
      console.info('智能洞察数据加载完成');
    } catch (error) {
      console.error('加载智能洞察数据失败:', JSON.stringify(error));
    }
  }

  /**
   * 初始化数据
   */
  private async initData() {
    this.loading = true;
    console.info('开始初始化首页数据...');
    
    try {
      // 初始化数据库
      const context = getContext(this) as common.UIAbilityContext;
      await this.appInitService.init(context);
      console.info('数据库初始化完成');
      
      // 加载统计数据
      const dataService = this.appInitService.getDataService();
      this.statistics = await dataService.getStatistics();
      console.info('统计数据加载完成:', JSON.stringify(this.statistics));
      
      // 加载最近记录
      this.recentRecords = await dataService.getAllRecords(undefined, { field: 'eventTime', order: 'desc' });
      console.info('最近记录加载完成，数量:', this.recentRecords.length);
      
      // 加载请酒提醒（只显示待处理的，最多5条）
      this.drinkReminders = await this.drinkReminderService.getAllReminders(DrinkReminderStatus.PENDING, 5);
      console.info('请酒提醒加载完成，数量:', this.drinkReminders.length);
      
      // 加载智能洞察数据
      await this.loadInsightData();
      console.info('智能洞察数据加载完成');
      
      // 预加载人物名称
      await this.preloadPersonNames();
      console.info('人物名称预加载完成');

      this.loading = false;
      console.info('首页数据初始化完成');
      promptAction.showToast({
        message: '数据加载成功',
        duration: 2000
      });
      
    } catch (error) {
      console.error('初始化数据失败:', JSON.stringify(error));
      console.error('错误详情:', error);
      
      // 设置默认空数据
      this.statistics = {
        totalReceived: 0,
        totalSent: 0,
        netAmount: 0,
        recordCount: 0,
        personCount: 0,
        monthlyTrend: []
      };
      this.recentRecords = [];
      this.loading = false;
      
      promptAction.showToast({
        message: '数据加载失败，使用离线模式',
        duration: 2000
      });
    }
  }


  /**
   * 后台初始化数据库
   */
  private async initDatabaseInBackground() {
    try {
      console.info('开始后台初始化数据库...');
      const context = getContext(this) as common.UIAbilityContext;
      await this.appInitService.init(context);
      console.info('后台数据库初始化完成');
    } catch (error) {
      console.error('后台数据库初始化失败:', JSON.stringify(error));
    }
  }

  /**
   * 更新当前时间
   */
  private updateCurrentTime() {
    const now = new Date();
    this.currentTime = now.toLocaleDateString('zh-CN');
  }

  /**
   * 跳转到添加记录页面
   */
  private navigateToAddRecord() {
    router.pushUrl({
      url: 'pages/AddRecordPage'
    });
  }

  /**
   * 跳转到记录列表页面
   */
  private navigateToRecordList() {
    router.pushUrl({
      url: 'pages/RecordListPage'
    });
  }

  /**
   * 跳转到统计页面
   */
  private navigateToStatistics() {
    router.pushUrl({
      url: 'pages/StatisticsPage'
    });
  }

  /**
   * 跳转到人物管理页面
   */
  private navigateToPersonManagement() {
    router.pushUrl({
      url: 'pages/PersonManagementPage'
    });
  }

  /**
   * 跳转到批量录入页面
   */
  private navigateToBatchRecord() {
    router.pushUrl({
      url: 'pages/BatchRecordPage'
    });
  }

  /**
   * 跳转到数据管理页面
   */
  private navigateToDataManagement() {
    router.pushUrl({
      url: 'pages/DataManagementPage'
    });
  }

  /**
   * 跳转到设置页面
   */
  private navigateToSettings() {
    router.pushUrl({
      url: 'pages/SettingsPage'
    });
  }

  /**
   * 跳转到关系分析页面
   */
  private navigateToRelationshipAnalysis() {
    router.pushUrl({
      url: 'pages/RelationshipAnalysisPage'
    });
  }

  /**
   * 跳转到礼仪知识页面
   */
  private navigateToEtiquetteKnowledge() {
    router.pushUrl({
      url: 'pages/EtiquetteKnowledgePage'
    });
  }

  /**
   * 跳转到年度报告页面
   */
  private navigateToAnnualReport() {
    router.pushUrl({
      url: 'pages/AnnualReportPage'
    });
  }

  build() {
    Column() {
      // 顶部标题栏
      this.buildHeader()

      if (this.loading) {
        this.buildLoadingView()
      } else if (this.statistics === null) {
        this.buildErrorView()
      } else {
        Scroll() {
          Column() {
            // 收支总览卡片
            this.buildOverviewCard()
            
            // 智能数据洞察面板
            if (this.showInsightPanel && this.dataInsight) {
              this.buildInsightPanel()
            }
            
            // 快捷操作区域
            this.buildQuickActions()
            
            // 最近记录
            this.buildRecentRecords()
            
            // 请酒提醒
            this.buildDrinkReminders()
          }
          .padding({ left: 16, right: 16, top: 16, bottom: 16 })
        }
        .width('100%')
        .layoutWeight(1)
        .backgroundColor('#F8F9FA')
        .edgeEffect(EdgeEffect.Spring)
        .scrollBar(BarState.Auto)
        .friction(0.6)
      }

      // 底部菜单栏
      this.buildBottomNavigation()
    }
    .width('100%')
    .height('100%')
    .backgroundColor('#FFFFFF')
  }

  /**
   * 构建底部菜单栏 - 优化版
   */
  @Builder
  buildBottomNavigation() {
    Column() {
      Row() {
        // 首页
        Column() {
          Column() {
            Text('🏠')
              .fontSize(24)
              .fontColor('#0C5AA6')
          }
          .width(44)
          .height(44)
          .backgroundColor('#D6EBFF')
          .borderRadius(22)
          .justifyContent(FlexAlign.Center)
          .margin({ bottom: 4 })
          
          Text('首页')
            .fontSize(11)
            .fontColor('#0C5AA6')
            .fontWeight(FontWeight.Medium)
        }
        .layoutWeight(1)
        .height(60)
        .justifyContent(FlexAlign.Center)
        .onClick(() => {
          // 当前页面，不需要跳转
        })

        // 添加记录
        Column() {
          Column() {
            Text('➕')
              .fontSize(24)
              .fontColor('#389E0D')
          }
          .width(44)
          .height(44)
          .backgroundColor('#D9F7BE')
          .borderRadius(22)
          .justifyContent(FlexAlign.Center)
          .margin({ bottom: 4 })

          Text('添加')
            .fontSize(11)
            .fontColor('#389E0D')
            .fontWeight(FontWeight.Medium)
        }
        .layoutWeight(1)
        .height(60)
        .justifyContent(FlexAlign.Center)
        .onClick(() => {
          this.navigateToAddRecord();
        })

        // 记录列表
        // Column() {
        //   Column() {
        //     Text('📋')
        //       .fontSize(22)
        //       .fontColor('#722ED1')
        //   }
        //   .width(40)
        //   .height(40)
        //   .backgroundColor('#F9F0FF')
        //   .borderRadius(20)
        //   .justifyContent(FlexAlign.Center)
        //   .margin({ bottom: 4 })
        //
        //   Text('记录')
        //     .fontSize(11)
        //     .fontColor('#722ED1')
        //     .fontWeight(FontWeight.Medium)
        // }
        // .layoutWeight(1)
        // .height(60)
        // .justifyContent(FlexAlign.Center)
        // .onClick(() => {
        //   this.navigateToRecordList();
        // })

        // 统计
        // Column() {
        //   Column() {
        //     Text('📊')
        //       .fontSize(22)
        //       .fontColor('#FA8C16')
        //   }
        //   .width(40)
        //   .height(40)
        //   .backgroundColor('#FFF7E6')
        //   .borderRadius(20)
        //   .justifyContent(FlexAlign.Center)
        //   .margin({ bottom: 4 })
        //
        //   Text('统计')
        //     .fontSize(11)
        //     .fontColor('#FA8C16')
        //     .fontWeight(FontWeight.Medium)
        // }
        // .layoutWeight(1)
        // .height(60)
        // .justifyContent(FlexAlign.Center)
        // .onClick(() => {
        //   this.navigateToStatistics();
        // })

        // 更多
        Column() {
          Column() {
            Text('⋯')
              .fontSize(22)
              .fontColor('#595959')
          }
          .width(40)
          .height(40)
          .backgroundColor('#F0F0F0')
          .borderRadius(20)
          .justifyContent(FlexAlign.Center)
          .margin({ bottom: 4 })
          
          Text('更多')
            .fontSize(11)
            .fontColor('#595959')
            .fontWeight(FontWeight.Medium)
        }
        .layoutWeight(1)
        .height(60)
        .justifyContent(FlexAlign.Center)
        .onClick(() => {
          this.navigateToSettings();
        })
      }
      .width('100%')
      .padding({ top: 8, bottom: 8 })
    }
    .width('100%')
    .backgroundColor('#FFFFFF')
    .border({
      width: { top: 1 },
      color: '#F0F0F0'
    })
    .shadow({
      radius: 12,
      color: 'rgba(0, 0, 0, 0.08)',
      offsetX: 0,
      offsetY: 0
    })
  }

  /**
   * 构建顶部标题栏 - Ant Design风格
   */
  @Builder
  buildHeader() {
    Column() {

      // 主要内容区域
      Row() {
        // 左侧品牌区域
        Row() {
          // 应用名称和描述
          Column() {
            Text('往来记')
              .fontSize(18)
              .fontWeight(FontWeight.Bold)
              .fontColor('#FFFFFF')
              .margin({ bottom: 2 })
            
            Text('人情往来管理')
              .fontSize(11)
              .fontColor('rgba(255, 255, 255, 0.8)')
          }
          .alignItems(HorizontalAlign.Start)
        }
        .alignItems(VerticalAlign.Center)
        
        Blank()
        
        // 右侧时间区域
        Column() {
          Text(this.currentTime) // 日期
            .fontSize(14)
            .fontWeight(FontWeight.Medium)
            .fontColor('#FFFFFF')
        }
        .alignItems(HorizontalAlign.End)
      }
      .width('100%')
      .height(60)
      .padding({ left: 20, right: 20, top: 8, bottom: 8 })
    }
    .width('100%')
    .backgroundColor(this.primaryColor)
    .shadow({
      radius: 12,
      color: 'rgba(0, 0, 0, 0.15)',
      offsetX: 0,
      offsetY: 4
    })
  }

  /**
   * 构建加载视图
   */
  @Builder
  buildLoadingView() {
    Column() {
      Column() {
        LoadingProgress()
          .width(40)
          .height(40)
          .color('#1890FF')
        
        Text('加载中...')
          .fontSize(16)
          .margin({ top: 16 })
          .fontColor('#666666')
      }
      .padding(32)
      .backgroundColor('#FFFFFF')
      .borderRadius(12)
      .shadow({
        radius: 8,
        color: 'rgba(0, 0, 0, 0.06)',
        offsetX: 0,
        offsetY: 2
      })
    }
    .justifyContent(FlexAlign.Center)
    .width('100%')
    .height('100%')
    .backgroundColor('#F8F9FA')
  }

  /**
   * 构建错误视图
   */
  @Builder
  buildErrorView() {
    Column() {
      Column() {
        Text('⚠️')
          .fontSize(48)
          .margin({ bottom: 16 })
          .opacity(0.6)
        
        Text('数据加载失败')
          .fontSize(18)
          .fontWeight(FontWeight.Bold)
          .fontColor('#FF4D4F')
          .margin({ bottom: 8 })
        
        Text('请检查网络连接或重试')
          .fontSize(14)
          .fontColor('#8C8C8C')
          .margin({ bottom: 24 })
          .textAlign(TextAlign.Center)
        
        Button('重新加载')
          .fontSize(16)
          .fontColor('#FFFFFF')
          .backgroundColor('#1890FF')
          .borderRadius(8)
          .width(120)
          .height(40)
          .onClick(() => {
            this.initData();
          })
      }
      .padding(32)
      .backgroundColor('#FFFFFF')
      .borderRadius(12)
      .shadow({
        radius: 8,
        color: 'rgba(0, 0, 0, 0.06)',
        offsetX: 0,
        offsetY: 2
      })
    }
    .justifyContent(FlexAlign.Center)
    .width('100%')
    .height('100%')
    .backgroundColor('#F8F9FA')
  }

  /**
   * 构建快捷操作区域 - 恢复版
   */
  @Builder
  buildQuickActions() {
    Column() {
      // 标题区域
      Row() {
        Row() {
          // 图标
          Column() {
            Text('⚡')
              .fontSize(18)
          }
          .width(32)
          .height(32)
          .backgroundColor('#FFF7E6')
          .borderRadius(16)
          .justifyContent(FlexAlign.Center)
          .margin({ right: 12 })
          
          // 标题和描述
          Column() {
            Text('快捷操作')
              .fontSize(16)
              .fontWeight(FontWeight.Bold)
              .fontColor('#262626')
              .margin({ bottom: 2 })
            
            Text('常用功能入口')
              .fontSize(11)
              .fontColor('#8C8C8C')
          }
          .alignItems(HorizontalAlign.Start)
        }
        .alignItems(VerticalAlign.Center)
        
        Blank()
        
        // 更多按钮
        // Column() {
        //   Text('⋯')
        //     .fontSize(16)
        // }
        // .width(32)
        // .height(32)
        // .backgroundColor('#F5F5F5')
        // .borderRadius(16)
        // .justifyContent(FlexAlign.Center)
        // .onClick(() => {
        //   this.navigateToSettings();
        // })
      }
      .width('100%')
      .margin({ bottom: 16 })

      // 操作按钮网格
      Column() {
        // 第一行
        Row() {
          Blank()
          // 请酒提醒
          Column() {
            Column() {
              Text('🍺')
                .fontSize(24)
                .fontColor('#FFFFFF')
            }
            .width(56)
            .height(56)
            .backgroundColor(this.primaryColor)
            .borderRadius(28)
            .justifyContent(FlexAlign.Center)
            .margin({ bottom: 8 })
            
            Text('请酒提醒')
              .fontSize(12)
              .fontColor('#262626')
              .fontWeight(FontWeight.Medium)
          }
          .width(80)
          .height(100)
          .justifyContent(FlexAlign.Center)
          .onClick(() => {
            this.navigateToDrinkReminderManagement();
          })

          Blank()

          // 记录列表
          Column() {
            Column() {
              Text('📋')
                .fontSize(24)
                .fontColor('#FFFFFF')
            }
            .width(56)
            .height(56)
            .backgroundColor(this.primaryColor)
            .borderRadius(28)
            .justifyContent(FlexAlign.Center)
            .margin({ bottom: 8 })
            
            Text('记录列表')
              .fontSize(12)
              .fontColor('#262626')
              .fontWeight(FontWeight.Medium)
          }
          .width(80)
          .height(100)
          .justifyContent(FlexAlign.Center)
          .onClick(() => {
            this.navigateToRecordList();
          })

          Blank()

          // 统计分析
          Column() {
            Column() {
              Text('📊')
                .fontSize(24)
                .fontColor('#FFFFFF')
            }
            .width(56)
            .height(56)
            .backgroundColor(this.primaryColor)
            .borderRadius(28)
            .justifyContent(FlexAlign.Center)
            .margin({ bottom: 8 })
            
            Text('统计分析')
              .fontSize(12)
              .fontColor('#262626')
              .fontWeight(FontWeight.Medium)
          }
          .width(80)
          .height(100)
          .justifyContent(FlexAlign.Center)
          .onClick(() => {
            this.navigateToStatistics();
          })

          Blank()
        }
        .width('100%')
        .justifyContent(FlexAlign.SpaceBetween)
        .margin({ bottom: 8 })

        // 第二行
        Row() {
          Blank()
          // 人物管理
          Column() {
            Column() {
              Text('👥')
                .fontSize(24)
                .fontColor('#FFFFFF')
            }
            .width(56)
            .height(56)
            .backgroundColor(this.primaryColor)
            .borderRadius(28)
            .justifyContent(FlexAlign.Center)
            .margin({ bottom: 8 })
            
            Text('人物管理')
              .fontSize(12)
              .fontColor('#262626')
              .fontWeight(FontWeight.Medium)
          }
          .width(80)
          .height(100)
          .justifyContent(FlexAlign.Center)
          .onClick(() => {
            this.navigateToPersonManagement();
          })

          Blank()

          // 批量录入
          Column() {
            Column() {
              Text('📝')
                .fontSize(24)
                .fontColor('#FFFFFF')
            }
            .width(56)
            .height(56)
            .backgroundColor(this.primaryColor)
            .borderRadius(28)
            .justifyContent(FlexAlign.Center)
            .margin({ bottom: 8 })
            
            Text('批量录入')
              .fontSize(12)
              .fontColor('#262626')
              .fontWeight(FontWeight.Medium)
          }
          .width(80)
          .height(100)
          .justifyContent(FlexAlign.Center)
          .onClick(() => {
            this.navigateToBatchRecord();
          })

          Blank()

          // 数据管理
          Column() {
            Column() {
              Text('💾')
                .fontSize(24)
                .fontColor('#FFFFFF')
            }
            .width(56)
            .height(56)
            .backgroundColor(this.primaryColor)
            .borderRadius(28)
            .justifyContent(FlexAlign.Center)
            .margin({ bottom: 8 })
            
            Text('数据管理')
              .fontSize(12)
              .fontColor('#262626')
              .fontWeight(FontWeight.Medium)
          }
          .width(80)
          .height(100)
          .justifyContent(FlexAlign.Center)
          .onClick(() => {
            this.navigateToDataManagement();
          })

          Blank()
        }
        .width('100%')
        .justifyContent(FlexAlign.SpaceBetween)
        .margin({ bottom: 8 })

        // 第三行
        Row() {
          Blank()
          // 关系分析
          Column() {
            Column() {
              Text('💝')
                .fontSize(24)
                .fontColor('#FFFFFF')
            }
            .width(56)
            .height(56)
            .backgroundColor(this.primaryColor)
            .borderRadius(28)
            .justifyContent(FlexAlign.Center)
            .margin({ bottom: 8 })
            
            Text('关系分析')
              .fontSize(12)
              .fontColor('#262626')
              .fontWeight(FontWeight.Medium)
          }
          .width(80)
          .height(100)
          .justifyContent(FlexAlign.Center)
          .onClick(() => {
            this.navigateToRelationshipAnalysis();
          })

          Blank()

          // 礼仪知识
          Column() {
            Column() {
              Text('📚')
                .fontSize(24)
                .fontColor('#FFFFFF')
            }
            .width(56)
            .height(56)
            .backgroundColor(this.primaryColor)
            .borderRadius(28)
            .justifyContent(FlexAlign.Center)
            .margin({ bottom: 8 })
            
            Text('礼仪知识')
              .fontSize(12)
              .fontColor('#262626')
              .fontWeight(FontWeight.Medium)
          }
          .width(80)
          .height(100)
          .justifyContent(FlexAlign.Center)
          .onClick(() => {
            this.navigateToEtiquetteKnowledge();
          })

          Blank()

          // 年度报告
          Column() {
            Column() {
              Text('📊')
                .fontSize(24)
                .fontColor('#FFFFFF')
            }
            .width(56)
            .height(56)
            .backgroundColor(this.primaryColor)
            .borderRadius(28)
            .justifyContent(FlexAlign.Center)
            .margin({ bottom: 8 })
            
            Text('年度报告')
              .fontSize(12)
              .fontColor('#262626')
              .fontWeight(FontWeight.Medium)
          }
          .width(80)
          .height(100)
          .justifyContent(FlexAlign.Center)
          .onClick(() => {
            this.navigateToAnnualReport();
          })

          Blank()
        }
        .width('100%')
        .justifyContent(FlexAlign.SpaceBetween)
      }
      .width('100%')
    }
    .width('100%')
    .backgroundColor('#FFFFFF')
    .borderRadius(16)
    .padding(20)
    .margin({ bottom: 16 })
    .shadow({
      radius: 12,
      color: 'rgba(0, 0, 0, 0.08)',
      offsetX: 0,
      offsetY: 4
    })
  }

  /**
   * 构建概览卡片 - Ant Design风格
   */
  @Builder
  buildOverviewCard() {
    Column() {
      if (this.statistics) {
        // 收支统计卡片
        Row() {
          // 收入统计
          Column() {
            Row() {
              Text('📈')
                .fontSize(16)
                .margin({ right: 2 })
              Text('总收礼')
                .fontSize(14)
                .fontColor('#8C8C8C')
            }
            .alignItems(VerticalAlign.Center)
            .margin({ bottom: 8 })
            
            Text(`¥${Math.round(this.statistics.totalReceived)}`)
              .fontSize(14)
              .fontWeight(FontWeight.Bold)
              .fontColor('#FF4D4F')
          }
          .layoutWeight(1)
          .alignItems(HorizontalAlign.Center)
          .padding(20)
          // .backgroundColor('#F6FFED')
          .borderRadius(12)
          .margin({ right: 8 })
          .shadow({
            radius: 4,
            color: 'rgba(82, 196, 26, 0.1)',
            offsetX: 0,
            offsetY: 2
          })

          // 支出统计
          Column() {
            Row() {
              Text('📉')
                .fontSize(16)
                .margin({ right: 6 })
              Text('总送礼')
                .fontSize(14)
                .fontColor('#8C8C8C')
            }
            .alignItems(VerticalAlign.Center)
            .margin({ bottom: 8 })
            
            Text(`¥${Math.round(this.statistics.totalSent)}`)
              .fontSize(14)
              .fontWeight(FontWeight.Bold)
              .fontColor('#52C41A')
          }
          .layoutWeight(1)
          .alignItems(HorizontalAlign.Center)
          .padding(20)
          // .backgroundColor('#FFE5E5')
          .borderRadius(12)
          .margin({ right: 8 })
          .shadow({
            radius: 4,
            color: 'rgba(204, 51, 51, 0.1)',
            offsetX: 0,
            offsetY: 2
          })

          // 净差额统计
          Column() {
            Row() {
              Text('💰')
                .fontSize(16)
                .margin({ right: 6 })
              Text('净差额')
                .fontSize(14)
                .fontColor('#8C8C8C')
            }
            .alignItems(VerticalAlign.Center)
            .margin({ bottom: 8 })
            
            Text(`¥${Math.round(this.statistics.netAmount)}`)
              .fontSize(14)
              .fontWeight(FontWeight.Bold)
              .fontColor(this.statistics.netAmount >= 0 ? '#FF4444' : '#CC3333')
              .margin({ bottom: 4 })
            
            // Text(this.statistics.netAmount >= 0 ? '盈余' : '亏损')
            //   .fontSize(10)
            //   .fontColor(this.statistics.netAmount >= 0 ? '#FF4444' : '#CC3333')
          }
          .layoutWeight(1)
          .alignItems(HorizontalAlign.Center)
          .padding(20)
          // .backgroundColor(this.statistics.netAmount >= 0 ? '#FFF5F5' : '#FFE5E5')
          .borderRadius(12)
          .margin({ right: 8 })
          .shadow({
            radius: 4,
            color: this.statistics.netAmount >= 0 ? 'rgba(255, 68, 68, 0.1)' : 'rgba(204, 51, 51, 0.1)',
            offsetX: 0,
            offsetY: 2
          })
        }
        .width('100%')
        .margin({ bottom: 5 })

      }
    }
    .width('100%')
    .backgroundColor('#FFFFFF')
    .borderRadius(16)
    .padding(10)
    .margin({ bottom: 8 })
    .shadow({
      radius: 12,
      color: 'rgba(0, 0, 0, 0.08)',
      offsetX: 0,
      offsetY: 4
    })
  }


  /**
   * 构建最近记录
   */
  @Builder
  buildRecentRecords() {
    Column() {
      Row() {
        Text('📋')
          .fontSize(18)
          .margin({ right: 8 })
        
        Text('最近记录')
          .fontSize(16)
          .fontWeight(FontWeight.Bold)
          .fontColor('#262626')
        
        Blank()
        
        Text('查看全部')
          .fontSize(13)
          .fontColor('#1890FF')
          .onClick(() => {
            this.navigateToRecordList();
          })
      }
      .width('100%')
      .margin({ bottom: 12 })

      if (this.recentRecords.length === 0) {
        Column() {
          Text('📝')
            .fontSize(32)
            .opacity(0.3)
            .margin({ bottom: 8 })
          
          Text('暂无记录')
            .fontSize(14)
            .fontColor('#8C8C8C')
            .margin({ bottom: 4 })
          
          Text('点击"添加记录"开始记录人情往来')
            .fontSize(12)
            .fontColor('#BFBFBF')
            .textAlign(TextAlign.Center)
        }
        .width('100%')
        .height(100)
        .justifyContent(FlexAlign.Center)
        .backgroundColor('#FAFAFA')
        .borderRadius(8)
        .border({
          width: 1,
          color: '#F0F0F0',
          style: BorderStyle.Dashed
        })
      } else {
        Column() {
          ForEach(this.recentRecords.slice(0, 3), (record: HumanRecord, index: number) => {
            this.buildRecordItem(record, index)
          })
        }
        .width('100%')
        .backgroundColor('#FFFFFF')
        .borderRadius(8)
        .shadow({
          radius: 4,
          color: 'rgba(0, 0, 0, 0.06)',
          offsetX: 0,
          offsetY: 1
        })
      }
    }
    .width('100%')
  }

  /**
   * 获取事件类型图标
   */
  private getEventTypeIcon(eventType: EventType): string {
    switch (eventType) {
      case EventType.WEDDING:
        return '🎉';
      case EventType.FUNERAL:
        return '🕊️';
      case EventType.BIRTHDAY:
        return '🎂';
      case EventType.FULL_MOON:
        return '👶';
      case EventType.GRADUATION:
        return '🎓';
      case EventType.MOVING:
        return '🏠';
      case EventType.HOLIDAY:
        return '🎊';
      case EventType.VISIT_SICK:
        return '🏥';
      case EventType.OTHER:
        return '📝';
      default:
        return '📝';
    }
  }

  /**
   * 获取事件类型颜色
   */
  private getEventTypeColor(eventType: EventType): string {
    switch (eventType) {
      case EventType.WEDDING:
        return '#FF6B6B';
      case EventType.FUNERAL:
        return '#4ECDC4';
      case EventType.BIRTHDAY:
        return '#45B7D1';
      case EventType.FULL_MOON:
        return '#96CEB4';
      case EventType.GRADUATION:
        return '#FFEAA7';
      case EventType.MOVING:
        return '#DDA0DD';
      case EventType.HOLIDAY:
        return '#FFB347';
      case EventType.VISIT_SICK:
        return '#87CEEB';
      case EventType.OTHER:
        return '#D3D3D3';
      default:
        return '#D3D3D3';
    }
  }

  /**
   * 获取事件类型名称
   */
  private getEventTypeName(eventType: EventType): string {
    switch (eventType) {
      case EventType.WEDDING:
        return '婚礼';
      case EventType.FUNERAL:
        return '丧礼';
      case EventType.BIRTHDAY:
        return '生日';
      case EventType.FULL_MOON:
        return '满月';
      case EventType.GRADUATION:
        return '升学';
      case EventType.MOVING:
        return '乔迁';
      case EventType.HOLIDAY:
        return '节日';
      case EventType.VISIT_SICK:
        return '探病';
      case EventType.OTHER:
        return '其他';
      default:
        return '其他';
    }
  }

  /**
   * 获取人物名称
   * @param record 人情记录
   * @returns 人物名称
   */
  private getPersonName(personId: string): string {
    console.info(`获取人物名称: personId=${personId}`);
    
    // 先从缓存中查找
    if (this.personNameCache.has(personId)) {
      const name = this.personNameCache.get(personId) || '未知';
      console.info(`从缓存获取人物名称: ${personId} -> ${name}`);
      return name;
    }
    
    // 如果正在加载中，避免重复请求
    if (!this.loadingPersonIds.has(personId)) {
      console.info(`开始异步加载人物名称: ${personId}`);
      this.loadingPersonIds.add(personId);
      this.loadPersonNameAsync(personId);
    }
    
    // 暂时返回默认值，异步加载完成后会更新UI
    console.info(`返回默认值: ${personId} -> 加载中...`);
    return '加载中...';
  }

  /**
   * 异步加载人物名称
   * @param personId 人物ID
   */
  private async loadPersonNameAsync(personId: string): Promise<void> {
    try {
      const person = await this.dataService.getPersonById(personId);
      if (person) {
        // 缓存人物名称
        this.personNameCache.set(personId, person.name);
      } else {
        // 如果找不到人物，缓存为"未知"
        this.personNameCache.set(personId, '未知');
      }
    } catch (error) {
      console.error('获取人物信息失败:', JSON.stringify(error));
      // 出错时缓存为"未知"
      this.personNameCache.set(personId, '未知');
    } finally {
      // 无论成功还是失败，都要从加载集合中移除
      this.loadingPersonIds.delete(personId);
      // 触发UI更新
      this.updateUI();
    }
  }

  /**
   * 预加载所有记录中的人物名称
   */
  private async preloadPersonNames(): Promise<void> {
    try {
      console.info('开始预加载人物名称...');
      console.info('当前记录数量:', this.recentRecords.length);
      
      // 获取所有记录中的人物ID
      const personIdSet = new Set<string>();
      for (const record of this.recentRecords) {
        personIdSet.add(record.personId);
        console.info(`记录 ${record.id}: personId=${record.personId}`);
      }
      const personIds = Array.from(personIdSet);
      console.info('需要加载的人物ID:', personIds);
      
      // 批量获取人物信息
      const persons = await this.dataService.getAllPersons();
      console.info('获取到的人物总数:', persons.length);
      
      // 打印所有人物信息
      for (const person of persons) {
        console.info(`人物: id=${person.id}, name=${person.name}, relationshipType=${person.relationshipType}`);
      }
      
      const personMap = new Map<string, string>();
      for (const person of persons) {
        personMap.set(person.id, person.name);
      }
      
      // 缓存所有人物名称
      for (const personId of personIds) {
        const name = personMap.get(personId) || '未知';
        this.personNameCache.set(personId, name);
        console.info(`缓存人物名称: ${personId} -> ${name}`);
      }
      
      console.info('人物名称预加载完成，缓存大小:', this.personNameCache.size);
      
      // 触发UI更新
      this.updateUI();
    } catch (error) {
      console.error('预加载人物名称失败:', JSON.stringify(error));
    }
  }

  /**
   * 构建记录项
   */
  @Builder
  buildRecordItem(record: HumanRecord, index: number) {
    Row() {
      // 事件类型图标
      Column() {
        Text(this.getEventTypeIcon(record.eventType))
          .fontSize(20)
          .width(36)
          .height(36)
          .textAlign(TextAlign.Center)
          .lineHeight(36)
          .backgroundColor(this.getEventTypeColor(record.eventType) + '20')
          .borderRadius(18)
      }
      .alignItems(HorizontalAlign.Center)

      // 记录信息
      Column() {
        Row() {
          Text(record.type === RecordType.RECEIVED ? '收到' : '送出')
            .fontSize(11)
            .fontColor(record.type === RecordType.RECEIVED ? '#FF4D4F' : '#52C41A')
            .backgroundColor(record.type === RecordType.RECEIVED ? '#FFF2F0' : '#F6FFED')
            .padding({ left: 6, right: 6, top: 2, bottom: 2 })
            .borderRadius(3)

          Text(this.getEventTypeName(record.eventType))
            .fontSize(13)
            .fontColor('#8C8C8C')
            .margin({ left: 6 })
        }
        .alignItems(VerticalAlign.Center)
        .margin({ bottom: 4 })

        Text(record.personName || this.getPersonName(record.personId))
          .fontSize(15)
          .fontWeight(FontWeight.Medium)
          .fontColor('#262626')
          .alignSelf(ItemAlign.Start)

        Text(new Date(record.eventTime).toLocaleDateString('zh-CN'))
          .fontSize(12)
          .fontColor('#8C8C8C')
          .alignSelf(ItemAlign.Start)
          .margin({ top: 2 })
      }
      .layoutWeight(1)
      .alignItems(HorizontalAlign.Start)
      .margin({ left: 12 })

      // 金额
      Column() {
        Text(`¥${Math.round(record.amount)}`)
          .fontSize(16)
          .fontWeight(FontWeight.Bold)
          .fontColor(record.type === RecordType.RECEIVED ? '#FF4D4F' : '#52C41A')

        if (record.remark) {
          Text(record.remark)
            .fontSize(11)
            .fontColor('#8C8C8C')
            .maxLines(1)
            .textOverflow({ overflow: TextOverflow.Ellipsis })
            .margin({ top: 2 })
        }
      }
      .alignItems(HorizontalAlign.End)
    }
    .width('100%')
    .padding(12)
    .alignItems(VerticalAlign.Center)

    if (index < this.recentRecords.slice(0, 3).length - 1) {
      Divider()
        .color('#F0F0F0')
        .margin({ left: 12, right: 12 })
    }
  }

  /**
   * 构建请酒提醒区域
   */
  @Builder
  buildDrinkReminders() {
    Column() {
      Row() {
        Text('🍺')
          .fontSize(18)
          .margin({ right: 8 })
        
        Text('请酒提醒')
          .fontSize(16)
          .fontWeight(FontWeight.Bold)
          .fontColor('#262626')
        
        Blank()
        
        Text('管理')
          .fontSize(13)
          .fontColor('#1890FF')
          .onClick(() => {
            this.navigateToDrinkReminderManagement();
          })
      }
      .width('100%')
      .margin({ bottom: 12 })

      if (this.drinkReminders.length === 0) {
        Column() {
          Text('🍷')
            .fontSize(32)
            .opacity(0.3)
            .margin({ bottom: 8 })
          
          Text('暂无请酒提醒')
            .fontSize(14)
            .fontColor('#8C8C8C')
            .margin({ bottom: 4 })
          
          Text('点击"管理"创建请酒提醒')
            .fontSize(12)
            .fontColor('#BFBFBF')
            .textAlign(TextAlign.Center)
        }
        .width('100%')
        .height(100)
        .justifyContent(FlexAlign.Center)
        .backgroundColor('#FAFAFA')
        .borderRadius(8)
        .border({
          width: 1,
          color: '#F0F0F0',
          style: BorderStyle.Dashed
        })
        .onClick(() => {
          this.navigateToDrinkReminderManagement();
        })
      } else {
        Column() {
          ForEach(this.drinkReminders, (reminder: DrinkReminder, index: number) => {
            this.buildReminderItem(reminder, index)
          })
        }
        .width('100%')
        .backgroundColor('#FFFFFF')
        .borderRadius(8)
        .shadow({
          radius: 4,
          color: 'rgba(0, 0, 0, 0.06)',
          offsetX: 0,
          offsetY: 1
        })
      }
    }
    .width('100%')
    .margin({ top: 16 })
  }

  /**
   * 构建单个请酒提醒项
   */
  @Builder
  buildReminderItem(reminder: DrinkReminder, index: number) {
    Column() {
      Row() {
        // 左侧图标
        Column() {
          Text('🍺')
            .fontSize(20)
            .width(36)
            .height(36)
            .textAlign(TextAlign.Center)
            .lineHeight(36)
            .backgroundColor('#FFF7E6')
            .borderRadius(18)
        }
        .alignItems(HorizontalAlign.Center)

        // 中间信息
        Column() {
          Text(reminder.title)
            .fontSize(15)
            .fontWeight(FontWeight.Medium)
            .fontColor('#262626')
            .alignSelf(ItemAlign.Start)
            .margin({ bottom: 4 })

          if (reminder.remark) {
            Text(reminder.remark)
              .fontSize(12)
              .fontColor('#8C8C8C')
              .maxLines(1)
              .textOverflow({ overflow: TextOverflow.Ellipsis })
              .alignSelf(ItemAlign.Start)
              .margin({ bottom: 4 })
          }

          Text(this.formatReminderTime(reminder.reminderTime))
            .fontSize(12)
            .fontColor(this.isOverdue(reminder.reminderTime) ? '#FF4D4F' : '#52C41A')
            .alignSelf(ItemAlign.Start)
        }
        .layoutWeight(1)
        .alignItems(HorizontalAlign.Start)
        .margin({ left: 12 })

        // 右侧操作按钮
        Row() {
          // 完成按钮
          Column() {
            Text('✓')
              .fontSize(16)
              .fontColor('#52C41A')
          }
          .width(32)
          .height(32)
          .backgroundColor('#F6FFED')
          .borderRadius(16)
          .justifyContent(FlexAlign.Center)
          .margin({ right: 8 })
          .onClick(() => {
            this.completeReminder(reminder.id);
          })

          // 删除按钮
          Column() {
            Text('✕')
              .fontSize(16)
              .fontColor('#FF4D4F')
          }
          .width(32)
          .height(32)
          .backgroundColor('#FFF2F0')
          .borderRadius(16)
          .justifyContent(FlexAlign.Center)
          .onClick(() => {
            this.deleteReminder(reminder.id);
          })
        }
      }
      .width('100%')
      .padding(12)
      .alignItems(VerticalAlign.Center)

      if (index < this.drinkReminders.length - 1) {
        Divider()
          .color('#F0F0F0')
          .margin({ left: 12, right: 12 })
      }
    }
    .width('100%')
    .onClick(() => {
      this.navigateToDrinkReminderManagement();
    })
  }

  /**
   * 格式化提醒时间
   */
  private formatReminderTime(timestamp: number): string {
    const date = new Date(timestamp);
    const now = new Date();
    const diffMs = timestamp - now.getTime();
    const diffDays = Math.floor(diffMs / (1000 * 60 * 60 * 24));
    
    if (diffMs < 0) {
      return `已过期 ${date.toLocaleString('zh-CN')}`;
    } else if (diffDays === 0) {
      return `今天 ${date.toLocaleTimeString('zh-CN', { hour: '2-digit', minute: '2-digit' })}`;
    } else if (diffDays === 1) {
      return `明天 ${date.toLocaleTimeString('zh-CN', { hour: '2-digit', minute: '2-digit' })}`;
    } else if (diffDays <= 7) {
      return `${diffDays}天后 ${date.toLocaleString('zh-CN')}`;
    } else {
      return date.toLocaleString('zh-CN');
    }
  }

  /**
   * 判断是否过期
   */
  private isOverdue(timestamp: number): boolean {
    return timestamp < Date.now();
  }

  /**
   * 跳转到请酒提醒管理页面
   */
  private navigateToDrinkReminderManagement() {
    router.pushUrl({
      url: 'pages/DrinkReminderManagementPage'
    });
  }

  /**
   * 快速记录回礼
   */
  private quickRecordReciprocate(item: RecipocationItem) {
    try {
      // 跳转到添加记录页面，通过URL参数传递预填充信息
      router.pushUrl({
        url: 'pages/AddRecordPage',
        params: {
          quickRecord: true,
          recordType: RecordType.SENT,
          personId: item.personId,
          personName: item.personName,
          suggestedAmount: Math.round(item.suggestedAmount),
          eventType: item.eventType,
          isReciprocate: true,  // 标记这是回礼
          originalRecordId: item.recordId  // 原始记录ID
        }
      });
    } catch (error) {
      console.error('跳转到添加记录页面失败:', JSON.stringify(error));
      promptAction.showToast({
        message: '操作失败',
        duration: 2000
      });
    }
  }

  /**
   * 完成提醒
   */
  private async completeReminder(id: string) {
    try {
      await this.drinkReminderService.completeReminder(id);
      promptAction.showToast({
        message: '已标记为完成',
        duration: 2000
      });
      // 立即刷新提醒列表
      this.drinkReminders = await this.drinkReminderService.getAllReminders(DrinkReminderStatus.PENDING, 5);
      // 触发UI更新
      this.updateUI();
    } catch (error) {
      console.error('完成提醒失败:', JSON.stringify(error));
      promptAction.showToast({
        message: '操作失败',
        duration: 2000
      });
    }
  }

  /**
   * 删除提醒
   */
  private async deleteReminder(id: string) {
    try {
      await this.drinkReminderService.deleteReminder(id);
      promptAction.showToast({
        message: '已删除',
        duration: 2000
      });
      // 立即刷新提醒列表
      this.drinkReminders = await this.drinkReminderService.getAllReminders(DrinkReminderStatus.PENDING, 5);
      // 触发UI更新
      this.updateUI();
    } catch (error) {
      console.error('删除提醒失败:', JSON.stringify(error));
      promptAction.showToast({
        message: '删除失败',
        duration: 2000
      });
    }
  }

  /**
   * 构建智能数据洞察面板
   */
  @Builder
  buildInsightPanel() {
    Column() {
      // 标题区域
      Row() {
        Row() {
          // 图标
          Column() {
            Text('💡')
              .fontSize(18)
          }
          .width(32)
          .height(32)
          .backgroundColor('#FFF7E6')
          .borderRadius(16)
          .justifyContent(FlexAlign.Center)
          .margin({ right: 12 })
          
          // 标题
          Column() {
            Text('智能洞察')
              .fontSize(16)
              .fontWeight(FontWeight.Bold)
              .fontColor('#262626')
              .margin({ bottom: 2 })
            
            Text('数据分析与建议')
              .fontSize(11)
              .fontColor('#8C8C8C')
          }
          .alignItems(HorizontalAlign.Start)
        }
        .alignItems(VerticalAlign.Center)
        
        Blank()
        
        // 收起按钮
        Column() {
          Text('×')
            .fontSize(20)
            .fontColor('#8C8C8C')
        }
        .width(32)
        .height(32)
        .backgroundColor('#F5F5F5')
        .borderRadius(16)
        .justifyContent(FlexAlign.Center)
        .onClick(() => {
          this.showInsightPanel = false;
        })
      }
      .width('100%')
      .margin({ bottom: 16 })

      // 内容区域
      Column() {
        // 1. 本月趋势预测
        if (this.dataInsight?.monthlyTrend) {
          this.buildMonthlyTrendCard(this.dataInsight.monthlyTrend)
        }
        
        // 2. 健康度评分
        this.buildHealthScoreCard(this.dataInsight!.healthScore)
        
        // 3. 待回礼提醒
        if (this.dataInsight?.pendingReciprocations && this.dataInsight.pendingReciprocations.length > 0) {
          this.buildPendingReciprocationsCard(this.dataInsight.pendingReciprocations)
        }
        
        // 4. 关系维护建议
        if (this.dataInsight?.relationshipSuggestions && this.dataInsight.relationshipSuggestions.length > 0) {
          this.buildRelationshipSuggestionsCard(this.dataInsight.relationshipSuggestions)
        }
      }
      .width('100%')
    }
    .width('100%')
    .backgroundColor('#FFFFFF')
    .borderRadius(16)
    .padding(20)
    .margin({ bottom: 16 })
    .shadow({
      radius: 12,
      color: 'rgba(0, 0, 0, 0.08)',
      offsetX: 0,
      offsetY: 4
    })
  }

  /**
   * 构建月度趋势卡片
   */
  @Builder
  buildMonthlyTrendCard(trend: MonthlyTrendInsight) {
    Column() {
      Text('📈 本月趋势预测')
        .fontSize(14)
        .fontWeight(FontWeight.Medium)
        .fontColor('#262626')
        .alignSelf(ItemAlign.Start)
        .margin({ bottom: 12 })

      // 趋势描述
      Text(trend.trendDescription)
        .fontSize(12)
        .fontColor('#595959')
        .alignSelf(ItemAlign.Start)
        .margin({ bottom: 12 })

      // 数据对比
      Row() {
        // 收入
        Column() {
          Text('预计收入')
            .fontSize(11)
            .fontColor('#8C8C8C')
            .margin({ bottom: 4 })
          
          Text(`¥${Math.round(trend.predictedReceived)}`)
            .fontSize(16)
            .fontWeight(FontWeight.Bold)
            .fontColor('#FF4D4F')
            .margin({ bottom: 2 })
          
          if (trend.receivedChange !== 0) {
            Text(`${trend.receivedChange > 0 ? '+' : ''}${trend.receivedChange}%`)
              .fontSize(10)
              .fontColor(trend.receivedChange > 0 ? '#52C41A' : '#FF4D4F')
          }
        }
        .layoutWeight(1)
        .alignItems(HorizontalAlign.Start)
        .padding(12)
        .backgroundColor('#FFF2F0')
        .borderRadius(8)

        // 支出
        Column() {
          Text('预计支出')
            .fontSize(11)
            .fontColor('#8C8C8C')
            .margin({ bottom: 4 })
          
          Text(`¥${Math.round(trend.predictedSent)}`)
            .fontSize(16)
            .fontWeight(FontWeight.Bold)
            .fontColor('#52C41A')
            .margin({ bottom: 2 })
          
          if (trend.sentChange !== 0) {
            Text(`${trend.sentChange > 0 ? '+' : ''}${trend.sentChange}%`)
              .fontSize(10)
              .fontColor(trend.sentChange > 0 ? '#FF4D4F' : '#52C41A')
          }
        }
        .layoutWeight(1)
        .alignItems(HorizontalAlign.Start)
        .padding(12)
        .backgroundColor('#F6FFED')
        .borderRadius(8)
        .margin({ left: 8 })
      }
      .width('100%')
    }
    .width('100%')
    .padding(12)
    .backgroundColor('#FAFAFA')
    .borderRadius(12)
    .margin({ bottom: 12 })
  }

  /**
   * 构建健康度评分卡片
   */
  @Builder
  buildHealthScoreCard(score: number) {
    Column() {
      Row() {
        Text('💪 往来健康度')
          .fontSize(14)
          .fontWeight(FontWeight.Medium)
          .fontColor('#262626')
        
        Blank()
        
        // 评级
        Text(this.insightService.getHealthScoreLevel(score))
          .fontSize(12)
          .fontColor(this.insightService.getHealthScoreColor(score))
          .fontWeight(FontWeight.Medium)
      }
      .width('100%')
      .margin({ bottom: 12 })

      // 进度条和分数
      Row() {
        // 进度条容器
        Stack() {
          // 背景
          Row()
            .width('100%')
            .height(8)
            .backgroundColor('#F0F0F0')
            .borderRadius(4)
          
          // 进度
          Row()
            .width(`${score}%`)
            .height(8)
            .backgroundColor(this.insightService.getHealthScoreColor(score))
            .borderRadius(4)
        }
        .layoutWeight(1)
        .height(8)
        
        // 分数 - 固定宽度防止溢出
        Text(`${score}`)
          .fontSize(16)
          .fontWeight(FontWeight.Bold)
          .fontColor(this.insightService.getHealthScoreColor(score))
          .width(40)
          .textAlign(TextAlign.End)
          .margin({ left: 12 })
      }
      .width('100%')
      .alignItems(VerticalAlign.Center)
    }
    .width('100%')
    .padding(12)
    .backgroundColor('#FAFAFA')
    .borderRadius(12)
    .margin({ bottom: 12 })
  }

  /**
   * 构建待回礼提醒卡片
   */
  @Builder
  buildPendingReciprocationsCard(items: RecipocationItem[]) {
    Column() {
      Row() {
        Text('🎁 待回礼提醒')
          .fontSize(14)
          .fontWeight(FontWeight.Medium)
          .fontColor('#262626')
        
        Blank()
        
        Text(`${items.length}条`)
          .fontSize(12)
          .fontColor('#FF4D4F')
          .fontWeight(FontWeight.Medium)
      }
      .width('100%')
      .margin({ bottom: 12 })

      // 显示前3条
      Column() {
        ForEach(items.slice(0, 3), (item: RecipocationItem, index: number) => {
          Row() {
            // 紧急程度指示器
            Column() {
              Circle()
                .width(8)
                .height(8)
                .fill(item.urgency >= 4 ? '#FF4D4F' : item.urgency >= 3 ? '#FF9800' : '#FFC107')
            }
            .width(20)
            .justifyContent(FlexAlign.Center)

            // 人物信息
            Column() {
              Text(item.personName)
                .fontSize(13)
                .fontWeight(FontWeight.Medium)
                .fontColor('#262626')
                .alignSelf(ItemAlign.Start)
              
              Text(`收到 ¥${Math.round(item.receivedAmount)} · ${item.daysSince}天前`)
                .fontSize(11)
                .fontColor('#8C8C8C')
                .alignSelf(ItemAlign.Start)
                .margin({ top: 2 })
            }
            .layoutWeight(1)
            .alignItems(HorizontalAlign.Start)
            .margin({ left: 8 })

            // 建议金额和操作按钮
            Column() {
              Text(`¥${Math.round(item.suggestedAmount)}`)
                .fontSize(13)
                .fontWeight(FontWeight.Bold)
                .fontColor(this.primaryColor)
              
              Text('建议')
                .fontSize(10)
                .fontColor('#8C8C8C')
                .margin({ top: 2 })
              
              // 快捷记录按钮
              Button('记录')
                .fontSize(10)
                .fontColor('#FFFFFF')
                .backgroundColor(this.primaryColor)
                .borderRadius(12)
                .height(24)
                .padding({ left: 10, right: 10 })
                .margin({ top: 6 })
                .onClick(() => {
                  this.quickRecordReciprocate(item);
                })
            }
            .alignItems(HorizontalAlign.End)
          }
          .width('100%')
          .padding(10)
          .backgroundColor(index % 2 === 0 ? '#FFFFFF' : '#FAFAFA')
          .borderRadius(8)
          .margin({ bottom: index < 2 ? 4 : 0 })
        })
      }
      .width('100%')
    }
    .width('100%')
    .padding(12)
    .backgroundColor('#FFF2F0')
    .borderRadius(12)
    .margin({ bottom: 12 })
  }

  /**
   * 构建关系维护建议卡片
   */
  @Builder
  buildRelationshipSuggestionsCard(suggestions: RelationshipSuggestion[]) {
    Column() {
      Row() {
        Text('👥 关系维护建议')
          .fontSize(14)
          .fontWeight(FontWeight.Medium)
          .fontColor('#262626')
        
        Blank()
        
        Text(`${suggestions.length}条`)
          .fontSize(12)
          .fontColor('#1890FF')
          .fontWeight(FontWeight.Medium)
      }
      .width('100%')
      .margin({ bottom: 12 })

      // 显示前3条
      Column() {
        ForEach(suggestions.slice(0, 3), (suggestion: RelationshipSuggestion, index: number) => {
          Row() {
            // 优先级指示器
            Column() {
              Text(suggestion.priority.toString())
                .fontSize(10)
                .fontColor('#FFFFFF')
            }
            .width(20)
            .height(20)
            .backgroundColor(suggestion.priority >= 4 ? '#FF4D4F' : suggestion.priority >= 3 ? '#FF9800' : '#1890FF')
            .borderRadius(10)
            .justifyContent(FlexAlign.Center)

            // 建议信息
            Column() {
              Text(suggestion.personName)
                .fontSize(13)
                .fontWeight(FontWeight.Medium)
                .fontColor('#262626')
                .alignSelf(ItemAlign.Start)
              
              Text(suggestion.suggestionText)
                .fontSize(11)
                .fontColor('#595959')
                .alignSelf(ItemAlign.Start)
                .margin({ top: 2 })
                .maxLines(2)
                .textOverflow({ overflow: TextOverflow.Ellipsis })
            }
            .layoutWeight(1)
            .alignItems(HorizontalAlign.Start)
            .margin({ left: 8 })
          }
          .width('100%')
          .padding(10)
          .backgroundColor(index % 2 === 0 ? '#FFFFFF' : '#FAFAFA')
          .borderRadius(8)
          .margin({ bottom: index < 2 ? 4 : 0 })
        })
      }
      .width('100%')
    }
    .width('100%')
    .padding(12)
    .backgroundColor('#E6F7FF')
    .borderRadius(12)
  }
}