# Changes

## 0.7.0

Include the brand profiles and the cross-format checks: `zabapdoc_cl_adoc_brand` and `zabapdoc_cl_adoc_checks` move here unchanged from abap-branding 0.1.0 and abap-document-checks 0.1.0. Migration: remove those two packages before pulling this release. Calling code needs no change.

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
