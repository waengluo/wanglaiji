/**
 * 礼仪知识库服务
 * 提供各地礼仪习俗、人情往来技巧等知识
 */

import { EventType, RelationshipType } from '../model/DataModels';

/**
 * 知识分类
 */
export enum KnowledgeCategory {
  REGIONAL_CUSTOMS = 'regional_customs',      // 地区习俗
  EVENT_ETIQUETTE = 'event_etiquette',        // 事件礼仪
  GIFT_TIPS = 'gift_tips',                    // 礼金技巧
  RELATIONSHIP_TIPS = 'relationship_tips',    // 关系维护技巧
  TABOOS = 'taboos'                           // 禁忌事项
}

/**
 * 知识条目
 */
export interface KnowledgeItem {
  // ID
  id: string;
  
  // 分类
  category: KnowledgeCategory;
  
  // 标题
  title: string;
  
  // 图标
  icon: string;
  
  // 简介
  summary: string;
  
  // 详细内容
  content: string;
  
  // 标签
  tags: string[];
  
  // 适用地区
  regions?: string[];
  
  // 适用事件类型
  eventTypes?: EventType[];
  
  // 重要程度 (1-5)
  importance: number;
}

/**
 * 礼仪知识库服务
 */
export class EtiquetteKnowledgeService {
  private static instance: EtiquetteKnowledgeService;
  private knowledgeBase: KnowledgeItem[] = [];

  private constructor() {
    this.initKnowledgeBase();
  }

  /**
   * 获取单例实例
   */
  public static getInstance(): EtiquetteKnowledgeService {
    if (!EtiquetteKnowledgeService.instance) {
      EtiquetteKnowledgeService.instance = new EtiquetteKnowledgeService();
    }
    return EtiquetteKnowledgeService.instance;
  }

  /**
   * 初始化知识库
   */
  private initKnowledgeBase() {
    // 地区习俗
    this.addRegionalCustoms();
    
    // 事件礼仪
    this.addEventEtiquette();
    
    // 礼金技巧
    this.addGiftTips();
    
    // 关系维护技巧
    this.addRelationshipTips();
    
    // 禁忌事项
    this.addTaboos();
  }

  /**
   * 添加地区习俗
   */
  private addRegionalCustoms() {
    this.knowledgeBase.push({
      id: 'regional_001',
      category: KnowledgeCategory.REGIONAL_CUSTOMS,
      title: '北方婚礼习俗',
      icon: '🎊',
      summary: '北方地区婚礼礼金讲究吉利数字，常见666、888、1000等',
      content: `北方地区婚礼习俗特点：

1. 礼金数额
   • 一般以双数为主，寓意成双成对
   • 常见吉利数字：666（六六大顺）、888（发发发）、1000（千里挑一）
   • 关系亲密者可给2000-5000元
   • 普通朋友500-1000元即可

2. 送礼时间
   • 婚礼当天到场时交付
   • 使用红包装好，写上祝福语
   • 交给收礼台工作人员并登记

3. 注意事项
   • 避免4、7等不吉利数字
   • 新钞为佳，表示对新人的尊重
   • 及时到场，不要迟到`,
      tags: ['北方', '婚礼', '习俗'],
      regions: ['北京', '天津', '河北', '山东'],
      eventTypes: [EventType.WEDDING],
      importance: 5
    });

    this.knowledgeBase.push({
      id: 'regional_002',
      category: KnowledgeCategory.REGIONAL_CUSTOMS,
      title: '南方婚礼习俗',
      icon: '🎉',
      summary: '南方地区婚礼礼金讲究谐音，168、188等数字受欢迎',
      content: `南方地区婚礼习俗特点：

1. 礼金数额
   • 喜欢带8的数字，寓意发财
   • 常见数字：168（一路发）、188（要发发）、366（顺顺利利）
   • 广东地区流行整百数如200、500、1000
   • 江浙地区喜欢600、800、1200

2. 地区差异
   • 上海：一般500-2000元
   • 广州：亲友1000-3000元，同事200-500元
   • 杭州：朋友600-1500元

3. 注意事项
   • 部分地区有"回礼"习俗
   • 礼金外可加送小礼品
   • 尊重当地具体习俗`,
      tags: ['南方', '婚礼', '习俗'],
      regions: ['上海', '广州', '深圳', '杭州'],
      eventTypes: [EventType.WEDDING],
      importance: 5
    });

    this.knowledgeBase.push({
      id: 'regional_003',
      category: KnowledgeCategory.REGIONAL_CUSTOMS,
      title: '各地丧礼习俗',
      icon: '🕊️',
      summary: '丧礼礼金一般用白包，金额选单数，表示不愿再来',
      content: `全国丧礼习俗要点：

1. 基本礼仪
   • 使用白包或素色信封
   • 金额多选单数（不成双）
   • 写明"奠仪"或"帛金"
   • 署名要清楚完整

2. 金额参考
   • 北方：500、1000、1500元
   • 南方：300、500、700元
   • 根据关系远近调整

3. 行为规范
   • 着素色衣服，不穿鲜艳服装
   • 不宜化浓妆
   • 保持肃穆，不大声喧哗
   • 遵从家属安排

4. 禁忌事项
   • 避免双数礼金
   • 不说"恭喜"等喜庆用语
   • 不在灵前拍照
   • 及时离场，不过多打扰`,
      tags: ['丧礼', '习俗', '全国通用'],
      eventTypes: [EventType.FUNERAL],
      importance: 5
    });
  }

  /**
   * 添加事件礼仪
   */
  private addEventEtiquette() {
    this.knowledgeBase.push({
      id: 'event_001',
      category: KnowledgeCategory.EVENT_ETIQUETTE,
      title: '满月酒礼仪',
      icon: '👶',
      summary: '满月酒是庆祝新生儿满月的宴席，礼金数额适中即可',
      content: `满月酒礼仪要点：

1. 礼金参考
   • 亲戚：500-1000元
   • 朋友：200-500元
   • 同事：100-300元
   • 可选择吉利数字如366、666

2. 赠送礼品
   • 婴儿衣物、玩具
   • 营养品（适合产妇）
   • 金银饰品（长辈赠送）
   • 红包是最常见方式

3. 注意事项
   • 提前确认是否参加
   • 不要触碰婴儿，避免传染
   • 祝福语以"健康成长"为主
   • 适时离场，不影响婴儿休息`,
      tags: ['满月', '婴儿', '礼仪'],
      eventTypes: [EventType.FULL_MOON],
      importance: 4
    });

    this.knowledgeBase.push({
      id: 'event_002',
      category: KnowledgeCategory.EVENT_ETIQUETTE,
      title: '生日宴礼仪',
      icon: '🎂',
      summary: '不同年龄段生日宴会礼仪和礼金标准各有不同',
      content: `生日宴礼仪指南：

1. 儿童生日（10岁以下）
   • 礼金：100-300元
   • 礼物：玩具、文具、图书
   • 参加生日派对要准时

2. 成人生日
   • 礼金：200-500元
   • 礼物：个性化礼品更佳
   • 可多人合送较贵重礼品

3. 长辈寿宴（60岁以上）
   • 礼金：500-2000元
   • 讲究红包吉利数字
   • 寿桃、寿面等传统礼品
   • 祝福语：福如东海、寿比南山

4. 注意事项
   • 提前确认宴会时间和地点
   • 准备祝福贺卡
   • 尊重寿星习俗和禁忌`,
      tags: ['生日', '寿宴', '礼仪'],
      eventTypes: [EventType.BIRTHDAY],
      importance: 4
    });

    this.knowledgeBase.push({
      id: 'event_003',
      category: KnowledgeCategory.EVENT_ETIQUETTE,
      title: '乔迁之喜礼仪',
      icon: '🏠',
      summary: '乔迁新居送礼讲究实用，家居用品或红包都是好选择',
      content: `乔迁之喜礼仪：

1. 礼金参考
   • 亲戚：500-1000元
   • 朋友：300-600元
   • 同事：200-400元

2. 实用礼品
   • 家居用品：餐具套装、床上用品
   • 装饰品：字画、摆件、绿植
   • 家电：小家电、厨房用品
   • 避免：钟表（送终）、鞋子（跑了）

3. 祝福用语
   • "乔迁之喜，万事如意"
   • "新居落成，恭喜乔迁"
   • "华厦新成，堂构增辉"

4. 参加礼仪
   • 提前确认新居地址
   • 准时到达，帮忙布置
   • 赞美新居，送上祝福`,
      tags: ['乔迁', '新居', '礼仪'],
      eventTypes: [EventType.MOVING],
      importance: 4
    });

    this.knowledgeBase.push({
      id: 'event_004',
      category: KnowledgeCategory.EVENT_ETIQUETTE,
      title: '升学宴礼仪',
      icon: '🎓',
      summary: '升学宴是庆祝孩子考学成功，礼金表达祝贺和鼓励',
      content: `升学宴礼仪指南：

1. 礼金参考
   • 小学升初中：200-500元
   • 中考升高中：300-600元
   • 高考升大学：500-1500元
   • 研究生：600-2000元

2. 礼物选择
   • 实用类：笔记本电脑、平板
   • 学习类：书籍、文具套装
   • 纪念类：钢笔、手表
   • 红包最简单直接

3. 祝福语
   • "金榜题名，前程似锦"
   • "学业有成，鹏程万里"
   • "不负韶华，未来可期"

4. 注意事项
   • 表达对学生的鼓励
   • 不要攀比成绩
   • 给予正面积极的祝福`,
      tags: ['升学', '考学', '礼仪'],
      eventTypes: [EventType.GRADUATION],
      importance: 4
    });
  }

  /**
   * 添加礼金技巧
   */
  private addGiftTips() {
    this.knowledgeBase.push({
      id: 'tips_001',
      category: KnowledgeCategory.GIFT_TIPS,
      title: '吉利数字选择',
      icon: '🔢',
      summary: '选择吉利数字让礼金更有心意',
      content: `常用吉利数字及寓意：

1. 带6的数字
   • 66 = 六六大顺
   • 166 = 一路顺风
   • 666 = 六六大顺
   • 1666 = 人生一路顺风

2. 带8的数字
   • 88 = 发发
   • 188 = 要发发
   • 888 = 发发发
   • 1888 = 一辈子发财

3. 整数吉利
   • 100 = 百里挑一
   • 200 = 好事成双
   • 600 = 六六大顺
   • 800 = 发发发
   • 1000 = 千里挑一

4. 地区差异
   • 广东喜欢带8的数字
   • 北方喜欢带6的数字
   • 南方部分地区喜欢整百数

5. 避免数字
   • 4 = 死（谐音不吉利）
   • 7 = 去（在某些地区不吉利）
   • 单数（丧事才用单数）`,
      tags: ['数字', '技巧', '吉利'],
      importance: 5
    });

    this.knowledgeBase.push({
      id: 'tips_002',
      category: KnowledgeCategory.GIFT_TIPS,
      title: '礼金包装技巧',
      icon: '🧧',
      summary: '礼金的包装和送达方式也有讲究',
      content: `礼金包装与送达技巧：

1. 红包选择
   • 婚礼：红色喜庆红包
   • 丧礼：白色或素色信封
   • 满月：可爱卡通红包
   • 生日：祝福主题红包

2. 包装规范
   • 使用新钞，保持整洁
   • 避免皱褶和污渍
   • 金额较大时可使用银行专用红包袋

3. 书写规范
   • 正面写祝福语
   • 背面署名清楚
   • 字迹工整清晰
   • 避免涂改

4. 送达方式
   • 当面交付最正式
   • 交给收礼台并登记
   • 电子红包需提前说明
   • 事后补送要致歉说明`,
      tags: ['红包', '包装', '礼仪'],
      importance: 4
    });

    this.knowledgeBase.push({
      id: 'tips_003',
      category: KnowledgeCategory.GIFT_TIPS,
      title: '回礼时机把握',
      icon: '⏰',
      summary: '把握好回礼时机，维护良好人际关系',
      content: `回礼时机与原则：

1. 最佳时机
   • 对方有喜事时及时回礼
   • 尽量在1年内找到机会
   • 不要拖太久，以免尴尬

2. 金额原则
   • 略高于收到的金额（上浮10-20%）
   • 考虑物价上涨因素
   • 体现往来的诚意

3. 特殊情况
   • 如果长期没有回礼机会，可以：
     - 逢年过节送礼
     - 对方生日时祝贺
     - 主动邀约聚会表达心意

4. 记录管理
   • 及时记录收礼信息
   • 设置回礼提醒
   • 避免遗忘造成关系疏远`,
      tags: ['回礼', '时机', '技巧'],
      importance: 5
    });
  }

  /**
   * 添加关系维护技巧
   */
  private addRelationshipTips() {
    this.knowledgeBase.push({
      id: 'relationship_001',
      category: KnowledgeCategory.RELATIONSHIP_TIPS,
      title: '维护关系的黄金法则',
      icon: '💎',
      summary: '人情往来不只是金钱，更是感情的维系',
      content: `关系维护黄金法则：

1. 及时回应原则
   • 收到礼金后及时感谢
   • 发送消息或电话致谢
   • 表达真诚的感激之情

2. 对等互惠原则
   • 礼尚往来，有来有往
   • 金额大致对等
   • 不要单方面付出或索取

3. 主动关怀原则
   • 重要节日问候
   • 关心对方近况
   • 适时提供帮助

4. 长期维护原则
   • 不只在有事时才联系
   • 平时保持沟通
   • 参加对方活动

5. 真诚为本原则
   • 礼金不在多，心意最重要
   • 量力而行，不打肿脸充胖子
   • 真诚的态度比金钱更重要`,
      tags: ['关系', '维护', '技巧'],
      importance: 5
    });

    this.knowledgeBase.push({
      id: 'relationship_002',
      category: KnowledgeCategory.RELATIONSHIP_TIPS,
      title: '不同关系的维护策略',
      icon: '🤝',
      summary: '针对不同关系类型采用不同的维护策略',
      content: `分类维护策略：

1. 亲戚关系
   • 逢年过节必须走动
   • 重大事件积极参与
   • 金额可以相对高一些
   • 注重情感交流

2. 朋友关系
   • 保持定期联系
   • 共同兴趣多交流
   • 金额适中即可
   • 重在感情维系

3. 同事关系
   • 职场礼仪为主
   • 金额不宜过高
   • 保持适当距离
   • 避免利益纠葛

4. 同学关系
   • 定期聚会联络
   • 重要时刻不缺席
   • 金额随心意
   • 珍惜学生时代情谊

5. 领导关系
   • 把握分寸，不过分
   • 体现尊重即可
   • 避免有求于人的感觉
   • 维护职业形象`,
      tags: ['关系', '分类', '策略'],
      importance: 4
    });
  }

  /**
   * 添加禁忌事项
   */
  private addTaboos() {
    this.knowledgeBase.push({
      id: 'taboo_001',
      category: KnowledgeCategory.TABOOS,
      title: '人情往来十大禁忌',
      icon: '⚠️',
      summary: '避免这些禁忌，让人情往来更顺畅',
      content: `人情往来禁忌：

1. 不要攀比
   • 根据自己经济能力决定
   • 不要为了面子打肿脸充胖子
   • 理性消费，量力而行

2. 不要迟到
   • 重要场合准时到达
   • 提前规划路线时间
   • 有事提前告知

3. 不要空手
   • 即使不收礼也要准备
   • 心意比金额更重要
   • 表达祝福和关心

4. 不要过分
   • 金额适度，不要过高或过低
   • 避免让对方有压力
   • 保持人际关系平衡

5. 不要忘记
   • 及时记录往来信息
   • 设置重要日期提醒
   • 避免因遗忘伤害感情

6. 不要攀附
   • 礼金不是投资
   • 真诚交往，不功利
   • 保持独立人格

7. 不要抱怨
   • 收礼后不要计较多少
   • 送礼后不要到处宣扬
   • 保持礼尚往来的本意

8. 不要公开
   • 尊重他人隐私
   • 不公开他人礼金数额
   • 维护良好社交环境

9. 不要拖延
   • 该还的人情要及时还
   • 不要拖很久才回礼
   • 维护信用和关系

10. 不要勉强
    • 关系一般的可以不去
    • 不要为了面子强撑
    • 量力而行最重要`,
      tags: ['禁忌', '注意事项'],
      importance: 5
    });

    this.knowledgeBase.push({
      id: 'taboo_002',
      category: KnowledgeCategory.TABOOS,
      title: '礼物赠送禁忌',
      icon: '🎁',
      summary: '某些礼物有不好的寓意，应当避免',
      content: `礼物赠送禁忌清单：

1. 钟表类
   • "送钟"="送终"
   • 尤其不能送长辈
   • 年轻人之间相对宽松

2. 鞋类
   • "鞋"="邪"
   • 寓意"跑了"
   • 情侣之间也应避免

3. 伞类
   • "伞"="散"
   • 寓意分离
   • 雨伞作为礼物不合适

4. 刀剪类
   • 寓意割断关系
   • 厨具类可以考虑
   • 但需要对方主动要求

5. 梨类水果
   • "梨"="离"
   • 寓意分离
   • 送水果避免单送梨

6. 其他禁忌
   • 手帕：象征离别
   • 扇子：夏天用完就扔
   • 帽子：带绿色帽子
   • 白色系：丧事用色

7. 送礼建议
   • 了解对方喜好
   • 考虑实用性
   • 尊重地方习俗
   • 附带祝福卡片`,
      tags: ['禁忌', '礼物', '寓意'],
      importance: 4
    });
  }

  /**
   * 获取所有知识条目
   */
  public getAllKnowledge(): KnowledgeItem[] {
    return this.knowledgeBase;
  }

  /**
   * 根据分类获取知识
   */
  public getKnowledgeByCategory(category: KnowledgeCategory): KnowledgeItem[] {
    return this.knowledgeBase.filter(item => item.category === category);
  }

  /**
   * 根据事件类型获取知识
   */
  public getKnowledgeByEventType(eventType: EventType): KnowledgeItem[] {
    return this.knowledgeBase.filter(item => 
      item.eventTypes && item.eventTypes.includes(eventType)
    );
  }

  /**
   * 搜索知识
   */
  public searchKnowledge(keyword: string): KnowledgeItem[] {
    const lowerKeyword = keyword.toLowerCase();
    return this.knowledgeBase.filter(item =>
      item.title.toLowerCase().includes(lowerKeyword) ||
      item.summary.toLowerCase().includes(lowerKeyword) ||
      item.content.toLowerCase().includes(lowerKeyword) ||
      item.tags.some(tag => tag.toLowerCase().includes(lowerKeyword))
    );
  }

  /**
   * 根据ID获取知识
   */
  public getKnowledgeById(id: string): KnowledgeItem | null {
    const item = this.knowledgeBase.find(item => item.id === id);
    return item || null;
  }

  /**
   * 获取分类名称
   */
  public getCategoryName(category: KnowledgeCategory): string {
    switch (category) {
      case KnowledgeCategory.REGIONAL_CUSTOMS:
        return '地区习俗';
      case KnowledgeCategory.EVENT_ETIQUETTE:
        return '事件礼仪';
      case KnowledgeCategory.GIFT_TIPS:
        return '礼金技巧';
      case KnowledgeCategory.RELATIONSHIP_TIPS:
        return '关系维护';
      case KnowledgeCategory.TABOOS:
        return '禁忌事项';
      default:
        return '未知';
    }
  }

  /**
   * 获取所有分类
   */
  public getAllCategories(): KnowledgeCategory[] {
    return [
      KnowledgeCategory.REGIONAL_CUSTOMS,
      KnowledgeCategory.EVENT_ETIQUETTE,
      KnowledgeCategory.GIFT_TIPS,
      KnowledgeCategory.RELATIONSHIP_TIPS,
      KnowledgeCategory.TABOOS
    ];
  }
}
