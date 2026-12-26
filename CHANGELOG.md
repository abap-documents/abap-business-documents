# Changes

## 0.7.0

Include the brand profiles, the cross-format checks, the document flow balance and the layout block check: `zabapdoc_cl_adoc_brand`, `zabapdoc_cl_adoc_checks`, `zabapdoc_cl_adoc_flow` and `zabapdoc_cl_adoc_layout` move here unchanged from abap-branding 0.1.0, abap-document-checks 0.1.0, abap-document-flow 0.1.0 and abap-layout 0.2.0. abap-templates is no longer a dependency. Migration: remove those four packages before pulling this release. Calling code needs no change.

Fix the Word document of `render` and `compose`: a text with `&`, `<` or `>` (a buyer `Smith & Sons`) was escaped twice and showed as `Smith &amp; Sons`. The text of a paragraph is passed on as it is; abap-docx escapes it.

Fix the quotation without a validity date: with an empty `due` the PDF and the Word document said `Valid until 0000-00-00`. The line is left out now.

Build against abap-pdf 0.11.0, abap-einvoice 0.7.0, abap-docx, abap-label and abap-chart 0.6.1 and abap-html 0.3.0. Pull these versions with this one.

## 0.6.0

Separate buyer orders, sales orders, dispatch and preceding invoices. Preserve payable rounding. Migration: set buyer_order explicitly instead of using reference for a purchase order.

## 0.5.0

Calculate remaining quantities by line and unit, select volume prices and reconcile receipts, credits and excess payments.

## 0.4.0

Derive linked documents with successor, label commercial totals by kind and include brand and reference text in Word. Review inherited dates and financial data before issue.

## 0.3.0

Add typed document composition, optional design profiles and XML reconciliation. Existing render calls are supported.

## 0.2.0

Create price-free packing slips and printable order sets with the coordinated library releases.

## 0.1.0

Business document set. Initial release with synthetic tests.
