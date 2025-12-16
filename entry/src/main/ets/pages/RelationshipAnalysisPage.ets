/**
 * 关系分析页面
 * 展示关系亲密度、热力图、往来频次等可视化数据
 */

import { RelationshipAnalysisService, RelationshipIntimacy, RelationshipHeatmap, InteractionFrequency } from '../service/RelationshipAnalysisService';
import { ThemeConstants } from '../common/ThemeConstants';
import { RelationshipType } from '../model/DataModels';
import { router } from '@kit.ArkUI';
import { window } from '@kit.ArkUI';
import { common } from '@kit.AbilityKit';

@Entry
@Component
struct RelationshipAnalysisPage {
  @State intimacyRanking: RelationshipIntimacy[] = [];
  @State heatmapData: RelationshipHeatmap[] = [];
  @State frequencyData: InteractionFrequency[] = [];
  @State loading: boolean = true;
  @State selectedTab: number = 0; // 0:亲密度排名 1:关系热力图 2:往来趋势

  private analysisService: RelationshipAnalysisService = RelationshipAnalysisService.getInstance();

  aboutToAppear() {
    this.loadData();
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
   * 加载数据
   */
  private async loadData() {
    try {
      this.loading = true;

      const results = await Promise.all([
        this.analysisService.getIntimacyRanking(),
        this.analysisService.getRelationshipHeatmap(),
        this.analysisService.getInteractionFrequency()
      ]);

      this.intimacyRanking = results[0];
      this.heatmapData = results[1];
      this.frequencyData = results[2];

      this.loading = false;
    } catch (error) {
      console.error('加载关系分析数据失败:', JSON.stringify(error));
      this.loading = false;
    }
  }

  build() {
    Column() {
      // 顶部导航栏
      this.buildHeader()

      // 标签栏
      this.buildTabBar()

      // 内容区域
      if (this.loading) {
        this.buildLoadingView()
      } else {
        Scroll() {
          Column() {
            if (this.selectedTab === 0) {
              this.buildIntimacyRanking()
            } else if (this.selectedTab === 1) {
              this.buildHeatmap()
            } else if (this.selectedTab === 2) {
              this.buildFrequencyTrend()
            }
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

      Text('关系分析')
        .fontSize(18)
        .fontWeight(FontWeight.Bold)
        .fontColor('#FFFFFF')
        .margin({ left: 16 })

      Blank()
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
   * 构建标签栏
   */
  @Builder
  buildTabBar() {
    Row() {
      Button('亲密度排名')
        .fontSize(14)
        .fontColor(this.selectedTab === 0 ? '#FFFFFF' : ThemeConstants.getPrimaryColor())
        .backgroundColor(this.selectedTab === 0 ? ThemeConstants.getPrimaryColor() : '#F0F8FF')
        .borderRadius(20)
        .height(36)
        .padding({ left: 16, right: 16 })
        .onClick(() => {
          this.selectedTab = 0;
        })

      Button('关系热力图')
        .fontSize(14)
        .fontColor(this.selectedTab === 1 ? '#FFFFFF' : ThemeConstants.getPrimaryColor())
        .backgroundColor(this.selectedTab === 1 ? ThemeConstants.getPrimaryColor() : '#F0F8FF')
        .borderRadius(20)
        .height(36)
        .padding({ left: 16, right: 16 })
        .margin({ left: 8 })
        .onClick(() => {
          this.selectedTab = 1;
        })

      Button('往来趋势')
        .fontSize(14)
        .fontColor(this.selectedTab === 2 ? '#FFFFFF' : ThemeConstants.getPrimaryColor())
        .backgroundColor(this.selectedTab === 2 ? ThemeConstants.getPrimaryColor() : '#F0F8FF')
        .borderRadius(20)
        .height(36)
        .padding({ left: 16, right: 16 })
        .margin({ left: 8 })
        .onClick(() => {
          this.selectedTab = 2;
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
        .color(ThemeConstants.getPrimaryColor())
      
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
   * 构建亲密度排名
   */
  @Builder
  buildIntimacyRanking() {
    Column() {
      if (this.intimacyRanking.length === 0) {
        this.buildEmptyView()
      } else {
        // 统计卡片
        this.buildRankingStats()

        // 排名列表
        Column() {
          Text('📊 亲密度排行榜')
            .fontSize(16)
            .fontWeight(FontWeight.Bold)
            .fontColor('#262626')
            .alignSelf(ItemAlign.Start)
            .margin({ bottom: 16 })

          Column() {
            ForEach(this.intimacyRanking, (intimacy: RelationshipIntimacy, index: number) => {
              this.buildIntimacyItem(intimacy, index)
            })
          }
          .width('100%')
        }
        .width('100%')
        .backgroundColor('#FFFFFF')
        .borderRadius(12)
        .padding(20)
        .margin({ top: 16 })
      }
    }
    .width('100%')
  }

  /**
   * 构建排名统计
   */
  @Builder
  buildRankingStats() {
    Row() {
      // S级人数
      Column() {
        Text(this.intimacyRanking.filter(i => i.grade === 'S').length.toString())
          .fontSize(24)
          .fontWeight(FontWeight.Bold)
          .fontColor('#FF6B6B')
        
        Text('S级关系')
          .fontSize(12)
          .fontColor('#8C8C8C')
          .margin({ top: 4 })
      }
      .layoutWeight(1)
      .padding(16)
      .backgroundColor('#FFF5F5')
      .borderRadius(12)

      // 活跃人数
      Column() {
        Text(this.intimacyRanking.filter(i => i.status === '活跃').length.toString())
          .fontSize(24)
          .fontWeight(FontWeight.Bold)
          .fontColor('#52C41A')
        
        Text('活跃关系')
          .fontSize(12)
          .fontColor('#8C8C8C')
          .margin({ top: 4 })
      }
      .layoutWeight(1)
      .padding(16)
      .backgroundColor('#F6FFED')
      .borderRadius(12)
      .margin({ left: 8 })

      // 需要维护
      Column() {
        Text(this.intimacyRanking.filter(i => i.status === '冷淡').length.toString())
          .fontSize(24)
          .fontWeight(FontWeight.Bold)
          .fontColor('#FF9800')
        
        Text('需维护')
          .fontSize(12)
          .fontColor('#8C8C8C')
          .margin({ top: 4 })
      }
      .layoutWeight(1)
      .padding(16)
      .backgroundColor('#FFF7E6')
      .borderRadius(12)
      .margin({ left: 8 })
    }
    .width('100%')
  }

  /**
   * 构建亲密度项
   */
  @Builder
  buildIntimacyItem(intimacy: RelationshipIntimacy, index: number) {
    Row() {
      // 排名
      Column() {
        if (index < 3) {
          Text(['🥇', '🥈', '🥉'][index])
            .fontSize(24)
        } else {
          Text((index + 1).toString())
            .fontSize(16)
            .fontWeight(FontWeight.Bold)
            .fontColor('#8C8C8C')
        }
      }
      .width(40)
      .justifyContent(FlexAlign.Center)

      // 人物信息
      Column() {
        Row() {
          Text(intimacy.personName)
            .fontSize(15)
            .fontWeight(FontWeight.Medium)
            .fontColor('#262626')
          
          Text(this.analysisService.getRelationshipTypeName(intimacy.relationshipType))
            .fontSize(11)
            .fontColor('#8C8C8C')
            .padding({ left: 6, right: 6, top: 2, bottom: 2 })
            .backgroundColor('#F5F5F5')
            .borderRadius(4)
            .margin({ left: 8 })
        }
        .alignItems(VerticalAlign.Center)
        .margin({ bottom: 4 })

        Row() {
          Text(`往来${intimacy.interactionCount}次`)
            .fontSize(12)
            .fontColor('#8C8C8C')
          
          Text(' · ')
            .fontSize(12)
            .fontColor('#D9D9D9')
            .margin({ left: 4, right: 4 })
          
          Text(`¥${Math.round(intimacy.totalAmount)}`)
            .fontSize(12)
            .fontColor('#8C8C8C')
          
          Text(' · ')
            .fontSize(12)
            .fontColor('#D9D9D9')
            .margin({ left: 4, right: 4 })
          
          Text(intimacy.status)
            .fontSize(12)
            .fontColor(this.analysisService.getStatusColor(intimacy.status))
        }
      }
      .layoutWeight(1)
      .alignItems(HorizontalAlign.Start)
      .margin({ left: 12 })

      // 评分和评级
      Column() {
        Text(intimacy.grade)
          .fontSize(20)
          .fontWeight(FontWeight.Bold)
          .fontColor(this.analysisService.getGradeColor(intimacy.grade))
          .margin({ bottom: 4 })
        
        Text(`${intimacy.intimacyScore}分`)
          .fontSize(11)
          .fontColor('#8C8C8C')
      }
      .alignItems(HorizontalAlign.Center)
    }
    .width('100%')
    .padding(12)
    .backgroundColor(index % 2 === 0 ? '#FFFFFF' : '#FAFAFA')
    .borderRadius(8)
    .margin({ bottom: 8 })
  }

  /**
   * 构建关系热力图
   */
  @Builder
  buildHeatmap() {
    Column() {
      if (this.heatmapData.length === 0) {
        this.buildEmptyView()
      } else {
        Text('🔥 关系类型热力图')
          .fontSize(16)
          .fontWeight(FontWeight.Bold)
          .fontColor('#262626')
          .alignSelf(ItemAlign.Start)
          .margin({ bottom: 16 })

        Column() {
          ForEach(this.heatmapData, (heatmap: RelationshipHeatmap, index: number) => {
            this.buildHeatmapItem(heatmap, index)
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
   * 构建热力图项
   */
  @Builder
  buildHeatmapItem(heatmap: RelationshipHeatmap, index: number) {
    Column() {
      Row() {
        Text(this.analysisService.getRelationshipTypeName(heatmap.relationshipType))
          .fontSize(15)
          .fontWeight(FontWeight.Medium)
          .fontColor('#262626')
        
        Blank()
        
        Text(`${heatmap.personCount}人`)
          .fontSize(13)
          .fontColor(ThemeConstants.getPrimaryColor())
          .fontWeight(FontWeight.Medium)
      }
      .width('100%')
      .margin({ bottom: 12 })

      // 热力值可视化
      Stack() {
        // 背景
        Row()
          .width('100%')
          .height(8)
          .backgroundColor('#F0F0F0')
          .borderRadius(4)
        
        // 热力值（基于平均亲密度）
        Row()
          .width(`${heatmap.averageIntimacy}%`)
          .height(8)
          .backgroundColor(this.getHeatColor(heatmap.averageIntimacy))
          .borderRadius(4)
      }
      .width('100%')
      .height(8)
      .margin({ bottom: 12 })

      // 统计数据
      Row() {
        Column() {
          Text('往来次数')
            .fontSize(11)
            .fontColor('#8C8C8C')
            .margin({ bottom: 4 })
          
          Text(heatmap.interactionCount.toString())
            .fontSize(14)
            .fontWeight(FontWeight.Medium)
            .fontColor('#262626')
        }
        .layoutWeight(1)

        Column() {
          Text('总金额')
            .fontSize(11)
            .fontColor('#8C8C8C')
            .margin({ bottom: 4 })
          
          Text(`¥${Math.round(heatmap.totalAmount)}`)
            .fontSize(14)
            .fontWeight(FontWeight.Medium)
            .fontColor('#262626')
        }
        .layoutWeight(1)

        Column() {
          Text('活跃人数')
            .fontSize(11)
            .fontColor('#8C8C8C')
            .margin({ bottom: 4 })
          
          Text(heatmap.activeCount.toString())
            .fontSize(14)
            .fontWeight(FontWeight.Medium)
            .fontColor('#52C41A')
        }
        .layoutWeight(1)

        Column() {
          Text('平均亲密度')
            .fontSize(11)
            .fontColor('#8C8C8C')
            .margin({ bottom: 4 })
          
          Text(`${heatmap.averageIntimacy}分`)
            .fontSize(14)
            .fontWeight(FontWeight.Medium)
            .fontColor(ThemeConstants.getPrimaryColor())
        }
        .layoutWeight(1)
      }
      .width('100%')
    }
    .width('100%')
    .padding(16)
    .backgroundColor(index % 2 === 0 ? '#FAFAFA' : '#FFFFFF')
    .borderRadius(12)
    .margin({ bottom: 12 })
  }

  /**
   * 获取热力颜色
   */
  private getHeatColor(intimacy: number): string {
    if (intimacy >= 80) {
      return '#FF6B6B'; // 红色 - 非常热
    } else if (intimacy >= 60) {
      return '#FFA726'; // 橙色 - 较热
    } else if (intimacy >= 40) {
      return '#FFD54F'; // 黄色 - 温和
    } else {
      return '#90CAF9'; // 蓝色 - 冷淡
    }
  }

  /**
   * 构建往来频次趋势
   */
  @Builder
  buildFrequencyTrend() {
    Column() {
      if (this.frequencyData.length === 0) {
        this.buildEmptyView()
      } else {
        Text('📈 往来趋势分析')
          .fontSize(16)
          .fontWeight(FontWeight.Bold)
          .fontColor('#262626')
          .alignSelf(ItemAlign.Start)
          .margin({ bottom: 16 })

        // 趋势图（简化版柱状图）
        Column() {
          ForEach(this.frequencyData.slice(-12), (freq: InteractionFrequency) => {
            this.buildFrequencyBar(freq)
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
   * 构建频次柱状图
   */
  @Builder
  buildFrequencyBar(freq: InteractionFrequency) {
    Column() {
      Row() {
        Text(freq.period)
          .fontSize(12)
          .fontColor('#8C8C8C')
          .width(70)

        Stack() {
          // 背景
          Row()
            .width('100%')
            .height(24)
            .backgroundColor('#F5F5F5')
            .borderRadius(12)

          // 收到
          Row()
            .width(`${Math.min(100, (freq.receivedCount / Math.max(freq.totalCount, 1)) * 100)}%`)
            .height(24)
            .backgroundColor('#52C41A')
            .borderRadius(12)
        }
        .layoutWeight(1)
        .height(24)
        .margin({ left: 8, right: 8 })

        Text(`${freq.totalCount}次`)
          .fontSize(12)
          .fontColor('#262626')
          .fontWeight(FontWeight.Medium)
          .width(50)
          .textAlign(TextAlign.End)
      }
      .width('100%')
      .alignItems(VerticalAlign.Center)
    }
    .width('100%')
    .margin({ bottom: 8 })
  }

  /**
   * 构建空视图
   */
  @Builder
  buildEmptyView() {
    Column() {
      Image($r('app.media.ic_empty'))
        .width(80)
        .height(80)
        .fillColor('#CCCCCC')
        .margin({ bottom: 16 })

      Text('暂无数据')
        .fontSize(16)
        .fontColor('#999999')
        .margin({ bottom: 8 })

      Text('添加人情往来记录后可查看关系分析')
        .fontSize(12)
        .fontColor('#CCCCCC')
    }
    .width('100%')
    .height(300)
    .justifyContent(FlexAlign.Center)
  }
}
