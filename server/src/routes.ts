import type { Express, Request, Response, NextFunction } from "express";
import { createServer, type Server } from "http";
import path from "path";
import fs from "fs";
import crypto from "crypto";
import multer from "multer";
import express from "express";
import { storage } from "./storage";
import { setupAuth, hashPassword } from "./auth";
import {
  insertProjectSchema,
  insertCustomerSchema,
  insertCustomerObjectSchema,
  insertSubcontractorSchema,
  insertTransactionSchema,
  insertSiteDiarySchema,
  insertTimesheetSchema,
  insertInvoiceSchema,
  insertProgressPaymentSchema,
  insertTaskSchema,
  insertBudgetItemSchema,
  insertProjectCommentSchema,
  insertContractSchema,
  insertContractLineItemSchema,
  insertPaymentPlanSchema,
  insertDocumentSchema,
  teamMemberInputSchema,
  teamMemberUpdateSchema,
  type InsertProgressPayment,
  type CustomerModuleKey,
  type User,
} from "./db/schema";
import { ZodError, z } from "zod";
import { computeProgressPayment, calculateRemainingAdvance, type TransactionAmount } from "./lib/hakedis";

// Sözleşme/döküman dosyaları için yükleme dizini ve multer yapılandırması.
const uploadDir = path.join(process.cwd(), "uploads");
if (!fs.existsSync(uploadDir)) {
  fs.mkdirSync(uploadDir, { recursive: true });
}

const upload = multer({
  storage: multer.diskStorage({
    destination: (_req, _file, cb) => cb(null, uploadDir),
    filename: (_req, file, cb) => {
      const uniqueSuffix = `${Date.now()}-${crypto.randomBytes(8).toString("hex")}`;
      cb(null, `${uniqueSuffix}${path.extname(file.originalname)}`);
    },
  }),
  limits: { fileSize: 50 * 1024 * 1024 },
});

// Hakediş brüt/net tutarları artık istemciden gelen değerlerle değil,
// sunucuda yeniden hesaplanan değerlerle kaydedilir (bkz. lib/hakedis.ts) —
// bu alanlar istemciden kabul edilmez.
const progressPaymentInputSchema = insertProgressPaymentSchema.omit({
  amount: true,
  grossAmount: true,
  advanceDeduction: true,
  netPayment: true,
  receivedAmount: true,
  linkedTransactionId: true,
});

async function buildProgressPaymentValues(
  parsed: Record<string, unknown> & { projectId: string },
  excludePaymentId?: string,
): Promise<InsertProgressPayment> {
  const project = await storage.getProject(parsed.projectId);
  if (!project) {
    throw new Error("PROJECT_NOT_FOUND");
  }

  const transactionIds = ((parsed.transactionIds as string[] | undefined) ?? []) as string[];
  const allTransactions = await storage.getTransactions();
  const selectedTransactions: TransactionAmount[] = allTransactions
    .filter((t) => transactionIds.includes(t.id))
    .map((t) => ({ id: t.id, type: t.type, amount: t.amount }));

  const allPayments = await storage.getProgressPayments();
  const usedAdvance = allPayments
    .filter((p) => p.projectId === parsed.projectId && p.id !== excludePaymentId)
    .reduce((sum, p) => sum + Number(p.advanceDeduction ?? 0), 0);

  const remainingAdvance = calculateRemainingAdvance({
    totalAdvance: Number(project.advancePayment ?? 0),
    usedAdvance,
  });

  const result = computeProgressPayment({
    selectedTransactions,
    contractorFeeRate: Number(parsed.contractorFeeRate ?? 0),
    advanceDeductionRate: Number(parsed.advanceDeductionRate ?? 0),
    remainingAdvance,
  });

  return {
    ...parsed,
    amount: result.amount.toFixed(2),
    grossAmount: result.grossAmount.toFixed(2),
    advanceDeductionRate: result.advanceDeductionRate.toFixed(2),
    advanceDeduction: result.advanceDeduction.toFixed(2),
    netPayment: result.netPayment.toFixed(2),
    receivedAmount: result.receivedAmount.toFixed(2),
  } as InsertProgressPayment;
}

// Hakediş tahsilatlarını güncelle (linkedProgressPaymentId'ye bağlı gelir işlemlerinden) —
// bir hakedişe bağlanan gelir işlemleri (onay ile veya elle) her oluşturulduğunda/
// güncellendiğinde/silindiğinde hakedişin receivedAmount/status alanları otomatik yeniden hesaplanır.
async function updateProgressPaymentFromLinkedTransactions(progressPaymentId: string) {
  try {
    const payment = await storage.getProgressPayment(progressPaymentId);
    if (!payment) return;

    const allTransactions = await storage.getTransactions();
    const linkedIncomes = allTransactions.filter(
      (t) => t.linkedProgressPaymentId === progressPaymentId && t.type === "Gelir",
    );
    const totalReceived = linkedIncomes.reduce((sum, t) => sum + parseFloat((t.amount as string) || "0"), 0);
    const netPayment = parseFloat((payment.netPayment as string) || (payment.amount as string) || "0");

    let status: "Bekliyor" | "Kısmi Ödendi" | "Ödendi";
    if (totalReceived <= 0) {
      status = "Bekliyor";
    } else if (totalReceived >= netPayment) {
      status = "Ödendi";
    } else {
      status = "Kısmi Ödendi";
    }

    await storage.updateProgressPayment(progressPaymentId, {
      receivedAmount: totalReceived.toFixed(2),
      status,
    });
  } catch (error) {
    console.error("Hakediş tahsilat güncellemesi hatası:", error);
  }
}

function normalizeDiaryDate(date: string | Date): string {
  return typeof date === "string" ? date.split("T")[0] : date.toISOString().slice(0, 10);
}

// Puantaj kaydı eklendiğinde/değiştiğinde/silindiğinde o proje+tarihe ait şantiye defteri
// girişinin toplam işçi sayısı ve toplam saat alanlarını otomatik yeniden hesaplar.
async function updateSiteDiaryFromTimesheets(projectId: string, date: string | Date) {
  try {
    const normalizedDate = normalizeDiaryDate(date);
    const entry = await storage.getSiteDiaryByProjectAndDate(projectId, normalizedDate);
    if (!entry) return;
    const totalWorkers = await storage.getTimesheetWorkerCount(projectId, normalizedDate);
    const totalHours = await storage.getTimesheetTotalHours(projectId, normalizedDate);
    await storage.updateSiteDiaryEntry(entry.id, {
      totalWorkers: totalWorkers || 0,
      totalHours: totalHours || "0",
    });
  } catch (error) {
    console.error("Şantiye defteri güncellenirken hata:", error);
  }
}

// Authentication middleware - Giriş yapmayan kullanıcıları engeller
function requireAuth(req: Request, res: Response, next: NextFunction) {
  if (!req.isAuthenticated()) {
    return res.status(401).send("Giriş yapmanız gerekiyor");
  }
  next();
}

// Sadece personel (role !== "customer") erişebilir — tüm yazma uçları ve
// müşterilere hiç açılmayan varlıklar (müşteriler, taşeronlar, gelir/gider) bununla korunur.
function requireStaff(req: Request, res: Response, next: NextFunction) {
  if (!req.isAuthenticated()) {
    return res.status(401).send("Giriş yapmanız gerekiyor");
  }
  if ((req.user as User).role === "customer") {
    return res.status(403).send("Bu işlem için yetkiniz yok");
  }
  next();
}

// Müşteri hesabının görebileceği proje id'leri — kendi Customer kaydına bağlı projeler.
async function customerProjectIds(user: User): Promise<Set<string>> {
  if (!user.customerId) return new Set();
  const allProjects = await storage.getProjects();
  return new Set(allProjects.filter((p) => p.customerId === user.customerId).map((p) => p.id));
}

// Personel için her zaman geçer; müşteri için sadece kendisine açılan modüllerde geçer.
function allowCustomerModule(moduleKey: CustomerModuleKey) {
  return (req: Request, res: Response, next: NextFunction) => {
    if (!req.isAuthenticated()) {
      return res.status(401).send("Giriş yapmanız gerekiyor");
    }
    const user = req.user as User;
    if (user.role !== "customer") {
      return next();
    }
    const visibleModules = Array.isArray(user.visibleModules) ? (user.visibleModules as string[]) : [];
    if (!visibleModules.includes(moduleKey)) {
      return res.status(403).send("Bu modüle erişiminiz yok");
    }
    next();
  };
}

function stripPassword(user: User) {
  const { password: _password, ...rest } = user;
  return rest;
}

export async function registerRoutes(app: Express): Promise<Server> {
  // Setup authentication routes: /api/register, /api/login, /api/logout, /api/user
  setupAuth(app);

  // Yüklenen sözleşme/döküman dosyalarını statik olarak sun.
  app.use("/uploads", express.static(uploadDir));

  // Project routes
  app.get("/api/projects", requireAuth, async (req, res) => {
    try {
      const projects = await storage.getProjects();
      const user = req.user as User;
      if (user.role === "customer") {
        const allowedIds = await customerProjectIds(user);
        return res.json(projects.filter((p) => allowedIds.has(p.id)));
      }
      res.json(projects);
    } catch (error) {
      res.status(500).send("Projeler yüklenirken hata oluştu");
    }
  });

  app.get("/api/projects/:id", requireAuth, async (req, res) => {
    try {
      const project = await storage.getProject(req.params.id);
      if (!project) {
        return res.status(404).send("Proje bulunamadı");
      }
      const user = req.user as User;
      if (user.role === "customer") {
        const allowedIds = await customerProjectIds(user);
        if (!allowedIds.has(project.id)) {
          return res.status(403).send("Bu projeye erişiminiz yok");
        }
      }
      res.json(project);
    } catch (error) {
      res.status(500).send("Proje yüklenirken hata oluştu");
    }
  });

  app.post("/api/projects", requireStaff, async (req, res) => {
    try {
      const validatedData = insertProjectSchema.parse(req.body);
      const project = await storage.createProject(validatedData);
      res.status(201).json(project);
    } catch (error: any) {
      if (error instanceof ZodError) {
        return res.status(400).send(error.message || "Geçersiz proje verisi");
      }
      res.status(500).send("Proje oluşturulurken hata oluştu");
    }
  });

  app.patch("/api/projects/:id", requireStaff, async (req, res) => {
    try {
      const validatedData = insertProjectSchema.partial().parse(req.body);
      const project = await storage.updateProject(req.params.id, validatedData);
      if (!project) {
        return res.status(404).send("Proje bulunamadı");
      }
      res.json(project);
    } catch (error: any) {
      if (error instanceof ZodError) {
        return res.status(400).send(error.message || "Geçersiz proje verisi");
      }
      res.status(500).send("Proje güncellenirken hata oluştu");
    }
  });

  app.delete("/api/projects/:id", requireStaff, async (req, res) => {
    try {
      const success = await storage.deleteProject(req.params.id);
      if (!success) {
        return res.status(404).send("Proje bulunamadı");
      }
      res.sendStatus(204);
    } catch (error) {
      res.status(500).send("Proje silinirken hata oluştu");
    }
  });

  // Customer routes
  app.get("/api/customers", requireStaff, async (req, res) => {
    try {
      const customers = await storage.getCustomers();
      res.json(customers);
    } catch (error) {
      res.status(500).send("Müşteriler yüklenirken hata oluştu");
    }
  });

  app.post("/api/customers", requireStaff, async (req, res) => {
    try {
      const validatedData = insertCustomerSchema.parse(req.body);
      const customer = await storage.createCustomer(validatedData);
      res.status(201).json(customer);
    } catch (error: any) {
      if (error instanceof ZodError) {
        return res.status(400).send(error.message || "Geçersiz müşteri verisi");
      }
      res.status(500).send("Müşteri oluşturulurken hata oluştu");
    }
  });

  app.patch("/api/customers/:id", requireStaff, async (req, res) => {
    try {
      const validatedData = insertCustomerObjectSchema.partial().parse(req.body);
      const customer = await storage.updateCustomer(req.params.id, validatedData);
      if (!customer) {
        return res.status(404).send("Müşteri bulunamadı");
      }
      res.json(customer);
    } catch (error: any) {
      if (error instanceof ZodError) {
        return res.status(400).send(error.message || "Geçersiz müşteri verisi");
      }
      res.status(500).send("Müşteri güncellenirken hata oluştu");
    }
  });

  app.delete("/api/customers/:id", requireStaff, async (req, res) => {
    try {
      const success = await storage.deleteCustomer(req.params.id);
      if (!success) {
        return res.status(404).send("Müşteri bulunamadı");
      }
      res.sendStatus(204);
    } catch (error) {
      res.status(500).send("Müşteri silinirken hata oluştu");
    }
  });

  // Subcontractor routes
  app.get("/api/subcontractors", requireStaff, async (req, res) => {
    try {
      const subcontractors = await storage.getSubcontractors();
      res.json(subcontractors);
    } catch (error) {
      res.status(500).send("Taşeronlar yüklenirken hata oluştu");
    }
  });

  app.post("/api/subcontractors", requireStaff, async (req, res) => {
    try {
      const validatedData = insertSubcontractorSchema.parse(req.body);
      const subcontractor = await storage.createSubcontractor(validatedData);
      res.status(201).json(subcontractor);
    } catch (error: any) {
      if (error instanceof ZodError) {
        return res.status(400).send(error.message || "Geçersiz taşeron verisi");
      }
      res.status(500).send("Taşeron oluşturulurken hata oluştu");
    }
  });

  app.patch("/api/subcontractors/:id", requireStaff, async (req, res) => {
    try {
      const validatedData = insertSubcontractorSchema.partial().parse(req.body);
      const subcontractor = await storage.updateSubcontractor(req.params.id, validatedData);
      if (!subcontractor) {
        return res.status(404).send("Taşeron bulunamadı");
      }
      res.json(subcontractor);
    } catch (error: any) {
      if (error instanceof ZodError) {
        return res.status(400).send(error.message || "Geçersiz taşeron verisi");
      }
      res.status(500).send("Taşeron güncellenirken hata oluştu");
    }
  });

  app.delete("/api/subcontractors/:id", requireStaff, async (req, res) => {
    try {
      const success = await storage.deleteSubcontractor(req.params.id);
      if (!success) {
        return res.status(404).send("Taşeron bulunamadı");
      }
      res.sendStatus(204);
    } catch (error) {
      res.status(500).send("Taşeron silinirken hata oluştu");
    }
  });

  // Transaction routes
  app.get("/api/transactions", requireStaff, async (req, res) => {
    try {
      const transactions = await storage.getTransactions();
      res.json(transactions);
    } catch (error) {
      res.status(500).send("İşlemler yüklenirken hata oluştu");
    }
  });

  app.post("/api/transactions", requireStaff, async (req, res) => {
    try {
      const validatedData = insertTransactionSchema.parse(req.body);

      // Fatura numarası mükerrer kontrolü
      if (validatedData.invoiceNumber) {
        const existingTransaction = await storage.getTransactionByInvoiceNumber(validatedData.invoiceNumber);
        if (existingTransaction) {
          return res.status(409).send("Bu fatura numarası ile zaten bir işlem kaydı bulunmaktadır.");
        }
        const existingInvoice = await storage.getInvoiceByNumber(validatedData.invoiceNumber);
        if (existingInvoice) {
          return res.status(409).send("Bu fatura numarası ile zaten bir fatura kaydı bulunmaktadır.");
        }
      }

      const transaction = await storage.createTransaction(validatedData);

      // Fatura numarası varsa faturalara da otomatik ekle
      if (validatedData.invoiceNumber && validatedData.projectId) {
        try {
          const invoiceType = validatedData.type === "Gelir" ? "Satış" : "Alış";
          const amount = parseFloat(validatedData.amount as string);
          const taxRate = 20; // Varsayılan KDV oranı
          const subtotal = amount / (1 + taxRate / 100);
          const taxAmount = amount - subtotal;

          await storage.createInvoice({
            invoiceNumber: validatedData.invoiceNumber,
            type: invoiceType,
            projectId: validatedData.projectId,
            customerId: validatedData.customerId || null,
            subcontractorId: validatedData.subcontractorId || null,
            date: validatedData.date,
            subtotal: subtotal.toFixed(2),
            taxRate: taxRate.toString(),
            taxAmount: taxAmount.toFixed(2),
            total: amount.toFixed(2),
            status: "Ödendi",
            paidAmount: amount.toFixed(2),
            description: validatedData.description,
          });
        } catch (invoiceError) {
          // Fatura oluşturma hatası işlemi etkilemesin
          console.error("Fatura otomatik oluşturulamadı:", invoiceError);
        }
      }

      // Hakedişe bağlı gelir ise hakediş tahsilatını güncelle
      if (validatedData.linkedProgressPaymentId && validatedData.type === "Gelir") {
        await updateProgressPaymentFromLinkedTransactions(validatedData.linkedProgressPaymentId);
      }

      res.status(201).json(transaction);
    } catch (error: any) {
      if (error instanceof ZodError) {
        return res.status(400).send(error.message || "Geçersiz işlem verisi");
      }
      console.error("Transaction create error:", error);
      res.status(500).send("İşlem oluşturulurken hata oluştu");
    }
  });

  app.patch("/api/transactions/:id", requireStaff, async (req, res) => {
    try {
      const validatedData = insertTransactionSchema.partial().parse(req.body);
      const currentTransaction = await storage.getTransaction(req.params.id);
      if (!currentTransaction) {
        return res.status(404).send("İşlem bulunamadı");
      }

      // Fatura numarası mükerrer kontrolü - sadece fatura numarası DEĞİŞİYORSA kontrol et
      const isNewInvoiceNumber =
        !!validatedData.invoiceNumber &&
        (!currentTransaction.invoiceNumber || currentTransaction.invoiceNumber !== validatedData.invoiceNumber);

      if (isNewInvoiceNumber) {
        const existingTransaction = await storage.getTransactionByInvoiceNumber(
          validatedData.invoiceNumber!,
          req.params.id,
        );
        if (existingTransaction) {
          return res.status(409).send("Bu fatura numarası ile zaten bir işlem kaydı bulunmaktadır.");
        }
        const existingInvoice = await storage.getInvoiceByNumber(validatedData.invoiceNumber!);
        if (existingInvoice) {
          return res.status(409).send("Bu fatura numarası ile zaten bir fatura kaydı bulunmaktadır.");
        }
      }

      const transaction = await storage.updateTransaction(req.params.id, validatedData);
      if (!transaction) {
        return res.status(404).send("İşlem bulunamadı");
      }

      // Yeni fatura numarası eklendiyse faturayı otomatik oluştur
      if (isNewInvoiceNumber && transaction.projectId) {
        try {
          const invoiceType = transaction.type === "Gelir" ? "Satış" : "Alış";
          const amount = parseFloat(transaction.amount as string);
          const taxRate = 20;
          const subtotal = amount / (1 + taxRate / 100);
          const taxAmount = amount - subtotal;

          await storage.createInvoice({
            invoiceNumber: transaction.invoiceNumber!,
            type: invoiceType,
            projectId: transaction.projectId,
            customerId: transaction.customerId || null,
            subcontractorId: transaction.subcontractorId || null,
            date: transaction.date,
            subtotal: subtotal.toFixed(2),
            taxRate: taxRate.toString(),
            taxAmount: taxAmount.toFixed(2),
            total: amount.toFixed(2),
            status: "Ödendi",
            paidAmount: amount.toFixed(2),
            description: transaction.description,
          });
        } catch (invoiceError) {
          console.error("Fatura otomatik oluşturulamadı:", invoiceError);
        }
      }

      // Hakedişe bağlı gelir güncellemesi - eski ve yeni hakediş için güncelle
      if (transaction.type === "Gelir") {
        if (currentTransaction.linkedProgressPaymentId) {
          await updateProgressPaymentFromLinkedTransactions(currentTransaction.linkedProgressPaymentId);
        }
        if (
          transaction.linkedProgressPaymentId &&
          transaction.linkedProgressPaymentId !== currentTransaction.linkedProgressPaymentId
        ) {
          await updateProgressPaymentFromLinkedTransactions(transaction.linkedProgressPaymentId);
        }
      }

      res.json(transaction);
    } catch (error: any) {
      if (error instanceof ZodError) {
        return res.status(400).send(error.message || "Geçersiz işlem verisi");
      }
      console.error("Transaction update error:", error);
      res.status(500).send("İşlem güncellenirken hata oluştu");
    }
  });

  app.delete("/api/transactions/:id", requireStaff, async (req, res) => {
    try {
      const transaction = await storage.getTransaction(req.params.id);
      if (!transaction) {
        return res.status(404).send("İşlem bulunamadı");
      }

      const linkedProgressPaymentId = transaction.linkedProgressPaymentId;
      const transactionType = transaction.type;

      const success = await storage.deleteTransaction(req.params.id);
      if (!success) {
        return res.status(404).send("İşlem bulunamadı");
      }

      // Hakedişe bağlı gelir silindiyse hakediş tahsilatını güncelle
      if (linkedProgressPaymentId && transactionType === "Gelir") {
        await updateProgressPaymentFromLinkedTransactions(linkedProgressPaymentId);
      }

      res.sendStatus(204);
    } catch (error) {
      res.status(500).send("İşlem silinirken hata oluştu");
    }
  });

  // Site Diary routes
  app.get("/api/site-diary", allowCustomerModule("santiye_defteri"), async (req, res) => {
    try {
      const entries = await storage.getSiteDiaryEntries();
      const user = req.user as User;
      if (user.role === "customer") {
        const allowedIds = await customerProjectIds(user);
        return res.json(entries.filter((e) => allowedIds.has(e.projectId)));
      }
      res.json(entries);
    } catch (error) {
      res.status(500).send("Şantiye defteri yüklenirken hata oluştu");
    }
  });

  app.post("/api/site-diary", requireStaff, async (req, res) => {
    try {
      const validatedData = insertSiteDiarySchema.parse(req.body);
      const entry = await storage.createSiteDiaryEntry(validatedData);
      res.status(201).json(entry);
    } catch (error: any) {
      if (error instanceof ZodError) {
        return res.status(400).send(error.message || "Geçersiz şantiye defteri verisi");
      }
      res.status(500).send("Şantiye defteri oluşturulurken hata oluştu");
    }
  });

  app.patch("/api/site-diary/:id", requireStaff, async (req, res) => {
    try {
      const validatedData = insertSiteDiarySchema.partial().parse(req.body);
      const entry = await storage.updateSiteDiaryEntry(req.params.id, validatedData);
      if (!entry) {
        return res.status(404).send("Şantiye defteri kaydı bulunamadı");
      }
      res.json(entry);
    } catch (error: any) {
      if (error instanceof ZodError) {
        return res.status(400).send(error.message || "Geçersiz şantiye defteri verisi");
      }
      res.status(500).send("Şantiye defteri güncellenirken hata oluştu");
    }
  });

  app.delete("/api/site-diary/:id", requireStaff, async (req, res) => {
    try {
      const success = await storage.deleteSiteDiaryEntry(req.params.id);
      if (!success) {
        return res.status(404).send("Şantiye defteri kaydı bulunamadı");
      }
      res.sendStatus(204);
    } catch (error) {
      res.status(500).send("Şantiye defteri silinirken hata oluştu");
    }
  });

  // Timesheet (Puantaj) routes
  app.get("/api/timesheets", allowCustomerModule("puantaj"), async (req, res) => {
    try {
      const timesheets = await storage.getTimesheets();
      const user = req.user as User;
      if (user.role === "customer") {
        const allowedIds = await customerProjectIds(user);
        return res.json(timesheets.filter((t) => allowedIds.has(t.projectId)));
      }
      res.json(timesheets);
    } catch (error) {
      res.status(500).send("Puantaj kayıtları yüklenirken hata oluştu");
    }
  });

  app.post("/api/timesheets", requireStaff, async (req, res) => {
    try {
      const validatedData = insertTimesheetSchema.parse(req.body);
      const timesheet = await storage.createTimesheet(validatedData);

      // Şantiye defterindeki toplam işçi/saat alanlarını otomatik güncelle
      await updateSiteDiaryFromTimesheets(validatedData.projectId, validatedData.date);

      res.status(201).json(timesheet);
    } catch (error: any) {
      if (error instanceof ZodError) {
        return res.status(400).send(error.message || "Geçersiz puantaj verisi");
      }
      res.status(500).send("Puantaj kaydı oluşturulurken hata oluştu");
    }
  });

  app.patch("/api/timesheets/:id", requireStaff, async (req, res) => {
    try {
      const originalTimesheet = await storage.getTimesheet(req.params.id);

      const validatedData = insertTimesheetSchema.partial().parse(req.body);
      const timesheet = await storage.updateTimesheet(req.params.id, validatedData);
      if (!timesheet) {
        return res.status(404).send("Puantaj kaydı bulunamadı");
      }

      await updateSiteDiaryFromTimesheets(timesheet.projectId, timesheet.date);

      // Proje veya tarih değiştiyse eski proje/tarihin şantiye defterini de güncelle
      if (
        originalTimesheet &&
        (originalTimesheet.projectId !== timesheet.projectId || originalTimesheet.date !== timesheet.date)
      ) {
        await updateSiteDiaryFromTimesheets(originalTimesheet.projectId, originalTimesheet.date);
      }

      res.json(timesheet);
    } catch (error: any) {
      if (error instanceof ZodError) {
        return res.status(400).send(error.message || "Geçersiz puantaj verisi");
      }
      res.status(500).send("Puantaj kaydı güncellenirken hata oluştu");
    }
  });

  app.delete("/api/timesheets/:id", requireStaff, async (req, res) => {
    try {
      const timesheet = await storage.getTimesheet(req.params.id);

      const success = await storage.deleteTimesheet(req.params.id);
      if (!success) {
        return res.status(404).send("Puantaj kaydı bulunamadı");
      }

      if (timesheet) {
        await updateSiteDiaryFromTimesheets(timesheet.projectId, timesheet.date);
      }

      res.sendStatus(204);
    } catch (error) {
      res.status(500).send("Puantaj kaydı silinirken hata oluştu");
    }
  });

  // Invoice routes
  app.get("/api/invoices", allowCustomerModule("faturalar"), async (req, res) => {
    try {
      const invoices = await storage.getInvoices();
      const user = req.user as User;
      if (user.role === "customer") {
        const allowedIds = await customerProjectIds(user);
        return res.json(invoices.filter((i) => i.projectId && allowedIds.has(i.projectId)));
      }
      res.json(invoices);
    } catch (error) {
      res.status(500).send("Faturalar yüklenirken hata oluştu");
    }
  });

  app.post("/api/invoices", requireStaff, async (req, res) => {
    try {
      const validatedData = insertInvoiceSchema.parse(req.body);

      // Fatura numarası mükerrer kontrolü
      const existingInvoice = await storage.getInvoiceByNumber(validatedData.invoiceNumber);
      if (existingInvoice) {
        return res.status(409).send("Bu fatura numarası ile zaten bir fatura kaydı bulunmaktadır.");
      }
      const existingTransaction = await storage.getTransactionByInvoiceNumber(validatedData.invoiceNumber);
      if (existingTransaction) {
        return res.status(409).send("Bu fatura numarası ile zaten bir işlem kaydı bulunmaktadır.");
      }

      const invoice = await storage.createInvoice(validatedData);

      // Fatura oluşturulduğunda işlem kaydına da otomatik ekle
      if (validatedData.projectId) {
        try {
          const transactionType = validatedData.type === "Satış" ? "Gelir" : "Gider";
          const incomeKind = validatedData.type === "Satış" ? "Hakediş Ödemesi" : null;
          const expenseKind = validatedData.type === "Alış" ? "Malzeme Alımı" : null;

          await storage.createTransaction({
            projectId: validatedData.projectId,
            type: transactionType,
            amount: validatedData.total,
            date: validatedData.date,
            description: validatedData.description || `Fatura: ${validatedData.invoiceNumber}`,
            invoiceNumber: validatedData.invoiceNumber,
            customerId: validatedData.customerId || null,
            subcontractorId: validatedData.subcontractorId || null,
            incomeKind,
            expenseKind,
            isGrubu: validatedData.type === "Alış" ? "Kaba İmalat" : "Genel Giderler ve Endirekt Giderler",
            rayicGrubu: validatedData.type === "Alış" ? "Malzeme" : "Genel Giderler ve Endirekt Giderler",
          });
        } catch (transactionError) {
          // İşlem oluşturma hatası faturayı etkilemesin
          console.error("İşlem otomatik oluşturulamadı:", transactionError);
        }
      }

      res.status(201).json(invoice);
    } catch (error: any) {
      if (error instanceof ZodError) {
        console.error("Invoice validation error:", error.errors);
        return res.status(400).send(error.message || "Geçersiz fatura verisi");
      }
      console.error("Invoice creation error:", error);
      res.status(500).send("Fatura oluşturulurken hata oluştu");
    }
  });

  app.patch("/api/invoices/:id", requireStaff, async (req, res) => {
    try {
      const validatedData = insertInvoiceSchema.partial().parse(req.body);

      // Fatura numarası mükerrer kontrolü - sadece fatura numarası DEĞİŞİYORSA kontrol et
      if (validatedData.invoiceNumber) {
        const currentInvoice = await storage.getInvoice(req.params.id);
        if (currentInvoice && currentInvoice.invoiceNumber !== validatedData.invoiceNumber) {
          const existingInvoice = await storage.getInvoiceByNumber(validatedData.invoiceNumber, req.params.id);
          if (existingInvoice) {
            return res.status(409).send("Bu fatura numarası ile zaten bir fatura kaydı bulunmaktadır.");
          }
          const existingTransaction = await storage.getTransactionByInvoiceNumber(validatedData.invoiceNumber);
          if (existingTransaction) {
            return res.status(409).send("Bu fatura numarası ile zaten bir işlem kaydı bulunmaktadır.");
          }
        }
      }

      const invoice = await storage.updateInvoice(req.params.id, validatedData);
      if (!invoice) {
        return res.status(404).send("Fatura bulunamadı");
      }
      res.json(invoice);
    } catch (error: any) {
      if (error instanceof ZodError) {
        return res.status(400).send(error.message || "Geçersiz fatura verisi");
      }
      res.status(500).send("Fatura güncellenirken hata oluştu");
    }
  });

  app.delete("/api/invoices/:id", requireStaff, async (req, res) => {
    try {
      const success = await storage.deleteInvoice(req.params.id);
      if (!success) {
        return res.status(404).send("Fatura bulunamadı");
      }
      res.sendStatus(204);
    } catch (error) {
      res.status(500).send("Fatura silinirken hata oluştu");
    }
  });

  // Task routes (İş Programı Görevleri)
  app.get("/api/tasks", allowCustomerModule("is_programi"), async (req, res) => {
    try {
      const tasks = await storage.getTasks();
      const user = req.user as User;
      if (user.role === "customer") {
        const allowedIds = await customerProjectIds(user);
        return res.json(tasks.filter((t) => t.projectId && allowedIds.has(t.projectId)));
      }
      res.json(tasks);
    } catch (error) {
      res.status(500).send("Görevler yüklenirken hata oluştu");
    }
  });

  app.post("/api/tasks", requireStaff, async (req, res) => {
    try {
      const validatedData = insertTaskSchema.parse(req.body);
      const task = await storage.createTask(validatedData);
      res.status(201).json(task);
    } catch (error: any) {
      if (error instanceof ZodError) {
        console.error("Task validation error:", error.errors);
        return res.status(400).send(error.message || "Geçersiz görev verisi");
      }
      console.error("Task creation error:", error);
      res.status(500).send("Görev oluşturulurken hata oluştu");
    }
  });

  app.patch("/api/tasks/:id", requireStaff, async (req, res) => {
    try {
      const validatedData = insertTaskSchema.partial().parse(req.body);
      const task = await storage.updateTask(req.params.id, validatedData);
      if (!task) {
        return res.status(404).send("Görev bulunamadı");
      }
      res.json(task);
    } catch (error: any) {
      if (error instanceof ZodError) {
        return res.status(400).send(error.message || "Geçersiz görev verisi");
      }
      res.status(500).send("Görev güncellenirken hata oluştu");
    }
  });

  app.delete("/api/tasks/:id", requireStaff, async (req, res) => {
    try {
      const success = await storage.deleteTask(req.params.id);
      if (!success) {
        return res.status(404).send("Görev bulunamadı");
      }
      res.sendStatus(204);
    } catch (error) {
      res.status(500).send("Görev silinirken hata oluştu");
    }
  });

  // Progress Payment routes (Hakediş)
  app.get("/api/progress-payments", allowCustomerModule("hakedis"), async (req, res) => {
    try {
      const payments = await storage.getProgressPayments();
      const user = req.user as User;
      if (user.role === "customer") {
        const allowedIds = await customerProjectIds(user);
        return res.json(payments.filter((p) => allowedIds.has(p.projectId)));
      }
      res.json(payments);
    } catch (error) {
      res.status(500).send("Hakediş kayıtları yüklenirken hata oluştu");
    }
  });

  app.post("/api/progress-payments", requireStaff, async (req, res) => {
    try {
      const parsed = progressPaymentInputSchema.parse(req.body);
      const values = await buildProgressPaymentValues(parsed);
      const payment = await storage.createProgressPayment(values);

      // Seçilen transaction'ların progressPaymentId'sini güncelle
      if (payment && values.transactionIds && Array.isArray(values.transactionIds)) {
        const transactionIds = values.transactionIds as string[];
        for (const transactionId of transactionIds) {
          await storage.updateTransaction(transactionId, { progressPaymentId: payment.id });
        }
      }

      res.status(201).json(payment);
    } catch (error: any) {
      if (error instanceof ZodError) {
        console.error("Progress payment validation error:", error.errors);
        return res.status(400).send(error.message || "Geçersiz hakediş verisi");
      }
      if (error?.message === "PROJECT_NOT_FOUND") {
        return res.status(400).send("Geçersiz proje");
      }
      console.error("Progress payment creation error:", error);
      res.status(500).send("Hakediş oluşturulurken hata oluştu");
    }
  });

  app.patch("/api/progress-payments/:id", requireStaff, async (req, res) => {
    try {
      const oldPayment = await storage.getProgressPayment(req.params.id);
      if (!oldPayment) {
        return res.status(404).send("Hakediş bulunamadı");
      }

      const parsedPartial = progressPaymentInputSchema.partial().parse(req.body);

      // Eğer transactionIds değişiyorsa, eski ve yeni ID'leri karşılaştır
      if (parsedPartial.transactionIds && Array.isArray(parsedPartial.transactionIds)) {
        const newIds = parsedPartial.transactionIds as string[];
        const oldIds = Array.isArray(oldPayment.transactionIds) ? (oldPayment.transactionIds as string[]) : [];

        // Eski transaction'ların progressPaymentId'sini null yap
        for (const oldId of oldIds) {
          if (!newIds.includes(oldId)) {
            await storage.updateTransaction(oldId, { progressPaymentId: null });
          }
        }

        // Yeni transaction'ların progressPaymentId'sini güncelle
        for (const newId of newIds) {
          await storage.updateTransaction(newId, { progressPaymentId: req.params.id });
        }
      }

      const merged = {
        ...oldPayment,
        ...parsedPartial,
        projectId: parsedPartial.projectId ?? oldPayment.projectId,
      };
      const values = await buildProgressPaymentValues(merged, req.params.id);

      const payment = await storage.updateProgressPayment(req.params.id, values);
      if (!payment) {
        return res.status(404).send("Hakediş bulunamadı");
      }
      res.json(payment);
    } catch (error: any) {
      if (error instanceof ZodError) {
        return res.status(400).send(error.message || "Geçersiz hakediş verisi");
      }
      if (error?.message === "PROJECT_NOT_FOUND") {
        return res.status(400).send("Geçersiz proje");
      }
      res.status(500).send("Hakediş güncellenirken hata oluştu");
    }
  });

  // Hakediş onaylandığında müşteriye otomatik tahsilat (Gelir) işlemi oluşturur
  app.post("/api/progress-payments/:id/approve", requireStaff, async (req, res) => {
    try {
      const payment = await storage.getProgressPayment(req.params.id);
      if (!payment) {
        return res.status(404).send("Hakediş bulunamadı");
      }

      if (payment.linkedTransactionId) {
        return res.status(400).send("Bu hakediş için zaten bir tahsilat işlemi oluşturulmuş");
      }

      const project = await storage.getProject(payment.projectId);
      if (!project) {
        return res.status(404).send("Proje bulunamadı");
      }

      const customerId = payment.customerId || project.customerId;
      if (!customerId) {
        return res.status(400).send("Hakedişi onaylamak için müşteri seçilmeli veya proje müşterisi tanımlı olmalıdır");
      }

      const netPayment = parseFloat((payment.netPayment as string) || (payment.amount as string) || "0");

      const transaction = await storage.createTransaction({
        projectId: payment.projectId,
        date: payment.date,
        type: "Gelir",
        amount: netPayment.toFixed(2),
        incomeKind: "Hakediş Ödemesi",
        customerId,
        linkedProgressPaymentId: payment.id,
        description: `${payment.paymentNumber}. Hakediş - ${payment.description}`,
        isGrubu: "Genel Giderler ve Endirekt Giderler",
        rayicGrubu: "Genel Giderler ve Endirekt Giderler",
      });

      const updatedPayment = await storage.updateProgressPayment(payment.id, {
        linkedTransactionId: transaction.id,
        status: "Ödendi",
        receivedAmount: netPayment.toFixed(2),
      });

      res.json({ payment: updatedPayment, transaction });
    } catch (error: any) {
      console.error("Progress payment approval error:", error);
      res.status(500).send("Hakediş onaylanırken hata oluştu");
    }
  });

  app.delete("/api/progress-payments/:id", requireStaff, async (req, res) => {
    try {
      // Hakediş silinmeden önce bağlı transaction'ları al
      const payment = await storage.getProgressPayment(req.params.id);

      // Transaction'ların progressPaymentId'sini null yap
      if (payment && payment.transactionIds && Array.isArray(payment.transactionIds)) {
        const transactionIds = payment.transactionIds as string[];
        for (const transactionId of transactionIds) {
          await storage.updateTransaction(transactionId, { progressPaymentId: null });
        }
      }

      const success = await storage.deleteProgressPayment(req.params.id);
      if (!success) {
        return res.status(404).send("Hakediş bulunamadı");
      }
      res.sendStatus(204);
    } catch (error) {
      res.status(500).send("Hakediş silinirken hata oluştu");
    }
  });

  // Budget Item routes
  app.get("/api/budget-items", allowCustomerModule("butce"), async (req, res) => {
    try {
      const projectId = req.query.projectId as string | undefined;
      const items = await storage.getBudgetItems(projectId);
      const user = req.user as User;
      if (user.role === "customer") {
        const allowedIds = await customerProjectIds(user);
        return res.json(items.filter((i) => allowedIds.has(i.projectId)));
      }
      res.json(items);
    } catch (error) {
      res.status(500).send("Bütçe kalemleri yüklenirken hata oluştu");
    }
  });

  app.get("/api/budget-items/:id", allowCustomerModule("butce"), async (req, res) => {
    try {
      const item = await storage.getBudgetItem(req.params.id);
      if (!item) {
        return res.status(404).send("Bütçe kalemi bulunamadı");
      }
      const user = req.user as User;
      if (user.role === "customer") {
        const allowedIds = await customerProjectIds(user);
        if (!allowedIds.has(item.projectId)) {
          return res.status(403).send("Bu bütçe kalemine erişiminiz yok");
        }
      }
      res.json(item);
    } catch (error) {
      res.status(500).send("Bütçe kalemi yüklenirken hata oluştu");
    }
  });

  app.post("/api/budget-items", requireStaff, async (req, res) => {
    try {
      const validatedData = insertBudgetItemSchema.parse(req.body);
      const item = await storage.createBudgetItem(validatedData);
      res.status(201).json(item);
    } catch (error: any) {
      if (error instanceof ZodError) {
        return res.status(400).send(error.message || "Geçersiz bütçe kalemi verisi");
      }
      res.status(500).send("Bütçe kalemi oluşturulurken hata oluştu");
    }
  });

  app.patch("/api/budget-items/:id", requireStaff, async (req, res) => {
    try {
      const validatedData = insertBudgetItemSchema.partial().parse(req.body);
      const item = await storage.updateBudgetItem(req.params.id, validatedData);
      if (!item) {
        return res.status(404).send("Bütçe kalemi bulunamadı");
      }
      res.json(item);
    } catch (error: any) {
      if (error instanceof ZodError) {
        return res.status(400).send(error.message || "Geçersiz bütçe kalemi verisi");
      }
      res.status(500).send("Bütçe kalemi güncellenirken hata oluştu");
    }
  });

  app.delete("/api/budget-items/:id", requireStaff, async (req, res) => {
    try {
      const success = await storage.deleteBudgetItem(req.params.id);
      if (!success) {
        return res.status(404).send("Bütçe kalemi bulunamadı");
      }
      res.sendStatus(204);
    } catch (error) {
      res.status(500).send("Bütçe kalemi silinirken hata oluştu");
    }
  });

  // Takım Yönetimi routes — personel ve müşteri portalı hesaplarının yönetimi
  app.get("/api/team", requireStaff, async (req, res) => {
    try {
      const allUsers = await storage.getUsers();
      res.json(allUsers.map(stripPassword));
    } catch (error) {
      res.status(500).send("Kullanıcılar yüklenirken hata oluştu");
    }
  });

  app.post("/api/team", requireStaff, async (req, res) => {
    try {
      const parsed = teamMemberInputSchema.parse(req.body);
      const existing = await storage.getUserByUsername(parsed.username);
      if (existing) {
        return res.status(400).send("Bu kullanıcı adı zaten kullanılıyor");
      }
      const hashedPassword = await hashPassword(parsed.password);
      const user = await storage.createUser({
        username: parsed.username,
        password: hashedPassword,
        fullName: parsed.fullName,
        email: parsed.email || null,
        role: parsed.role,
        customerId: parsed.role === "customer" ? parsed.customerId ?? null : null,
        visibleModules: parsed.role === "customer" ? parsed.visibleModules ?? [] : [],
      });
      res.status(201).json(stripPassword(user));
    } catch (error: any) {
      if (error instanceof ZodError) {
        return res.status(400).send(error.message || "Geçersiz kullanıcı verisi");
      }
      res.status(500).send("Kullanıcı oluşturulurken hata oluştu");
    }
  });

  app.patch("/api/team/:id", requireStaff, async (req, res) => {
    try {
      const parsed = teamMemberUpdateSchema.parse(req.body);
      const updates: Record<string, unknown> = { ...parsed };
      if (parsed.password) {
        updates.password = await hashPassword(parsed.password);
      } else {
        delete updates.password;
      }
      if (parsed.role === "staff") {
        updates.customerId = null;
        updates.visibleModules = [];
      }
      const user = await storage.updateUser(req.params.id, updates);
      if (!user) {
        return res.status(404).send("Kullanıcı bulunamadı");
      }
      res.json(stripPassword(user));
    } catch (error: any) {
      if (error instanceof ZodError) {
        return res.status(400).send(error.message || "Geçersiz kullanıcı verisi");
      }
      res.status(500).send("Kullanıcı güncellenirken hata oluştu");
    }
  });

  app.delete("/api/team/:id", requireStaff, async (req, res) => {
    try {
      if (req.params.id === (req.user as User).id) {
        return res.status(400).send("Kendi hesabınızı silemezsiniz");
      }
      const success = await storage.deleteUser(req.params.id);
      if (!success) {
        return res.status(404).send("Kullanıcı bulunamadı");
      }
      res.sendStatus(204);
    } catch (error) {
      res.status(500).send("Kullanıcı silinirken hata oluştu");
    }
  });

  // Proje Yorumları — müşteri hesapları kendi projelerine öneri/açıklama yazabilir,
  // personel her projenin yorumlarını görebilir.
  app.get("/api/projects/:projectId/comments", requireAuth, async (req, res) => {
    try {
      const user = req.user as User;
      if (user.role === "customer") {
        const allowedIds = await customerProjectIds(user);
        if (!allowedIds.has(req.params.projectId)) {
          return res.status(403).send("Bu projeye erişiminiz yok");
        }
      }
      const comments = await storage.getProjectComments(req.params.projectId);
      res.json(comments);
    } catch (error) {
      res.status(500).send("Yorumlar yüklenirken hata oluştu");
    }
  });

  app.post("/api/projects/:projectId/comments", requireAuth, async (req, res) => {
    try {
      const user = req.user as User;
      if (user.role === "customer") {
        const allowedIds = await customerProjectIds(user);
        if (!allowedIds.has(req.params.projectId)) {
          return res.status(403).send("Bu projeye erişiminiz yok");
        }
      }
      const { body } = insertProjectCommentSchema.pick({ body: true }).parse(req.body);
      const comment = await storage.createProjectComment({
        projectId: req.params.projectId,
        body,
        authorId: user.id,
        authorName: user.fullName || user.username,
        authorRole: user.role,
      });
      res.status(201).json(comment);
    } catch (error: any) {
      if (error instanceof ZodError) {
        return res.status(400).send(error.message || "Geçersiz yorum verisi");
      }
      res.status(500).send("Yorum oluşturulurken hata oluştu");
    }
  });

  // Genel dosya yükleme ucu — sözleşme dökümanları ve diğer proje dosyaları için.
  app.post("/api/upload", requireStaff, upload.single("file"), async (req, res) => {
    if (!req.file) {
      return res.status(400).send("Dosya yüklenmedi");
    }
    res.status(201).json({
      fileUrl: `/uploads/${req.file.filename}`,
      fileName: req.file.originalname,
      fileType: req.file.mimetype,
      fileSize: req.file.size,
    });
  });

  // Sözleşmeler (Contracts) routes
  app.get("/api/contracts", requireStaff, async (req, res) => {
    try {
      const projectId = req.query.projectId as string | undefined;
      const items = await storage.getContracts(projectId);
      res.json(items);
    } catch (error) {
      res.status(500).send("Sözleşmeler yüklenirken hata oluştu");
    }
  });

  app.get("/api/contracts/:id", requireStaff, async (req, res) => {
    try {
      const contract = await storage.getContract(req.params.id);
      if (!contract) {
        return res.status(404).send("Sözleşme bulunamadı");
      }
      res.json(contract);
    } catch (error) {
      res.status(500).send("Sözleşme yüklenirken hata oluştu");
    }
  });

  app.post("/api/contracts", requireStaff, async (req, res) => {
    try {
      const validatedData = insertContractSchema.parse(req.body);
      const contract = await storage.createContract(validatedData);
      res.status(201).json(contract);
    } catch (error: any) {
      if (error instanceof ZodError) {
        return res.status(400).send(error.message || "Geçersiz sözleşme verisi");
      }
      res.status(500).send("Sözleşme oluşturulurken hata oluştu");
    }
  });

  app.patch("/api/contracts/:id", requireStaff, async (req, res) => {
    try {
      const validatedData = insertContractSchema.partial().parse(req.body);
      const contract = await storage.updateContract(req.params.id, validatedData);
      if (!contract) {
        return res.status(404).send("Sözleşme bulunamadı");
      }
      res.json(contract);
    } catch (error: any) {
      if (error instanceof ZodError) {
        return res.status(400).send(error.message || "Geçersiz sözleşme verisi");
      }
      res.status(500).send("Sözleşme güncellenirken hata oluştu");
    }
  });

  app.delete("/api/contracts/:id", requireStaff, async (req, res) => {
    try {
      const success = await storage.deleteContract(req.params.id);
      if (!success) {
        return res.status(404).send("Sözleşme bulunamadı");
      }
      res.sendStatus(204);
    } catch (error) {
      res.status(500).send("Sözleşme silinirken hata oluştu");
    }
  });

  // Sözleşme iş kalemleri (Contract Line Items) routes
  app.get("/api/contracts/:contractId/line-items", requireStaff, async (req, res) => {
    try {
      const items = await storage.getContractLineItems(req.params.contractId);
      res.json(items);
    } catch (error) {
      res.status(500).send("Sözleşme iş kalemleri yüklenirken hata oluştu");
    }
  });

  app.post("/api/contracts/:contractId/line-items", requireStaff, async (req, res) => {
    try {
      const validatedData = insertContractLineItemSchema.parse({
        ...req.body,
        contractId: req.params.contractId,
      });
      const item = await storage.createContractLineItem(validatedData);
      res.status(201).json(item);
    } catch (error: any) {
      if (error instanceof ZodError) {
        return res.status(400).send(error.message || "Geçersiz iş kalemi verisi");
      }
      res.status(500).send("İş kalemi oluşturulurken hata oluştu");
    }
  });

  app.patch("/api/contract-line-items/:id", requireStaff, async (req, res) => {
    try {
      const validatedData = insertContractLineItemSchema.partial().parse(req.body);
      const item = await storage.updateContractLineItem(req.params.id, validatedData);
      if (!item) {
        return res.status(404).send("İş kalemi bulunamadı");
      }
      res.json(item);
    } catch (error: any) {
      if (error instanceof ZodError) {
        return res.status(400).send(error.message || "Geçersiz iş kalemi verisi");
      }
      res.status(500).send("İş kalemi güncellenirken hata oluştu");
    }
  });

  app.delete("/api/contract-line-items/:id", requireStaff, async (req, res) => {
    try {
      const success = await storage.deleteContractLineItem(req.params.id);
      if (!success) {
        return res.status(404).send("İş kalemi bulunamadı");
      }
      res.sendStatus(204);
    } catch (error) {
      res.status(500).send("İş kalemi silinirken hata oluştu");
    }
  });

  app.delete("/api/contracts/:contractId/line-items", requireStaff, async (req, res) => {
    try {
      await storage.deleteContractLineItemsByContract(req.params.contractId);
      res.sendStatus(204);
    } catch (error) {
      res.status(500).send("İş kalemleri silinirken hata oluştu");
    }
  });

  // Ödeme Planları (Payment Plans) routes
  app.get("/api/payment-plans", requireStaff, async (req, res) => {
    try {
      const projectId = req.query.projectId as string | undefined;
      const plans = await storage.getPaymentPlans(projectId);
      res.json(plans);
    } catch (error) {
      res.status(500).send("Ödeme planları yüklenirken hata oluştu");
    }
  });

  app.get("/api/payment-plans/:id", requireStaff, async (req, res) => {
    try {
      const plan = await storage.getPaymentPlan(req.params.id);
      if (!plan) {
        return res.status(404).send("Ödeme planı bulunamadı");
      }
      res.json(plan);
    } catch (error) {
      res.status(500).send("Ödeme planı yüklenirken hata oluştu");
    }
  });

  app.post("/api/payment-plans", requireStaff, async (req, res) => {
    try {
      const validatedData = insertPaymentPlanSchema.parse(req.body);
      const plan = await storage.createPaymentPlan(validatedData);
      res.status(201).json(plan);
    } catch (error: any) {
      if (error instanceof ZodError) {
        return res.status(400).send(error.message || "Geçersiz ödeme planı verisi");
      }
      res.status(500).send("Ödeme planı oluşturulurken hata oluştu");
    }
  });

  app.patch("/api/payment-plans/:id", requireStaff, async (req, res) => {
    try {
      const validatedData = insertPaymentPlanSchema.partial().parse(req.body);
      const plan = await storage.updatePaymentPlan(req.params.id, validatedData);
      if (!plan) {
        return res.status(404).send("Ödeme planı bulunamadı");
      }
      res.json(plan);
    } catch (error: any) {
      if (error instanceof ZodError) {
        return res.status(400).send(error.message || "Geçersiz ödeme planı verisi");
      }
      res.status(500).send("Ödeme planı güncellenirken hata oluştu");
    }
  });

  app.delete("/api/payment-plans/:id", requireStaff, async (req, res) => {
    try {
      const success = await storage.deletePaymentPlan(req.params.id);
      if (!success) {
        return res.status(404).send("Ödeme planı bulunamadı");
      }
      res.sendStatus(204);
    } catch (error) {
      res.status(500).send("Ödeme planı silinirken hata oluştu");
    }
  });

  // Dökümanlar (Documents) routes
  app.get("/api/documents", requireStaff, async (req, res) => {
    try {
      const projectId = req.query.projectId as string | undefined;
      const docs = await storage.getDocuments(projectId);
      res.json(docs);
    } catch (error) {
      res.status(500).send("Dökümanlar yüklenirken hata oluştu");
    }
  });

  app.get("/api/documents/:id", requireStaff, async (req, res) => {
    try {
      const doc = await storage.getDocument(req.params.id);
      if (!doc) {
        return res.status(404).send("Döküman bulunamadı");
      }
      res.json(doc);
    } catch (error) {
      res.status(500).send("Döküman yüklenirken hata oluştu");
    }
  });

  app.post("/api/documents", requireStaff, async (req, res) => {
    try {
      const user = req.user as User;
      const validatedData = insertDocumentSchema.parse({
        ...req.body,
        uploadedBy: user.id,
      });
      const doc = await storage.createDocument(validatedData);
      res.status(201).json(doc);
    } catch (error: any) {
      if (error instanceof ZodError) {
        return res.status(400).send(error.message || "Geçersiz döküman verisi");
      }
      res.status(500).send("Döküman oluşturulurken hata oluştu");
    }
  });

  app.patch("/api/documents/:id", requireStaff, async (req, res) => {
    try {
      const validatedData = insertDocumentSchema.partial().parse(req.body);
      const doc = await storage.updateDocument(req.params.id, validatedData);
      if (!doc) {
        return res.status(404).send("Döküman bulunamadı");
      }
      res.json(doc);
    } catch (error: any) {
      if (error instanceof ZodError) {
        return res.status(400).send(error.message || "Geçersiz döküman verisi");
      }
      res.status(500).send("Döküman güncellenirken hata oluştu");
    }
  });

  app.delete("/api/documents/:id", requireStaff, async (req, res) => {
    try {
      const success = await storage.deleteDocument(req.params.id);
      if (!success) {
        return res.status(404).send("Döküman bulunamadı");
      }
      res.sendStatus(204);
    } catch (error) {
      res.status(500).send("Döküman silinirken hata oluştu");
    }
  });

  const httpServer = createServer(app);

  return httpServer;
}
