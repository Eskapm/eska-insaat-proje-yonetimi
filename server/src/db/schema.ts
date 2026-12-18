import { sql } from "drizzle-orm";
import { pgTable, text, varchar, decimal, date, timestamp, integer, jsonb } from "drizzle-orm/pg-core";
import { createInsertSchema } from "drizzle-zod";
import { z } from "zod";

// İş Grupları enum
export const isGrubuEnum = [
  "Kaba İmalat",
  "İnce İmalat",
  "Mekanik Tesisat",
  "Elektrik Tesisat",
  "Çevre Düzenlemesi ve Altyapı",
  "Genel Giderler ve Endirekt Giderler"
] as const;

// Rayiç Grupları enum
export const rayicGrubuEnum = [
  "Malzeme",
  "İşçilik",
  "Makine Ekipman",
  "Paket",
  "Genel Giderler ve Endirekt Giderler"
] as const;

// Proje durumları
export const projectStatusEnum = ["Planlama", "Devam Ediyor", "Tamamlandı", "Askıda"] as const;

// Görev durumları
export const taskStatusEnum = ["Beklemede", "Devam Ediyor", "Tamamlandı", "İptal"] as const;

// İşlem tipleri
export const transactionTypeEnum = ["Gelir", "Gider"] as const;

// Fatura tipleri
export const invoiceTypeEnum = ["Alış", "Satış"] as const;

// Fatura durumları
export const invoiceStatusEnum = ["Ödenmedi", "Kısmi Ödendi", "Ödendi"] as const;

// Sözleşme tipleri
export const contractTypeEnum = ["Anahtar Teslim", "Maliyet + Kar", "Birim Fiyatlı"] as const;

// Sözleşme durumları
export const contractStatusEnum = ["Taslak", "Aktif", "Tamamlandı", "İptal"] as const;

// Sözleşme tarafı türleri
export const contractPartyTypeEnum = ["Müşteri", "Taşeron/Tedarikçi"] as const;

// Ödeme yöntemleri
export const paymentMethodEnum = ["Nakit", "Havale/EFT", "Çek", "Kredi Kartı"] as const;

// KDV oranları
export const vatRateEnum = [0, 1, 10, 20] as const;

// Ödeme planı durumları
export const paymentPlanStatusEnum = ["Bekliyor", "Ödendi", "Gecikmiş", "İptal"] as const;

// Döküman kategorileri
export const documentCategoryEnum = [
  "Sözleşme",
  "Proje",
  "Hakediş",
  "Fatura",
  "Teknik Çizim",
  "Fotoğraf",
  "Rapor",
  "Diğer",
] as const;

// Hakediş durumları
export const progressPaymentStatusEnum = ["Bekliyor", "Kısmi Ödendi", "Ödendi"] as const;

// Bütçe kalemi durumları
export const budgetItemStatusEnum = ["Başlamadı", "Devam Ediyor", "Tamamlandı"] as const;

// Kullanıcı rolleri — "staff": şirket personeli (tam erişim), "customer": kısıtlı,
// yalnızca kendi proje(ler)ine ve izin verilen modüllere salt-okunur erişimi olan müşteri hesabı.
export const userRoleEnum = ["staff", "customer"] as const;

// Müşteri hesaplarına açılabilecek modüller (salt okunur + yorum yazabilir).
// Gelir/Gider gibi dahili finansal defterler bilinçli olarak dışarıda bırakıldı.
export const customerModuleKeys = [
  "puantaj",
  "santiye_defteri",
  "hakedis",
  "faturalar",
  "butce",
  "is_programi",
] as const;
export type CustomerModuleKey = (typeof customerModuleKeys)[number];

// Projeler tablosu
export const projects = pgTable("projects", {
  id: varchar("id").primaryKey().default(sql`gen_random_uuid()`),
  name: text("name").notNull(),
  location: text("location"),
  area: decimal("area", { precision: 10, scale: 2 }),
  startDate: date("start_date"),
  endDate: date("end_date"),
  status: text("status").notNull().default("Planlama"),
  description: text("description"),
  notes: text("notes"),
  customerId: varchar("customer_id"),
  contractId: varchar("contract_id"), // Bağlı sözleşme (bkz. contracts tablosu)
  contractType: text("contract_type"),
  contractAmount: decimal("contract_amount", { precision: 15, scale: 2 }),
  profitMargin: decimal("profit_margin", { precision: 5, scale: 2 }),
  advancePayment: decimal("advance_payment", { precision: 15, scale: 2 }).default("0"),
  advanceDeductionRate: decimal("advance_deduction_rate", { precision: 5, scale: 2 }),
  createdAt: timestamp("created_at").defaultNow(),
});

export const insertProjectSchema = createInsertSchema(projects).omit({
  id: true,
  createdAt: true,
});

export type InsertProject = z.infer<typeof insertProjectSchema>;
export type Project = typeof projects.$inferSelect;

// İletişim kişisi tipi (müşteri/taşeron firmalarının birden çok yetkilisi için)
export interface ContactPerson {
  name: string;
  phone?: string;
  email?: string;
  title?: string; // Ünvan (Müdür, Şef, vb.)
}

const contactPersonSchema = z.object({
  name: z.string(),
  phone: z.string().optional(),
  email: z.string().optional(),
  title: z.string().optional(),
});

// Müşteriler tablosu
export const customers = pgTable("customers", {
  id: varchar("id").primaryKey().default(sql`gen_random_uuid()`),
  name: text("name").default(""),
  companyName: text("company_name"),
  contactPerson: text("contact_person"),
  phone: text("phone"),
  email: text("email"),
  address: text("address"),
  contacts: jsonb("contacts").$type<ContactPerson[]>().default([]),
  createdAt: timestamp("created_at").defaultNow(),
});

const baseInsertCustomerSchema = createInsertSchema(customers).omit({
  id: true,
  createdAt: true,
});

export const insertCustomerObjectSchema = baseInsertCustomerSchema.extend({
  name: z.string().optional().default(""),
  companyName: z.string().optional().default(""),
  contacts: z.array(contactPersonSchema).optional().default([]),
});

export const insertCustomerSchema = insertCustomerObjectSchema.refine(
  (data) => (data.name && data.name.trim().length > 0) || (data.companyName && data.companyName.trim().length > 0),
  {
    message: "Ad Soyad veya Firma Adı alanlarından en az biri doldurulmalıdır",
    path: ["name"],
  }
);

export type InsertCustomer = z.infer<typeof insertCustomerSchema>;
export type Customer = typeof customers.$inferSelect;

// Taşeronlar tablosu
export const subcontractors = pgTable("subcontractors", {
  id: varchar("id").primaryKey().default(sql`gen_random_uuid()`),
  name: text("name").notNull(),
  contactPerson: text("contact_person"),
  phone: text("phone"),
  email: text("email"),
  address: text("address"),
  specialty: text("specialty"),
  contacts: jsonb("contacts").$type<ContactPerson[]>().default([]),
  createdAt: timestamp("created_at").defaultNow(),
});

export const insertSubcontractorSchema = createInsertSchema(subcontractors)
  .omit({
    id: true,
    createdAt: true,
  })
  .extend({
    contacts: z.array(contactPersonSchema).optional().default([]),
  });

export type InsertSubcontractor = z.infer<typeof insertSubcontractorSchema>;
export type Subcontractor = typeof subcontractors.$inferSelect;

// Gelir/Gider işlemleri tablosu
export const transactions = pgTable("transactions", {
  id: varchar("id").primaryKey().default(sql`gen_random_uuid()`),
  projectId: varchar("project_id").notNull(),
  type: text("type").notNull(),
  amount: decimal("amount", { precision: 12, scale: 2 }).notNull(),
  date: date("date").notNull(),
  description: text("description"),
  isGrubu: text("is_grubu").notNull(),
  rayicGrubu: text("rayic_grubu").notNull(),
  invoiceNumber: text("invoice_number"),
  progressPaymentId: varchar("progress_payment_id"), // Hangi hakedişin gider havuzuna dahil edildiği
  customerId: varchar("customer_id"), // Gelir işlemi için müşteri
  subcontractorId: varchar("subcontractor_id"), // Gider işlemi için taşeron/tedarikçi
  incomeKind: text("income_kind"), // Gelir türü (örn. "Hakediş Ödemesi")
  expenseKind: text("expense_kind"), // Gider türü (örn. "Malzeme Alımı")
  linkedProgressPaymentId: varchar("linked_progress_payment_id"), // Bu gelirin tahsilat olarak bağlı olduğu hakediş
  createdAt: timestamp("created_at").defaultNow(),
});

export const insertTransactionSchema = createInsertSchema(transactions).omit({
  id: true,
  createdAt: true,
});

export type InsertTransaction = z.infer<typeof insertTransactionSchema>;
export type Transaction = typeof transactions.$inferSelect;

// Extended type for transactions with project information
export interface TransactionWithProject extends Transaction {
  projectName: string;
}

// Faturalar tablosu
export const invoices = pgTable("invoices", {
  id: varchar("id").primaryKey().default(sql`gen_random_uuid()`),
  invoiceNumber: text("invoice_number").notNull(),
  type: text("type").notNull(), // Alış veya Satış
  projectId: varchar("project_id"), // Optional - fatura bir projeye bağlı olabilir
  customerId: varchar("customer_id"), // Satış faturası için müşteri
  subcontractorId: varchar("subcontractor_id"), // Alış faturası için taşeron
  date: date("date").notNull(),
  dueDate: date("due_date"), // Vade tarihi
  subtotal: decimal("subtotal", { precision: 12, scale: 2 }).notNull(), // KDV hariç tutar
  taxRate: decimal("tax_rate", { precision: 5, scale: 2 }).notNull().default("20"), // KDV oranı (%)
  taxAmount: decimal("tax_amount", { precision: 12, scale: 2 }).notNull(), // KDV tutarı
  total: decimal("total", { precision: 12, scale: 2 }).notNull(), // KDV dahil toplam
  status: text("status").notNull().default("Ödenmedi"), // Ödeme durumu
  paidAmount: decimal("paid_amount", { precision: 12, scale: 2 }).default("0"), // Ödenen tutar
  description: text("description"),
  notes: text("notes"),
  createdAt: timestamp("created_at").defaultNow(),
});

export const insertInvoiceSchema = createInsertSchema(invoices).omit({
  id: true,
  createdAt: true,
});

export type InsertInvoice = z.infer<typeof insertInvoiceSchema>;
export type Invoice = typeof invoices.$inferSelect;

// İş programı görevleri tablosu
export const tasks = pgTable("tasks", {
  id: varchar("id").primaryKey().default(sql`gen_random_uuid()`),
  projectId: varchar("project_id"), // Nullable - görev projeye bağlı olmayabilir
  title: text("title").notNull(),
  description: text("description"),
  startDate: date("start_date"),
  dueDate: date("due_date"),
  status: text("status").notNull().default("Beklemede"), // Beklemede, Devam Ediyor, Tamamlandı, İptal
  priority: text("priority").default("Orta"), // Düşük, Orta, Yüksek, Acil
  progress: integer("progress").notNull().default(0), // 0-100 arası ilerleme yüzdesi
  assignedTo: text("assigned_to"),
  checklist: jsonb("checklist").default(sql`'[]'::jsonb`), // Alt görevler [{id: string, text: string, completed: boolean}]
  createdAt: timestamp("created_at").defaultNow(),
});

export const taskPriorityEnum = ["Düşük", "Orta", "Yüksek", "Acil"] as const;

export const insertTaskSchema = createInsertSchema(tasks).omit({
  id: true,
  createdAt: true,
});

export type InsertTask = z.infer<typeof insertTaskSchema>;
export type Task = typeof tasks.$inferSelect;

// Checklist item type
export interface ChecklistItem {
  id: string;
  text: string;
  completed: boolean;
}

// Bütçe kalemleri tablosu
export const budgetItems = pgTable("budget_items", {
  id: varchar("id").primaryKey().default(sql`gen_random_uuid()`),
  projectId: varchar("project_id").notNull(),
  name: text("name").notNull(),
  description: text("description"),
  quantity: decimal("quantity", { precision: 10, scale: 2 }).notNull(),
  unit: text("unit").notNull(),
  unitPrice: decimal("unit_price", { precision: 12, scale: 2 }).notNull(),
  isGrubu: text("is_grubu").notNull(),
  rayicGrubu: text("rayic_grubu").notNull(),
  startDate: date("start_date"),
  endDate: date("end_date"),
  status: text("status").notNull().default("Başlamadı"),
  progress: integer("progress").notNull().default(0), // 0-100 arası yüzde
  actualQuantity: decimal("actual_quantity", { precision: 10, scale: 2 }),
  actualUnitPrice: decimal("actual_unit_price", { precision: 12, scale: 2 }),
  createdAt: timestamp("created_at").defaultNow(),
});

export const insertBudgetItemSchema = createInsertSchema(budgetItems).omit({
  id: true,
  createdAt: true,
});

export type InsertBudgetItem = z.infer<typeof insertBudgetItemSchema>;
export type BudgetItem = typeof budgetItems.$inferSelect;

// Sözleşmeler tablosu
export const contracts = pgTable("contracts", {
  id: varchar("id").primaryKey().default(sql`gen_random_uuid()`),
  projectId: varchar("project_id").notNull(),
  partyType: text("party_type").notNull().default("Müşteri"), // Müşteri veya Taşeron/Tedarikçi
  relatedPartyId: varchar("related_party_id"), // Müşteri veya Taşeron ID'si
  contractNumber: text("contract_number"),
  title: text("title").notNull(),
  contractType: text("contract_type"), // Anahtar Teslim, Maliyet + Kar, Birim Fiyatlı
  totalAmount: decimal("total_amount", { precision: 15, scale: 2 }).notNull(),
  startDate: date("start_date"),
  endDate: date("end_date"),
  signDate: date("sign_date"),
  status: text("status").notNull().default("Taslak"),
  advancePaymentRate: decimal("advance_payment_rate", { precision: 5, scale: 2 }).default("0"),
  advanceDeductionRate: decimal("advance_deduction_rate", { precision: 5, scale: 2 }).default("0"),
  retentionRate: decimal("retention_rate", { precision: 5, scale: 2 }).default("0"),
  profitMargin: decimal("profit_margin", { precision: 5, scale: 2 }).default("0"),
  paymentMethod: text("payment_method"),
  description: text("description"),
  terms: text("terms"), // Sözleşme maddeleri
  notes: text("notes"),
  // Birim Fiyatlı sözleşme için ek alanlar
  isInvoiced: text("is_invoiced").default("false"),
  vatRate: integer("vat_rate").default(20),
  subtotal: decimal("subtotal", { precision: 15, scale: 2 }).default("0"),
  vatAmount: decimal("vat_amount", { precision: 15, scale: 2 }).default("0"),
  createdAt: timestamp("created_at").defaultNow(),
});

export const insertContractSchema = createInsertSchema(contracts).omit({
  id: true,
  createdAt: true,
});

export type InsertContract = z.infer<typeof insertContractSchema>;
export type Contract = typeof contracts.$inferSelect;

// Sözleşme iş kalemleri (Birim Fiyatlı sözleşmeler için)
export const contractLineItems = pgTable("contract_line_items", {
  id: varchar("id").primaryKey().default(sql`gen_random_uuid()`),
  contractId: varchar("contract_id").notNull(),
  sequenceNo: integer("sequence_no").notNull(),
  itemName: text("item_name").notNull(),
  unit: text("unit").notNull(),
  quantity: decimal("quantity", { precision: 15, scale: 3 }).notNull(),
  unitPrice: decimal("unit_price", { precision: 15, scale: 2 }).notNull(),
  total: decimal("total", { precision: 15, scale: 2 }).notNull(),
  createdAt: timestamp("created_at").defaultNow(),
});

export const insertContractLineItemSchema = createInsertSchema(contractLineItems).omit({
  id: true,
  createdAt: true,
});

export type InsertContractLineItem = z.infer<typeof insertContractLineItemSchema>;
export type ContractLineItem = typeof contractLineItems.$inferSelect;

// Ödeme planı tablosu
export const paymentPlans = pgTable("payment_plans", {
  id: varchar("id").primaryKey().default(sql`gen_random_uuid()`),
  projectId: varchar("project_id").notNull(),
  contractId: varchar("contract_id"), // Opsiyonel sözleşme bağlantısı
  title: text("title").notNull(),
  type: text("type").notNull(), // Gelir veya Gider
  plannedAmount: decimal("planned_amount", { precision: 15, scale: 2 }).notNull(),
  actualAmount: decimal("actual_amount", { precision: 15, scale: 2 }).default("0"),
  plannedDate: date("planned_date").notNull(),
  actualDate: date("actual_date"),
  status: text("status").notNull().default("Bekliyor"),
  description: text("description"),
  transactionId: varchar("transaction_id"), // Gerçekleşen ödeme ile bağlantı
  createdAt: timestamp("created_at").defaultNow(),
});

export const insertPaymentPlanSchema = createInsertSchema(paymentPlans).omit({
  id: true,
  createdAt: true,
});

export type InsertPaymentPlan = z.infer<typeof insertPaymentPlanSchema>;
export type PaymentPlan = typeof paymentPlans.$inferSelect;

// Dökümanlar tablosu
export const documents = pgTable("documents", {
  id: varchar("id").primaryKey().default(sql`gen_random_uuid()`),
  projectId: varchar("project_id").notNull(),
  name: text("name").notNull(),
  category: text("category").notNull().default("Diğer"),
  fileUrl: text("file_url").notNull(),
  fileType: text("file_type"),
  fileSize: integer("file_size"),
  description: text("description"),
  uploadedBy: varchar("uploaded_by"),
  createdAt: timestamp("created_at").defaultNow(),
});

export const insertDocumentSchema = createInsertSchema(documents).omit({
  id: true,
  createdAt: true,
});

export type InsertDocument = z.infer<typeof insertDocumentSchema>;
export type Document = typeof documents.$inferSelect;

export const users = pgTable("users", {
  id: varchar("id").primaryKey().default(sql`gen_random_uuid()`),
  username: text("username").notNull().unique(),
  password: text("password").notNull(),
  fullName: text("full_name"),
  email: text("email"),
  companyName: text("company_name"),
  country: text("country"),
  city: text("city"),
  role: text("role").notNull().default("staff"), // staff | customer
  customerId: varchar("customer_id"), // role=customer için bağlı olduğu Müşteri kaydı
  visibleModules: jsonb("visible_modules").default(sql`'[]'::jsonb`), // role=customer için görebileceği modüller
  createdAt: timestamp("created_at").defaultNow(),
});

export const insertUserSchema = createInsertSchema(users).pick({
  username: true,
  password: true,
  fullName: true,
  email: true,
  companyName: true,
  country: true,
  city: true,
});

export type InsertUser = z.infer<typeof insertUserSchema>;
export type NewUser = typeof users.$inferInsert;
export type User = typeof users.$inferSelect;

// Public user type (without password) - safe to send to client
export type PublicUser = Omit<User, "password">;

// Takım Yönetimi ekranından yeni personel veya müşteri hesabı oluşturma/güncelleme girdisi
export const teamMemberInputSchema = z.object({
  username: z.string().trim().min(3).max(64),
  password: z.string().min(8).max(200),
  fullName: z.string().trim().min(1).max(200),
  email: z.string().trim().email().max(200).optional().or(z.literal("")),
  role: z.enum(userRoleEnum),
  customerId: z.string().trim().min(1).optional().nullable(),
  visibleModules: z.array(z.enum(customerModuleKeys)).optional(),
});

export const teamMemberUpdateSchema = teamMemberInputSchema.partial();

export type TeamMemberInput = z.infer<typeof teamMemberInputSchema>;
export type TeamMemberUpdate = z.infer<typeof teamMemberUpdateSchema>;

// Proje Yorumları — müşterilerin kendi projelerine öneri/açıklama yazabildiği,
// personelin de görebildiği paylaşılan not akışı.
export const projectComments = pgTable("project_comments", {
  id: varchar("id").primaryKey().default(sql`gen_random_uuid()`),
  projectId: varchar("project_id").notNull(),
  authorId: varchar("author_id").notNull(),
  authorName: text("author_name").notNull(),
  authorRole: text("author_role").notNull(),
  body: text("body").notNull(),
  createdAt: timestamp("created_at").defaultNow(),
});

export const insertProjectCommentSchema = createInsertSchema(projectComments).omit({
  id: true,
  authorId: true,
  authorName: true,
  authorRole: true,
  createdAt: true,
});

export type InsertProjectComment = z.infer<typeof insertProjectCommentSchema>;
export type ProjectComment = typeof projectComments.$inferSelect;

// Puantaj (Günlük işçi çalışma kayıtları) tablosu
export const timesheets = pgTable("timesheets", {
  id: varchar("id").primaryKey().default(sql`gen_random_uuid()`),
  projectId: varchar("project_id").notNull(),
  subcontractorId: varchar("subcontractor_id"),
  date: date("date").notNull(),
  isGrubu: text("is_grubu").notNull(),
  workerCount: integer("worker_count").notNull(),
  hours: decimal("hours", { precision: 5, scale: 2 }).notNull(),
  notes: text("notes"),
  createdAt: timestamp("created_at").defaultNow(),
});

export const insertTimesheetSchema = createInsertSchema(timesheets).omit({
  id: true,
  createdAt: true,
});

export type InsertTimesheet = z.infer<typeof insertTimesheetSchema>;
export type Timesheet = typeof timesheets.$inferSelect;

// Şantiye Defteri (Günlük şantiye raporları) tablosu
export const siteDiary = pgTable("site_diary", {
  id: varchar("id").primaryKey().default(sql`gen_random_uuid()`),
  projectId: varchar("project_id").notNull(),
  date: date("date").notNull(),
  weather: text("weather"),
  workDone: text("work_done").notNull(),
  materialsUsed: text("materials_used"),
  totalWorkers: integer("total_workers"),
  totalHours: decimal("total_hours", { precision: 6, scale: 2 }), // Puantaj kayıtlarından otomatik toplanır
  issues: text("issues"),
  notes: text("notes"),
  createdAt: timestamp("created_at").defaultNow(),
});

export const insertSiteDiarySchema = createInsertSchema(siteDiary).omit({
  id: true,
  createdAt: true,
});

export type InsertSiteDiary = z.infer<typeof insertSiteDiarySchema>;
export type SiteDiary = typeof siteDiary.$inferSelect;

// Hakediş (Progress Payments) tablosu
export const progressPayments = pgTable("progress_payments", {
  id: varchar("id").primaryKey().default(sql`gen_random_uuid()`),
  projectId: varchar("project_id").notNull(),
  paymentNumber: integer("payment_number").notNull(),
  date: date("date").notNull(),
  description: text("description").notNull(),
  workCompleted: text("work_completed"),
  transactionIds: jsonb("transaction_ids").default(sql`'[]'::jsonb`), // Seçilen gider transaction ID'leri
  amount: decimal("amount", { precision: 15, scale: 2 }).notNull(),
  contractorFeeRate: decimal("contractor_fee_rate", { precision: 5, scale: 2 }).default("0"),
  grossAmount: decimal("gross_amount", { precision: 15, scale: 2 }),
  advanceDeductionRate: decimal("advance_deduction_rate", { precision: 5, scale: 2 }).default("0"),
  advanceDeduction: decimal("advance_deduction", { precision: 15, scale: 2 }).default("0"),
  netPayment: decimal("net_payment", { precision: 15, scale: 2 }),
  receivedAmount: decimal("received_amount", { precision: 15, scale: 2 }).default("0"),
  status: text("status").notNull().default("Bekliyor"),
  customerId: varchar("customer_id"), // Tahsilat faturası hangi müşteriye kesilecek (boşsa projenin müşterisi kullanılır)
  linkedTransactionId: varchar("linked_transaction_id"), // Onaylandığında otomatik oluşturulan tahsilat işlemi
  dueDate: date("due_date"),
  notes: text("notes"),
  createdAt: timestamp("created_at").defaultNow(),
});

export const insertProgressPaymentSchema = createInsertSchema(progressPayments).omit({
  id: true,
  createdAt: true,
});

export type InsertProgressPayment = z.infer<typeof insertProgressPaymentSchema>;
export type ProgressPayment = typeof progressPayments.$inferSelect;
