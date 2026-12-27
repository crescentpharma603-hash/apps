import 'dart:io';
import 'dart:typed_data';
import 'dart:ui';
import 'package:flutter/services.dart' show rootBundle, ByteData;
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:intl/intl.dart';
import 'package:open_file/open_file.dart';
import 'package:path_provider/path_provider.dart';
import 'package:qr/qr.dart';
import 'package:share_plus/share_plus.dart';
import 'package:syncfusion_flutter_pdf/pdf.dart';
import '../../../../common_wigdets/app_toast.dart';
import '../../../../constants/app_constants.dart';
import '../../../../helpers/di.dart';
import '../../booking/presentation/model/order_model.dart';

class PosInvoicePdfService {
  static Future<void> generateAndDownloadInvoice({
    required OrderModel order,
    required List<dynamic> cartItems,
    required double subtotal,
    required double orderDiscountAmount,
    required String orderDiscountPercentage,
    required double totalAmount,
    dynamic customer,
  }) async {
    try {
      EasyLoading.show(status: 'Generating Invoice PDF...');

      final double safeSubtotal = subtotal.isFinite ? subtotal : 0.0;
      final double safeDiscount =
          orderDiscountAmount.isFinite ? orderDiscountAmount : 0.0;
      final double safeTotal = totalAmount.isFinite ? totalAmount : 0.0;

      // 1. Create a new PDF document with A4 page setup
      final PdfDocument document = PdfDocument();
      document.pageSettings.margins.all = 35; // 35pt margin on all sides

      // 2. Add page
      final PdfPage page = document.pages.add();
      final PdfGraphics graphics = page.graphics;
      final Size pageSize = page.getClientSize();
      final double pageWidth = pageSize.width;

      // 3. Brand Colors
      final PdfColor brandGreen = PdfColor(0, 135, 81);       // #008751
      final PdfColor darkGreen = PdfColor(0, 104, 55);         // #006837
      final PdfColor brandRed = PdfColor(218, 41, 28);         // #DA291C
      final PdfColor textDark = PdfColor(26, 37, 47);          // #1A252F
      final PdfColor textGrey = PdfColor(80, 90, 100);         // #505A64
      final PdfColor lightBorder = PdfColor(213, 216, 220);    // #D5D8DC
      final PdfColor cardBg = PdfColor(248, 249, 250);         // #F8F9FA
      final PdfColor cardBorder = PdfColor(229, 231, 235);     // #E5E7EB
      final PdfColor pillBg = PdfColor(240, 253, 244);         // #F0FDF4
      final PdfColor pillBorder = PdfColor(134, 239, 172);     // #86EFAC

      // 4. Fonts
      final PdfFont companyTitleFont =
          PdfStandardFont(PdfFontFamily.helvetica, 15, style: PdfFontStyle.bold);
      final PdfFont subTitleFont =
          PdfStandardFont(PdfFontFamily.helvetica, 7.5, style: PdfFontStyle.bold);
      final PdfFont headerBrandFont =
          PdfStandardFont(PdfFontFamily.helvetica, 10, style: PdfFontStyle.bold);
      final PdfFont regularFont =
          PdfStandardFont(PdfFontFamily.helvetica, 8, style: PdfFontStyle.regular);
      final PdfFont boldFont =
          PdfStandardFont(PdfFontFamily.helvetica, 8, style: PdfFontStyle.bold);
      final PdfFont mediumBoldFont =
          PdfStandardFont(PdfFontFamily.helvetica, 9, style: PdfFontStyle.bold);
      final PdfFont orderMetaFont =
          PdfStandardFont(PdfFontFamily.helvetica, 9.5, style: PdfFontStyle.bold);

      // 5. Brushes & Pens
      final PdfBrush greenBrush = PdfSolidBrush(brandGreen);
      final PdfBrush darkGreenBrush = PdfSolidBrush(darkGreen);
      final PdfBrush redBrush = PdfSolidBrush(brandRed);
      final PdfBrush textDarkBrush = PdfSolidBrush(textDark);
      final PdfBrush textGreyBrush = PdfSolidBrush(textGrey);
      final PdfBrush whiteBrush = PdfBrushes.white;

      final PdfPen gridPen = PdfPen(lightBorder, width: 0.6);
      final PdfPen greenPen = PdfPen(brandGreen, width: 0.8);
      final PdfPen cardBorderPen = PdfPen(cardBorder, width: 0.8);
      final PdfPen pillBorderPen = PdfPen(pillBorder, width: 0.8);

      // ==========================================
      // SECTION 1: TOP DECORATIVE DUAL ACCENT BAR
      // ==========================================
      const double topBarHeight = 4.5;
      const double redBarWidth = 90.0;
      graphics.drawRectangle(
        brush: redBrush,
        bounds: const Rect.fromLTWH(0, 0, redBarWidth, topBarHeight),
      );
      graphics.drawRectangle(
        brush: greenBrush,
        bounds: Rect.fromLTWH(redBarWidth, 0, pageWidth - redBarWidth, topBarHeight),
      );

      // ==========================================
      // SECTION 2: HEADER (3 COLUMNS)
      // ==========================================
      const double headerY = 16.0;

      // --- Column A: Brand Logo & Title (Left) ---
      bool logoDrawn = false;
      try {
        final ByteData logoData =
            await rootBundle.load('assets/images/crescent_invoice_logo.png');
        final Uint8List logoBytes = logoData.buffer.asUint8List();
        final PdfBitmap logoBitmap = PdfBitmap(logoBytes);
        const double logoHeight = 44.0;
        final double logoWidth = logoHeight * (221.0 / 75.0); // ~129.6 pt
        graphics.drawImage(
          logoBitmap,
          Rect.fromLTWH(0, headerY - 2, logoWidth, logoHeight),
        );
        logoDrawn = true;
      } catch (_) {
        logoDrawn = false;
      }

      if (!logoDrawn) {
        final Rect logoBounds = const Rect.fromLTWH(0, headerY, 38, 38);
        _drawRoundedRect(
          graphics,
          bounds: logoBounds,
          radius: 6,
          brush: greenBrush,
        );

        // Medical symbol inside logo: White caduceus curve + red crescent + "CP"
        final PdfPen whitePen2 = PdfPen(PdfColor(255, 255, 255), width: 1.8);
        final PdfPen redPen2 = PdfPen(brandRed, width: 1.8);
        graphics.drawLine(whitePen2, Offset(logoBounds.left + 19, logoBounds.top + 7), Offset(logoBounds.left + 19, logoBounds.top + 23));
        graphics.drawArc(Rect.fromLTWH(logoBounds.left + 13, logoBounds.top + 8, 12, 8), 0, 180, pen: redPen2);
        graphics.drawArc(Rect.fromLTWH(logoBounds.left + 13, logoBounds.top + 14, 12, 8), 180, 180, pen: whitePen2);

        // "CP" in white bold at bottom of logo
        final PdfFont logoCpFont = PdfStandardFont(PdfFontFamily.helvetica, 8, style: PdfFontStyle.bold);
        graphics.drawString(
          'CP',
          logoCpFont,
          brush: whiteBrush,
          bounds: Rect.fromLTWH(logoBounds.left, logoBounds.top + 25, logoBounds.width, 10),
          format: PdfStringFormat(alignment: PdfTextAlignment.center),
        );

        // Title next to logo
        graphics.drawString('CRESCENT', companyTitleFont, brush: darkGreenBrush, bounds: const Rect.fromLTWH(46, headerY - 1, 150, 16));
        graphics.drawString('PHARMA', companyTitleFont, brush: darkGreenBrush, bounds: const Rect.fromLTWH(46, headerY + 14, 150, 16));
        graphics.drawString('DAILY ORDER INVOICE', subTitleFont, brush: textDarkBrush, bounds: const Rect.fromLTWH(46, headerY + 30, 150, 12));
      }

      // --- Column B: QR Code & Verify Box (Center) ---
      final double qrBoxWidth = 66.0;
      final double qrBoxHeight = 72.0;
      final double qrBoxX = (pageWidth - qrBoxWidth) / 2;
      final double qrBoxY = headerY - 4;

      _drawRoundedRect(
        graphics,
        bounds: Rect.fromLTWH(qrBoxX, qrBoxY, qrBoxWidth, qrBoxHeight),
        radius: 5,
        brush: PdfBrushes.white,
        pen: greenPen,
      );

      // Real 2D QR Code
      final String qrData =
          'https://crescentpharma.com/verify?order=${order.orderNumber ?? '0'}&total=${safeTotal.toStringAsFixed(2)}';
      _drawQrCode(
        graphics,
        data: qrData,
        bounds: Rect.fromLTWH(qrBoxX + 9, qrBoxY + 6, 48, 48),
      );

      // "SCAN TO VERIFY" badge under QR
      final PdfFont qrScanFont =
          PdfStandardFont(PdfFontFamily.helvetica, 5.5, style: PdfFontStyle.bold);
      graphics.drawString(
        'SCAN TO VERIFY',
        qrScanFont,
        brush: greenBrush,
        bounds: Rect.fromLTWH(qrBoxX, qrBoxY + 57, qrBoxWidth, 10),
        format: PdfStringFormat(alignment: PdfTextAlignment.center),
      );

      // --- Column C: Crescent Pharma Office Details (Right) ---
      double companyY = headerY - 2;
      final PdfStringFormat rightAlign = PdfStringFormat(alignment: PdfTextAlignment.right);

      graphics.drawString('Crescent Pharma', headerBrandFont, brush: greenBrush, bounds: Rect.fromLTWH(0, companyY, pageWidth, 12), format: rightAlign);
      companyY += 13;
      graphics.drawString('House 12, Road 5, Dhanmondi, Dhaka-1205,', regularFont, brush: textDarkBrush, bounds: Rect.fromLTWH(0, companyY, pageWidth, 10), format: rightAlign);
      companyY += 11;
      graphics.drawString('Bangladesh', regularFont, brush: textDarkBrush, bounds: Rect.fromLTWH(0, companyY, pageWidth, 10), format: rightAlign);
      companyY += 11;

      // Email line with colored label
      const String emailPrefix = 'Email : ';
      const String emailVal = 'info@crescentpharma.com';
      final double emailValW = regularFont.measureString(emailVal).width;
      final double emailPreW = boldFont.measureString(emailPrefix).width;
      graphics.drawString(emailPrefix, boldFont, brush: greenBrush, bounds: Rect.fromLTWH(pageWidth - emailValW - emailPreW, companyY, emailPreW, 10));
      graphics.drawString(emailVal, regularFont, brush: textDarkBrush, bounds: Rect.fromLTWH(pageWidth - emailValW, companyY, emailValW, 10));
      companyY += 11;

      // Phone line with colored label
      const String phonePrefix = 'Phone: ';
      const String phoneVal = '+880 2 9876543';
      final double phoneValW = regularFont.measureString(phoneVal).width;
      final double phonePreW = boldFont.measureString(phonePrefix).width;
      graphics.drawString(phonePrefix, boldFont, brush: greenBrush, bounds: Rect.fromLTWH(pageWidth - phoneValW - phonePreW, companyY, phonePreW, 10));
      graphics.drawString(phoneVal, regularFont, brush: textDarkBrush, bounds: Rect.fromLTWH(pageWidth - phoneValW, companyY, phoneValW, 10));

      // ==========================================
      // SECTION 3: CUSTOMER CARD & PRINT DATE PILL
      // ==========================================
      const double customerCardY = 96.0;
      const double customerCardW = 295.0;
      const double customerCardH = 68.0;

      // Customer Card Container
      _drawRoundedRect(
        graphics,
        bounds: const Rect.fromLTWH(0, customerCardY, customerCardW, customerCardH),
        radius: 6,
        brush: PdfSolidBrush(cardBg),
        pen: cardBorderPen,
      );

      // Customer Data
      final String customerName = order.customer?.name ??
          customer?.name ??
          'IBN Sina Kollanpur';
      final String customerPhone = order.customer?.phone ??
          customer?.phone ??
          '01542356258';
      final String customerAddress = order.customer?.address ??
          order.shippingAddress ??
          customer?.address ??
          'Kollanpur';

      // MPO Name & Phone
      final String mpoName =
          (order.createdByUsername != null && order.createdByUsername!.isNotEmpty)
          ? order.createdByUsername!
          : (appData.read(kKeyUserName)?.toString() ?? 'fahad');
      final String mpoPhone =
          (appData.read(kPhone) ?? appData.read('contact') ?? '01751506022')
              .toString();
      final String mpoDisplay = mpoPhone.isNotEmpty ? '$mpoName ($mpoPhone)' : mpoName;

      double rowY = customerCardY + 7;
      const double col1X = 10.0;
      const double col2X = 72.0;
      const double lineGap = 13.5;

      // Row 1: Customer
      graphics.drawString('Customer :', boldFont, brush: textDarkBrush, bounds: Rect.fromLTWH(col1X, rowY, 60, 11));
      graphics.drawString(customerName, boldFont, brush: textDarkBrush, bounds: Rect.fromLTWH(col2X, rowY, customerCardW - col2X - 5, 11));
      rowY += lineGap;

      // Row 2: Phone
      graphics.drawString('Phone :', boldFont, brush: textDarkBrush, bounds: Rect.fromLTWH(col1X, rowY, 60, 11));
      graphics.drawString(customerPhone, regularFont, brush: textDarkBrush, bounds: Rect.fromLTWH(col2X, rowY, customerCardW - col2X - 5, 11));
      rowY += lineGap;

      // Row 3: Address
      graphics.drawString('Address :', boldFont, brush: textDarkBrush, bounds: Rect.fromLTWH(col1X, rowY, 60, 11));
      graphics.drawString(customerAddress, regularFont, brush: textDarkBrush, bounds: Rect.fromLTWH(col2X, rowY, customerCardW - col2X - 5, 11));
      rowY += lineGap;

      // Row 4: MPO
      graphics.drawString('MPO :', boldFont, brush: textDarkBrush, bounds: Rect.fromLTWH(col1X, rowY, 60, 11));
      graphics.drawString(mpoDisplay, regularFont, brush: textDarkBrush, bounds: Rect.fromLTWH(col2X, rowY, customerCardW - col2X - 5, 11));

      // --- Print Date Pill (Right) ---
      const double pillW = 180.0;
      const double pillH = 22.0;
      final double pillX = pageWidth - pillW;
      const double pillY = customerCardY + 18.0;

      _drawRoundedRect(
        graphics,
        bounds: Rect.fromLTWH(pillX, pillY, pillW, pillH),
        radius: 11,
        brush: PdfSolidBrush(pillBg),
        pen: pillBorderPen,
      );

      final String printDateTime = DateFormat('dd-MMM-yyyy hh:mm a')
          .format(DateTime.now())
          .replaceAll('AM', 'am')
          .replaceAll('PM', 'pm');
      const String printDateLabel = 'Print Date: ';
      final double labelW = boldFont.measureString(printDateLabel).width;
      final double dateW = regularFont.measureString(printDateTime).width;
      final double pillTextStartX = pillX + (pillW - (labelW + dateW)) / 2;

      graphics.drawString(printDateLabel, boldFont, brush: greenBrush, bounds: Rect.fromLTWH(pillTextStartX, pillY + 5.5, labelW, 11));
      graphics.drawString(printDateTime, regularFont, brush: textDarkBrush, bounds: Rect.fromLTWH(pillTextStartX + labelW, pillY + 5.5, dateW, 11));

      // ==========================================
      // SECTION 4: ORDER DATE & ORDER ID BAR
      // ==========================================
      const double orderBarY = 178.0;

      // Vertical Green Accent Bar on Left
      graphics.drawRectangle(
        brush: greenBrush,
        bounds: const Rect.fromLTWH(0, orderBarY, 3.5, 12.5),
      );

      // Order Date Text
      String orderDateStr;
      try {
        if (order.orderDate != null && order.orderDate!.isNotEmpty) {
          orderDateStr = DateFormat('dd-MMM-yyyy').format(DateTime.parse(order.orderDate!));
        } else {
          orderDateStr = DateFormat('dd-MMM-yyyy').format(DateTime.now());
        }
      } catch (_) {
        orderDateStr = order.orderDate ?? DateFormat('dd-MMM-yyyy').format(DateTime.now());
      }

      graphics.drawString('Order Date: ', orderMetaFont, brush: greenBrush, bounds: const Rect.fromLTWH(8, orderBarY - 1, 65, 14));
      graphics.drawString(orderDateStr, orderMetaFont, brush: textDarkBrush, bounds: const Rect.fromLTWH(73, orderBarY - 1, 100, 14));

      // Order ID on Right
      String cleanOrderId = order.orderNumber ?? '2026-0196';
      cleanOrderId = cleanOrderId.replaceFirst('#', '').trim();
      const String orderIdPrefix = 'Order ID: # ';
      final double idPreW = orderMetaFont.measureString(orderIdPrefix).width;
      final double idValW = orderMetaFont.measureString(cleanOrderId).width;

      graphics.drawString(orderIdPrefix, orderMetaFont, brush: redBrush, bounds: Rect.fromLTWH(pageWidth - idPreW - idValW, orderBarY - 1, idPreW, 14));
      graphics.drawString(cleanOrderId, orderMetaFont, brush: textDarkBrush, bounds: Rect.fromLTWH(pageWidth - idValW, orderBarY - 1, idValW, 14));

      // ==========================================
      // SECTION 5: PRODUCTS TABLE (PdfGrid)
      // ==========================================
      const double tableY = 196.0;
      final PdfGrid grid = PdfGrid();
      grid.columns.add(count: 6);
      grid.headers.add(1);

      // Exact Column Widths summing to pageWidth (525.27 pt)
      grid.columns[0].width = 30.0;     // SL
      grid.columns[1].width = 220.0;    // PRODUCT
      grid.columns[2].width = 68.0;     // SIZE
      grid.columns[3].width = 42.0;     // QTY
      grid.columns[4].width = 75.0;     // PRICE
      grid.columns[5].width = pageWidth - (30 + 220 + 68 + 42 + 75); // TOTAL (~90.27)

      // Header Row Styling
      final PdfGridRow headerRow = grid.headers[0];
      headerRow.cells[0].value = 'SL';
      headerRow.cells[1].value = 'PRODUCT';
      headerRow.cells[2].value = 'SIZE';
      headerRow.cells[3].value = 'QTY';
      headerRow.cells[4].value = 'PRICE';
      headerRow.cells[5].value = 'TOTAL';

      headerRow.style = PdfGridRowStyle(
        backgroundBrush: greenBrush,
        textBrush: whiteBrush,
        font: mediumBoldFont,
      );

      headerRow.cells[0].stringFormat = PdfStringFormat(alignment: PdfTextAlignment.center, lineAlignment: PdfVerticalAlignment.middle);
      headerRow.cells[1].stringFormat = PdfStringFormat(alignment: PdfTextAlignment.left, lineAlignment: PdfVerticalAlignment.middle);
      headerRow.cells[2].stringFormat = PdfStringFormat(alignment: PdfTextAlignment.center, lineAlignment: PdfVerticalAlignment.middle);
      headerRow.cells[3].stringFormat = PdfStringFormat(alignment: PdfTextAlignment.center, lineAlignment: PdfVerticalAlignment.middle);
      headerRow.cells[4].stringFormat = PdfStringFormat(alignment: PdfTextAlignment.center, lineAlignment: PdfVerticalAlignment.middle);
      headerRow.cells[5].stringFormat = PdfStringFormat(alignment: PdfTextAlignment.right, lineAlignment: PdfVerticalAlignment.middle);

      // Apply borders to header
      final PdfBorders gridBorders = PdfBorders(
        left: gridPen,
        right: gridPen,
        top: gridPen,
        bottom: gridPen,
      );
      for (int c = 0; c < 6; c++) {
        headerRow.cells[c].style.borders = gridBorders;
      }

      // Populate Items
      final PdfFont tableRegularFont = PdfStandardFont(PdfFontFamily.helvetica, 8.5);
      final PdfFont tableBoldFont = PdfStandardFont(PdfFontFamily.helvetica, 8.5, style: PdfFontStyle.bold);

      for (int i = 0; i < cartItems.length; i++) {
        final item = cartItems[i];
        final PdfGridRow row = grid.rows.add();

        String productName = 'Product';
        String size = '100ml';
        String qty = '1';
        String unitPriceStr = '0';
        String totalPriceStr = '0';

        try {
          productName = item.product.name ?? 'Unknown Product';
          if (item.product.unit != null && item.product.unit!.toString().trim().isNotEmpty) {
            size = item.product.unit.toString();
          }
          qty = item.quantity.toString();
          unitPriceStr = _formatCurrency(item.unitPrice);
          totalPriceStr = _formatCurrency(item.totalPrice);
        } catch (_) {}

        row.cells[0].value = (i + 1).toString();
        row.cells[1].value = productName;
        row.cells[2].value = size;
        row.cells[3].value = qty;
        row.cells[4].value = unitPriceStr;
        row.cells[5].value = totalPriceStr;

        row.cells[0].stringFormat = PdfStringFormat(alignment: PdfTextAlignment.center, lineAlignment: PdfVerticalAlignment.middle);
        row.cells[1].stringFormat = PdfStringFormat(alignment: PdfTextAlignment.left, lineAlignment: PdfVerticalAlignment.middle);
        row.cells[2].stringFormat = PdfStringFormat(alignment: PdfTextAlignment.center, lineAlignment: PdfVerticalAlignment.middle);
        row.cells[3].stringFormat = PdfStringFormat(alignment: PdfTextAlignment.center, lineAlignment: PdfVerticalAlignment.middle);
        row.cells[4].stringFormat = PdfStringFormat(alignment: PdfTextAlignment.center, lineAlignment: PdfVerticalAlignment.middle);
        row.cells[5].stringFormat = PdfStringFormat(alignment: PdfTextAlignment.right, lineAlignment: PdfVerticalAlignment.middle);

        // Styling cells
        for (int c = 0; c < 6; c++) {
          row.cells[c].style.borders = gridBorders;
        }
        row.cells[0].style.font = tableRegularFont;
        row.cells[1].style.font = tableRegularFont;
        row.cells[2].style.font = tableRegularFont;
        row.cells[2].style.textBrush = greenBrush; // SIZE in green as shown in design!
        row.cells[3].style.font = tableRegularFont;
        row.cells[4].style.font = tableRegularFont;
        row.cells[5].style.font = tableBoldFont;
      }

      grid.style.cellPadding = PdfPaddings(left: 6, right: 6, top: 5, bottom: 5);

      // Draw Grid
      final PdfLayoutResult gridResult = grid.draw(
        page: page,
        bounds: Rect.fromLTWH(0, tableY, pageWidth, pageSize.height - tableY - 140),
      )!;

      // ==========================================
      // SECTION 6: SUMMARY TOTALS (RIGHT ALIGNED)
      // ==========================================
      final double summaryW = 165.27; // Matches Price + Total columns
      final double summaryX = pageWidth - summaryW;
      final double labelColW = 75.0;
      final double valColW = summaryW - labelColW;
      double sumY = gridResult.bounds.bottom;

      final PdfPage activePage = gridResult.page;
      final PdfGraphics activeGraphics = activePage.graphics;

      const double rowH = 18.0;

      // 1. Subtotal Row
      activeGraphics.drawRectangle(pen: gridPen, bounds: Rect.fromLTWH(summaryX, sumY, labelColW, rowH));
      activeGraphics.drawRectangle(pen: gridPen, bounds: Rect.fromLTWH(summaryX + labelColW, sumY, valColW, rowH));
      activeGraphics.drawString('Subtotal:', mediumBoldFont, brush: textDarkBrush, bounds: Rect.fromLTWH(summaryX, sumY + 4, labelColW - 6, rowH), format: rightAlign);
      activeGraphics.drawString(_formatCurrency(safeSubtotal), mediumBoldFont, brush: textDarkBrush, bounds: Rect.fromLTWH(summaryX + labelColW, sumY + 4, valColW - 6, rowH), format: rightAlign);
      sumY += rowH;

      // 2. Discount Row
      activeGraphics.drawRectangle(pen: gridPen, bounds: Rect.fromLTWH(summaryX, sumY, labelColW, rowH));
      activeGraphics.drawRectangle(pen: gridPen, bounds: Rect.fromLTWH(summaryX + labelColW, sumY, valColW, rowH));
      activeGraphics.drawString('Discount', regularFont, brush: textDarkBrush, bounds: Rect.fromLTWH(summaryX, sumY + 4, labelColW - 6, rowH), format: rightAlign);
      activeGraphics.drawString('-${_formatCurrency(safeDiscount)}', boldFont, brush: redBrush, bounds: Rect.fromLTWH(summaryX + labelColW, sumY + 4, valColW - 6, rowH), format: rightAlign);
      sumY += rowH;

      // 3. Shipping Row
      activeGraphics.drawRectangle(pen: gridPen, bounds: Rect.fromLTWH(summaryX, sumY, labelColW, rowH));
      activeGraphics.drawRectangle(pen: gridPen, bounds: Rect.fromLTWH(summaryX + labelColW, sumY, valColW, rowH));
      activeGraphics.drawString('Shipping:', regularFont, brush: textDarkBrush, bounds: Rect.fromLTWH(summaryX, sumY + 4, labelColW - 6, rowH), format: rightAlign);
      activeGraphics.drawString('0.00', regularFont, brush: textDarkBrush, bounds: Rect.fromLTWH(summaryX + labelColW, sumY + 4, valColW - 6, rowH), format: rightAlign);
      sumY += rowH;

      // 4. TOTAL Green Banner Row
      const double totalH = 26.0;
      activeGraphics.drawRectangle(brush: greenBrush, bounds: Rect.fromLTWH(summaryX, sumY, summaryW, totalH));

      final PdfFont totalTitleFont = PdfStandardFont(PdfFontFamily.helvetica, 11, style: PdfFontStyle.bold);
      final PdfFont totalValFont = PdfStandardFont(PdfFontFamily.helvetica, 13, style: PdfFontStyle.bold);

      activeGraphics.drawString('TOTAL:', totalTitleFont, brush: whiteBrush, bounds: Rect.fromLTWH(summaryX + 10, sumY + 6, labelColW, totalH));
      activeGraphics.drawString(_formatCurrency(safeTotal), totalValFont, brush: whiteBrush, bounds: Rect.fromLTWH(summaryX + labelColW, sumY + 5, valColW - 8, totalH), format: rightAlign);

      // ==========================================
      // SECTION 7: SIGNATURES SECTION (BOTTOM)
      // ==========================================
      final double sigY = pageSize.height - 85.0;
      final PdfPen sigLinePen = PdfPen(textDark, width: 1.0);
      const double sigLineWidth = 135.0;

      // Left: Service Provided By
      const double leftSigX = 25.0;
      activeGraphics.drawLine(sigLinePen, Offset(leftSigX, sigY), Offset(leftSigX + sigLineWidth, sigY));
      activeGraphics.drawString(
        'Service Provided By',
        boldFont,
        brush: textDarkBrush,
        bounds: Rect.fromLTWH(leftSigX, sigY + 6, sigLineWidth, 12),
        format: PdfStringFormat(alignment: PdfTextAlignment.center),
      );

      // Right: Received By
      final double rightSigX = pageWidth - sigLineWidth - 25.0;
      activeGraphics.drawLine(sigLinePen, Offset(rightSigX, sigY), Offset(rightSigX + sigLineWidth, sigY));
      activeGraphics.drawString(
        'Received By',
        boldFont,
        brush: textDarkBrush,
        bounds: Rect.fromLTWH(rightSigX, sigY + 6, sigLineWidth, 12),
        format: PdfStringFormat(alignment: PdfTextAlignment.center),
      );

      // ==========================================
      // SECTION 8: FOOTER (BOTTOM-MOST)
      // ==========================================
      final double footerY = pageSize.height - 22.0;
      const String thankText = 'Thank you for choosing ';
      const String companyFooterText = 'Crescent Pharma';

      final double thankW = regularFont.measureString(thankText).width;
      final double companyW = boldFont.measureString(companyFooterText).width;
      final double footerStartX = (pageWidth - (thankW + companyW)) / 2;

      activeGraphics.drawString(thankText, regularFont, brush: textGreyBrush, bounds: Rect.fromLTWH(footerStartX, footerY, thankW, 10));
      activeGraphics.drawString(companyFooterText, boldFont, brush: greenBrush, bounds: Rect.fromLTWH(footerStartX + thankW, footerY, companyW, 10));

      // 6. Save PDF to device and launch
      final List<int> bytes = await document.save();
      document.dispose();

      final Directory directory = await getApplicationDocumentsDirectory();
      final String rawOrderRef =
          (order.orderNumber ?? '${DateTime.now().millisecondsSinceEpoch}')
              .replaceAll(RegExp(r'[^a-zA-Z0-9._-]'), '_');
      final String invoiceFileName = 'Invoice_$rawOrderRef.pdf';
      final String filePath = '${directory.path}/$invoiceFileName';
      final File file = File(filePath);
      await file.writeAsBytes(bytes, flush: true);

      EasyLoading.dismiss();
      AppToast.success('Invoice downloaded: $invoiceFileName');

      // Open PDF directly, or fall back to share sheet if no viewer can open it
      final openResult = await OpenFile.open(filePath);
      if (openResult.type != ResultType.done) {
        await SharePlus.instance.share(
          ShareParams(
            files: [XFile(filePath)],
            text: 'Invoice ${order.orderNumber ?? ''}',
          ),
        );
      }
    } catch (e) {
      EasyLoading.dismiss();
      AppToast.error('Failed to download invoice: $e');
    }
  }

  // --- Helper: Format currency (no decimal if integer, e.g. 1070, 3210) ---
  static String _formatCurrency(dynamic value) {
    final double numericValue = value is num
        ? value.toDouble()
        : (double.tryParse(value?.toString() ?? '') ?? 0.0);
    if (numericValue % 1 == 0) {
      return numericValue.toInt().toString();
    }
    return numericValue.toStringAsFixed(2);
  }

  // --- Helper: Draw Rounded Rectangle with PdfPath ---
  static void _drawRoundedRect(
    PdfGraphics graphics, {
    required Rect bounds,
    required double radius,
    PdfBrush? brush,
    PdfPen? pen,
  }) {
    final PdfPath path = PdfPath();
    final double d = radius * 2;
    path.addArc(Rect.fromLTWH(bounds.left, bounds.top, d, d), 180, 90);
    path.addLine(Offset(bounds.left + radius, bounds.top), Offset(bounds.right - radius, bounds.top));
    path.addArc(Rect.fromLTWH(bounds.right - d, bounds.top, d, d), 270, 90);
    path.addLine(Offset(bounds.right, bounds.top + radius), Offset(bounds.right, bounds.bottom - radius));
    path.addArc(Rect.fromLTWH(bounds.right - d, bounds.bottom - d, d, d), 0, 90);
    path.addLine(Offset(bounds.right - radius, bounds.bottom), Offset(bounds.left + radius, bounds.bottom));
    path.addArc(Rect.fromLTWH(bounds.left, bounds.bottom - d, d, d), 90, 90);
    path.closeFigure();
    graphics.drawPath(path, brush: brush, pen: pen);
  }

  // --- Helper: Draw 2D Vector QR Code on PDF ---
  static void _drawQrCode(
    PdfGraphics graphics, {
    required String data,
    required Rect bounds,
  }) {
    try {
      final QrCode qrCode = QrCode(
        payload: QrPayload.fromString(data),
        errorCorrectLevel: QrErrorCorrectLevel.medium,
      );
      final QrImage qrImage = QrImage(qrCode);
      final int count = qrImage.moduleCount;
      final double cellSize = bounds.width / count;

      for (int r = 0; r < count; r++) {
        for (int c = 0; c < count; c++) {
          if (qrImage.isDark(r, c)) {
            graphics.drawRectangle(
              brush: PdfBrushes.black,
              bounds: Rect.fromLTWH(
                bounds.left + c * cellSize,
                bounds.top + r * cellSize,
                cellSize,
                cellSize,
              ),
            );
          }
        }
      }
    } catch (_) {
      // Fallback: draw placeholder if QR data generation encounters error
      graphics.drawRectangle(
        pen: PdfPen(PdfColor(180, 180, 180), width: 0.5),
        bounds: bounds,
      );
    }
  }
}
