# EkaPlus — Integrasi Sales Order Detail ERPNext

## Tujuan dan batasan
Implementasikan Ringkasan, Rincian Barang, Pengiriman, Invoice, serta detail dokumen dan riwayat per barang pada Flutter existing. Perbaiki bug Semua (0) meskipun SO memiliki items. Pertahankan desain, icon kotak barang (tanpa image), arsitektur dan state management existing. Jangan membuat backend/endpoint baru atau mengubah Sales Order List. Jangan gunakan dummy sebagai fallback.

## Konfigurasi cabang
List existing: POST https://api-ekaplusdev.ekatunggal.com/api/resource/branch_customer/method/get_customer_transactions_by_scope. Gunakan branch_id dan name asli dari hasil list, bukan transaction_no yang ditambahkan kode cabang. Contoh branch_id=59, name=SO-2026-12-0141PKN. GET /api/resource/branch/59?spec={"fields":["id","city","url","token"]} pada API EkaPlus. Gunakan URL ERPNext hasil konfigurasi (contoh https://pekanbaru.etmindonesia.com), Authorization token sesuai mekanisme existing. Encode path dan query dengan HTTP client. Jangan hardcode token, URL cabang atau ID contoh. Cache konfigurasi hanya dalam konteks session/cabang yang sesuai. Jangan log token atau full response. Akses langsung dari Flutter mengikuti keputusan user, tetapi credential ERPNext yang dapat diakses client merupakan risiko keamanan: permission dan isolasi customer harus ditegakkan oleh server; filter UI bukan authorization. Jangan mengklaim risiko ini selesai dengan menyembunyikan field.

## Endpoint dan kontrak
Semua endpoint berikut relatif terhadap URL ERPNext cabang aktif.

### SO detail
GET /api/resource/Sales Order/{name}
Response: {"data": { ... , "items": [...] }}. Parse object data, bukan data.orders.
Header fields: name, customer, customer_name, transaction_date, delivery_date, payment_terms_template, status, docstatus, delivery_status, billing_status, per_delivered, per_billed, customer_address, address_display, currency, grand_total, items. Optional: po_no, po_date, shipping_address, shipping_address_name, total, net_total, discount_amount, total_taxes_and_charges, rounding_adjustment, rounded_total, opsi_pengiriman.
Item fields: name, idx, item_code, item_name, description, qty, uom, rate, amount, delivery_date, delivered_qty, returned_qty, billed_amt. Optional fields nullable; do not require absent dummy fields.

### DN list
GET /api/resource/Delivery Note
filters = [["Delivery Note Item","against_sales_order","=",soName],["docstatus","=",1]]
fields = ["name","docstatus","customer","customer_name","posting_date","posting_time","status","is_return","return_against","total_qty","shipping_address","customer_address","address_display","transporter_name","driver_name","vehicle_no","lr_no","lr_date"]
order_by = posting_date desc, posting_time desc, name asc

### SI list
GET /api/resource/Sales Invoice
filters = [["Sales Invoice Item","sales_order","=",soName],["docstatus","=",1]]
fields = ["name","docstatus","customer","customer_name","posting_date","due_date","status","currency","grand_total","outstanding_amount","is_return","return_against","update_stock","payment_terms_template"]
order_by = posting_date desc, name asc

List response: {"data":[...]} (not detail object). User verified child filters with fields=["*"]; DN docstatus filter verified, SI docstatus addition and narrow field lists/order/pagination still need integration testing. Use limit_page_length=100 and limit_start=0, increment offset by raw page length until short/empty page; deduplicate documents by name within branch and doctype, detect repeated pages. Do not assume a single page is complete.

### DN detail
GET /api/resource/Delivery Note/{name}
Header: name, customer_name, posting_date, posting_time, status, docstatus, is_return, return_against, customer_address, address_display, shipping_address, total_qty, lr_date, items. Optional transport fields as in list; hide when absent.
Items: name, idx, item_code, item_name, description, qty, uom, qty_ordered, returned_qty, against_sales_order, so_detail.

### SI detail
GET /api/resource/Sales Invoice/{name}
Header: name, customer_name, posting_date, due_date, status, docstatus, currency, total, net_total, discount_amount, total_taxes_and_charges, grand_total, rounded_total, rounding_adjustment, outstanding_amount, payment_terms_template, is_return, return_against, update_stock, customer_address, address_display, items.
Items: name, idx, item_code, item_name, description, qty, uom, rate, amount, net_amount, sales_order, so_detail, delivery_note, dn_detail.
Both detail responses use data object with items array. Do not expose valuation_rate, incoming_rate, gross_profit, internal stock/accounting, or staff metadata.

## Business logic and UI
- Ringkasan: SO grand_total, status, transaction_date, delivery_date, payment term, per_delivered and per_billed. Completed/fully billed is not paid. Address customer is not automatically shipping address; sanitize HTML to plain text.
- Rincian Barang: parse every data.items row. Use name as row identity, never item_code. Parse numeric int/double via num.toDouble(); preserve fractional qty and signed return values. Missing required data or malformed arrays are errors, not empty lists. Semua = all rows. remaining_qty=max(qty-delivered_qty,0), over_delivered_qty=max(delivered_qty-qty,0); pending_delivery_qty=0 for Closed/Cancelled, otherwise remaining for active orders (On Hold should be shown as held, not promised delivery). Pending filter includes active undelivered rows. Item delivery status: fully delivered when positive ordered qty is fulfilled, partial when positive delivered below qty, otherwise not delivered; distinguish closed/cancelled/held. Overdue only for active pending qty after item delivery_date (fallback SO delivery_date if present), using local business date; no date means unknown. Do not subtract returned_qty again without verifying ERP semantics. Total Pesanan from SO grand_total, not sum of item amount. Avoid summing mixed UOMs.
- Pengiriman: load related DN list; show document number, posting date, document status and return marker. Summary from SO per_delivered and fulfilled SO row count; DN total_qty is whole document, not SO qty. Completed DN is document status, not proof of receipt. No invented tracking/driver/receipt date. On detail, default to rows where against_sales_order == active SO name. Show matched quantities grouped by UOM. Retain whole-document metadata with explicit labels if needed.
- Invoice: load related SI list; show document number, posting date, due date, status, grand_total and outstanding_amount explicitly as whole invoice amounts. Summary: unique invoice count and SO per_billed, not aggregate debt of SO. Reuse existing Tagihan status component (Paid/Lunas, Unpaid/Belum lunas, Partly Paid/Dibayar sebagian, Overdue/Lewat jatuh tempo; return/credit note distinct, unknown status safe fallback). Do not infer payment from SO per_billed or SI paid_amount. On detail default to rows where sales_order == active SO name. Show sum of matched amount as subtotal barang SO, not invoice grand total or SO outstanding. Show whole invoice totals separately with clear labels. Do not allocate invoice-level taxes, discounts, rounding or outstanding proportionally without approved business rule. If other SO rows are shown in existing full-document view, require authorized customer scope and clear separate labeling; default scoped view excludes them.
- Riwayat per barang: match DN against_sales_order and so_detail == SO item.name; match SI sales_order and so_detail == SO item.name. SI dn_detail links DN item.name and delivery_note links DN name. Never match solely by item_code. Missing links are unresolved, not guessed. SI item.delivered_qty is not delivery truth. For update_stock=1 invoices without DN, do not fabricate DN; use SO delivery progress. Return docs retain signed quantities/amounts, do not double count original and return; validate return linkage with real samples before net calculations.
- Lazy load DN/SI on first tab visit; independent loading/error/empty/retry states, cache per branch+SO+doctype+document within authorized session, invalidate on refresh/customer switch. Detail fetch on tap; for item history fetch relevant detail documents as needed with bounded concurrency and reuse cache. Do not show zero counts while loading or failed. Guard against stale async results when switching orders.

## Actual sample and acceptance criteria
SO SO-2026-12-0141PKN: Completed, 100% delivered/billed, 90 Hari, total Rp5.966.250. One item name=02tpedpjlm, item_code=0060100900044, item_name=HDP CT 7 MM HITAM 1.85X2.05 M, qty=150 LBR, delivered_qty=150, rate=39775, amount=5966250. Semua (1), Belum Terkirim (0), Sudah terkirim.
DN BBK-2026-12-ET-00043-1: posting_date 2026-12-29, Completed, total_qty=480. Two rows: other SO SO-2026-12-0125PKN-1, 330 LBR; active SO row name=2u8mc3na2e, against_sales_order=SO-2026-12-0141PKN, so_detail=02tpedpjlm, qty=150 LBR. Scoped DN detail shows only 150 LBR, not 480. Pengiriman summary: 1 document, 1/1 fulfilled rows, 100%.
SI SJPKN-2026-12-ET-00043-1: posting_date 2026-12-29, due_date 2027-03-29, Unpaid, grand_total=18737250, outstanding_amount=18737250. Two rows: other SO 330 LBR amount=12771000; active row name=3uq5fc9duu, sales_order=SO-2026-12-0141PKN, so_detail=02tpedpjlm, delivery_note=BBK-2026-12-ET-00043-1, dn_detail=2u8mc3na2e, qty=150 LBR, amount=5966250, delivered_qty=0. Scoped detail shows subtotal Rp5.966.250 and separately whole invoice total/outstanding Rp18.737.250. Invoice summary: 1 invoice, 100% billed, Belum lunas. Item history: one DN and one SI matching row.

## Implementation and testing
Trace root cause from API client -> DTO -> mapper -> repository -> Cubit/Bloc -> widget before fixing. Add sanitized fixtures based on real response shapes and test parsing object vs list, int/double, null optional, malformed items, all/pending, partial delivery, repeated item_code with distinct row IDs, mixed UOM, cancelled/closed, combined SO documents, return and update_stock cases, duplicate pagination, error/retry and stale state. Run flutter analyze and relevant flutter test. Report root cause, files changed, tests/results and unresolved issues. Do not claim tests passed without running. Partial delivery, returns, stock-updating invoices and other branch schemas are not yet verified with live examples; test synthetic cases and flag remaining live validation.
