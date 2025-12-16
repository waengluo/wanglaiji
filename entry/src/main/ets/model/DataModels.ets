/**
 * 人情管理系统数据模型
 * 定义所有业务实体和数据结构
 */

/**
 * 人情记录类型枚举
 */
export enum RecordType {
  RECEIVED = 'received',  // 收到
  SENT = 'sent'          // 送出
}

/**
 * 事件类型枚举
 */
export enum EventType {
  WEDDING = 'wedding',           // 婚礼
  FUNERAL = 'funeral',           // 丧礼
  BIRTHDAY = 'birthday',         // 生日
  FULL_MOON = 'full_moon',       // 满月
  GRADUATION = 'graduation',      // 升学
  MOVING = 'moving',             // 乔迁
  HOLIDAY = 'holiday',           // 节日
  VISIT_SICK = 'visit_sick',     // 探病
  OTHER = 'other'               // 其他
}

/**
 * 关系分类枚举
 */
export enum RelationshipType {
  RELATIVE = 'relative',     // 亲戚
  FRIEND = 'friend',        // 朋友
  CLASSMATE = 'classmate',  // 同学
  COLLEAGUE = 'colleague',  // 同事
  LEADER = 'leader',        // 领导
  NEIGHBOR = 'neighbor',    // 邻居
  OTHER = 'other'          // 其他
}

/**
 * 人物信息实体
 */
export interface Person {
  id: string;                    // 唯一标识
  name: string;                  // 姓名
  relationshipType: RelationshipType;  // 关系分类
  relationshipTags: string[];    // 关系标签
  phone?: string;               // 电话号码
  avatar?: string;              // 头像路径
  contactId?: string;           // 系统联系人ID
  createTime: number;           // 创建时间
  updateTime: number;           // 更新时间
}

/**
 * 人情记录实体
 */
export interface HumanRecord {
  id: string;                   // 唯一标识
  type: RecordType;             // 记录类型（收到/送出）
  eventType: EventType;         // 事件类型
  customEventType?: string;     // 自定义事件类型
  amount: number;               // 金额
  eventTime: number;            // 事件时间
  personId: string;             // 关联人物ID
  location?: string;            // 地点
  remark?: string;              // 备注
  photos: string[];             // 照片路径数组
  customFields: Map<string, string> | Record<string, string>; // 自定义字段（支持Map和普通对象）
  createTime: number;           // 创建时间
  updateTime: number;           // 更新时间
  // 关联的人物信息（从LEFT JOIN查询获取）
  personName?: string;          // 人物姓名（查询时填充）
  relationshipType?: string;    // 关系类型（查询时填充）
  avatar?: string;              // 头像（查询时填充）
}

/**
 * 事件类型配置
 */
export interface EventTypeConfig {
  type: EventType;
  name: string;
  icon: string;
  color: string;
  isCustom: boolean;
}

/**
 * 关系类型配置
 */
export interface RelationshipConfig {
  type: RelationshipType;
  name: string;
  icon: string;
  color: string;
}

/**
 * 统计数据结构
 */
export interface StatisticsData {
  totalReceived: number;        // 总收入
  totalSent: number;           // 总支出
  netAmount: number;           // 净差额
  recordCount: number;         // 记录总数
  personCount: number;         // 人物总数
  monthlyTrend: MonthlyTrend[]; // 月度趋势
}

/**
 * 月度趋势数据
 */
export interface MonthlyTrend {
  month: string;               // 月份
  received: number;            // 收入
  sent: number;                // 支出
  net: number;                 // 净额
}

/**
 * 个人往来详情
 */
export interface PersonDetail {
  person: Person;
  totalReceived: number;       // 收到总额
  totalSent: number;          // 送出总额
  netAmount: number;          // 净差额
  recordCount: number;        // 往来次数
  lastRecordTime: number;     // 最后往来时间
  records: HumanRecord[];     // 往来记录
}

/**
 * 筛选条件
 */
/**
 * 时间范围接口
 */
export interface TimeRange {
  start: number;
  end: number;
}

/**
 * 金额范围接口
 */
export interface AmountRange {
  min: number;
  max: number;
}

/**
 * 筛选条件接口
 */
export interface FilterCondition {
  timeRange?: TimeRange;
  eventTypes?: string[];
  relationshipTypes?: string[];
  amountRange?: AmountRange;
  keywords?: string;
}

/**
 * 排序配置
 */
export interface SortConfig {
  field: string;
  order: string;
}

/**
 * 视图模式枚举
 */
export enum ViewMode {
  LIST = 'list',              // 列表视图
  CARD = 'card',              // 卡片视图
  TIMELINE = 'timeline',      // 时间轴视图
  GRID = 'grid'               // 网格视图
}

/**
 * 提醒配置
 */
export interface ReminderConfig {
  id: string;
  personId: string;
  eventType: string;
  eventTime: number;
  reminderTime: number;
  isCompleted: boolean;
  message: string;
}

/**
 * 模板配置
 */
export interface TemplateConfig {
  id: string;
  name: string;
  eventType: string;
  amount: number;
  relationshipType: string;
  remark?: string;
  isDefault: boolean;
}

/**
 * 主题颜色配置
 */
export interface ThemeColor {
  id: string;
  name: string;
  primaryColor: string;      // 主题色
  backgroundColor: string;    // 背景色
  textColor: string;         // 文字色
  accentColor: string;       // 强调色
}

/**
 * 自定义事件类型
 */
export interface CustomEventType {
  id: string;
  name: string;
  icon: string;
  color: string;
}

/**
 * 应用设置
 */
export interface AppSettings {
  theme: 'light' | 'dark' | 'auto';
  themeColorId?: string;     // 自定义主题颜色ID
  fontSize: 'small' | 'medium' | 'large';
  viewMode: ViewMode;
  defaultRecordType: RecordType;
  customAmounts?: number[];  // 自定义金额列表
  customEventTypes?: CustomEventType[];  // 自定义事件类型列表
  reciprocationGrowthRate?: number;  // 待回礼比例，默认1.0
  autoBackup: boolean;
  autoBackupFrequency?: 'daily' | 'weekly' | 'monthly';  // 备份频率
  maxBackupCount?: number;  // 最大备份数量
  lastBackupTime?: number;  // 最后备份时间
  biometricAuth: boolean;
  notificationEnabled: boolean;
  syncEnabled: boolean;
}

/**
 * 统计项接口
 */
export interface StatItem {
  type: string;
  amount: number;
  count: number;
  percentage: number;
  color: string;
}

/**
 * 金额范围接口
 */
export interface AmountRangeItem {
  min: number;
  max: number;
  label: string;
  color: string;
  count: number;
  percentage: number;
}

/**
 * 类型映射接口
 */
export interface TypeMapping {
  relative: string;
  friend: string;
  classmate: string;
  colleague: string;
  leader: string;
  neighbor: string;
  other: string;
  wedding: string;
  funeral: string;
  birthday: string;
  full_moon: string;
  graduation: string;
  moving: string;
  holiday: string;
  visit_sick: string;
}

/**
 * 事件类型统计接口
 */
export interface EventTypeStat {
  amount: number;
  count: number;
}

/**
 * 关系类型统计接口
 */
export interface RelationshipTypeStat {
  amount: number;
  count: number;
}

/**
 * 范围项接口
 */
export interface RangeItem {
  min: number;
  max: number;
  label: string;
  color: string;
}

/**
 * 统计数据项接口
 */
export interface StatDataItem {
  amount: number;
  count: number;
}

/**
 * 最近活动接口
 */
export interface RecentActivity {
  personName: string;
  eventTypeName: string;
  amount: number;
  isReceived: boolean;
  timeText: string;
  eventTime: number;
}

/**
 * 活跃度统计接口
 */
export interface ActivityStats {
  mostActivePerson: string;
  maxRecordCount: number;
  averageFrequency: string;
  mostActiveMonth: string;
}

/**
 * 请酒提醒状态枚举
 */
export enum DrinkReminderStatus {
  PENDING = 'pending',      // 待处理
  COMPLETED = 'completed',  // 已完成
  CANCELLED = 'cancelled'   // 已取消
}

/**
 * 请酒提醒实体
 */
export interface DrinkReminder {
  id: string;                    // 唯一标识
  title: string;                 // 标题
  remark?: string;               // 备注
  reminderTime: number;          // 提醒时间（时间戳，精确到秒）
  status: DrinkReminderStatus;   // 提醒状态
  createTime: number;            // 创建时间
  updateTime: number;            // 更新时间
}
