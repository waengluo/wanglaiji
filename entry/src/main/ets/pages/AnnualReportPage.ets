/**
 * 年度报告页面
 * 展示年度人情往来数据报告
 */

import { AnnualReportService, AnnualReport, AnnualHighlight, MonthlyData, EventStat, Achievement, RelationshipInsight } from '../service/AnnualReportService';
import { ThemeConstants } from '../common/ThemeConstants';
import { router, promptAction } from '@kit.ArkUI';
import { window } from '@kit.ArkUI';
import { common } from '@kit.AbilityKit';

@Entry
@Component
struct AnnualReportPage {
  @State selectedYear: number = new Date().getFullYear();
  @State report: AnnualReport | null = null;
  @State loading: boolean = true;

  private reportService: AnnualReportService = AnnualReportService.getInstance();

  aboutToAppear() {
    this.loadReport();
    this.setStatusBarColor();
  }

  onPageShow() {
    ThemeConstants.refreshTheme();
    this.setStatusBarColor();
  }

  /**
   * 设置状态栏颜色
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
   * 加载报告
   */
  private async loadReport() {
    try {
      this.loading = true;
      this.report = await this.reportService.generateReport(this.selectedYear);
      this.loading = false;
    } catch (error) {
      console.error('加载年度报告失败:', JSON.stringify(error));
      this.loading = false;
    }
  }

  /**
   * 切换年份
   */
  private switchYear(year: number) {
    this.selectedYear = year;
    this.loadReport();
  }

  /**
   * 分享报告 - 提示用户截图
   */
  private shareReport() {
    promptAction.showDialog({
      title: '分享年度报告',
      message: '请使用系统截图功能截取当前页面，即可分享您的年度报告。\n\n截图方式：\n• 同时按下音量下键 + 电源键\n• 或使用下拉菜单中的截屏功能',
      buttons: [
        {
          text: '知道了',
          color: ThemeConstants.getPrimaryColor()
        }
      ]
    });
  }

  build() {
    Column() {
      // 顶部导航栏
      this.buildHeader()

      if (this.loading) {
        this.buildLoadingView()
      } else if (!this.report) {
        this.buildErrorView()
      } else {
        Scroll() {
          Column() {
            // 封面
            this.buildCover()

            // 亮点数据
            this.buildHighlights()

            // 基础统计
            this.buildBasicStats()

            // 月度趋势
            this.buildMonthlyTrend()

            // 事件统计
            this.buildEventStats()

            // 成就墙
            this.buildAchievements()

            // 关系洞察
            if (this.report.relationshipInsights.length > 0) {
              this.buildRelationshipInsights()
            }

            // 结尾寄语
            this.buildClosing()
          }
          .padding(16)
        }
        .layoutWeight(1)
        .backgroundColor('#F5F5F5')
        .edgeEffect(EdgeEffect.Spring)
      }
    }
    .width('100%')
    .height('100%')
  }

  /**
   * 构建顶部导航栏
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

      Text('年度报告')
        .fontSize(18)
        .fontWeight(FontWeight.Bold)
        .fontColor('#FFFFFF')
        .margin({ left: 16 })

      Blank()

      // 年份选择
      Row() {
        Text('◀')
          .fontSize(16)
          .fontColor('#FFFFFF')
          .onClick(() => {
            this.switchYear(this.selectedYear - 1);
          })

        Text(this.selectedYear.toString())
          .fontSize(16)
          .fontColor('#FFFFFF')
          .fontWeight(FontWeight.Medium)
          .margin({ left: 12, right: 12 })

        Text('▶')
          .fontSize(16)
          .fontColor('#FFFFFF')
          .opacity(this.selectedYear >= new Date().getFullYear() ? 0.3 : 1)
          .onClick(() => {
            if (this.selectedYear < new Date().getFullYear()) {
              this.switchYear(this.selectedYear + 1);
            }
          })
      }
      .margin({ right: 16 })

      Image($r('app.media.ic_share'))
        .width(24)
        .height(24)
        .fillColor('#FFFFFF')
        .onClick(() => {
          this.shareReport();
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
        .color(ThemeConstants.getPrimaryColor())
      
      Text('生成报告中...')
        .fontSize(16)
        .margin({ top: 16 })
        .fontColor('#666666')
    }
    .justifyContent(FlexAlign.Center)
    .width('100%')
    .height('100%')
  }

  /**
   * 构建错误视图
   */
  @Builder
  buildErrorView() {
    Column() {
      Text('⚠️')
        .fontSize(48)
        .margin({ bottom: 16 })
        .opacity(0.6)
      
      Text('报告生成失败')
        .fontSize(18)
        .fontWeight(FontWeight.Bold)
        .fontColor('#FF4D4F')
        .margin({ bottom: 8 })
      
      Button('重新生成')
        .fontSize(16)
        .fontColor('#FFFFFF')
        .backgroundColor(ThemeConstants.getPrimaryColor())
        .borderRadius(24)
        .height(48)
        .padding({ left: 32, right: 32 })
        .onClick(() => {
          this.loadReport();
        })
    }
    .justifyContent(FlexAlign.Center)
    .width('100%')
    .height('100%')
  }

  /**
   * 构建封面
   */
  @Builder
  buildCover() {
    Column() {
      Text('🎊')
        .fontSize(48)
        .margin({ bottom: 16 })

      Text(`${this.report!.year}年`)
        .fontSize(32)
        .fontWeight(FontWeight.Bold)
        .fontColor('#FFFFFF')
        .margin({ bottom: 8 })

      Text('人情往来年度报告')
        .fontSize(18)
        .fontColor('rgba(255, 255, 255, 0.9)')
        .margin({ bottom: 4 })

      Text('感谢有你们的陪伴')
        .fontSize(14)
        .fontColor('rgba(255, 255, 255, 0.7)')
    }
    .width('100%')
    .height(240)
    .justifyContent(FlexAlign.Center)
    .backgroundImage($r('app.media.background'))
    .backgroundImageSize(ImageSize.Cover)
    .backgroundColor(ThemeConstants.getPrimaryColor())
    .borderRadius(16)
    .margin({ bottom: 16 })
  }

  /**
   * 构建亮点数据
   */
  @Builder
  buildHighlights() {
    Column() {
      Text('✨ 年度亮点')
        .fontSize(18)
        .fontWeight(FontWeight.Bold)
        .fontColor('#262626')
        .alignSelf(ItemAlign.Start)
        .margin({ bottom: 16 })

      // 2x2网格
      Column() {
        // 第一行
        Row() {
          ForEach(this.report!.highlights.slice(0, 2), (highlight: AnnualHighlight) => {
            this.buildHighlightCard(highlight)
          })
        }
        .width('100%')
        .justifyContent(FlexAlign.SpaceBetween)
        .margin({ bottom: 12 })

        // 第二行
        Row() {
          ForEach(this.report!.highlights.slice(2, 4), (highlight: AnnualHighlight) => {
            this.buildHighlightCard(highlight)
          })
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
   * 构建亮点卡片
   */
  @Builder
  buildHighlightCard(highlight: AnnualHighlight) {
    Column() {
      Text(highlight.icon)
        .fontSize(32)
        .margin({ bottom: 12 })

      Text(highlight.title)
        .fontSize(12)
        .fontColor('#8C8C8C')
        .margin({ bottom: 4 })

      Text(highlight.value)
        .fontSize(20)
        .fontWeight(FontWeight.Bold)
        .fontColor(highlight.color)
        .margin({ bottom: 4 })

      Text(highlight.description)
        .fontSize(11)
        .fontColor('#BFBFBF')
        .textAlign(TextAlign.Center)
    }
    .width('48%')
    .padding(16)
    .backgroundColor('#FAFAFA')
    .borderRadius(12)
    .justifyContent(FlexAlign.Center)
  }

  /**
   * 构建基础统计
   */
  @Builder
  buildBasicStats() {
    Column() {
      Text('📈 收支概览')
        .fontSize(18)
        .fontWeight(FontWeight.Bold)
        .fontColor('#262626')
        .alignSelf(ItemAlign.Start)
        .margin({ bottom: 16 })

      Row() {
        // 收入
        Column() {
          Text('总收入')
            .fontSize(13)
            .fontColor('#8C8C8C')
            .margin({ bottom: 8 })
          
          Text(`¥${Math.round(this.report!.basicStats.totalReceived)}`)
            .fontSize(24)
            .fontWeight(FontWeight.Bold)
            .fontColor('#52C41A')
        }
        .layoutWeight(1)
        .padding(20)
        .backgroundColor('#F6FFED')
        .borderRadius(12)

        // 支出
        Column() {
          Text('总支出')
            .fontSize(13)
            .fontColor('#8C8C8C')
            .margin({ bottom: 8 })
          
          Text(`¥${Math.round(this.report!.basicStats.totalSent)}`)
            .fontSize(24)
            .fontWeight(FontWeight.Bold)
            .fontColor('#FF4D4F')
        }
        .layoutWeight(1)
        .padding(20)
        .backgroundColor('#FFF2F0')
        .borderRadius(12)
        .margin({ left: 12 })
      }
      .width('100%')
      .margin({ bottom: 12 })

      // 其他数据
      Row() {
        Column() {
          Text('平均金额')
            .fontSize(12)
            .fontColor('#8C8C8C')
            .margin({ bottom: 4 })
          
          Text(`¥${this.report!.basicStats.averageAmount}`)
            .fontSize(16)
            .fontWeight(FontWeight.Medium)
            .fontColor('#262626')
        }
        .layoutWeight(1)

        Column() {
          Text('最大单笔')
            .fontSize(12)
            .fontColor('#8C8C8C')
            .margin({ bottom: 4 })
          
          Text(`¥${Math.round(this.report!.basicStats.maxAmount)}`)
            .fontSize(16)
            .fontWeight(FontWeight.Medium)
            .fontColor('#FF9800')
        }
        .layoutWeight(1)

        Column() {
          Text('最小单笔')
            .fontSize(12)
            .fontColor('#8C8C8C')
            .margin({ bottom: 4 })
          
          Text(`¥${Math.round(this.report!.basicStats.minAmount)}`)
            .fontSize(16)
            .fontWeight(FontWeight.Medium)
            .fontColor('#9C27B0')
        }
        .layoutWeight(1)
      }
      .width('100%')
      .padding(16)
      .backgroundColor('#FAFAFA')
      .borderRadius(12)
    }
    .width('100%')
    .backgroundColor('#FFFFFF')
    .borderRadius(12)
    .padding(20)
    .margin({ bottom: 16 })
  }

  /**
   * 构建月度趋势
   */
  @Builder
  buildMonthlyTrend() {
    Column() {
      Text('📊 月度趋势')
        .fontSize(18)
        .fontWeight(FontWeight.Bold)
        .fontColor('#262626')
        .alignSelf(ItemAlign.Start)
        .margin({ bottom: 16 })

      // 趋势图
      Column() {
        ForEach(this.report!.monthlyData, (data: MonthlyData) => {
          if (data.count > 0) {
            this.buildMonthBar(data)
          }
        })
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
   * 构建月度柱状图
   */
  @Builder
  buildMonthBar(data: MonthlyData) {
    Column() {
      Row() {
        Text(`${data.month}月`)
          .fontSize(13)
          .fontColor('#8C8C8C')
          .width(50)

        Column() {
          // 收入条
          Row() {
            Stack({ alignContent: Alignment.Start }) {
              Row()
                .width(`${this.getBarWidth(data.received)}%`)
                .height(12)
                .backgroundColor('#52C41A')
                .borderRadius(6)
            }
            .layoutWeight(1)
            .height(12)
            
            Text(`¥${Math.round(data.received)}`)
              .fontSize(11)
              .fontColor('#52C41A')
              .width(70)
              .textAlign(TextAlign.End)
          }
          .width('100%')
          .margin({ bottom: 4 })

          // 支出条
          Row() {
            Stack({ alignContent: Alignment.Start }) {
              Row()
                .width(`${this.getBarWidth(data.sent)}%`)
                .height(12)
                .backgroundColor('#FF4D4F')
                .borderRadius(6)
            }
            .layoutWeight(1)
            .height(12)
            
            Text(`¥${Math.round(data.sent)}`)
              .fontSize(11)
              .fontColor('#FF4D4F')
              .width(70)
              .textAlign(TextAlign.End)
          }
          .width('100%')
        }
        .layoutWeight(1)
        .margin({ left: 8 })

        Text(`${data.count}笔`)
          .fontSize(12)
          .fontColor('#595959')
          .fontWeight(FontWeight.Medium)
          .width(50)
          .textAlign(TextAlign.End)
      }
      .width('100%')
      .alignItems(VerticalAlign.Center)
    }
    .width('100%')
    .padding(8)
    .margin({ bottom: 8 })
  }

  /**
   * 计算柱状图宽度
   */
  private getBarWidth(amount: number): number {
    if (!this.report) {
      return 0;
    }
    
    const maxAmount = Math.max(
      this.report.basicStats.totalReceived,
      this.report.basicStats.totalSent
    );
    
    return maxAmount > 0 ? Math.min(100, (amount / maxAmount) * 100) : 0;
  }

  /**
   * 构建事件统计
   */
  @Builder
  buildEventStats() {
    Column() {
      Text('🎯 事件类型统计')
        .fontSize(18)
        .fontWeight(FontWeight.Bold)
        .fontColor('#262626')
        .alignSelf(ItemAlign.Start)
        .margin({ bottom: 16 })

      Column() {
        ForEach(this.report!.eventStats.slice(0, 5), (stat: EventStat, index: number) => {
          Row() {
            Text(`${index + 1}`)
              .fontSize(14)
              .fontColor('#8C8C8C')
              .width(24)
              .textAlign(TextAlign.Center)

            Text(stat.eventName)
              .fontSize(14)
              .fontColor('#262626')
              .width(60)

            // 进度条
            Stack() {
              Row()
                .width('100%')
                .height(16)
                .backgroundColor('#F0F0F0')
                .borderRadius(8)
              
              Row()
                .width(`${stat.percentage}%`)
                .height(16)
                .backgroundColor(this.getEventColor(index))
                .borderRadius(8)
            }
            .layoutWeight(1)
            .margin({ left: 12, right: 12 })

            Column() {
              Text(`¥${Math.round(stat.amount)}`)
                .fontSize(13)
                .fontWeight(FontWeight.Medium)
                .fontColor('#262626')
              
              Text(`${stat.count}次`)
                .fontSize(11)
                .fontColor('#8C8C8C')
            }
            .width(80)
            .alignItems(HorizontalAlign.End)
          }
          .width('100%')
          .padding(12)
          .backgroundColor(index % 2 === 0 ? '#FAFAFA' : '#FFFFFF')
          .borderRadius(8)
          .margin({ bottom: 8 })
        })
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
   * 获取事件颜色
   */
  private getEventColor(index: number): string {
    const colors = ['#FF6B6B', '#4ECDC4', '#45B7D1', '#FFA726', '#AB47BC'];
    return colors[index % colors.length];
  }

  /**
   * 构建成就墙
   */
  @Builder
  buildAchievements() {
    Column() {
      Text('🏆 年度成就')
        .fontSize(18)
        .fontWeight(FontWeight.Bold)
        .fontColor('#262626')
        .alignSelf(ItemAlign.Start)
        .margin({ bottom: 16 })

      Flex({ wrap: FlexWrap.Wrap, justifyContent: FlexAlign.Start }) {
        ForEach(this.report!.achievements, (achievement: Achievement) => {
          this.buildAchievementBadge(achievement)
        })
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
   * 构建成就徽章
   */
  @Builder
  buildAchievementBadge(achievement: Achievement) {
    Column() {
      Text(achievement.icon)
        .fontSize(32)
        .opacity(achievement.achieved ? 1 : 0.3)
        .margin({ bottom: 8 })

      Text(achievement.name)
        .fontSize(13)
        .fontWeight(FontWeight.Medium)
        .fontColor(achievement.achieved ? '#262626' : '#BFBFBF')
        .margin({ bottom: 4 })

      Text(achievement.description)
        .fontSize(11)
        .fontColor(achievement.achieved ? '#595959' : '#D9D9D9')
        .textAlign(TextAlign.Center)
        .maxLines(2)
        .textOverflow({ overflow: TextOverflow.Ellipsis })
    }
    .width('30%')
    .height(120)
    .padding(12)
    .backgroundColor(achievement.achieved ? '#FFF7E6' : '#FAFAFA')
    .borderRadius(12)
    .margin({ right: '3.33%', bottom: 12 })
    .border({
      width: achievement.achieved ? 2 : 1,
      color: achievement.achieved ? '#FFA726' : '#E8E8E8'
    })
  }

  /**
   * 构建关系洞察
   */
  @Builder
  buildRelationshipInsights() {
    Column() {
      Text('💡 关系洞察')
        .fontSize(18)
        .fontWeight(FontWeight.Bold)
        .fontColor('#262626')
        .alignSelf(ItemAlign.Start)
        .margin({ bottom: 16 })

      Column() {
        ForEach(this.report!.relationshipInsights, (insight: RelationshipInsight) => {
          Column() {
            Text(insight.title)
              .fontSize(14)
              .fontWeight(FontWeight.Medium)
              .fontColor('#262626')
              .alignSelf(ItemAlign.Start)
              .margin({ bottom: 8 })

            Text(insight.description)
              .fontSize(12)
              .fontColor('#8C8C8C')
              .alignSelf(ItemAlign.Start)
              .margin({ bottom: 12 })

            Flex({ wrap: FlexWrap.Wrap, justifyContent: FlexAlign.Start }) {
              ForEach(insight.persons, (person: string) => {
                Text(person)
                  .fontSize(12)
                  .fontColor(ThemeConstants.getPrimaryColor())
                  .backgroundColor('#FFF2F0')
                  .padding({ left: 10, right: 10, top: 4, bottom: 4 })
                  .borderRadius(12)
                  .margin({ right: 8, bottom: 8 })
              })
            }
          }
          .width('100%')
          .padding(16)
          .backgroundColor('#FAFAFA')
          .borderRadius(12)
          .margin({ bottom: 12 })
        })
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
   * 构建结尾寄语
   */
  @Builder
  buildClosing() {
    Column() {
      Text('💝')
        .fontSize(48)
        .margin({ bottom: 16 })

      Text('感谢陪伴')
        .fontSize(20)
        .fontWeight(FontWeight.Bold)
        .fontColor('#FFFFFF')
        .margin({ bottom: 8 })

      Text(`${this.report!.year}年，因为有你们`)
        .fontSize(14)
        .fontColor('rgba(255, 255, 255, 0.9)')
        .margin({ bottom: 4 })

      Text('人情往来，温暖相伴')
        .fontSize(14)
        .fontColor('rgba(255, 255, 255, 0.9)')
    }
    .width('100%')
    .height(200)
    .justifyContent(FlexAlign.Center)
    .backgroundColor(ThemeConstants.getPrimaryColor())
    .borderRadius(16)
    .margin({ bottom: 16 })
  }
}
