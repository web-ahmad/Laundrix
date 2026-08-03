// lib/features/notifications/domain/entities/notification_entity.dart

import 'package:equatable/equatable.dart';

enum NotificationType {
  orderReceived,
  washingStarted,
  ironingStarted,
  readyForPickup,
  outForDelivery,
  delivered,
  paymentReminder,
  lowStock,
  payrollPaid,
  birthdayGreet,
  system;

  String get key {
    switch (this) {
      case NotificationType.orderReceived:     return 'order_received';
      case NotificationType.washingStarted:    return 'washing_started';
      case NotificationType.ironingStarted:    return 'ironing_started';
      case NotificationType.readyForPickup:    return 'ready_for_pickup';
      case NotificationType.outForDelivery:    return 'out_for_delivery';
      case NotificationType.delivered:         return 'delivered';
      case NotificationType.paymentReminder:   return 'payment_reminder';
      case NotificationType.lowStock:          return 'low_stock';
      case NotificationType.payrollPaid:       return 'payroll_paid';
      case NotificationType.birthdayGreet:     return 'birthday_greet';
      case NotificationType.system:            return 'system';
    }
  }

  static NotificationType fromKey(String key) {
    switch (key) {
      case 'order_received':   return NotificationType.orderReceived;
      case 'washing_started':  return NotificationType.washingStarted;
      case 'ironing_started':  return NotificationType.ironingStarted;
      case 'ready_for_pickup': return NotificationType.readyForPickup;
      case 'out_for_delivery': return NotificationType.outForDelivery;
      case 'delivered':        return NotificationType.delivered;
      case 'payment_reminder': return NotificationType.paymentReminder;
      case 'low_stock':        return NotificationType.lowStock;
      case 'payroll_paid':     return NotificationType.payrollPaid;
      case 'birthday_greet':   return NotificationType.birthdayGreet;
      default:                 return NotificationType.system;
    }
  }

  String get displayLabel {
    switch (this) {
      case NotificationType.orderReceived:   return 'Order Mila';
      case NotificationType.washingStarted:  return 'Washing';
      case NotificationType.ironingStarted:  return 'Ironing';
      case NotificationType.readyForPickup:  return 'Ready for Pickup';
      case NotificationType.outForDelivery:  return 'Out for Delivery';
      case NotificationType.delivered:       return 'Delivered';
      case NotificationType.paymentReminder: return 'Payment Reminder';
      case NotificationType.lowStock:        return 'Low Stock';
      case NotificationType.payrollPaid:     return 'Salary';
      case NotificationType.birthdayGreet:   return 'Birthday';
      case NotificationType.system:          return 'System';
    }
  }
}

class NotificationEntity extends Equatable {
  final String id;
  final String businessId;
  final String recipientId;
  final NotificationType type;
  final String title;
  final String body;
  final Map<String, dynamic> data;
  final bool isRead;
  final DateTime? readAt;
  final DateTime createdAt;

  const NotificationEntity({
    required this.id,
    required this.businessId,
    required this.recipientId,
    required this.type,
    required this.title,
    required this.body,
    this.data = const {},
    this.isRead = false,
    this.readAt,
    required this.createdAt,
  });

  factory NotificationEntity.fromMap(Map<String, dynamic> map) {
    return NotificationEntity(
      id:          map['id'] as String,
      businessId:  map['business_id'] as String,
      recipientId: map['recipient_id'] as String,
      type:        NotificationType.fromKey(map['type'] as String? ?? 'system'),
      title:       map['title'] as String? ?? '',
      body:        map['body'] as String? ?? '',
      data:        Map<String, dynamic>.from(map['data'] as Map? ?? {}),
      isRead:      map['is_read'] as bool? ?? false,
      readAt:      map['read_at'] != null ? DateTime.parse(map['read_at'] as String) : null,
      createdAt:   DateTime.parse(map['created_at'] as String),
    );
  }

  NotificationEntity copyWith({
    String? id,
    String? businessId,
    String? recipientId,
    NotificationType? type,
    String? title,
    String? body,
    Map<String, dynamic>? data,
    bool? isRead,
    DateTime? readAt,
    DateTime? createdAt,
  }) {
    return NotificationEntity(
      id:          id ?? this.id,
      businessId:  businessId ?? this.businessId,
      recipientId: recipientId ?? this.recipientId,
      type:        type ?? this.type,
      title:       title ?? this.title,
      body:        body ?? this.body,
      data:        data ?? this.data,
      isRead:      isRead ?? this.isRead,
      readAt:      readAt ?? this.readAt,
      createdAt:   createdAt ?? this.createdAt,
    );
  }

  @override
  List<Object?> get props => [id, recipientId, isRead];
}

/// Per-user notification channel + trigger settings
class NotificationSettings {
  final String? id;
  final String userId;
  final String businessId;

  // Channels
  final bool pushEnabled;
  final bool smsEnabled;
  final bool whatsappEnabled;

  // Trigger toggles
  final bool orderStatusEnabled;
  final bool paymentReminderEnabled;
  final bool lowStockEnabled;
  final bool payrollEnabled;
  final bool birthdayEnabled;

  // Editable template
  final String orderReadyTemplate;

  const NotificationSettings({
    this.id,
    required this.userId,
    required this.businessId,
    this.pushEnabled = true,
    this.smsEnabled = false,
    this.whatsappEnabled = true,
    this.orderStatusEnabled = true,
    this.paymentReminderEnabled = true,
    this.lowStockEnabled = true,
    this.payrollEnabled = true,
    this.birthdayEnabled = true,
    this.orderReadyTemplate =
        'Hi {{customer_name}}, aap ka order ({{order_number}}) ready hai! 👕✨ Total: Rs. {{total_amount}}. LaundryPro se shukriya!',
  });

  factory NotificationSettings.fromMap(Map<String, dynamic> map) {
    return NotificationSettings(
      id:                     map['id'] as String?,
      userId:                 map['user_id'] as String,
      businessId:             map['business_id'] as String,
      pushEnabled:            map['push_enabled'] as bool? ?? true,
      smsEnabled:             map['sms_enabled'] as bool? ?? false,
      whatsappEnabled:        map['whatsapp_enabled'] as bool? ?? true,
      orderStatusEnabled:     map['order_status_enabled'] as bool? ?? true,
      paymentReminderEnabled: map['payment_reminder_enabled'] as bool? ?? true,
      lowStockEnabled:        map['low_stock_enabled'] as bool? ?? true,
      payrollEnabled:         map['payroll_enabled'] as bool? ?? true,
      birthdayEnabled:        map['birthday_enabled'] as bool? ?? true,
      orderReadyTemplate:     map['order_ready_template'] as String? ??
          'Hi {{customer_name}}, aap ka order ({{order_number}}) ready hai! 👕✨ Total: Rs. {{total_amount}}.',
    );
  }

  Map<String, dynamic> toMap() => {
    if (id != null) 'id': id,
    'user_id':                  userId,
    'business_id':              businessId,
    'push_enabled':             pushEnabled,
    'sms_enabled':              smsEnabled,
    'whatsapp_enabled':         whatsappEnabled,
    'order_status_enabled':     orderStatusEnabled,
    'payment_reminder_enabled': paymentReminderEnabled,
    'low_stock_enabled':        lowStockEnabled,
    'payroll_enabled':          payrollEnabled,
    'birthday_enabled':         birthdayEnabled,
    'order_ready_template':     orderReadyTemplate,
    'updated_at':               DateTime.now().toIso8601String(),
  };

  NotificationSettings copyWith({
    String? id,
    String? userId,
    String? businessId,
    bool? pushEnabled,
    bool? smsEnabled,
    bool? whatsappEnabled,
    bool? orderStatusEnabled,
    bool? paymentReminderEnabled,
    bool? lowStockEnabled,
    bool? payrollEnabled,
    bool? birthdayEnabled,
    String? orderReadyTemplate,
  }) {
    return NotificationSettings(
      id:                     id ?? this.id,
      userId:                 userId ?? this.userId,
      businessId:             businessId ?? this.businessId,
      pushEnabled:            pushEnabled ?? this.pushEnabled,
      smsEnabled:             smsEnabled ?? this.smsEnabled,
      whatsappEnabled:        whatsappEnabled ?? this.whatsappEnabled,
      orderStatusEnabled:     orderStatusEnabled ?? this.orderStatusEnabled,
      paymentReminderEnabled: paymentReminderEnabled ?? this.paymentReminderEnabled,
      lowStockEnabled:        lowStockEnabled ?? this.lowStockEnabled,
      payrollEnabled:         payrollEnabled ?? this.payrollEnabled,
      birthdayEnabled:        birthdayEnabled ?? this.birthdayEnabled,
      orderReadyTemplate:     orderReadyTemplate ?? this.orderReadyTemplate,
    );
  }
}
