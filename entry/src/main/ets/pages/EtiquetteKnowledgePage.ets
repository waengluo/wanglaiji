/**
 * 礼仪知识库页面
 * 提供各地礼仪习俗、人情往来技巧等知识
 */

import { EtiquetteKnowledgeService, KnowledgeCategory, KnowledgeItem } from '../service/EtiquetteKnowledgeService';
import { ThemeConstants } from '../common/ThemeConstants';
import { router } from '@kit.ArkUI';
import { window } from '@kit.ArkUI';
import { common } from '@kit.AbilityKit';

@Entry
@Component
struct EtiquetteKnowledgePage {
  @State selectedCategory: KnowledgeCategory = KnowledgeCategory.REGIONAL_CUSTOMS;
  @State knowledgeList: KnowledgeItem[] = [];
  @State selectedKnowledge: KnowledgeItem | null = null;
  @State showDetailDialog: boolean = false;
  @State searchKeyword: string = '';

  private knowledgeService: EtiquetteKnowledgeService = EtiquetteKnowledgeService.getInstance();

  aboutToAppear() {
    this.loadKnowledge();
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
   * 加载知识
   */
  private loadKnowledge() {
    if (this.searchKeyword.trim()) {
      this.knowledgeList = this.knowledgeService.searchKnowledge(this.searchKeyword);
    } else {
      this.knowledgeList = this.knowledgeService.getKnowledgeByCategory(this.selectedCategory);
    }
  }

  /**
   * 切换分类
   */
  private switchCategory(category: KnowledgeCategory) {
    this.selectedCategory = category;
    this.searchKeyword = '';
    this.loadKnowledge();
  }

  /**
   * 显示知识详情
   */
  private showDetail(item: KnowledgeItem) {
    this.selectedKnowledge = item;
    this.showDetailDialog = true;
  }

  build() {
    Column() {
      // 顶部导航栏
      this.buildHeader()

      // 搜索栏
      this.buildSearchBar()

      // 分类标签
      this.buildCategoryTabs()

      // 知识列表
      Scroll() {
        Column() {
          if (this.knowledgeList.length === 0) {
            this.buildEmptyView()
          } else {
            ForEach(this.knowledgeList, (item: KnowledgeItem) => {
              this.buildKnowledgeCard(item)
            })
          }
        }
        .padding(16)
      }
      .layoutWeight(1)
      .backgroundColor('#F5F5F5')
      .edgeEffect(EdgeEffect.Spring)

      // 详情对话框
      this.buildDetailDialog()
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

      Text('礼仪知识库')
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
   * 构建搜索栏
   */
  @Builder
  buildSearchBar() {
    Row() {
      TextInput({ placeholder: '搜索礼仪知识...', text: this.searchKeyword })
        .fontSize(14)
        .fontColor('#000000')
        .placeholderColor('#999999')
        .backgroundColor('#F5F5F5')
        .borderRadius(20)
        .height(40)
        .layoutWeight(1)
        .onChange((value: string) => {
          this.searchKeyword = value;
          this.loadKnowledge();
        })
    }
    .width('100%')
    .padding(16)
    .backgroundColor('#FFFFFF')
  }

  /**
   * 构建分类标签
   */
  @Builder
  buildCategoryTabs() {
    Scroll() {
      Row() {
        ForEach(this.knowledgeService.getAllCategories(), (category: KnowledgeCategory) => {
          Button(this.knowledgeService.getCategoryName(category))
            .fontSize(14)
            .fontColor(this.selectedCategory === category ? '#FFFFFF' : ThemeConstants.getPrimaryColor())
            .backgroundColor(this.selectedCategory === category ? ThemeConstants.getPrimaryColor() : '#F0F8FF')
            .borderRadius(20)
            .height(36)
            .padding({ left: 16, right: 16 })
            .margin({ right: 8 })
            .onClick(() => {
              this.switchCategory(category);
            })
        })
      }
      .padding({ left: 2, right: 2 })
    }
    .width('100%')
    .padding({ left: 16, right: 16, top: 8, bottom: 8 })
    .backgroundColor('#FFFFFF')
    .scrollable(ScrollDirection.Horizontal)
    .scrollBar(BarState.Off)
  }

  /**
   * 构建知识卡片
   */
  @Builder
  buildKnowledgeCard(item: KnowledgeItem) {
    Column() {
      Row() {
        // 图标
        Text(item.icon)
          .fontSize(32)
          .margin({ right: 16 })

        // 内容
        Column() {
          Row() {
            Text(item.title)
              .fontSize(16)
              .fontWeight(FontWeight.Bold)
              .fontColor('#262626')
            
            Blank()
            
            // 重要程度星标
            Row() {
              ForEach(Array.from({ length: item.importance }, (v: Object, k: number) => k), (index: number) => {
                Text('⭐')
                  .fontSize(12)
              })
            }
          }
          .width('100%')
          .margin({ bottom: 8 })

          Text(item.summary)
            .fontSize(13)
            .fontColor('#595959')
            .maxLines(2)
            .textOverflow({ overflow: TextOverflow.Ellipsis })
            .margin({ bottom: 8 })

          // 标签
          if (item.tags.length > 0) {
            Flex({ wrap: FlexWrap.Wrap, justifyContent: FlexAlign.Start }) {
              ForEach(item.tags, (tag: string) => {
                Text(tag)
                  .fontSize(11)
                  .fontColor(ThemeConstants.getPrimaryColor())
                  .backgroundColor('#FFF2F0')
                  .padding({ left: 8, right: 8, top: 4, bottom: 4 })
                  .borderRadius(4)
                  .margin({ right: 6, bottom: 6 })
              })
            }
          }
        }
        .layoutWeight(1)
      }
      .width('100%')
      .alignItems(VerticalAlign.Top)
    }
    .width('100%')
    .backgroundColor('#FFFFFF')
    .borderRadius(12)
    .padding(16)
    .margin({ bottom: 12 })
    .shadow({
      radius: 8,
      color: 'rgba(0, 0, 0, 0.06)',
      offsetX: 0,
      offsetY: 2
    })
    .onClick(() => {
      this.showDetail(item);
    })
  }

  /**
   * 构建详情对话框
   */
  @Builder
  buildDetailDialog() {
    if (this.showDetailDialog && this.selectedKnowledge) {
      Stack() {
        // 遮罩层
        Column()
          .width('100%')
          .height('100%')
          .backgroundColor('rgba(0, 0, 0, 0.5)')
          .onClick(() => {
            this.showDetailDialog = false;
          })

        // 对话框内容 - 固定在底部
        Column() {
          Column() {
            // 标题栏
            Row() {
              Text(this.selectedKnowledge.icon)
                .fontSize(24)
                .margin({ right: 12 })

              Text(this.selectedKnowledge.title)
                .fontSize(18)
                .fontWeight(FontWeight.Bold)
                .fontColor('#262626')
                .layoutWeight(1)

              Text('✕')
                .fontSize(24)
                .fontColor('#8C8C8C')
                .onClick(() => {
                  this.showDetailDialog = false;
                })
            }
            .width('100%')
            .height(64)
            .padding({ left: 20, right: 20 })
            .backgroundColor('#FFFFFF')
            .alignItems(VerticalAlign.Center)

            // 内容区域（使用constraintSize限制最大高度）
            Scroll() {
              Column() {
                // 简介
                Text(this.selectedKnowledge.summary)
                  .fontSize(14)
                  .fontColor('#595959')
                  .lineHeight(24)
                  .margin({ bottom: 20 })

                // 详细内容
                Text(this.selectedKnowledge.content)
                  .fontSize(13)
                  .fontColor('#262626')
                  .lineHeight(22)
              }
              .width('100%')
              .padding(20)
              .alignItems(HorizontalAlign.Start)
            }
            .width('100%')
            .constraintSize({ maxHeight: '60%' })
            .backgroundColor('#F5F5F5')
            .edgeEffect(EdgeEffect.Spring)
          }
          .width('100%')
          .backgroundColor('#FFFFFF')
          .borderRadius({ topLeft: 16, topRight: 16 })
          .shadow({
            radius: 20,
            color: 'rgba(0, 0, 0, 0.2)',
            offsetX: 0,
            offsetY: -4
          })
        }
        .width('100%')
        .height('100%')
        .justifyContent(FlexAlign.End)
      }
      .width('100%')
      .height('100%')
      .position({ x: 0, y: 0 })
      .zIndex(999)
    }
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

      Text('暂无相关知识')
        .fontSize(16)
        .fontColor('#999999')
        .margin({ bottom: 8 })

      Text('尝试切换分类或搜索其他关键词')
        .fontSize(12)
        .fontColor('#CCCCCC')
    }
    .width('100%')
    .height(300)
    .justifyContent(FlexAlign.Center)
  }
}
