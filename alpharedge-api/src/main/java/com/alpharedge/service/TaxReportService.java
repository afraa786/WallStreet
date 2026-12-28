package com.alpharedge.service;

import com.alpharedge.dto.tax.TaxSummary;
import com.itextpdf.text.*;
import com.itextpdf.text.pdf.PdfPCell;
import com.itextpdf.text.pdf.PdfPTable;
import com.itextpdf.text.pdf.PdfWriter;
import lombok.extern.slf4j.Slf4j;
import org.springframework.stereotype.Service;

import java.io.ByteArrayOutputStream;
import java.math.BigDecimal;
import java.time.LocalDate;
import java.time.format.DateTimeFormatter;
import java.util.List;

/**
 * Capital gains report as a PDF: summary, FIFO-matched sells, and the calculation steps.
 * Amounts are written as "Rs." because the built-in PDF fonts have no rupee sign.
 */
@Slf4j
@Service
public class TaxReportService {

    private static final BaseColor INK = new BaseColor(23, 23, 23);
    private static final BaseColor MUTED = new BaseColor(110, 110, 110);
    private static final BaseColor LINE = new BaseColor(225, 225, 225);
    private static final BaseColor HEAD_BG = new BaseColor(245, 245, 245);
    private static final BaseColor GREEN = new BaseColor(31, 138, 110);
    private static final BaseColor RED = new BaseColor(200, 60, 55);
    private static final DateTimeFormatter DAY = DateTimeFormatter.ofPattern("dd MMM yyyy");

    private Font font(float size, int style, BaseColor color) {
        return new Font(Font.FontFamily.HELVETICA, size, style, color);
    }

    public byte[] generateTaxReport(TaxSummary s) {
        try (ByteArrayOutputStream out = new ByteArrayOutputStream()) {
            Document doc = new Document(PageSize.A4, 40, 40, 44, 44);
            PdfWriter.getInstance(doc, out);
            doc.open();
            summaryPage(doc, s);
            doc.newPage();
            lotsPage(doc, s);
            doc.newPage();
            stepsPage(doc, s);
            doc.close();
            return out.toByteArray();
        } catch (Exception ex) {
            log.error("Error generating tax PDF", ex);
            throw new IllegalStateException("PDF generation failed: " + ex.getMessage(), ex);
        }
    }

    // ── Page 1 ───────────────────────────────────────────────────────────────

    private void summaryPage(Document doc, TaxSummary s) throws DocumentException {
        doc.add(new Paragraph("WallStreet capital gains report", font(20, Font.BOLD, INK)));
        doc.add(spaced(new Paragraph("Listed equity shares, FY " + s.getFinancialYear()
                + "  |  generated " + LocalDate.now().format(DAY), font(10, Font.NORMAL, MUTED)), 18));

        PdfPTable boxes = new PdfPTable(3);
        boxes.setWidthPercentage(100);
        boxes.addCell(box("Short-term gain (111A)", rs(s.getNetShortTermGain()), INK));
        boxes.addCell(box("Taxable long-term gain (112A)", rs(s.getTaxableLongTermGain()), INK));
        boxes.addCell(box("Tax payable incl. cess", rs(s.getTotalTax()), RED));
        boxes.setSpacingAfter(18);
        doc.add(boxes);

        PdfPTable t = table(new float[]{3f, 1.4f});
        row(t, "Short-term gains", rs(s.getShortTermGain()));
        row(t, "Short-term losses", rs(s.getShortTermLoss()));
        row(t, "Long-term gains", rs(s.getLongTermGain()));
        row(t, "Long-term losses", rs(s.getLongTermLoss()));
        row(t, "Net short-term after set-off", rs(s.getNetShortTermGain()));
        row(t, "Net long-term after set-off", rs(s.getNetLongTermGain()));
        row(t, "Long-term exemption used (limit " + rs(s.getLtcgExemptionLimit()) + ")", rs(s.getLtcgExemptionUsed()));
        row(t, "Tax on short-term gains", rs(s.getShortTermTax()));
        row(t, "Tax on long-term gains", rs(s.getLongTermTax()));
        row(t, "Health and education cess (4%)", rs(s.getCess()));
        rowBold(t, "Total tax", rs(s.getTotalTax()));
        row(t, "Short-term loss to carry forward", rs(s.getShortTermLossCarriedForward()));
        row(t, "Long-term loss to carry forward", rs(s.getLongTermLossCarriedForward()));
        t.setSpacingAfter(18);
        doc.add(t);

        if (s.getWarnings() != null && !s.getWarnings().isEmpty()) {
            doc.add(new Paragraph("Check these", font(11, Font.BOLD, INK)));
            for (String w : s.getWarnings()) doc.add(new Paragraph("- " + ascii(w), font(9, Font.NORMAL, INK)));
            doc.add(new Paragraph(" "));
        }

        Paragraph note = new Paragraph(
                "Rates: short-term 20% and long-term 12.5% on sales from 23 July 2024 (15% and 10% before). "
                + "Long-term gains up to Rs. 1.25 lakh a year are exempt from FY 2024-25. Shares held for more than "
                + "12 months are long-term. Short-term losses are set off against short-term and then long-term gains; "
                + "long-term losses only against long-term gains. Surcharge, the Section 87A rebate and the 31 Jan 2018 "
                + "grandfathering of cost are not applied. Brokerage and other selling costs are not deducted. "
                + "This report is prepared from trades you entered. It is not tax advice: confirm the figures with a "
                + "chartered accountant before filing Schedule CG of your return.",
                font(8.5f, Font.ITALIC, MUTED));
        note.setAlignment(Element.ALIGN_JUSTIFIED);
        doc.add(note);
    }

    // ── Page 2 ───────────────────────────────────────────────────────────────

    private void lotsPage(Document doc, TaxSummary s) throws DocumentException {
        doc.add(spaced(new Paragraph("Sells matched to buys (first in, first out)", font(14, Font.BOLD, INK)), 10));
        List<TaxSummary.MatchedLot> lots = s.getMatchedLots();
        if (lots == null || lots.isEmpty()) {
            doc.add(new Paragraph("No sells in this financial year.", font(10, Font.NORMAL, MUTED)));
            return;
        }
        PdfPTable t = table(new float[]{1.6f, 0.8f, 1.3f, 1.2f, 1.3f, 1.2f, 0.8f, 0.7f, 1.4f});
        for (String h : new String[]{"Stock", "Qty", "Bought", "Buy price", "Sold", "Sell price", "Days", "Term", "Gain"}) {
            head(t, h);
        }
        for (TaxSummary.MatchedLot l : lots) {
            cell(t, l.getSymbol(), Element.ALIGN_LEFT, INK);
            cell(t, plain(l.getQuantity()), Element.ALIGN_RIGHT, INK);
            cell(t, l.getBuyDate().format(DAY), Element.ALIGN_LEFT, INK);
            cell(t, num(l.getBuyPrice()), Element.ALIGN_RIGHT, INK);
            cell(t, l.getSellDate().format(DAY), Element.ALIGN_LEFT, INK);
            cell(t, num(l.getSellPrice()), Element.ALIGN_RIGHT, INK);
            cell(t, String.valueOf(l.getDaysHeld()), Element.ALIGN_RIGHT, INK);
            cell(t, l.isLongTerm() ? "LT" : "ST", Element.ALIGN_CENTER, INK);
            cell(t, num(l.getGain()), Element.ALIGN_RIGHT, l.getGain().signum() < 0 ? RED : GREEN);
        }
        doc.add(t);
    }

    // ── Page 3 ───────────────────────────────────────────────────────────────

    private void stepsPage(Document doc, TaxSummary s) throws DocumentException {
        doc.add(spaced(new Paragraph("How the numbers were worked out", font(14, Font.BOLD, INK)), 10));
        int i = 1;
        for (String step : s.getCalculationSteps()) {
            Paragraph p = new Paragraph(i++ + ".  " + ascii(step), font(9.5f, Font.NORMAL, INK));
            p.setSpacingAfter(3);
            doc.add(p);
        }
    }

    // ── Helpers ──────────────────────────────────────────────────────────────

    private PdfPCell box(String label, String value, BaseColor valueColor) {
        PdfPCell c = new PdfPCell();
        c.setBorderColor(LINE);
        c.setPadding(12);
        c.addElement(new Paragraph(label, font(8.5f, Font.NORMAL, MUTED)));
        c.addElement(new Paragraph(value, font(15, Font.BOLD, valueColor)));
        return c;
    }

    private PdfPTable table(float[] widths) throws DocumentException {
        PdfPTable t = new PdfPTable(widths.length);
        t.setWidthPercentage(100);
        t.setWidths(widths);
        t.setHeaderRows(0);
        return t;
    }

    private void row(PdfPTable t, String label, String value) {
        cell(t, label, Element.ALIGN_LEFT, INK);
        cell(t, value, Element.ALIGN_RIGHT, INK);
    }

    private void rowBold(PdfPTable t, String label, String value) {
        for (String text : new String[]{label, value}) {
            PdfPCell c = new PdfPCell(new Phrase(text, font(10, Font.BOLD, INK)));
            c.setBackgroundColor(HEAD_BG);
            c.setBorderColor(LINE);
            c.setPadding(6);
            c.setHorizontalAlignment(text.equals(label) ? Element.ALIGN_LEFT : Element.ALIGN_RIGHT);
            t.addCell(c);
        }
    }

    private void head(PdfPTable t, String text) {
        PdfPCell c = new PdfPCell(new Phrase(text, font(8, Font.BOLD, INK)));
        c.setBackgroundColor(HEAD_BG);
        c.setBorderColor(LINE);
        c.setPadding(5);
        t.addCell(c);
    }

    private void cell(PdfPTable t, String text, int align, BaseColor color) {
        PdfPCell c = new PdfPCell(new Phrase(text, font(8.5f, Font.NORMAL, color)));
        c.setBorderColor(LINE);
        c.setPadding(5);
        c.setHorizontalAlignment(align);
        t.addCell(c);
    }

    private static Paragraph spaced(Paragraph p, float after) {
        p.setSpacingAfter(after);
        return p;
    }

    /** Indian grouping: 12,34,567.89 */
    static String num(BigDecimal v) {
        BigDecimal value = (v == null ? BigDecimal.ZERO : v).setScale(2, java.math.RoundingMode.HALF_UP);
        String sign = value.signum() < 0 ? "-" : "";
        String[] parts = value.abs().toPlainString().split("\\.");
        String whole = parts[0];
        StringBuilder grouped = new StringBuilder();
        if (whole.length() > 3) {
            String head = whole.substring(0, whole.length() - 3);
            for (int i = 0; i < head.length(); i++) {
                if (i > 0 && (head.length() - i) % 2 == 0) grouped.append(',');
                grouped.append(head.charAt(i));
            }
            grouped.append(',').append(whole.substring(whole.length() - 3));
        } else {
            grouped.append(whole);
        }
        return sign + grouped + "." + parts[1];
    }

    private static String rs(BigDecimal v) {
        return "Rs. " + num(v);
    }

    private static String plain(BigDecimal v) {
        return v == null ? "0" : v.stripTrailingZeros().toPlainString();
    }

    /** The built-in fonts are Latin-1 only. */
    private static String ascii(String s) {
        return s.replace("₹", "Rs. ").replace("×", "x").replace("—", "-").replace("–", "-");
    }
}
