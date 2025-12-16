/**
 * 智能数据洞察服务
 * 提供数据分析、趋势预测、健康度评分等功能
 */

import { DataService } from './DataService';
import { AutoBackupService } from './AutoBackupService';
import { HumanRecord, Person, RecordType, RelationshipType, StatisticsData } from '../model/DataModels';

/**
 * 数据洞察接口
 */
export interface DataInsight {
  // 本月收支趋势
  monthlyTrend: MonthlyTrendInsight;
  
  // 人情往来健康度评分 (0-100)
  healthScore: number;
  
  // 待回礼列表
  pendingReciprocations: RecipocationItem[];
  
  // 关系维护建议
  relationshipSuggestions: RelationshipSuggestion[];
}

/**
 * 月度趋势洞察
 */
export interface MonthlyTrendInsight {
  // 本月预计总收入
  predictedReceived: number;
  
  // 本月预计总支出
  predictedSent: number;
  
  // 本月实际总收入
  actualReceived: number;
  
  // 本月实际总支出
  actualSent: number;
  
  // 与上月对比 (百分比)
  receivedChange: number;
  sentChange: number;
  
  // 趋势描述
  trendDescription: string;
}

/**
 * 待回礼项
 */
export interface RecipocationItem {
  // 记录ID
  recordId: string;
  
  // 人物ID
  personId: string;
  
  // 人物姓名
  personName: string;
  
  // 收到的金额
  receivedAmount: number;
  
  // 建议回礼金额
  suggestedAmount: number;
  
  // 收到的时间
  receivedTime: number;
  
  // 事件类型
  eventType: string;
  
  // 距离天数
  daysSince: number;
  
  // 紧急程度 (1-5)
  urgency: number;
}

/**
 * 关系维护建议
 */
export interface RelationshipSuggestion {
  // 人物ID
  personId: string;
  
  // 人物姓名
  personName: string;
  
  // 关系类型
  relationshipType: RelationshipType;
  
  // 最后往来时间
  lastInteractionTime: number;
  
  // 距离天数
  daysSince: number;
  
  // 建议类型 (long_time_no_contact, upcoming_event, balance_reminder)
  suggestionType: string;
  
  // 建议内容
  suggestionText: string;
  
  // 优先级 (1-5)
  priority: number;
}

/**
 * 智能数据洞察服务
 */
export class InsightService {
  private static instance: InsightService;
  private dataService: DataService;
  private autoBackupService: AutoBackupService;

  private constructor() {
    this.dataService = DataService.getInstance();
    this.autoBackupService = AutoBackupService.getInstance();
  }

  /**
   * 获取单例实例
   */
  public static getInstance(): InsightService {
    if (!InsightService.instance) {
      InsightService.instance = new InsightService();
    }
    return InsightService.instance;
  }

  /**
   * 获取完整的数据洞察
   */
  public async getDataInsight(): Promise<DataInsight> {
    try {
      const results = await Promise.all([
        this.getMonthlyTrendInsight(),
        this.calculateHealthScore(),
        this.getPendingReciprocations(),
        this.getRelationshipSuggestions()
      ]);

      const monthlyTrend = results[0];
      const healthScore = results[1];
      const pendingReciprocations = results[2];
      const relationshipSuggestions = results[3];

      const insight: DataInsight = {
        monthlyTrend,
        healthScore,
        pendingReciprocations,
        relationshipSuggestions
      };
      
      return insight;
    } catch (error) {
      console.error('获取数据洞察失败:', JSON.stringify(error));
      const errorMsg = 'Failed to get data insight';
      throw new Error(errorMsg);
    }
  }

  /**
   * 获取月度趋势洞察
   */
  public async getMonthlyTrendInsight(): Promise<MonthlyTrendInsight> {
    try {
      // 获取本月数据
      const now = new Date();
      const monthStart = new Date(now.getFullYear(), now.getMonth(), 1, 0, 0, 0, 0);
      const monthEnd = new Date(now.getFullYear(), now.getMonth() + 1, 0, 23, 59, 59, 999);
      
      const allRecords = await this.dataService.getAllRecords();
      
      // 手动过滤本月记录
      const currentMonthRecords = allRecords.filter(record => 
        record.eventTime >= monthStart.getTime() && record.eventTime <= monthEnd.getTime()
      );

      // 获取上月数据
      const lastMonthStart = new Date(now.getFullYear(), now.getMonth() - 1, 1, 0, 0, 0, 0);
      const lastMonthEnd = new Date(now.getFullYear(), now.getMonth(), 0, 23, 59, 59, 999);
      
      // 手动过滤上月记录
      const lastMonthRecords = allRecords.filter(record =>
        record.eventTime >= lastMonthStart.getTime() && record.eventTime <= lastMonthEnd.getTime()
      );

      // 计算本月实际数据
      let actualReceived = 0;
      let actualSent = 0;
      
      for (let i = 0; i < currentMonthRecords.length; i++) {
        const record = currentMonthRecords[i];
        if (record.type === RecordType.RECEIVED) {
          actualReceived += record.amount;
        } else {
          actualSent += record.amount;
        }
      }

      // 计算上月数据
      let lastMonthReceived = 0;
      let lastMonthSent = 0;
      
      for (let i = 0; i < lastMonthRecords.length; i++) {
        const record = lastMonthRecords[i];
        if (record.type === RecordType.RECEIVED) {
          lastMonthReceived += record.amount;
        } else {
          lastMonthSent += record.amount;
        }
      }

      // 预测本月剩余数据（基于当前进度）
      const daysInMonth = new Date(now.getFullYear(), now.getMonth() + 1, 0).getDate();
      const currentDay = now.getDate();
      const progressRatio = currentDay / daysInMonth;
      
      const predictedReceived = progressRatio > 0 ? Math.round(actualReceived / progressRatio) : actualReceived;
      const predictedSent = progressRatio > 0 ? Math.round(actualSent / progressRatio) : actualSent;

      // 计算变化百分比
      const receivedChange = lastMonthReceived > 0 
        ? Math.round(((predictedReceived - lastMonthReceived) / lastMonthReceived) * 100)
        : 0;
      const sentChange = lastMonthSent > 0
        ? Math.round(((predictedSent - lastMonthSent) / lastMonthSent) * 100)
        : 0;

      // 生成趋势描述
      const trendDescription = this.generateTrendDescription(receivedChange, sentChange, actualReceived, actualSent);

      return {
        predictedReceived,
        predictedSent,
        actualReceived,
        actualSent,
        receivedChange,
        sentChange,
        trendDescription
      };
    } catch (error) {
      console.error('获取月度趋势失败:', JSON.stringify(error));
      return {
        predictedReceived: 0,
        predictedSent: 0,
        actualReceived: 0,
        actualSent: 0,
        receivedChange: 0,
        sentChange: 0,
        trendDescription: '暂无数据'
      };
    }
  }

  /**
   * 生成趋势描述
   */
  private generateTrendDescription(receivedChange: number, sentChange: number, actualReceived: number, actualSent: number): string {
    if (actualReceived === 0 && actualSent === 0) {
      return '本月暂无往来记录';
    }

    const descriptions: string[] = [];

    // 收入趋势
    if (receivedChange > 20) {
      descriptions.push('收入显著增长');
    } else if (receivedChange > 0) {
      descriptions.push('收入稳步增长');
    } else if (receivedChange < -20) {
      descriptions.push('收入明显下降');
    } else if (receivedChange < 0) {
      descriptions.push('收入小幅下降');
    } else {
      descriptions.push('收入保持稳定');
    }

    // 支出趋势
    if (sentChange > 20) {
      descriptions.push('支出显著增加');
    } else if (sentChange > 0) {
      descriptions.push('支出稳步增加');
    } else if (sentChange < -20) {
      descriptions.push('支出明显减少');
    } else if (sentChange < 0) {
      descriptions.push('支出小幅减少');
    } else {
      descriptions.push('支出保持稳定');
    }

    return descriptions.join('，');
  }

  /**
   * 计算人情往来健康度评分 (0-100)
   */
  public async calculateHealthScore(): Promise<number> {
    try {
      let score = 100;
      
      // 获取最近6个月的数据
      const sixMonthsAgo = Date.now() - (180 * 24 * 60 * 60 * 1000);
      const allRecords = await this.dataService.getAllRecords();
      const records = allRecords.filter(record => record.eventTime >= sixMonthsAgo);

      if (records.length === 0) {
        return 50; // 无数据时返回中等分数
      }

      // 1. 收支平衡度 (30分)
      let totalReceived = 0;
      let totalSent = 0;
      for (let i = 0; i < records.length; i++) {
        const record = records[i];
        if (record.type === RecordType.RECEIVED) {
          totalReceived += record.amount;
        } else {
          totalSent += record.amount;
        }
      }

      const balanceRatio = totalReceived > 0 ? totalSent / totalReceived : 0;
      if (balanceRatio >= 0.8 && balanceRatio <= 1.2) {
        // 收支平衡，满分
      } else if (balanceRatio >= 0.5 && balanceRatio <= 1.5) {
        score -= 10; // 略有失衡
      } else if (balanceRatio >= 0.3 && balanceRatio <= 2.0) {
        score -= 20; // 明显失衡
      } else {
        score -= 30; // 严重失衡
      }

      // 2. 往来频率 (25分)
      const avgMonthlyRecords = records.length / 6;
      if (avgMonthlyRecords >= 4) {
        // 频率适中，满分
      } else if (avgMonthlyRecords >= 2) {
        score -= 10; // 频率偏低
      } else if (avgMonthlyRecords >= 1) {
        score -= 15; // 频率较低
      } else {
        score -= 25; // 频率很低
      }

      // 3. 待回礼情况 (25分)
      const pendingReciprocations = await this.getPendingReciprocations();
      const urgentCount = pendingReciprocations.filter(item => item.urgency >= 4).length;
      
      if (urgentCount === 0) {
        // 无紧急待回礼，满分
      } else if (urgentCount <= 2) {
        score -= 10; // 少量紧急
      } else if (urgentCount <= 5) {
        score -= 15; // 较多紧急
      } else {
        score -= 25; // 大量紧急
      }

      // 4. 关系维护 (20分)
      const suggestions = await this.getRelationshipSuggestions();
      const highPriorityCount = suggestions.filter(item => item.priority >= 4).length;
      
      if (highPriorityCount === 0) {
        // 关系维护良好，满分
      } else if (highPriorityCount <= 2) {
        score -= 8; // 少量需要关注
      } else if (highPriorityCount <= 5) {
        score -= 12; // 较多需要关注
      } else {
        score -= 20; // 大量需要关注
      }

      return Math.max(0, Math.min(100, score));
    } catch (error) {
      console.error('计算健康度评分失败:', JSON.stringify(error));
      return 50;
    }
  }

  /**
   * 获取待回礼列表
   */
  public async getPendingReciprocations(): Promise<RecipocationItem[]> {
    try {
      const persons = await this.dataService.getAllPersons();
      const recipocations: RecipocationItem[] = [];
      const now = Date.now();
      
      // 获取所有记录
      const allRecords = await this.dataService.getAllRecords();

      for (let personIndex = 0; personIndex < persons.length; personIndex++) {
        const person = persons[personIndex];
        // 手动过滤该人物的所有记录
        const records = allRecords.filter(record => record.personId === person.id);
        
        // 按时间排序
        records.sort((a, b) => b.eventTime - a.eventTime);

        // 计算收支差额
        let balance = 0;
        let lastReceivedRecord: HumanRecord | null = null;

        for (let i = 0; i < records.length; i++) {
          const record = records[i];
          if (record.type === RecordType.RECEIVED) {
            balance += record.amount;
            if (!lastReceivedRecord) {
              lastReceivedRecord = record;
            }
          } else {
            balance -= record.amount;
          }
        }

        // 如果余额为正且有收入记录，说明需要回礼
        if (balance > 0 && lastReceivedRecord) {
          const daysSince = Math.floor((now - lastReceivedRecord.eventTime) / (24 * 60 * 60 * 1000));
          
          // 计算紧急程度 (基于时间和金额)
          let urgency = 1;
          if (daysSince > 180) {
            urgency = 5; // 超过半年，非常紧急
          } else if (daysSince > 90) {
            urgency = 4; // 超过3个月，紧急
          } else if (daysSince > 30) {
            urgency = 3; // 超过1个月，较紧急
          } else if (daysSince > 7) {
            urgency = 2; // 超过1周，一般
          }

          // 建议回礼金额（根据设置的回礼比例计算）
          const settings = this.autoBackupService.getSettings();
          const growthRate = settings?.reciprocationGrowthRate ?? 1.0;
          const suggestedAmount = Math.round(balance * growthRate);

          recipocations.push({
            recordId: lastReceivedRecord.id,
            personId: person.id,
            personName: person.name,
            receivedAmount: balance,
            suggestedAmount,
            receivedTime: lastReceivedRecord.eventTime,
            eventType: lastReceivedRecord.eventType,
            daysSince,
            urgency
          });
        }
      }

      // 按紧急程度和时间排序
      recipocations.sort((a, b) => {
        if (a.urgency !== b.urgency) {
          return b.urgency - a.urgency;
        }
        return b.daysSince - a.daysSince;
      });

      return recipocations;
    } catch (error) {
      console.error('获取待回礼列表失败:', JSON.stringify(error));
      return [];
    }
  }

  /**
   * 获取关系维护建议
   */
  public async getRelationshipSuggestions(): Promise<RelationshipSuggestion[]> {
    try {
      const persons = await this.dataService.getAllPersons();
      const suggestions: RelationshipSuggestion[] = [];
      const now = Date.now();
      
      // 获取所有记录
      const allRecords = await this.dataService.getAllRecords();

      for (let personIndex = 0; personIndex < persons.length; personIndex++) {
        const person = persons[personIndex];
        // 手动过滤该人物的所有记录
        const records = allRecords.filter(record => record.personId === person.id);
        
        if (records.length === 0) {
          continue;
        }

        // 获取最后往来时间
        const sortedRecords = records.sort((a, b) => b.eventTime - a.eventTime);
        const lastInteractionTime = sortedRecords[0].eventTime;
        const daysSince = Math.floor((now - lastInteractionTime) / (24 * 60 * 60 * 1000));

        // 根据关系类型设置不同的提醒阈值
        let threshold = 365; // 默认1年
        
        switch (person.relationshipType) {
          case RelationshipType.RELATIVE:
            threshold = 180; // 亲戚6个月
            break;
          case RelationshipType.FRIEND:
            threshold = 365; // 朋友1年
            break;
          case RelationshipType.COLLEAGUE:
            threshold = 180; // 同事6个月
            break;
          case RelationshipType.LEADER:
            threshold = 180; // 领导6个月
            break;
          case RelationshipType.CLASSMATE:
            threshold = 365; // 同学1年
            break;
          case RelationshipType.NEIGHBOR:
            threshold = 180; // 邻居6个月
            break;
        }

        // 如果超过阈值的一半，开始提醒
        if (daysSince > threshold / 2) {
          let suggestionType = 'long_time_no_contact';
          let suggestionText = '';
          let priority = 1;

          if (daysSince > threshold) {
            suggestionText = `已超过${Math.floor(daysSince / 30)}个月未联系，建议主动问候`;
            priority = 5;
          } else if (daysSince > threshold * 0.75) {
            suggestionText = `已${Math.floor(daysSince / 30)}个月未联系，可以找机会联络`;
            priority = 3;
          } else {
            suggestionText = `已${Math.floor(daysSince / 30)}个月未联系，保持关注`;
            priority = 2;
          }

          suggestions.push({
            personId: person.id,
            personName: person.name,
            relationshipType: person.relationshipType as RelationshipType,
            lastInteractionTime,
            daysSince,
            suggestionType,
            suggestionText,
            priority
          });
        }
      }

      // 按优先级排序
      suggestions.sort((a, b) => {
        if (a.priority !== b.priority) {
          return b.priority - a.priority;
        }
        return b.daysSince - a.daysSince;
      });

      return suggestions.slice(0, 10); // 最多返回10条建议
    } catch (error) {
      console.error('获取关系维护建议失败:', JSON.stringify(error));
      return [];
    }
  }

  /**
   * 获取健康度评级文本
   */
  public getHealthScoreLevel(score: number): string {
    if (score >= 90) {
      return '优秀';
    } else if (score >= 80) {
      return '良好';
    } else if (score >= 70) {
      return '中等';
    } else if (score >= 60) {
      return '及格';
    } else {
      return '需要改善';
    }
  }

  /**
   * 获取健康度评级颜色
   */
  public getHealthScoreColor(score: number): string {
    if (score >= 90) {
      return '#4CAF50'; // 绿色
    } else if (score >= 80) {
      return '#8BC34A'; // 浅绿
    } else if (score >= 70) {
      return '#FFC107'; // 黄色
    } else if (score >= 60) {
      return '#FF9800'; // 橙色
    } else {
      return '#F44336'; // 红色
    }
  }
}
