/**
 * 礼金参考服务
 * 基于地区、关系、事件类型提供礼金参考建议
 */

import { DataService } from './DataService';
import { EventType, RelationshipType, RecordType } from '../model/DataModels';

/**
 * 地区枚举
 */
export enum Region {
  BEIJING = 'beijing',
  SHANGHAI = 'shanghai',
  GUANGZHOU = 'guangzhou',
  SHENZHEN = 'shenzhen',
  HANGZHOU = 'hangzhou',
  CHENGDU = 'chengdu',
  WUHAN = 'wuhan',
  XIAN = 'xian',
  CHONGQING = 'chongqing',
  TIANJIN = 'tianjin',
  OTHER = 'other'
}

/**
 * 礼金参考数据
 */
export interface GiftAmountReference {
  // 地区
  region: Region;
  
  // 事件类型
  eventType: EventType;
  
  // 关系类型
  relationshipType: RelationshipType;
  
  // 建议金额范围
  minAmount: number;
  maxAmount: number;
  
  // 推荐金额
  recommendedAmount: number;
  
  // 说明
  description: string;
  
  // 热门金额
  popularAmounts: number[];
}

/**
 * 个人历史参考
 */
export interface PersonalReference {
  // 人物ID
  personId: string;
  
  // 人物姓名
  personName: string;
  
  // 最近一次金额
  lastAmount: number;
  
  // 最近一次时间
  lastTime: number;
  
  // 平均金额
  averageAmount: number;
  
  // 总次数
  totalCount: number;
  
  // 建议金额
  suggestedAmount: number;
}

/**
 * 礼金参考服务
 */
export class GiftAmountReferenceService {
  private static instance: GiftAmountReferenceService;
  private dataService: DataService;
  
  // 礼金参考数据库（根据2024年中国城市礼金参考）
  private referenceData: Map<string, GiftAmountReference> = new Map();

  private constructor() {
    this.dataService = DataService.getInstance();
    this.initReferenceData();
  }

  /**
   * 获取单例实例
   */
  public static getInstance(): GiftAmountReferenceService {
    if (!GiftAmountReferenceService.instance) {
      GiftAmountReferenceService.instance = new GiftAmountReferenceService();
    }
    return GiftAmountReferenceService.instance;
  }

  /**
   * 初始化礼金参考数据
   */
  private initReferenceData() {
    // 婚礼礼金参考
    this.addWeddingReferences();
    
    // 丧礼礼金参考
    this.addFuneralReferences();
    
    // 生日礼金参考
    this.addBirthdayReferences();
    
    // 满月礼金参考
    this.addFullMoonReferences();
    
    // 升学礼金参考
    this.addGraduationReferences();
    
    // 乔迁礼金参考
    this.addMovingReferences();
  }

  /**
   * 添加婚礼礼金参考
   */
  private addWeddingReferences() {
    // 一线城市 - 婚礼
    const tier1Cities = [Region.BEIJING, Region.SHANGHAI, Region.GUANGZHOU, Region.SHENZHEN];
    
    for (let i = 0; i < tier1Cities.length; i++) {
      const region = tier1Cities[i];
      // 亲戚
      this.referenceData.set(this.getKey(region, EventType.WEDDING, RelationshipType.RELATIVE), {
        region,
        eventType: EventType.WEDDING,
        relationshipType: RelationshipType.RELATIVE,
        minAmount: 1000,
        maxAmount: 5000,
        recommendedAmount: 2000,
        description: '一线城市亲戚婚礼，建议1000-5000元',
        popularAmounts: [1000, 1666, 2000, 3000, 5000]
      });
      
      // 朋友
      this.referenceData.set(this.getKey(region, EventType.WEDDING, RelationshipType.FRIEND), {
        region,
        eventType: EventType.WEDDING,
        relationshipType: RelationshipType.FRIEND,
        minAmount: 500,
        maxAmount: 2000,
        recommendedAmount: 1000,
        description: '一线城市朋友婚礼，建议500-2000元',
        popularAmounts: [500, 666, 800, 1000, 1666]
      });
      
      // 同事
      this.referenceData.set(this.getKey(region, EventType.WEDDING, RelationshipType.COLLEAGUE), {
        region,
        eventType: EventType.WEDDING,
        relationshipType: RelationshipType.COLLEAGUE,
        minAmount: 200,
        maxAmount: 1000,
        recommendedAmount: 500,
        description: '一线城市同事婚礼，建议200-1000元',
        popularAmounts: [200, 500, 600, 800, 1000]
      });
      
      // 同学
      this.referenceData.set(this.getKey(region, EventType.WEDDING, RelationshipType.CLASSMATE), {
        region,
        eventType: EventType.WEDDING,
        relationshipType: RelationshipType.CLASSMATE,
        minAmount: 500,
        maxAmount: 1500,
        recommendedAmount: 800,
        description: '一线城市同学婚礼，建议500-1500元',
        popularAmounts: [500, 666, 800, 1000, 1200]
      });
    }

    // 二线城市 - 婚礼
    const tier2Cities = [Region.HANGZHOU, Region.CHENGDU, Region.WUHAN, Region.XIAN];
    
    for (let i = 0; i < tier2Cities.length; i++) {
      const region = tier2Cities[i];
      // 亲戚
      this.referenceData.set(this.getKey(region, EventType.WEDDING, RelationshipType.RELATIVE), {
        region,
        eventType: EventType.WEDDING,
        relationshipType: RelationshipType.RELATIVE,
        minAmount: 600,
        maxAmount: 3000,
        recommendedAmount: 1000,
        description: '二线城市亲戚婚礼，建议600-3000元',
        popularAmounts: [600, 800, 1000, 1666, 2000]
      });
      
      // 朋友
      this.referenceData.set(this.getKey(region, EventType.WEDDING, RelationshipType.FRIEND), {
        region,
        eventType: EventType.WEDDING,
        relationshipType: RelationshipType.FRIEND,
        minAmount: 300,
        maxAmount: 1000,
        recommendedAmount: 600,
        description: '二线城市朋友婚礼，建议300-1000元',
        popularAmounts: [300, 500, 600, 800, 1000]
      });
      
      // 同事
      this.referenceData.set(this.getKey(region, EventType.WEDDING, RelationshipType.COLLEAGUE), {
        region,
        eventType: EventType.WEDDING,
        relationshipType: RelationshipType.COLLEAGUE,
        minAmount: 200,
        maxAmount: 600,
        recommendedAmount: 300,
        description: '二线城市同事婚礼，建议200-600元',
        popularAmounts: [200, 300, 400, 500, 600]
      });
    }

    // 其他地区 - 婚礼
    // 亲戚
    this.referenceData.set(this.getKey(Region.OTHER, EventType.WEDDING, RelationshipType.RELATIVE), {
      region: Region.OTHER,
      eventType: EventType.WEDDING,
      relationshipType: RelationshipType.RELATIVE,
      minAmount: 500,
      maxAmount: 2000,
      recommendedAmount: 800,
      description: '其他地区亲戚婚礼，建议500-2000元',
      popularAmounts: [500, 600, 800, 1000, 1200]
    });
    
    // 朋友
    this.referenceData.set(this.getKey(Region.OTHER, EventType.WEDDING, RelationshipType.FRIEND), {
      region: Region.OTHER,
      eventType: EventType.WEDDING,
      relationshipType: RelationshipType.FRIEND,
      minAmount: 200,
      maxAmount: 800,
      recommendedAmount: 500,
      description: '其他地区朋友婚礼，建议200-800元',
      popularAmounts: [200, 300, 500, 600, 800]
    });
  }

  /**
   * 添加丧礼礼金参考
   */
  private addFuneralReferences() {
    // 一线城市 - 丧礼
    const tier1Cities = [Region.BEIJING, Region.SHANGHAI, Region.GUANGZHOU, Region.SHENZHEN];
    
    for (let i = 0; i < tier1Cities.length; i++) {
      const region = tier1Cities[i];
      // 亲戚
      this.referenceData.set(this.getKey(region, EventType.FUNERAL, RelationshipType.RELATIVE), {
        region,
        eventType: EventType.FUNERAL,
        relationshipType: RelationshipType.RELATIVE,
        minAmount: 500,
        maxAmount: 2000,
        recommendedAmount: 1000,
        description: '一线城市亲戚丧礼，建议500-2000元',
        popularAmounts: [500, 1000, 1500, 2000]
      });
      
      // 朋友/同事
      this.referenceData.set(this.getKey(region, EventType.FUNERAL, RelationshipType.FRIEND), {
        region,
        eventType: EventType.FUNERAL,
        relationshipType: RelationshipType.FRIEND,
        minAmount: 200,
        maxAmount: 1000,
        recommendedAmount: 500,
        description: '一线城市朋友/同事丧礼，建议200-1000元',
        popularAmounts: [200, 300, 500, 800]
      });
    }
  }

  /**
   * 添加生日礼金参考
   */
  private addBirthdayReferences() {
    const regions = [Region.BEIJING, Region.SHANGHAI, Region.GUANGZHOU, Region.OTHER];
    
    for (let i = 0; i < regions.length; i++) {
      const region = regions[i];
      // 亲戚
      this.referenceData.set(this.getKey(region, EventType.BIRTHDAY, RelationshipType.RELATIVE), {
        region,
        eventType: EventType.BIRTHDAY,
        relationshipType: RelationshipType.RELATIVE,
        minAmount: 200,
        maxAmount: 1000,
        recommendedAmount: 500,
        description: '亲戚生日，建议200-1000元',
        popularAmounts: [200, 300, 500, 800]
      });
      
      // 朋友
      this.referenceData.set(this.getKey(region, EventType.BIRTHDAY, RelationshipType.FRIEND), {
        region,
        eventType: EventType.BIRTHDAY,
        relationshipType: RelationshipType.FRIEND,
        minAmount: 100,
        maxAmount: 500,
        recommendedAmount: 200,
        description: '朋友生日，建议100-500元',
        popularAmounts: [100, 200, 300, 500]
      });
    }
  }

  /**
   * 添加满月礼金参考
   */
  private addFullMoonReferences() {
    const tier1Cities = [Region.BEIJING, Region.SHANGHAI];
    
    for (let i = 0; i < tier1Cities.length; i++) {
      const region = tier1Cities[i];
      // 亲戚
      this.referenceData.set(this.getKey(region, EventType.FULL_MOON, RelationshipType.RELATIVE), {
        region,
        eventType: EventType.FULL_MOON,
        relationshipType: RelationshipType.RELATIVE,
        minAmount: 500,
        maxAmount: 2000,
        recommendedAmount: 1000,
        description: '一线城市亲戚满月，建议500-2000元',
        popularAmounts: [500, 666, 1000, 1666]
      });
      
      // 朋友
      this.referenceData.set(this.getKey(region, EventType.FULL_MOON, RelationshipType.FRIEND), {
        region,
        eventType: EventType.FULL_MOON,
        relationshipType: RelationshipType.FRIEND,
        minAmount: 200,
        maxAmount: 800,
        recommendedAmount: 500,
        description: '一线城市朋友满月，建议200-800元',
        popularAmounts: [200, 300, 500, 666]
      });
    }
  }

  /**
   * 添加升学礼金参考
   */
  private addGraduationReferences() {
    // 亲戚
    this.referenceData.set(this.getKey(Region.OTHER, EventType.GRADUATION, RelationshipType.RELATIVE), {
      region: Region.OTHER,
      eventType: EventType.GRADUATION,
      relationshipType: RelationshipType.RELATIVE,
      minAmount: 500,
      maxAmount: 2000,
      recommendedAmount: 1000,
      description: '亲戚升学，建议500-2000元',
      popularAmounts: [500, 666, 1000, 1666]
    });
    
    // 朋友
    this.referenceData.set(this.getKey(Region.OTHER, EventType.GRADUATION, RelationshipType.FRIEND), {
      region: Region.OTHER,
      eventType: EventType.GRADUATION,
      relationshipType: RelationshipType.FRIEND,
      minAmount: 200,
      maxAmount: 1000,
      recommendedAmount: 500,
      description: '朋友升学，建议200-1000元',
      popularAmounts: [200, 300, 500, 800]
    });
  }

  /**
   * 添加乔迁礼金参考
   */
  private addMovingReferences() {
    // 亲戚
    this.referenceData.set(this.getKey(Region.OTHER, EventType.MOVING, RelationshipType.RELATIVE), {
      region: Region.OTHER,
      eventType: EventType.MOVING,
      relationshipType: RelationshipType.RELATIVE,
      minAmount: 300,
      maxAmount: 1000,
      recommendedAmount: 500,
      description: '亲戚乔迁，建议300-1000元',
      popularAmounts: [300, 500, 666, 800]
    });
    
    // 朋友
    this.referenceData.set(this.getKey(Region.OTHER, EventType.MOVING, RelationshipType.FRIEND), {
      region: Region.OTHER,
      eventType: EventType.MOVING,
      relationshipType: RelationshipType.FRIEND,
      minAmount: 200,
      maxAmount: 600,
      recommendedAmount: 300,
      description: '朋友乔迁，建议200-600元',
      popularAmounts: [200, 300, 500, 600]
    });
  }

  /**
   * 生成键
   */
  private getKey(region: Region, eventType: EventType, relationshipType: RelationshipType): string {
    return `${region}_${eventType}_${relationshipType}`;
  }

  /**
   * 获取礼金参考
   */
  public getReference(
    region: Region,
    eventType: EventType,
    relationshipType: RelationshipType
  ): GiftAmountReference | null {
    // 尝试精确匹配
    let key = this.getKey(region, eventType, relationshipType);
    let reference = this.referenceData.get(key);
    
    if (reference) {
      return reference;
    }
    
    // 尝试使用OTHER地区匹配
    key = this.getKey(Region.OTHER, eventType, relationshipType);
    reference = this.referenceData.get(key);
    
    if (reference) {
      return reference;
    }
    
    // 返回默认参考
    return this.getDefaultReference(eventType, relationshipType);
  }

  /**
   * 获取默认参考
   */
  private getDefaultReference(eventType: EventType, relationshipType: RelationshipType): GiftAmountReference {
    let minAmount = 200;
    let maxAmount = 1000;
    let recommendedAmount = 500;
    
    // 根据事件类型调整
    if (eventType === EventType.WEDDING) {
      minAmount = 500;
      maxAmount = 2000;
      recommendedAmount = 800;
    } else if (eventType === EventType.FUNERAL) {
      minAmount = 300;
      maxAmount = 1000;
      recommendedAmount = 500;
    }
    
    // 根据关系类型调整
    if (relationshipType === RelationshipType.RELATIVE) {
      recommendedAmount = Math.round(recommendedAmount * 1.5);
      maxAmount = Math.round(maxAmount * 1.5);
    } else if (relationshipType === RelationshipType.COLLEAGUE) {
      recommendedAmount = Math.round(recommendedAmount * 0.7);
      maxAmount = Math.round(maxAmount * 0.7);
    }
    
    return {
      region: Region.OTHER,
      eventType,
      relationshipType,
      minAmount,
      maxAmount,
      recommendedAmount,
      description: '根据一般礼仪习俗估算',
      popularAmounts: [minAmount, Math.round((minAmount + recommendedAmount) / 2), recommendedAmount]
    };
  }

  /**
   * 获取个人历史参考
   */
  public async getPersonalReference(personId: string): Promise<PersonalReference | null> {
    try {
      // 获取所有记录并手动过滤
      const allRecords = await this.dataService.getAllRecords();
      const records = allRecords.filter(record => record.personId === personId);
      
      if (records.length === 0) {
        return null;
      }
      
      // 获取人物信息
      const person = await this.dataService.getPersonById(personId);
      if (!person) {
        return null;
      }
      
      // 按时间排序
      const sortedRecords = records.sort((a, b) => b.eventTime - a.eventTime);
      
      // 计算统计数据
      const sentRecords = sortedRecords.filter(r => r.type === RecordType.SENT);
      
      if (sentRecords.length === 0) {
        return null;
      }
      
      const lastRecord = sentRecords[0];
      let totalAmount = 0;
      for (let i = 0; i < sentRecords.length; i++) {
        totalAmount += sentRecords[i].amount;
      }
      const averageAmount = Math.round(totalAmount / sentRecords.length);
      
      // 建议金额：基于最近一次金额和平均金额
      const suggestedAmount = Math.round((lastRecord.amount + averageAmount) / 2);
      
      const result: PersonalReference = {
        personId: personId,
        personName: person.name,
        lastAmount: lastRecord.amount,
        lastTime: lastRecord.eventTime,
        averageAmount: averageAmount,
        totalCount: sentRecords.length,
        suggestedAmount: suggestedAmount
      };
      
      return result;
    } catch (error) {
      console.error('获取个人历史参考失败:', JSON.stringify(error));
      return null;
    }
  }

  /**
   * 获取地区名称
   */
  public getRegionName(region: Region): string {
    switch (region) {
      case Region.BEIJING:
        return '北京';
      case Region.SHANGHAI:
        return '上海';
      case Region.GUANGZHOU:
        return '广州';
      case Region.SHENZHEN:
        return '深圳';
      case Region.HANGZHOU:
        return '杭州';
      case Region.CHENGDU:
        return '成都';
      case Region.WUHAN:
        return '武汉';
      case Region.XIAN:
        return '西安';
      case Region.CHONGQING:
        return '重庆';
      case Region.TIANJIN:
        return '天津';
      case Region.OTHER:
        return '其他地区';
      default:
        return '未知';
    }
  }

  /**
   * 获取所有地区
   */
  public getAllRegions(): Region[] {
    return [
      Region.BEIJING,
      Region.SHANGHAI,
      Region.GUANGZHOU,
      Region.SHENZHEN,
      Region.HANGZHOU,
      Region.CHENGDU,
      Region.WUHAN,
      Region.XIAN,
      Region.CHONGQING,
      Region.TIANJIN,
      Region.OTHER
    ];
  }
}
