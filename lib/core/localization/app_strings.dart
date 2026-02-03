/// Hebrew strings for the application
/// All UI text must use these strings to maintain consistency
class AppStrings {
  AppStrings._();

  // App Info
  static const String appName = 'ניהול מלאי מכשירי רדיו';
  static const String appVersion = 'גרסה 1.0.0';

  // Common Actions
  static const String save = 'שמור';
  static const String cancel = 'ביטול';
  static const String delete = 'מחק';
  static const String edit = 'ערוך';
  static const String search = 'חיפוש';
  static const String filter = 'סינון';
  static const String confirm = 'אישור';
  static const String close = 'סגור';
  static const String add = 'הוסף';
  static const String remove = 'הסר';
  static const String update = 'עדכן';
  static const String submit = 'שלח';
  static const String back = 'חזור';
  static const String next = 'הבא';
  static const String previous = 'קודם';
  static const String done = 'סיום';
  static const String yes = 'כן';
  static const String no = 'לא';
  static const String ok = 'אישור';

  // Authentication
  static const String login = 'התחברות';
  static const String logout = 'התנתקות';
  static const String email = 'דואר אלקטרוני';
  static const String password = 'סיסמה';
  static const String forgotPassword = 'שכחתי סיסמה';
  static const String resetPassword = 'איפוס סיסמה';
  static const String loginButton = 'התחבר';
  static const String loginError = 'שגיאה בהתחברות';
  static const String invalidCredentials = 'דואר אלקטרוני או סיסמה שגויים';
  static const String welcome = 'ברוכים הבאים';

  // Users
  static const String users = 'משתמשים';
  static const String addUser = 'הוסף משתמש';
  static const String editUser = 'ערוך משתמש';
  static const String deleteUser = 'מחק משתמש';
  static const String fullName = 'שם מלא';
  static const String phone = 'טלפון';
  static const String role = 'תפקיד';
  static const String department = 'מחלקה';
  static const String status = 'סטטוס';
  static const String active = 'פעיל';
  static const String inactive = 'לא פעיל';

  // Roles
  static const String admin = 'מנהל';
  static const String storekeeper = 'מחסנאי';
  static const String user = 'משתמש';

  // Devices
  static const String devices = 'מכשירים';
  static const String addDevice = 'הוסף מכשיר';
  static const String editDevice = 'ערוך מכשיר';
  static const String deleteDevice = 'מחק מכשיר';
  static const String deviceId = 'מזהה מכשיר';
  static const String modelType = 'סוג דגם';
  static const String description = 'תיאור';
  static const String manufacturer = 'יצרן';
  static const String serialNumber = 'מספר סידורי';
  static const String quantity = 'כמות';
  static const String totalQuantity = 'כמות כוללת';
  static const String availableQuantity = 'כמות זמינה';
  static const String allocatedQuantity = 'כמות מוקצית';
  static const String minStockLevel = 'רמת מלאי מינימלי';
  static const String purchaseDate = 'תאריך רכישה';
  static const String purchasePrice = 'מחיר רכישה';

  // Transactions
  static const String transactions = 'תנועות';
  static const String newTransaction = 'תנועה חדשה';
  static const String transactionNumber = 'מספר תנועה';
  static const String transactionType = 'סוג תנועה';
  static const String transfer = 'העברה';
  static const String allocation = 'הקצאה';
  static const String return_ = 'החזרה';
  static const String adjustment = 'התאמה';
  static const String from = 'מאת';
  static const String to = 'אל';
  static const String pending = 'ממתין';
  static const String userSigned = 'נחתם על ידי משתמש';
  static const String photoAttached = 'תמונה צורפה';
  static const String completed = 'הושלם';
  static const String rejected = 'נדחה';
  static const String cancelled = 'בוטל';

  // Forms
  static const String signHere = 'חתום כאן';
  static const String clearSignature = 'נקה חתימה';
  static const String attachPhoto = 'צרף תמונה';
  static const String takePhoto = 'צלם תמונה';
  static const String chooseFromGallery = 'בחר מהגלריה';
  static const String signatureRequired = 'חתימה נדרשת';
  static const String photoRequired = 'תמונה נדרשת';
  static const String formIncomplete = 'יש למלא את כל השדות';

  // Notifications
  static const String notifications = 'התראות';
  static const String markAsRead = 'סמן כנקרא';
  static const String markAllAsRead = 'סמן הכל כנקרא';
  static const String noNotifications = 'אין התראות חדשות';
  static const String newTransactionPending = 'תנועה חדשה ממתינה';
  static const String transactionCompleted = 'תנועה הושלמה';
  static const String lowStockAlert = 'התראת מלאי נמוך';
  static const String deviceAssigned = 'מכשיר הוקצה';

  // Errors
  static const String error = 'שגיאה';
  static const String errorOccurred = 'אירעה שגיאה';
  static const String connectionError = 'שגיאת חיבור';
  static const String noInternetConnection = 'אין חיבור לאינטרנט';
  static const String serverError = 'שגיאת שרת';
  static const String validationError = 'שגיאת ולידציה';
  static const String unauthorized = 'אין הרשאה';
  static const String notFound = 'לא נמצא';
  static const String insufficientQuantity = 'כמות לא מספיקה';
  static const String timeout = 'חריגה מזמן המענה';

  // Success Messages
  static const String success = 'הצלחה';
  static const String savedSuccessfully = 'נשמר בהצלחה';
  static const String deletedSuccessfully = 'נמחק בהצלחה';
  static const String updatedSuccessfully = 'עודכן בהצלחה';
  static const String transactionCreated = 'תנועה נוצרה בהצלחה';
  static const String signatureSaved = 'חתימה נשמרה';
  static const String photoUploaded = 'תמונה הועלתה';

  // Validation
  static const String fieldRequired = 'שדה חובה';
  static const String invalidEmail = 'דואר אלקטרוני לא תקין';
  static const String invalidPhone = 'מספר טלפון לא תקין';
  static const String passwordTooShort = 'סיסמה קצרה מדי (מינימום 6 תווים)';
  static const String passwordsDoNotMatch = 'הסיסמאות אינן תואמות';
  static const String invalidNumber = 'מספר לא תקין';
  static const String mustBePositive = 'חייב להיות מספר חיובי';

  // Departments
  static const String departments = 'מחלקות';
  static const String it = 'IT';
  static const String security = 'אבטחה';
  static const String operations = 'תפעול';
  static const String maintenance = 'תחזוקה';

  // Reports
  static const String reports = 'דוחות';
  static const String generateReport = 'צור דוח';
  static const String exportToPdf = 'ייצא ל-PDF';
  static const String exportToCsv = 'ייצא ל-CSV';
  static const String dateRange = 'טווח תאריכים';
  static const String startDate = 'תאריך התחלה';
  static const String endDate = 'תאריך סיום';

  // Dashboard
  static const String dashboard = 'לוח בקרה';
  static const String overview = 'סקירה';
  static const String totalDevices = 'סה"כ מכשירים';
  static const String availableDevices = 'מכשירים זמינים';
  static const String allocatedDevices = 'מכשירים מוקצים';
  static const String pendingTransactions = 'תנועות ממתינות';
  static const String recentActivity = 'פעילות אחרונה';

  // Settings
  static const String settings = 'הגדרות';
  static const String profile = 'פרופיל';
  static const String changePassword = 'שינוי סיסמה';
  static const String language = 'שפה';
  static const String theme = 'ערכת נושא';
  static const String about = 'אודות';

  // Scanner
  static const String scanQrCode = 'סרוק קוד QR';
  static const String scanBarcode = 'סרוק ברקוד';
  static const String scanning = 'סורק...';
  static const String scanSuccessful = 'סריקה הצליחה';
  static const String scanFailed = 'סריקה נכשלה';

  // Date/Time
  static const String today = 'היום';
  static const String yesterday = 'אתמול';
  static const String thisWeek = 'השבוע';
  static const String thisMonth = 'החודש';
  static const String custom = 'מותאם';

  // Dialog Messages
  static const String confirmDelete = 'האם אתה בטוח שברצונך למחוק?';
  static const String confirmLogout = 'האם אתה בטוח שברצונך להתנתק?';
  static const String cannotBeUndone = 'פעולה זו לא ניתנת לביטול';

  // Loading
  static const String loading = 'טוען...';
  static const String pleaseWait = 'אנא המתן...';
  static const String processing = 'מעבד...';

  // Empty States
  static const String noData = 'אין נתונים';
  static const String noDevices = 'אין מכשירים';
  static const String noTransactions = 'אין תנועות';
  static const String noUsers = 'אין משתמשים';
  static const String noResults = 'לא נמצאו תוצאות';

  // Helper methods for plurals
  static String devicesCount(int count) {
    if (count == 1) return 'מכשיר אחד';
    if (count == 2) return 'שני מכשירים';
    return '$count מכשירים';
  }

  static String usersCount(int count) {
    if (count == 1) return 'משתמש אחד';
    if (count == 2) return 'שני משתמשים';
    return '$count משתמשים';
  }

  static String transactionsCount(int count) {
    if (count == 1) return 'תנועה אחת';
    if (count == 2) return 'שתי תנועות';
    return '$count תנועות';
  }
}
