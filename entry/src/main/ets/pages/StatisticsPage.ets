/**
 * 统计分析页面
 * 提供数据可视化和深度分析
 */

import { DataService } from '../service/DataService';
import { AppInitService } from '../service/AppInitService';
import { StatisticsData, PersonDetail, HumanRecord, TimeRange, MonthlyTrend, AmountRange, StatItem, AmountRangeItem, TypeMapping, RangeItem, StatDataItem, RecentActivity, ActivityStats, RecordType } from '../model/DataModels';
import { ThemeConstants } from '../common/ThemeConstants';
import { router } from '@kit.ArkUI';
import { window } from '@kit.ArkUI';
import { common } from '@kit.AbilityKit';
// import { Blank } from '@ohos.arkui.advanced';

@Entry
@Component
struct StatisticsPage {
  @State statistics: StatisticsData | null = null;
  @State personDetails: PersonDetail[] = [];
  @State loading: boolean = true;
  @State selectedTab: number = 0;
  @State timeRange: string = 'month'; // month, year, all
  @State showFilter: boolean = false;
  @State selectedEventTypes: string[] = [];
  @State selectedRelationshipTypes: string[] = [];
  @State amountRange: AmountRange = { min: 0, max: 10000 };

  private appInitService: AppInitService = AppInitService.getInstance();

  aboutToAppear() {
    this.loadData();
    this.setStatusBarColor();
  }

  onPageShow() {
    // 页面显示时刷新数据
    this.loadData();
    // 强制刷新主题缓存
    ThemeConstants.refreshTheme();
    // 重新设置状态栏颜色（主题可能已更改）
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
          statusBarColor: ThemeConstants.getPrimaryColor()
        });
      }
    } catch (error) {
      console.error('设置状态栏颜色失败:', JSON.stringify(error));
    }
  }

  /**
   * 加载数据
   */
  private async loadData() {
    try {
      this.loading = true;
      console.info('开始加载统计数据...');
      
      // 确保数据库已初始化
      const context = getContext(this) as common.UIAbilityContext;
      if (!context) {
        console.error('无法获取应用上下文');
        throw new Error('无法获取应用上下文');
      }
      
      await this.appInitService.init(context);
      console.info('数据库初始化完成');
      
      // 获取数据服务
      const dataService = this.appInitService.getDataService();
      if (!dataService) {
        console.error('无法获取数据服务');
        throw new Error('无法获取数据服务');
      }
      
      // 获取统计数据
      const timeRange = this.getTimeRange();
      console.info('时间范围:', timeRange);
      
      this.statistics = await dataService.getStatistics(timeRange);
      console.info('统计数据加载完成:', JSON.stringify(this.statistics));
      console.info('统计数据详情:');
      console.info('- totalReceived:', this.statistics?.totalReceived);
      console.info('- totalSent:', this.statistics?.totalSent);
      console.info('- netAmount:', this.statistics?.netAmount);
      console.info('- recordCount:', this.statistics?.recordCount);
      console.info('- personCount:', this.statistics?.personCount);
      
      // 验证统计数据
      if (!this.statistics) {
        console.warn('统计数据为空，设置默认值');
        this.statistics = {
          totalReceived: 0,
          totalSent: 0,
          netAmount: 0,
          recordCount: 0,
          personCount: 0,
          monthlyTrend: []
        };
      }
      
      // 获取人物详情
      this.personDetails = await this.loadPersonDetails(dataService);
      console.info('人物详情加载完成，数量:', this.personDetails.length);
      
      // 调试信息
      console.info('当前选中标签页:', this.selectedTab);
      console.info('统计数据是否存在:', !!this.statistics);
      console.info('记录总数:', this.statistics?.recordCount || 0);
      console.info('人物数量:', this.personDetails.length);
      
      this.loading = false;
      console.info('统计页面数据加载完成');
      
    } catch (error) {
      console.error('加载统计数据失败:', JSON.stringify(error));
      console.error('错误详情:', error);
      console.error('错误堆栈:', error.stack);
      
      // 设置默认数据确保UI能正常显示
      this.statistics = {
        totalReceived: 0,
        totalSent: 0,
        netAmount: 0,
        recordCount: 0,
        personCount: 0,
        monthlyTrend: []
      };
      this.personDetails = [];
      this.loading = false;
      
      console.info('已设置默认数据，loading状态:', this.loading);
    }
  }

  /**
   * 获取时间范围
   */
  private getTimeRange(): TimeRange | undefined {
    const now = Date.now();
    switch (this.timeRange) {
      case 'month':
        const monthStart = new Date();
        monthStart.setDate(1);
        monthStart.setHours(0, 0, 0, 0);
        return { start: monthStart.getTime(), end: now };
      case 'year':
        const yearStart = new Date();
        yearStart.setMonth(0, 1);
        yearStart.setHours(0, 0, 0, 0);
        return { start: yearStart.getTime(), end: now };
      default:
        return undefined;
    }
  }

  /**
   * 加载个人详情
   */
  private async loadPersonDetails(dataService: DataService): Promise<PersonDetail[]> {
    try {
      const persons = await dataService.getAllPersons();
      const details: PersonDetail[] = [];
      
      for (const person of persons) {
        const detail = await dataService.getPersonDetail(person.id);
        // 只添加有往来记录的人物（recordCount > 0）
        if (detail && detail.recordCount > 0) {
          details.push(detail);
        }
      }
      
      return details.sort((a, b) => Math.abs(b.netAmount) - Math.abs(a.netAmount));
    } catch (error) {
      console.error('加载个人详情失败:', JSON.stringify(error));
      return [];
    }
  }

  /**
   * 切换时间范围
   */
  private switchTimeRange(range: string) {
    this.timeRange = range;
    this.loadData();
  }

  /**
   * 切换标签页
   */
  private switchTab(tab: number) {
    this.selectedTab = tab;
  }

  build() {
    Column() {
      // 顶部导航栏
      Row() {
        Image($r('app.media.ic_back'))
          .width(24)
          .height(24)
          .fillColor('#FFFFFF')
          .onClick(() => {
            router.back();
          })

        Text('统计分析')
          .fontSize(18)
          .fontWeight(FontWeight.Bold)
          .fontColor('#FFFFFF')
          .margin({ left: 16 })

        Blank()

        Image($r('app.media.ic_chart'))
          .width(24)
          .height(24)
          .fillColor('#FFFFFF')
          .margin({ right: 16 })
          .onClick(() => {
            this.exportData();
          })

        Image($r('app.media.ic_more'))
          .width(24)
          .height(24)
          .fillColor('#FFFFFF')
          .onClick(() => {
            this.showFilter = !this.showFilter;
          })
      }
      .width('100%')
      .height(56)
      .padding({ left: 16, right: 16 })
      .backgroundColor(ThemeConstants.getPrimaryColor())
      .shadow({
        radius: 8,
        color: 'rgba(0, 0, 0, 0.1)',
        offsetX: 0,
        offsetY: 2
      })

      // 内容区域
      Column() {
        // 时间范围选择
        this.buildTimeRangeSelector()

        // 筛选面板
        if (this.showFilter) {
          this.buildFilterPanel()
        }

        // 标签页
        this.buildTabBar()

        // 内容区域
        if (this.loading) {
          this.buildLoadingView()
        } else {
          this.buildContent()
        }
      }
      .layoutWeight(1)
      .width('100%')
      .backgroundColor('#F5F5F5')
    }
    .width('100%')
    .height('100%')
  }


  /**
   * 构建时间范围选择器
   */
  @Builder
  buildTimeRangeSelector() {
    Row() {
      Button('本月')
        .fontSize(14)
        .fontColor(this.timeRange === 'month' ? '#FFFFFF' : ThemeConstants.getPrimaryColor())
        .backgroundColor(this.timeRange === 'month' ? ThemeConstants.getPrimaryColor() : '#F0F8FF')
        .borderRadius(20)
        .height(36)
        .padding({ left: 16, right: 16 })
        .onClick(() => {
          this.switchTimeRange('month');
        })

      Button('本年')
        .fontSize(14)
        .fontColor(this.timeRange === 'year' ? '#FFFFFF' : ThemeConstants.getPrimaryColor())
        .backgroundColor(this.timeRange === 'year' ? ThemeConstants.getPrimaryColor() : '#F0F8FF')
        .borderRadius(20)
        .height(36)
        .padding({ left: 16, right: 16 })
        .margin({ left: 8 })
        .onClick(() => {
          this.switchTimeRange('year');
        })

      Button('全部')
        .fontSize(14)
        .fontColor(this.timeRange === 'all' ? '#FFFFFF' : ThemeConstants.getPrimaryColor())
        .backgroundColor(this.timeRange === 'all' ? ThemeConstants.getPrimaryColor() : '#F0F8FF')
        .borderRadius(20)
        .height(36)
        .padding({ left: 16, right: 16 })
        .margin({ left: 8 })
        .onClick(() => {
          this.switchTimeRange('all');
        })
    }
    .width('100%')
    .padding(16)
    .backgroundColor('#FFFFFF')
    .justifyContent(FlexAlign.Start)
  }

  /**
   * 构建筛选面板
   */
  @Builder
  buildFilterPanel() {
    Column() {
      Text('高级筛选')
        .fontSize(16)
        .fontWeight(FontWeight.Bold)
        .fontColor('#333333')
        .alignSelf(ItemAlign.Start)
        .margin({ bottom: 16 })

      // 事件类型筛选
      this.buildEventTypeFilter()

      // 关系类型筛选
      this.buildRelationshipTypeFilter()

      // 金额范围筛选
      this.buildAmountRangeFilter()

      // 筛选按钮
      Row() {
        Button('重置')
          .fontSize(14)
          .fontColor(ThemeConstants.getPrimaryColor())
          .backgroundColor('#F0F8FF')
          .borderRadius(20)
          .height(36)
          .padding({ left: 16, right: 16 })
          .onClick(() => {
            this.resetFilter();
          })

        Button('应用筛选')
          .fontSize(14)
          .fontColor('#FFFFFF')
          .backgroundColor(ThemeConstants.getPrimaryColor())
          .borderRadius(20)
          .height(36)
          .padding({ left: 16, right: 16 })
          .margin({ left: 12 })
          .onClick(() => {
            this.applyFilter();
          })
      }
      .width('100%')
      .justifyContent(FlexAlign.End)
      .margin({ top: 16 })
    }
    .width('100%')
    .backgroundColor('#FFFFFF')
    .borderRadius(12)
    .padding(20)
    .margin({ left: 16, right: 16, bottom: 16 })
  }

  /**
   * 构建事件类型筛选
   */
  @Builder
  buildEventTypeFilter() {
    Column() {
      Text('事件类型')
        .fontSize(14)
        .fontColor('#333333')
        .alignSelf(ItemAlign.Start)
        .margin({ bottom: 8 })

      Flex({ wrap: FlexWrap.Wrap }) {
        ForEach(['wedding', 'funeral', 'birthday', 'full_moon', 'graduation', 'moving', 'holiday', 'visit_sick', 'other'], (type: string) => {
          Button(this.getEventTypeName(type))
            .fontSize(12)
            .fontColor(this.selectedEventTypes.includes(type) ? '#FFFFFF' : ThemeConstants.getPrimaryColor())
            .backgroundColor(this.selectedEventTypes.includes(type) ? ThemeConstants.getPrimaryColor() : '#F0F8FF')
            .borderRadius(16)
            .height(32)
            .padding({ left: 12, right: 12 })
            .margin({ right: 8, bottom: 8 })
            .onClick(() => {
              this.toggleEventType(type);
            })
        })
      }
      .width('100%')
    }
    .width('100%')
    .margin({ bottom: 16 })
  }

  /**
   * 构建关系类型筛选
   */
  @Builder
  buildRelationshipTypeFilter() {
    Column() {
      Text('关系类型')
        .fontSize(14)
        .fontColor('#333333')
        .alignSelf(ItemAlign.Start)
        .margin({ bottom: 8 })

      Flex({ wrap: FlexWrap.Wrap }) {
        ForEach(['relative', 'friend', 'classmate', 'colleague', 'leader', 'neighbor', 'other'], (type: string) => {
          Button(this.getRelationshipTypeName(type))
            .fontSize(12)
            .fontColor(this.selectedRelationshipTypes.includes(type) ? '#FFFFFF' : ThemeConstants.getPrimaryColor())
            .backgroundColor(this.selectedRelationshipTypes.includes(type) ? ThemeConstants.getPrimaryColor() : '#F0F8FF')
            .borderRadius(16)
            .height(32)
            .padding({ left: 12, right: 12 })
            .margin({ right: 8, bottom: 8 })
            .onClick(() => {
              this.toggleRelationshipType(type);
            })
        })
      }
      .width('100%')
    }
    .width('100%')
    .margin({ bottom: 16 })
  }

  /**
   * 构建金额范围筛选
   */
  @Builder
  buildAmountRangeFilter() {
    Column() {
      Text('金额范围')
        .fontSize(14)
        .fontColor('#333333')
        .alignSelf(ItemAlign.Start)
        .margin({ bottom: 8 })

      Row() {
        Text('¥')
          .fontSize(14)
          .fontColor('#666666')
          .margin({ right: 8 })

        TextInput({ placeholder: '最小金额' })
          .fontSize(14)
          .backgroundColor('#F8F8F8')
          .borderRadius(8)
          .fontColor('#000000') // 改为黑色文字
          .placeholderColor('#999999') // 占位文字灰色
          .height(36)
          .layoutWeight(1)
          .onChange((value: string) => {
            this.amountRange.min = parseFloat(value) || 0;
          })

        Text(' - ')
          .fontSize(14)
          .fontColor('#666666')
          .margin({ left: 8, right: 8 })

        TextInput({ placeholder: '最大金额' })
          .fontSize(14)
          .backgroundColor('#F8F8F8')
          .borderRadius(8)
          .height(36)
          .layoutWeight(1)
          .fontColor('#000000') // 改为黑色文字
          .placeholderColor('#999999') // 占位文字灰色
          .onChange((value: string) => {
            this.amountRange.max = parseFloat(value) || 10000;
          })

        Text('¥')
          .fontSize(14)
          .fontColor('#666666')
          .margin({ left: 8 })
      }
      .width('100%')
      .alignItems(VerticalAlign.Center)
    }
    .width('100%')
  }

  /**
   * 切换事件类型
   */
  private toggleEventType(type: string) {
    const index = this.selectedEventTypes.indexOf(type);
    if (index > -1) {
      this.selectedEventTypes.splice(index, 1);
    } else {
      this.selectedEventTypes.push(type);
    }
  }

  /**
   * 切换关系类型
   */
  private toggleRelationshipType(type: string) {
    const index = this.selectedRelationshipTypes.indexOf(type);
    if (index > -1) {
      this.selectedRelationshipTypes.splice(index, 1);
    } else {
      this.selectedRelationshipTypes.push(type);
    }
  }

  /**
   * 重置筛选
   */
  private resetFilter() {
    this.selectedEventTypes = [];
    this.selectedRelationshipTypes = [];
    this.amountRange = { min: 0, max: 10000 };
    this.loadData();
  }

  /**
   * 应用筛选
   */
  private applyFilter() {
    this.showFilter = false;
    this.loadData();
  }

  /**
   * 导出数据
   */
  private async exportData() {
    try {
      console.info('开始导出统计数据...');
      
      // 生成统计报告
      const report = this.generateStatisticsReport();
      
      // 这里可以添加实际的导出逻辑，比如保存到文件或分享
      console.info('统计报告生成完成:', report);
      
      // 显示导出成功提示
      // 在实际应用中，这里应该调用系统的分享或保存功能
      console.info('数据导出功能开发中...');
      
    } catch (error) {
      console.error('导出数据失败:', JSON.stringify(error));
    }
  }

  /**
   * 生成统计报告
   */
  private generateStatisticsReport(): string {
    if (!this.statistics) {
      return '暂无统计数据';
    }

    const report = `
人情往来统计分析报告
====================

时间范围: ${this.getTimeRangeText()}
生成时间: ${new Date().toLocaleString()}

基本统计
--------
总收入: ¥${Math.round(this.statistics.totalReceived)}
总支出: ¥${Math.round(this.statistics.totalSent)}
净差额: ¥${Math.round(this.statistics.netAmount)}
记录总数: ${this.statistics.recordCount}笔
人物总数: ${this.statistics.personCount}人

月度趋势
--------
${this.statistics.monthlyTrend.map(trend => 
  `${trend.month}: 收入¥${Math.round(trend.received)} 支出¥${Math.round(trend.sent)} 净额¥${Math.round(trend.net)}`
).join('\n')}

人物往来详情
----------
${this.personDetails.slice(0, 10).map((detail, index) => 
  `${index + 1}. ${detail.person.name} (${this.getRelationshipTypeName(detail.person.relationshipType)}): 净额¥${Math.round(Math.abs(detail.netAmount))} (${detail.recordCount}次往来)`
).join('\n')}

事件类型统计
----------
${this.calculateEventTypeStats().map(stat => 
  `${stat.type}: ¥${Math.round(stat.amount)} (${stat.count}笔) - ${stat.percentage.toFixed(1)}%`
).join('\n')}

关系类型统计
----------
${this.calculateRelationshipStats().map(stat => 
  `${stat.type}: ¥${Math.round(stat.amount)} (${stat.count}人) - ${stat.percentage.toFixed(1)}%`
).join('\n')}
`;

    return report;
  }

  /**
   * 获取时间范围文本
   */
  private getTimeRangeText(): string {
    switch (this.timeRange) {
      case 'month':
        return '本月';
      case 'year':
        return '本年';
      case 'all':
        return '全部时间';
      default:
        return '未知';
    }
  }

  /**
   * 获取事件类型统计数据用于显示
   */
  private getEventTypeStatsForDisplay(): StatItem[] {
    return this.calculateEventTypeStats().slice(0, 5);
  }

  /**
   * 获取关系类型统计数据用于显示
   */
  private getRelationshipStatsForDisplay(): StatItem[] {
    return this.calculateRelationshipStats().slice(0, 5);
  }

  /**
   * 获取金额范围数据用于显示
   */
  private getAmountRangesForDisplay(): AmountRangeItem[] {
    return this.calculateAmountDistribution();
  }

  /**
   * 获取最近活动数据
   */
  private getRecentActivities(): RecentActivity[] {
    const allRecords: RecentActivity[] = [];
    
    this.personDetails.forEach(detail => {
      detail.records.forEach(record => {
        const activity: RecentActivity = {
          personName: detail.person.name,
          eventTypeName: this.getEventTypeName(record.eventType),
          amount: record.amount,
          isReceived: record.type === RecordType.RECEIVED,
          timeText: this.formatTime(record.eventTime),
          eventTime: record.eventTime
        };
        allRecords.push(activity);
      });
    });
    
    // 按时间排序，取最近5条
    return allRecords
      .sort((a, b) => b.eventTime - a.eventTime)
      .slice(0, 5);
  }

  /**
   * 获取平均收入
   */
  private getAverageReceived(): number {
    if (!this.statistics || this.statistics.recordCount === 0) return 0;
    const receivedRecords = this.getAllRecords().filter(r => r.type === RecordType.RECEIVED);
    return receivedRecords.length > 0 ? Math.round(this.statistics.totalReceived / receivedRecords.length) : 0;
  }

  /**
   * 获取平均支出
   */
  private getAverageSent(): number {
    if (!this.statistics || this.statistics.recordCount === 0) return 0;
    const sentRecords = this.getAllRecords().filter(r => r.type === RecordType.SENT);
    return sentRecords.length > 0 ? Math.round(this.statistics.totalSent / sentRecords.length) : 0;
  }

  /**
   * 获取最高单笔金额
   */
  private getMaxAmount(): number {
    const allRecords = this.getAllRecords();
    if (allRecords.length === 0) return 0;
    return Math.round(Math.max(...allRecords.map(r => r.amount)));
  }

  /**
   * 获取最低单笔金额
   */
  private getMinAmount(): number {
    const allRecords = this.getAllRecords();
    if (allRecords.length === 0) return 0;
    return Math.round(Math.min(...allRecords.map(r => r.amount)));
  }

  /**
   * 安全获取平均收入（基于统计数据估算）
   */
  private getAverageReceivedSafe(): number {
    if (!this.statistics || this.statistics.totalReceived === 0) return 0;
    // 简单估算：假设收入和支出记录各占一半
    const estimatedReceivedCount = Math.max(1, Math.round(this.statistics.recordCount / 2));
    return Math.round(this.statistics.totalReceived / estimatedReceivedCount);
  }

  /**
   * 安全获取平均支出（基于统计数据估算）
   */
  private getAverageSentSafe(): number {
    if (!this.statistics || this.statistics.totalSent === 0) return 0;
    // 简单估算：假设收入和支出记录各占一半
    const estimatedSentCount = Math.max(1, Math.round(this.statistics.recordCount / 2));
    return Math.round(this.statistics.totalSent / estimatedSentCount);
  }

  /**
   * 安全获取最高单笔金额（基于统计数据估算）
   */
  private getMaxAmountSafe(): number {
    if (!this.statistics || this.statistics.recordCount === 0) return 0;
    // 估算最高金额为总金额的较大值
    const maxPossible = Math.max(this.statistics.totalReceived, this.statistics.totalSent);
    return Math.round(maxPossible * 0.6); // 假设最高单笔约为总额的60%
  }

  /**
   * 安全获取最低单笔金额（基于统计数据估算）
   */
  private getMinAmountSafe(): number {
    if (!this.statistics || this.statistics.recordCount === 0) return 0;
    // 估算最低金额
    const totalAmount = this.statistics.totalReceived + this.statistics.totalSent;
    const avgAmount = totalAmount / this.statistics.recordCount;
    return Math.round(avgAmount * 0.2); // 假设最低单笔约为平均值的20%
  }

  /**
   * 获取所有记录
   */
  private getAllRecords(): HumanRecord[] {
    const allRecords: HumanRecord[] = [];
    this.personDetails.forEach(detail => {
      allRecords.push(...detail.records);
    });
    return allRecords;
  }

  /**
   * 获取活跃度统计
   */
  private getActivityStats(): ActivityStats {
    if (this.personDetails.length === 0) {
      return {
        mostActivePerson: '暂无',
        maxRecordCount: 0,
        averageFrequency: '0.0',
        mostActiveMonth: '暂无'
      };
    }

    // 找到最活跃的人物
    let mostActivePerson = this.personDetails[0];
    for (const detail of this.personDetails) {
      if (detail.recordCount > mostActivePerson.recordCount) {
        mostActivePerson = detail;
      }
    }

    // 计算平均往来频率
    const totalRecords = this.personDetails.reduce((sum, detail) => sum + detail.recordCount, 0);
    const averageFrequency = (totalRecords / this.personDetails.length).toFixed(1);

    // 找到最活跃的月份
    const monthStats = new Map<string, number>();
    this.personDetails.forEach(detail => {
      detail.records.forEach(record => {
        const month = new Date(record.eventTime).toISOString().substring(0, 7);
        monthStats.set(month, (monthStats.get(month) || 0) + 1);
      });
    });

    let mostActiveMonth = '暂无';
    let maxCount = 0;
    monthStats.forEach((count, month) => {
      if (count > maxCount) {
        maxCount = count;
        mostActiveMonth = month;
      }
    });

    return {
      mostActivePerson: mostActivePerson.person.name,
      maxRecordCount: mostActivePerson.recordCount,
      averageFrequency: averageFrequency,
      mostActiveMonth: mostActiveMonth === '暂无' ? '暂无' : this.formatMonth(mostActiveMonth)
    };
  }

  /**
   * 格式化时间
   */
  private formatTime(timestamp: number): string {
    const date = new Date(timestamp);
    const now = new Date();
    const diffDays = Math.floor((now.getTime() - timestamp) / (1000 * 60 * 60 * 24));
    
    if (diffDays === 0) {
      return '今天';
    } else if (diffDays === 1) {
      return '昨天';
    } else if (diffDays < 7) {
      return `${diffDays}天前`;
    } else if (diffDays < 30) {
      return `${Math.floor(diffDays / 7)}周前`;
    } else {
      return `${date.getMonth() + 1}月${date.getDate()}日`;
    }
  }

  /**
   * 格式化月份
   */
  private formatMonth(monthStr: string): string {
    const date = new Date(monthStr + '-01');
    return `${date.getFullYear()}年${date.getMonth() + 1}月`;
  }

  /**
   * 获取最近活动数据用于显示
   */
  private getRecentActivitiesForDisplay(): RecentActivity[] {
    return this.getRecentActivities();
  }

  /**
   * 获取最活跃人物姓名
   */
  private getMostActivePersonName(): string {
    if (this.personDetails.length === 0) return '暂无';
    
    let mostActivePerson = this.personDetails[0];
    for (const detail of this.personDetails) {
      if (detail.recordCount > mostActivePerson.recordCount) {
        mostActivePerson = detail;
      }
    }
    return mostActivePerson.person.name;
  }

  /**
   * 获取最大记录数
   */
  private getMaxRecordCount(): number {
    if (this.personDetails.length === 0) return 0;
    
    let maxCount = 0;
    for (const detail of this.personDetails) {
      if (detail.recordCount > maxCount) {
        maxCount = detail.recordCount;
      }
    }
    return maxCount;
  }

  /**
   * 获取平均频率
   */
  private getAverageFrequency(): string {
    if (this.personDetails.length === 0) return '0.0';
    
    const totalRecords = this.personDetails.reduce((sum, detail) => sum + detail.recordCount, 0);
    return (totalRecords / this.personDetails.length).toFixed(1);
  }

  /**
   * 获取最活跃月份
   */
  private getMostActiveMonth(): string {
    if (this.personDetails.length === 0) return '暂无';
    
    const monthStats = new Map<string, number>();
    this.personDetails.forEach(detail => {
      detail.records.forEach(record => {
        const month = new Date(record.eventTime).toISOString().substring(0, 7);
        monthStats.set(month, (monthStats.get(month) || 0) + 1);
      });
    });

    let mostActiveMonth = '暂无';
    let maxCount = 0;
    monthStats.forEach((count, month) => {
      if (count > maxCount) {
        maxCount = count;
        mostActiveMonth = month;
      }
    });

    return mostActiveMonth === '暂无' ? '暂无' : this.formatMonth(mostActiveMonth);
  }

  /**
   * 构建标签栏
   */
  @Builder
  buildTabBar() {
    Row() {
      Button('概览')
        .fontSize(16)
        .fontColor(this.selectedTab === 0 ? '#CA3A32' : '#666666')
        .backgroundColor(this.selectedTab === 0 ? '#F0F8FF' : 'transparent')
        .borderRadius(8)
        .height(40)
        .padding({ left: 16, right: 16 })
        .onClick(() => {
          this.switchTab(0);
        })

      Button('趋势')
        .fontSize(16)
        .fontColor(this.selectedTab === 1 ? '#CA3A32' : '#666666')
        .backgroundColor(this.selectedTab === 1 ? '#F0F8FF' : 'transparent')
        .borderRadius(8)
        .height(40)
        .padding({ left: 16, right: 16 })
        .margin({ left: 8 })
        .onClick(() => {
          this.switchTab(1);
        })

      Button('人物')
        .fontSize(16)
        .fontColor(this.selectedTab === 2 ? '#CA3A32' : '#666666')
        .backgroundColor(this.selectedTab === 2 ? '#F0F8FF' : 'transparent')
        .borderRadius(8)
        .height(40)
        .padding({ left: 16, right: 16 })
        .margin({ left: 8 })
        .onClick(() => {
          this.switchTab(2);
        })

      Button('构成')
        .fontSize(16)
        .fontColor(this.selectedTab === 3 ? '#CA3A32' : '#666666')
        .backgroundColor(this.selectedTab === 3 ? '#F0F8FF' : 'transparent')
        .borderRadius(8)
        .height(40)
        .padding({ left: 16, right: 16 })
        .margin({ left: 8 })
        .onClick(() => {
          this.switchTab(3);
        })
    }
    .width('100%')
    .padding(16)
    .backgroundColor('#FFFFFF')
    .justifyContent(FlexAlign.Start)
  }

  /**
   * 构建加载视图
   */
  @Builder
  buildLoadingView() {
    Column() {
      LoadingProgress()
        .width(50)
        .height(50)
        .color('#CA3A32')
      
      Text('加载中...')
        .fontSize(16)
        .margin({ top: 16 })
        .fontColor('#666666')
    }
    .justifyContent(FlexAlign.Center)
    .width('100%')
    .height('100%')
  }

  /**
   * 构建内容区域
   */
  @Builder
  buildContent() {
    Scroll() {
      Column() {
        if (this.selectedTab === 0) {
          this.buildOverviewTab()
        } else if (this.selectedTab === 1) {
          this.buildTrendTab()
        } else if (this.selectedTab === 2) {
          this.buildPersonTab()
        } else if (this.selectedTab === 3) {
          this.buildCompositionTab()
        }
      }
      .padding(16)
    }
    .layoutWeight(1)
  }

  /**
   * 构建概览标签页
   */
  @Builder
  buildOverviewTab() {
    Column() {
      if (this.loading) {
        // 加载状态
        Column() {
          LoadingProgress()
            .width(50)
            .height(50)
            .color('#CA3A32')
          
          Text('加载统计数据中...')
            .fontSize(16)
            .margin({ top: 16 })
            .fontColor('#666666')
        }
        .justifyContent(FlexAlign.Center)
        .width('100%')
        .height(300)
      } else if (!this.statistics) {
        // 数据加载失败
        Column() {
          Text('数据加载失败')
            .fontSize(16)
            .fontColor('#F44336')
            .margin({ bottom: 16 })
          
          Button('重新加载')
            .fontSize(14)
            .fontColor('#FFFFFF')
            .backgroundColor(ThemeConstants.getPrimaryColor())
            .borderRadius(20)
            .height(36)
            .padding({ left: 16, right: 16 })
            .onClick(() => {
              this.loadData();
            })
        }
        .justifyContent(FlexAlign.Center)
        .width('100%')
        .height(200)
      } else if (this.statistics.recordCount === 0) {
        // 无数据状态
        this.buildEmptyDataView()
      } else {
        // 有数据，显示统计卡片
        Column() {
          // 关键指标卡片 - 总是显示
          this.buildKeyMetricsCard()

          // 收支对比 - 总是显示
          this.buildIncomeExpenseCard()

          // 平均金额统计 - 总是显示
          this.buildAverageAmountCard()

          // 月度趋势（如果有趋势数据）
          if (this.statistics.monthlyTrend && this.statistics.monthlyTrend.length > 0) {
            this.buildMonthlyTrendCard()
          }

          // 高级统计（如果有人物数据）
          if (this.personDetails.length > 0) {
            this.buildEventTypeStatsCard()
            this.buildRelationshipTypeStatsCard()
            this.buildRecentActivityCard()
            this.buildActivityAnalysisCard()
          } else {
            // 提示添加数据
            Column() {
              Text('添加更多记录以查看详细分析')
                .fontSize(14)
                .fontColor('#999999')
                .margin({ bottom: 16 })
              
              Button('去添加记录')
                .fontSize(14)
                .fontColor('#FFFFFF')
                .backgroundColor(ThemeConstants.getPrimaryColor())
                .borderRadius(20)
                .height(36)
                .padding({ left: 16, right: 16 })
                .onClick(() => {
                  router.pushUrl({ url: 'pages/AddRecordPage' });
                })
            }
            .width('100%')
            .backgroundColor('#FFFFFF')
            .borderRadius(12)
            .padding(20)
            .margin({ bottom: 16 })
            .justifyContent(FlexAlign.Center)
          }
        }
        .width('100%')
      }
    }
    .width('100%')
  }

  /**
   * 构建空数据视图
   */
  @Builder
  buildEmptyDataView() {
    Column() {
      Image($r('app.media.ic_empty'))
        .width(120)
        .height(120)
        .fillColor('#CCCCCC')
        .margin({ bottom: 24 })

      Text('暂无统计数据')
        .fontSize(18)
        .fontColor('#666666')
        .fontWeight(FontWeight.Medium)
        .margin({ bottom: 8 })

      Text('开始记录人情往来，查看详细统计分析')
        .fontSize(14)
        .fontColor('#999999')
        .textAlign(TextAlign.Center)
        .margin({ bottom: 32 })

      Button('去添加记录')
        .fontSize(16)
        .fontColor('#FFFFFF')
        .backgroundColor(ThemeConstants.getPrimaryColor())
        .borderRadius(24)
        .height(48)
        .padding({ left: 32, right: 32 })
        .onClick(() => {
          router.pushUrl({ url: 'pages/AddRecordPage' });
        })
    }
    .width('100%')
    .height(400)
    .justifyContent(FlexAlign.Center)
    .alignItems(HorizontalAlign.Center)
  }

  /**
   * 构建关键指标卡片
   */
  @Builder
  buildKeyMetricsCard() {
    Column() {
      Text('关键指标')
        .fontSize(18)
        .fontWeight(FontWeight.Bold)
        .fontColor('#333333')
        .alignSelf(ItemAlign.Start)
        .margin({ bottom: 16 })

      // 使用Row和Column布局替代Grid，确保正确显示
      Column() {
        // 第一行：总收入和总支出
        Row() {
          // 总收入
          Column() {
            Text('总收入')
              .fontSize(14)
              .fontColor('#666666')
            Text(`¥${Math.round(this.statistics!.totalReceived || 0)}`)
              .fontSize(24)
              .fontWeight(FontWeight.Bold)
              .fontColor('#4CAF50')
              .margin({ top: 8 })
          }
          .width('48%')
          .height(100)
          .justifyContent(FlexAlign.Center)
          .backgroundColor('#E8F5E8')
          .borderRadius(12)

          Blank()

          // 总支出
          Column() {
            Text('总支出')
              .fontSize(14)
              .fontColor('#666666')
            Text(`¥${Math.round(this.statistics!.totalSent || 0)}`)
              .fontSize(24)
              .fontWeight(FontWeight.Bold)
              .fontColor('#F44336')
              .margin({ top: 8 })
          }
          .width('48%')
          .height(100)
          .justifyContent(FlexAlign.Center)
          .backgroundColor('#FFEBEE')
          .borderRadius(12)
        }
        .width('100%')
        .justifyContent(FlexAlign.SpaceBetween)
        .margin({ bottom: 12 })

        // 第二行：净差额和记录数
        Row() {
          // 净差额
          Column() {
            Text('净差额')
              .fontSize(14)
              .fontColor('#666666')
            Text(`¥${Math.round(this.statistics!.netAmount || 0)}`)
              .fontSize(24)
              .fontWeight(FontWeight.Bold)
              .fontColor((this.statistics!.netAmount || 0) >= 0 ? '#4CAF50' : '#F44336')
              .margin({ top: 8 })
          }
          .width('48%')
          .height(100)
          .justifyContent(FlexAlign.Center)
          .backgroundColor((this.statistics!.netAmount || 0) >= 0 ? '#E8F5E8' : '#FFEBEE')
          .borderRadius(12)

          Blank()

          // 记录数
          Column() {
            Text('记录数')
              .fontSize(14)
              .fontColor('#666666')
            Text((this.statistics!.recordCount || 0).toString())
              .fontSize(24)
              .fontWeight(FontWeight.Bold)
              .fontColor('#CA3A32')
              .margin({ top: 8 })
          }
          .width('48%')
          .height(100)
          .justifyContent(FlexAlign.Center)
          .backgroundColor('#F0F8FF')
          .borderRadius(12)
        }
        .width('100%')
        .justifyContent(FlexAlign.SpaceBetween)
      }
      .width('100%')
    }
    .width('100%')
    .backgroundColor('#FFFFFF')
    .borderRadius(12)
    .padding(20)
    .margin({ bottom: 16 })
  }

  /**
   * 构建收支对比卡片
   */
  @Builder
  buildIncomeExpenseCard() {
    Column() {
      Text('收支对比')
        .fontSize(18)
        .fontWeight(FontWeight.Bold)
        .fontColor('#333333')
        .alignSelf(ItemAlign.Start)
        .margin({ bottom: 16 })

      Row() {
        Column() {
          Text('收入')
            .fontSize(14)
            .fontColor('#666666')
            .alignSelf(ItemAlign.Start)
          Text(`¥${Math.round(this.statistics!.totalReceived)}`)
            .fontSize(20)
            .fontWeight(FontWeight.Bold)
            .fontColor('#4CAF50')
            .alignSelf(ItemAlign.Start)
            .margin({ top: 4 })
        }
        .layoutWeight(1)
        .alignItems(HorizontalAlign.Start)

        Column() {
          Text('支出')
            .fontSize(14)
            .fontColor('#666666')
            .alignSelf(ItemAlign.Start)
          Text(`¥${Math.round(this.statistics!.totalSent)}`)
            .fontSize(20)
            .fontWeight(FontWeight.Bold)
            .fontColor('#F44336')
            .alignSelf(ItemAlign.Start)
            .margin({ top: 4 })
        }
        .layoutWeight(1)
        .alignItems(HorizontalAlign.Start)
      }
      .width('100%')

      // 简单的条形图
      Row() {
        Column() {
          Text('收入')
            .fontSize(12)
            .fontColor('#4CAF50')
            .margin({ bottom: 4 })
          
          Rect()
            .width(`${Math.min(100, (this.statistics!.totalReceived / Math.max(this.statistics!.totalReceived, this.statistics!.totalSent)) * 100)}%`)
            .height(20)
            .fill('#4CAF50')
            .borderRadius(10)
        }
        .layoutWeight(1)
        .alignItems(HorizontalAlign.Start)

        Column() {
          Text('支出')
            .fontSize(12)
            .fontColor('#F44336')
            .margin({ bottom: 4 })
          
          Rect()
            .width(`${Math.min(100, (this.statistics!.totalSent / Math.max(this.statistics!.totalReceived, this.statistics!.totalSent)) * 100)}%`)
            .height(20)
            .fill('#F44336')
            .borderRadius(10)
        }
        .layoutWeight(1)
        .alignItems(HorizontalAlign.Start)
      }
      .width('100%')
      .margin({ top: 16 })
    }
    .width('100%')
    .backgroundColor('#FFFFFF')
    .borderRadius(12)
    .padding(20)
    .margin({ bottom: 16 })
  }

  /**
   * 构建月度趋势卡片
   */
  @Builder
  buildMonthlyTrendCard() {
    Column() {
      Text('月度趋势')
        .fontSize(18)
        .fontWeight(FontWeight.Bold)
        .fontColor('#333333')
        .alignSelf(ItemAlign.Start)
        .margin({ bottom: 16 })

      if (this.statistics!.monthlyTrend.length === 0) {
        Text('暂无趋势数据')
          .fontSize(14)
          .fontColor('#999999')
          .alignSelf(ItemAlign.Center)
          .height(100)
          .lineHeight(100)
      } else {
        Column() {
          ForEach(this.statistics!.monthlyTrend.slice(0, 6), (trend: MonthlyTrend, index: number) => {
            Row() {
              Text(trend.month)
                .fontSize(14)
                .fontColor('#666666')
                .width(60)
                .textAlign(TextAlign.Start)

              Column() {
                Text(`收入: ¥${Math.round(trend.received)}`)
                  .fontSize(12)
                  .fontColor('#4CAF50')
                  .alignSelf(ItemAlign.Start)

                Text(`支出: ¥${Math.round(trend.sent)}`)
                  .fontSize(12)
                  .fontColor('#F44336')
                  .alignSelf(ItemAlign.Start)
                  .margin({ top: 2 })

                Text(`净额: ¥${Math.round(trend.net)}`)
                  .fontSize(12)
                  .fontColor(trend.net >= 0 ? '#4CAF50' : '#F44336')
                  .alignSelf(ItemAlign.Start)
                  .margin({ top: 2 })
              }
              .layoutWeight(1)
              .alignItems(HorizontalAlign.Start)
              .margin({ left: 12 })
            }
            .width('100%')
            .padding(8)
            .backgroundColor(index % 2 === 0 ? '#F8F8F8' : '#FFFFFF')
            .borderRadius(6)
            .margin({ bottom: 4 })
          })
        }
        .width('100%')
      }
    }
    .width('100%')
    .backgroundColor('#FFFFFF')
    .borderRadius(12)
    .padding(20)
  }

  /**
   * 构建趋势标签页
   */
  @Builder
  buildTrendTab() {
    Column() {
      Text('趋势分析')
        .fontSize(18)
        .fontWeight(FontWeight.Bold)
        .fontColor('#333333')
        .alignSelf(ItemAlign.Start)
        .margin({ bottom: 16 })

      if (this.statistics && this.statistics.monthlyTrend.length > 0) {
        // 月度趋势图表
        this.buildTrendChart()
        
        // 趋势详情列表
        this.buildTrendDetails()
      } else {
        Text('暂无趋势数据')
          .fontSize(14)
          .fontColor('#999999')
          .alignSelf(ItemAlign.Center)
          .height(200)
          .lineHeight(200)
      }
    }
    .width('100%')
    .backgroundColor('#FFFFFF')
    .borderRadius(12)
    .padding(20)
  }

  /**
   * 构建趋势图表
   */
  @Builder
  buildTrendChart() {
    Column() {
      Text('月度收支趋势')
        .fontSize(16)
        .fontWeight(FontWeight.Medium)
        .fontColor('#333333')
        .alignSelf(ItemAlign.Start)
        .margin({ bottom: 16 })

      // 简化的条形图
      Column() {
        ForEach(this.statistics!.monthlyTrend.slice(0, 6), (trend: MonthlyTrend, index: number) => {
          Column() {
            Row() {
              Text(trend.month)
                .fontSize(12)
                .fontColor('#666666')
                .width(60)
                .textAlign(TextAlign.Start)

              // 收入条形
              Stack({ alignContent: Alignment.Start }) {
                Rect()
                  .width(`${Math.min(100, (trend.received / Math.max(...this.statistics!.monthlyTrend.map(t => Math.max(t.received, t.sent)))) * 100)}%`)
                  .height(16)
                  .fill('#4CAF50')
                  .borderRadius(8)
              }
              .layoutWeight(1)
              .height(16)
              
              Text(`¥${Math.round(trend.received)}`)
                .fontSize(10)
                .fontColor('#4CAF50')
                .width(60)
                .textAlign(TextAlign.End)
            }
            .width('100%')
            .margin({ bottom: 4 })

            Row() {
              Text('')
                .width(60)

              // 支出条形
              Stack({ alignContent: Alignment.Start }) {
                Rect()
                  .width(`${Math.min(100, (trend.sent / Math.max(...this.statistics!.monthlyTrend.map(t => Math.max(t.received, t.sent)))) * 100)}%`)
                  .height(16)
                  .fill('#F44336')
                  .borderRadius(8)
              }
              .layoutWeight(1)
              .height(16)
              
              Text(`¥${Math.round(trend.sent)}`)
                .fontSize(10)
                .fontColor('#F44336')
                .width(60)
                .textAlign(TextAlign.End)
            }
            .width('100%')
            .margin({ bottom: 8 })
          }
          .width('100%')
        })
      }
      .width('100%')
    }
    .width('100%')
    .margin({ bottom: 20 })
  }

  /**
   * 构建趋势详情
   */
  @Builder
  buildTrendDetails() {
    Column() {
      Text('详细数据')
        .fontSize(16)
        .fontWeight(FontWeight.Medium)
        .fontColor('#333333')
        .alignSelf(ItemAlign.Start)
        .margin({ bottom: 12 })

      Column() {
        ForEach(this.statistics!.monthlyTrend.slice(0, 6), (trend: MonthlyTrend, index: number) => {
          Row() {
            Text(trend.month)
              .fontSize(14)
              .fontColor('#333333')
              .width(80)
              .textAlign(TextAlign.Start)

            Column() {
              Row() {
                Text('收入:')
                  .fontSize(12)
                  .fontColor('#666666')
                Text(`¥${Math.round(trend.received)}`)
                  .fontSize(12)
                  .fontColor('#4CAF50')
                  .fontWeight(FontWeight.Medium)
                  .margin({ left: 4 })
              }
              .width('100%')
              .justifyContent(FlexAlign.SpaceBetween)

              Row() {
                Text('支出:')
                  .fontSize(12)
                  .fontColor('#666666')
                Text(`¥${Math.round(trend.sent)}`)
                  .fontSize(12)
                  .fontColor('#F44336')
                  .fontWeight(FontWeight.Medium)
                  .margin({ left: 4 })
              }
              .width('100%')
              .justifyContent(FlexAlign.SpaceBetween)
              .margin({ top: 2 })

              Row() {
                Text('净额:')
                  .fontSize(12)
                  .fontColor('#666666')
                Text(`¥${Math.round(trend.net)}`)
                  .fontSize(12)
                  .fontColor(trend.net >= 0 ? '#4CAF50' : '#F44336')
                  .fontWeight(FontWeight.Bold)
                  .margin({ left: 4 })
              }
              .width('100%')
              .justifyContent(FlexAlign.SpaceBetween)
              .margin({ top: 2 })
            }
            .layoutWeight(1)
            .alignItems(HorizontalAlign.Start)
            .margin({ left: 12 })
          }
          .width('100%')
          .padding(12)
          .backgroundColor(index % 2 === 0 ? '#F8F8F8' : '#FFFFFF')
          .borderRadius(8)
          .margin({ bottom: 4 })
        })
      }
      .width('100%')
    }
    .width('100%')
  }

  /**
   * 构建人物标签页
   */
  @Builder
  buildPersonTab() {
    Column() {
      Text('人物往来详情')
        .fontSize(18)
        .fontWeight(FontWeight.Bold)
        .fontColor('#333333')
        .alignSelf(ItemAlign.Start)
        .margin({ bottom: 16 })

      if (this.personDetails.length === 0) {
        Text('暂无人物数据')
          .fontSize(14)
          .fontColor('#999999')
          .alignSelf(ItemAlign.Center)
          .height(100)
          .lineHeight(100)
      } else {
        Column() {
          ForEach(this.personDetails.slice(0, 10), (detail: PersonDetail, index: number) => {
            this.buildPersonDetailItem(detail, index)
          })
        }
        .width('100%')
      }
    }
    .width('100%')
    .backgroundColor('#FFFFFF')
    .borderRadius(12)
    .padding(20)
  }

  /**
   * 构建人物详情项
   */
  @Builder
  buildPersonDetailItem(detail: PersonDetail, index: number) {
    Row() {
      Column() {
        Text(detail.person.name)
          .fontSize(16)
          .fontWeight(FontWeight.Medium)
          .fontColor('#333333')
          .alignSelf(ItemAlign.Start)

        Text(`往来 ${detail.recordCount} 次`)
          .fontSize(12)
          .fontColor('#999999')
          .alignSelf(ItemAlign.Start)
          .margin({ top: 2 })
      }
      .layoutWeight(1)
      .alignItems(HorizontalAlign.Start)

      Column() {
        Text(`¥${Math.round(Math.abs(detail.netAmount))}`)
          .fontSize(18)
          .fontWeight(FontWeight.Bold)
          .fontColor(detail.netAmount >= 0 ? '#4CAF50' : '#F44336')
          .alignSelf(ItemAlign.End)

        Text(detail.netAmount >= 0 ? '净收入' : '净支出')
          .fontSize(12)
          .fontColor('#999999')
          .alignSelf(ItemAlign.End)
          .margin({ top: 2 })
      }
      .alignItems(HorizontalAlign.End)
    }
    .width('100%')
    .padding(12)
    .alignItems(VerticalAlign.Center)

    if (index < this.personDetails.slice(0, 10).length - 1) {
      Divider()
        .color('#F0F0F0')
        .margin({ left: 12, right: 12 })
    }
  }

  /**
   * 构建构成标签页
   */
  @Builder
  buildCompositionTab() {
    Column() {
      Text('构成分析')
        .fontSize(18)
        .fontWeight(FontWeight.Bold)
        .fontColor('#333333')
        .alignSelf(ItemAlign.Start)
        .margin({ bottom: 16 })

      if (this.personDetails.length > 0) {
        // 关系类型构成
        this.buildRelationshipComposition()
        
        // 事件类型构成
        this.buildEventTypeComposition()
        
        // 金额分布
        this.buildAmountDistribution()
      } else {
        Text('暂无构成数据')
          .fontSize(14)
          .fontColor('#999999')
          .alignSelf(ItemAlign.Center)
          .height(200)
          .lineHeight(200)
      }
    }
    .width('100%')
    .backgroundColor('#FFFFFF')
    .borderRadius(12)
    .padding(20)
  }

  /**
   * 构建关系类型构成
   */
  @Builder
  buildRelationshipComposition() {
    Column() {
      Text('关系类型构成')
        .fontSize(16)
        .fontWeight(FontWeight.Medium)
        .fontColor('#333333')
        .alignSelf(ItemAlign.Start)
        .margin({ bottom: 12 })

      Column() {
        ForEach(this.getRelationshipStatsForDisplay(), (stat: StatItem, index: number) => {
          Row() {
            Text(stat.type)
              .fontSize(14)
              .fontColor('#333333')
              .width(80)
              .textAlign(TextAlign.Start)

            // 进度条
            Row() {
              Rect()
                .width(`${stat.percentage}%`)
                .height(20)
                .fill(stat.color)
                .borderRadius(10)
              
              Text(`${stat.percentage.toFixed(1)}%`)
                .fontSize(12)
                .fontColor('#666666')
                .margin({ left: 8 })
            }
            .layoutWeight(1)
            .alignItems(VerticalAlign.Center)

            Text(`¥${Math.round(stat.amount)}`)
              .fontSize(12)
              .fontColor('#333333')
              .fontWeight(FontWeight.Medium)
              .margin({ left: 8 })
          }
          .width('100%')
          .padding(8)
          .backgroundColor(index % 2 === 0 ? '#F8F8F8' : '#FFFFFF')
          .borderRadius(6)
          .margin({ bottom: 4 })
        })
      }
      .width('100%')
    }
    .width('100%')
    .margin({ bottom: 20 })
  }

  /**
   * 构建事件类型构成
   */
  @Builder
  buildEventTypeComposition() {
    Column() {
      Text('事件类型构成')
        .fontSize(16)
        .fontWeight(FontWeight.Medium)
        .fontColor('#333333')
        .alignSelf(ItemAlign.Start)
        .margin({ bottom: 12 })

      Column() {
        ForEach(this.getEventTypeStatsForDisplay(), (stat: StatItem, index: number) => {
          Row() {
            Text(stat.type)
              .fontSize(14)
              .fontColor('#333333')
              .width(100)
              .textAlign(TextAlign.Start)

            // 进度条
            Row() {
              Rect()
                .width(`${stat.percentage}%`)
                .height(20)
                .fill(stat.color)
                .borderRadius(10)
              
              Text(`${stat.percentage.toFixed(1)}%`)
                .fontSize(12)
                .fontColor('#666666')
                .margin({ left: 8 })
            }
            .layoutWeight(1)
            .alignItems(VerticalAlign.Center)

            Text(`¥${Math.round(stat.amount)}`)
              .fontSize(12)
              .fontColor('#333333')
              .fontWeight(FontWeight.Medium)
              .margin({ left: 8 })
          }
          .width('100%')
          .padding(8)
          .backgroundColor(index % 2 === 0 ? '#F8F8F8' : '#FFFFFF')
          .borderRadius(6)
          .margin({ bottom: 4 })
        })
      }
      .width('100%')
    }
    .width('100%')
    .margin({ bottom: 20 })
  }

  /**
   * 构建金额分布
   */
  @Builder
  buildAmountDistribution() {
    Column() {
      Text('金额分布')
        .fontSize(16)
        .fontWeight(FontWeight.Medium)
        .fontColor('#333333')
        .alignSelf(ItemAlign.Start)
        .margin({ bottom: 12 })

      Column() {
        ForEach(this.getAmountRangesForDisplay(), (range: AmountRangeItem, index: number) => {
          Row() {
            Text(range.label)
              .fontSize(14)
              .fontColor('#333333')
              .width(120)
              .textAlign(TextAlign.Start)

            // 进度条
            Row() {
              Rect()
                .width(`${range.percentage}%`)
                .height(20)
                .fill(range.color)
                .borderRadius(10)
              
              Text(`${range.percentage.toFixed(1)}%`)
                .fontSize(12)
                .fontColor('#666666')
                .margin({ left: 8 })
            }
            .layoutWeight(1)
            .alignItems(VerticalAlign.Center)

            Text(`${range.count}笔`)
              .fontSize(12)
              .fontColor('#333333')
              .fontWeight(FontWeight.Medium)
              .margin({ left: 8 })
          }
          .width('100%')
          .padding(8)
          .backgroundColor(index % 2 === 0 ? '#F8F8F8' : '#FFFFFF')
          .borderRadius(6)
          .margin({ bottom: 4 })
        })
      }
      .width('100%')
    }
    .width('100%')
  }

  /**
   * 计算关系类型统计
   */
  private calculateRelationshipStats(): StatItem[] {
    const stats = new Map<string, StatDataItem>()
    
    this.personDetails.forEach(detail => {
      const type = detail.person.relationshipType
      const amount = Math.abs(detail.netAmount)
      
      if (stats.has(type)) {
        const current = stats.get(type)!
        const newData: StatDataItem = {
          amount: current.amount + amount,
          count: current.count + detail.recordCount
        };
        stats.set(type, newData)
      } else {
        const newData: StatDataItem = { 
          amount: amount, 
          count: detail.recordCount 
        };
        stats.set(type, newData)
      }
    })

    let totalAmount = 0;
    const values = Array.from(stats.values());
    for (const stat of values) {
      totalAmount += stat.amount;
    }
    
    const colors: string[] = ['#FF6B6B', '#4ECDC4', '#45B7D1', '#96CEB4', '#FFEAA7', '#DDA0DD', '#98D8C8']
    
    const result: StatItem[] = [];
    const entries = Array.from(stats.entries());
    for (let i = 0; i < entries.length; i++) {
      const entry = entries[i];
      const type = entry[0];
      const data = entry[1];
      const statItem: StatItem = {
        type: this.getRelationshipTypeName(type),
        amount: data.amount,
        count: data.count,
        percentage: totalAmount > 0 ? (data.amount / totalAmount) * 100 : 0,
        color: colors[i % colors.length]
      };
      result.push(statItem);
    }
    
    return result.sort((a, b) => b.amount - a.amount);
  }

  /**
   * 计算事件类型统计
   */
  private calculateEventTypeStats(): StatItem[] {
    const stats = new Map<string, StatDataItem>()
    
    this.personDetails.forEach(detail => {
      detail.records.forEach(record => {
        const type = record.eventType
        const amount = record.amount
        
        if (stats.has(type)) {
          const current = stats.get(type)!
          const newData: StatDataItem = {
            amount: current.amount + amount,
            count: current.count + 1
          };
          stats.set(type, newData)
        } else {
          const newData: StatDataItem = { 
            amount: amount, 
            count: 1 
          };
          stats.set(type, newData)
        }
      })
    })

    let totalAmount = 0;
    const values = Array.from(stats.values());
    for (const stat of values) {
      totalAmount += stat.amount;
    }
    
    const colors: string[] = ['#FF6B6B', '#4ECDC4', '#45B7D1', '#96CEB4', '#FFEAA7', '#DDA0DD', '#98D8C8']
    
    const result: StatItem[] = [];
    const entries = Array.from(stats.entries());
    for (let i = 0; i < entries.length; i++) {
      const entry = entries[i];
      const type = entry[0];
      const data = entry[1];
      const statItem: StatItem = {
        type: this.getEventTypeName(type),
        amount: data.amount,
        count: data.count,
        percentage: totalAmount > 0 ? (data.amount / totalAmount) * 100 : 0,
        color: colors[i % colors.length]
      };
      result.push(statItem);
    }
    
    return result.sort((a, b) => b.amount - a.amount);
  }

  /**
   * 计算金额分布
   */
  private calculateAmountDistribution(): AmountRangeItem[] {
    const ranges: RangeItem[] = [
      { min: 0, max: 100, label: '100元以下', color: '#FF6B6B' },
      { min: 100, max: 500, label: '100-500元', color: '#4ECDC4' },
      { min: 500, max: 1000, label: '500-1000元', color: '#45B7D1' },
      { min: 1000, max: 2000, label: '1000-2000元', color: '#96CEB4' },
      { min: 2000, max: 5000, label: '2000-5000元', color: '#FFEAA7' },
      { min: 5000, max: Infinity, label: '5000元以上', color: '#DDA0DD' }
    ]

    const counts: number[] = new Array<number>(ranges.length).fill(0)
    let totalCount = 0

    this.personDetails.forEach(detail => {
      detail.records.forEach(record => {
        totalCount++
        const amount = Math.abs(record.amount)
        for (let i = 0; i < ranges.length; i++) {
          if (amount >= ranges[i].min && amount < ranges[i].max) {
            counts[i]++
            break
          }
        }
      })
    })

    const result: AmountRangeItem[] = [];
    for (let i = 0; i < ranges.length; i++) {
      const range = ranges[i];
      const count: number = counts[i];
      if (count > 0) {
        result.push({
          min: range.min,
          max: range.max,
          label: range.label,
          color: range.color,
          count: count,
          percentage: totalCount > 0 ? (count / totalCount) * 100 : 0
        });
      }
    }
    return result;
  }

  /**
   * 获取关系类型名称
   */
  private getRelationshipTypeName(type: string): string {
    switch (type) {
      case 'relative': return '亲戚';
      case 'friend': return '朋友';
      case 'classmate': return '同学';
      case 'colleague': return '同事';
      case 'leader': return '领导';
      case 'neighbor': return '邻居';
      case 'other': return '其他';
      default: return type;
    }
  }

  /**
   * 获取事件类型名称
   */
  private getEventTypeName(type: string): string {
    switch (type) {
      case 'wedding': return '婚礼';
      case 'funeral': return '丧礼';
      case 'birthday': return '生日';
      case 'full_moon': return '满月';
      case 'graduation': return '升学';
      case 'moving': return '乔迁';
      case 'holiday': return '节日';
      case 'visit_sick': return '探病';
      case 'other': return '其他';
      default: return type;
    }
  }

  /**
   * 构建事件类型统计卡片
   */
  @Builder
  buildEventTypeStatsCard() {
    Column() {
      Text('事件类型统计')
        .fontSize(18)
        .fontWeight(FontWeight.Bold)
        .fontColor('#333333')
        .alignSelf(ItemAlign.Start)
        .margin({ bottom: 16 })

      if (this.personDetails.length > 0) {
        Column() {
          ForEach(this.getEventTypeStatsForDisplay(), (stat: StatItem, index: number) => {
            Row() {
              Text(stat.type)
                .fontSize(14)
                .fontColor('#333333')
                .width(100)
                .textAlign(TextAlign.Start)

              // 进度条
              Row() {
                Rect()
                  .width(`${Math.min(100, stat.percentage)}%`)
                  .height(16)
                  .fill(stat.color)
                  .borderRadius(8)
                
                Text(`${stat.percentage.toFixed(1)}%`)
                  .fontSize(10)
                  .fontColor('#666666')
                  .margin({ left: 8 })
              }
              .layoutWeight(1)
              .alignItems(VerticalAlign.Center)

              Column() {
                Text(`¥${Math.round(stat.amount)}`)
                  .fontSize(12)
                  .fontColor('#333333')
                  .fontWeight(FontWeight.Medium)
                  .alignSelf(ItemAlign.End)

                Text(`${stat.count}笔`)
                  .fontSize(10)
                  .fontColor('#999999')
                  .alignSelf(ItemAlign.End)
                  .margin({ top: 2 })
              }
              .alignItems(HorizontalAlign.End)
            }
            .width('100%')
            .padding(8)
            .backgroundColor(index % 2 === 0 ? '#F8F8F8' : '#FFFFFF')
            .borderRadius(6)
            .margin({ bottom: 4 })
          })
        }
        .width('100%')
      } else {
        Text('暂无事件数据')
          .fontSize(14)
          .fontColor('#999999')
          .alignSelf(ItemAlign.Center)
          .height(100)
          .lineHeight(100)
      }
    }
    .width('100%')
    .backgroundColor('#FFFFFF')
    .borderRadius(12)
    .padding(20)
    .margin({ bottom: 16 })
  }

  /**
   * 构建关系类型统计卡片
   */
  @Builder
  buildRelationshipTypeStatsCard() {
    Column() {
      Text('关系类型统计')
        .fontSize(18)
        .fontWeight(FontWeight.Bold)
        .fontColor('#333333')
        .alignSelf(ItemAlign.Start)
        .margin({ bottom: 16 })

      if (this.personDetails.length > 0) {
        Column() {
          ForEach(this.getRelationshipStatsForDisplay(), (stat: StatItem, index: number) => {
            Row() {
              Text(stat.type)
                .fontSize(14)
                .fontColor('#333333')
                .width(80)
                .textAlign(TextAlign.Start)

              // 进度条
              Row() {
                Rect()
                  .width(`${Math.min(100, stat.percentage)}%`)
                  .height(16)
                  .fill(stat.color)
                  .borderRadius(8)
                
                Text(`${stat.percentage.toFixed(1)}%`)
                  .fontSize(10)
                  .fontColor('#666666')
                  .margin({ left: 8 })
              }
              .layoutWeight(1)
              .alignItems(VerticalAlign.Center)

              Column() {
                Text(`¥${Math.round(stat.amount)}`)
                  .fontSize(12)
                  .fontColor('#333333')
                  .fontWeight(FontWeight.Medium)
                  .alignSelf(ItemAlign.End)

                Text(`${stat.count}人`)
                  .fontSize(10)
                  .fontColor('#999999')
                  .alignSelf(ItemAlign.End)
                  .margin({ top: 2 })
              }
              .alignItems(HorizontalAlign.End)
            }
            .width('100%')
            .padding(8)
            .backgroundColor(index % 2 === 0 ? '#F8F8F8' : '#FFFFFF')
            .borderRadius(6)
            .margin({ bottom: 4 })
          })
        }
        .width('100%')
      } else {
        Text('暂无关系数据')
          .fontSize(14)
          .fontColor('#999999')
          .alignSelf(ItemAlign.Center)
          .height(100)
          .lineHeight(100)
      }
    }
    .width('100%')
    .backgroundColor('#FFFFFF')
    .borderRadius(12)
    .padding(20)
    .margin({ bottom: 16 })
  }

  /**
   * 构建最近活动统计卡片
   */
  @Builder
  buildRecentActivityCard() {
    Column() {
      Text('最近活动')
        .fontSize(18)
        .fontWeight(FontWeight.Bold)
        .fontColor('#333333')
        .alignSelf(ItemAlign.Start)
        .margin({ bottom: 16 })

      if (this.personDetails.length > 0) {
        Column() {
          ForEach(this.getRecentActivitiesForDisplay(), (activity: RecentActivity, index: number) => {
            Row() {
              // 活动图标
              Stack() {
                Circle()
                  .width(40)
                  .height(40)
                  .fill(activity.isReceived ? '#E8F5E8' : '#FFEBEE')
                
                Text(activity.isReceived ? '收' : '送')
                  .fontSize(14)
                  .fontColor(activity.isReceived ? '#4CAF50' : '#F44336')
                  .fontWeight(FontWeight.Bold)
              }
              .width(40)
              .height(40)
              .margin({ right: 12 })

              Column() {
                Text(activity.personName)
                  .fontSize(14)
                  .fontColor('#333333')
                  .fontWeight(FontWeight.Medium)
                  .alignSelf(ItemAlign.Start)

                Text(activity.eventTypeName)
                  .fontSize(12)
                  .fontColor('#666666')
                  .alignSelf(ItemAlign.Start)
                  .margin({ top: 2 })

                Text(activity.timeText)
                  .fontSize(10)
                  .fontColor('#999999')
                  .alignSelf(ItemAlign.Start)
                  .margin({ top: 2 })
              }
              .layoutWeight(1)
              .alignItems(HorizontalAlign.Start)
              .margin({ left: 4 })

              Text(`¥${Math.round(activity.amount)}`)
                .fontSize(16)
                .fontColor(activity.isReceived ? '#4CAF50' : '#F44336')
                .fontWeight(FontWeight.Bold)
            }
            .width('100%')
            .padding(8)
            .backgroundColor(index % 2 === 0 ? '#F8F8F8' : '#FFFFFF')
            .borderRadius(8)
            .margin({ bottom: 4 })
          })
        }
        .width('100%')
      } else {
        Text('暂无最近活动')
          .fontSize(14)
          .fontColor('#999999')
          .alignSelf(ItemAlign.Center)
          .height(100)
          .lineHeight(100)
      }
    }
    .width('100%')
    .backgroundColor('#FFFFFF')
    .borderRadius(12)
    .padding(20)
    .margin({ bottom: 16 })
  }

  /**
   * 构建平均金额统计卡片
   */
  @Builder
  buildAverageAmountCard() {
    Column() {
      Text('平均金额分析')
        .fontSize(18)
        .fontWeight(FontWeight.Bold)
        .fontColor('#333333')
        .alignSelf(ItemAlign.Start)
        .margin({ bottom: 16 })

      if (this.statistics && this.statistics.recordCount > 0) {
        // 使用Row和Column布局替代Grid
        Column() {
          // 第一行：平均收入和平均支出
          Row() {
            // 平均收入
            Column() {
              Text('平均收入')
                .fontSize(14)
                .fontColor('#666666')
              Text(`¥${this.getAverageReceived()}`)
                .fontSize(20)
                .fontWeight(FontWeight.Bold)
                .fontColor('#4CAF50')
                .margin({ top: 8 })
            }
            .width('48%')
            .height(80)
            .justifyContent(FlexAlign.Center)
            .backgroundColor('#E8F5E8')
            .borderRadius(12)

            Blank()

            // 平均支出
            Column() {
              Text('平均支出')
                .fontSize(14)
                .fontColor('#666666')
              Text(`¥${this.getAverageSent()}`)
                .fontSize(20)
                .fontWeight(FontWeight.Bold)
                .fontColor('#F44336')
                .margin({ top: 8 })
            }
            .width('48%')
            .height(80)
            .justifyContent(FlexAlign.Center)
            .backgroundColor('#FFEBEE')
            .borderRadius(12)
          }
          .width('100%')
          .justifyContent(FlexAlign.SpaceBetween)
          .margin({ bottom: 12 })

          // 第二行：最高单笔和最低单笔
          Row() {
            // 最高单笔
            Column() {
              Text('最高单笔')
                .fontSize(14)
                .fontColor('#666666')
              Text(`¥${this.getMaxAmount()}`)
                .fontSize(20)
                .fontWeight(FontWeight.Bold)
                .fontColor('#FF9800')
                .margin({ top: 8 })
            }
            .width('48%')
            .height(80)
            .justifyContent(FlexAlign.Center)
            .backgroundColor('#FFF3E0')
            .borderRadius(12)

            Blank()

            // 最低单笔
            Column() {
              Text('最低单笔')
                .fontSize(14)
                .fontColor('#666666')
              Text(`¥${this.getMinAmount()}`)
                .fontSize(20)
                .fontWeight(FontWeight.Bold)
                .fontColor('#9C27B0')
                .margin({ top: 8 })
            }
            .width('48%')
            .height(80)
            .justifyContent(FlexAlign.Center)
            .backgroundColor('#F3E5F5')
            .borderRadius(12)
          }
          .width('100%')
          .justifyContent(FlexAlign.SpaceBetween)
        }
        .width('100%')
      } else {
        Column() {
          Text('暂无记录数据')
            .fontSize(14)
            .fontColor('#999999')
          Text('添加人情往来记录后可查看平均金额分析')
            .fontSize(12)
            .fontColor('#CCCCCC')
            .margin({ top: 8 })
        }
        .width('100%')
        .height(100)
        .justifyContent(FlexAlign.Center)
        .alignItems(HorizontalAlign.Center)
      }
    }
    .width('100%')
    .backgroundColor('#FFFFFF')
    .borderRadius(12)
    .padding(20)
    .margin({ bottom: 16 })
  }

  /**
   * 构建活跃度分析卡片
   */
  @Builder
  buildActivityAnalysisCard() {
    Column() {
      Text('活跃度分析')
        .fontSize(18)
        .fontWeight(FontWeight.Bold)
        .fontColor('#333333')
        .alignSelf(ItemAlign.Start)
        .margin({ bottom: 16 })

      if (this.personDetails.length > 0) {
        Column() {
          // 最活跃人物
          Row() {
            Text('最活跃人物:')
              .fontSize(14)
              .fontColor('#666666')
              .width(100)
            
            Text(this.getMostActivePersonName())
              .fontSize(14)
              .fontColor('#333333')
              .fontWeight(FontWeight.Medium)
              .layoutWeight(1)
            
            Text(`${this.getMaxRecordCount()}次`)
              .fontSize(14)
              .fontColor('#CA3A32')
              .fontWeight(FontWeight.Bold)
          }
          .width('100%')
          .padding(8)
          .backgroundColor('#F8F8F8')
          .borderRadius(8)
          .margin({ bottom: 8 })

          // 平均往来频率
          Row() {
            Text('平均往来频率:')
              .fontSize(14)
              .fontColor('#666666')
              .width(100)
            
            Text(`${this.getAverageFrequency()}次/人`)
              .fontSize(14)
              .fontColor('#333333')
              .fontWeight(FontWeight.Medium)
              .layoutWeight(1)
          }
          .width('100%')
          .padding(8)
          .backgroundColor('#FFFFFF')
          .borderRadius(8)
          .margin({ bottom: 8 })

          // 活跃时间段
          Row() {
            Text('最活跃时段:')
              .fontSize(14)
              .fontColor('#666666')
              .width(100)
            
            Text(this.getMostActiveMonth())
              .fontSize(14)
              .fontColor('#333333')
              .fontWeight(FontWeight.Medium)
              .layoutWeight(1)
          }
          .width('100%')
          .padding(8)
          .backgroundColor('#F8F8F8')
          .borderRadius(8)
        }
        .width('100%')
      } else {
        Text('暂无活跃度数据')
          .fontSize(14)
          .fontColor('#999999')
          .alignSelf(ItemAlign.Center)
          .height(100)
          .lineHeight(100)
      }
    }
    .width('100%')
    .backgroundColor('#FFFFFF')
    .borderRadius(12)
    .padding(20)
    .margin({ bottom: 16 })
  }
}
