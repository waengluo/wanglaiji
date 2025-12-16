/**
 * 字体大小使用示例
 * 演示如何在页面中使用 FontSizeConstants
 */

import { FontSizeConstants } from './FontSizeConstants';

/**
 * 使用方法：
 * 
 * 1. 在页面顶部导入 FontSizeConstants：
 *    import { FontSizeConstants } from '../common/FontSizeConstants';
 * 
 * 2. 在 onPageShow 中刷新字体大小配置（确保获取最新设置）：
 *    onPageShow() {
 *      FontSizeConstants.refreshConfig();
 *    }
 * 
 * 3. 在组件中使用字体大小：
 * 
 *    // 基础文字（正文、说明等）
 *    Text('这是正文内容')
 *      .fontSize(FontSizeConstants.getBaseSize())
 *      .fontColor('#333333')
 * 
 *    // 标题文字（卡片标题、项目标题等）
 *    Text('标题内容')
 *      .fontSize(FontSizeConstants.getTitleSize())
 *      .fontWeight(FontWeight.Bold)
 *      .fontColor('#262626')
 * 
 *    // 大标题（页面标题、区域标题等）
 *    Text('大标题')
 *      .fontSize(FontSizeConstants.getHeadingSize())
 *      .fontWeight(FontWeight.Bold)
 *      .fontColor('#262626')
 * 
 *    // 说明文字（辅助信息、提示等）
 *    Text('这是说明文字')
 *      .fontSize(FontSizeConstants.getCaptionSize())
 *      .fontColor('#999999')
 * 
 *    // 按钮文字
 *    Button('确认')
 *      .fontSize(FontSizeConstants.getButtonSize())
 *      .fontColor('#FFFFFF')
 * 
 * 4. 完整示例：
 * 
 * @Entry
 * @Component
 * struct MyPage {
 *   aboutToAppear() {
 *     // 初始化时可以不刷新，使用缓存
 *   }
 * 
 *   onPageShow() {
 *     // 页面显示时刷新配置
 *     FontSizeConstants.refreshConfig();
 *   }
 * 
 *   build() {
 *     Column() {
 *       // 页面标题
 *       Text('我的页面')
 *         .fontSize(FontSizeConstants.getHeadingSize())
 *         .fontWeight(FontWeight.Bold)
 *         .margin({ bottom: 20 })
 * 
 *       // 卡片
 *       Column() {
 *         Text('卡片标题')
 *           .fontSize(FontSizeConstants.getTitleSize())
 *           .fontWeight(FontWeight.Medium)
 *           .margin({ bottom: 8 })
 * 
 *         Text('这是卡片的正文内容，用于显示详细信息')
 *           .fontSize(FontSizeConstants.getBaseSize())
 *           .margin({ bottom: 4 })
 * 
 *         Text('说明信息')
 *           .fontSize(FontSizeConstants.getCaptionSize())
 *           .fontColor('#999999')
 *       }
 *       .padding(16)
 *       .backgroundColor('#FFFFFF')
 *       .borderRadius(12)
 * 
 *       // 按钮
 *       Button('保存')
 *         .fontSize(FontSizeConstants.getButtonSize())
 *         .width('100%')
 *         .height(44)
 *     }
 *     .width('100%')
 *     .padding(16)
 *   }
 * }
 * 
 * 5. 字体大小配置说明：
 * 
 *    小号字体（small）：
 *      - baseSize: 13
 *      - titleSize: 16
 *      - headingSize: 20
 *      - captionSize: 11
 *      - buttonSize: 13
 * 
 *    中号字体（medium）- 默认：
 *      - baseSize: 14
 *      - titleSize: 18
 *      - headingSize: 22
 *      - captionSize: 12
 *      - buttonSize: 14
 * 
 *    大号字体（large）：
 *      - baseSize: 16
 *      - titleSize: 20
 *      - headingSize: 24
 *      - captionSize: 14
 *      - buttonSize: 16
 * 
 * 6. 注意事项：
 *    - 不要在每个组件渲染时都调用 refreshConfig()，会影响性能
 *    - 只在 onPageShow 中调用一次 refreshConfig() 即可
 *    - 固定大小的图标、间距等不需要使用字体大小配置
 *    - 对于特殊强调的文字，可以在 FontSizeConstants 基础上适当调整
 */

// 这是一个示例组件，展示如何使用字体大小
@Component
export struct FontSizeExample {
  build() {
    Column() {
      // 大标题示例
      Text('大标题示例')
        .fontSize(FontSizeConstants.getHeadingSize())
        .fontWeight(FontWeight.Bold)
        .fontColor('#262626')
        .margin({ bottom: 16 })

      // 卡片示例
      Column() {
        // 标题
        Text('卡片标题')
          .fontSize(FontSizeConstants.getTitleSize())
          .fontWeight(FontWeight.Medium)
          .fontColor('#333333')
          .margin({ bottom: 8 })

        // 正文
        Text('这是卡片的正文内容，使用基础字体大小')
          .fontSize(FontSizeConstants.getBaseSize())
          .fontColor('#666666')
          .margin({ bottom: 4 })

        // 说明文字
        Text('说明信息')
          .fontSize(FontSizeConstants.getCaptionSize())
          .fontColor('#999999')
      }
      .width('100%')
      .padding(16)
      .backgroundColor('#FFFFFF')
      .borderRadius(12)
      .margin({ bottom: 16 })

      // 按钮示例
      Button('确认按钮')
        .fontSize(FontSizeConstants.getButtonSize())
        .width('100%')
        .height(44)
    }
    .width('100%')
    .padding(16)
  }
}

