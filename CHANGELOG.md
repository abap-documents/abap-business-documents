# Changes

## 0.7.1

Fix the total of a quotation, an order confirmation, a purchase order, a pro forma invoice and a credit note with an amount paid in advance. `Order total` and the like showed what was still open, so it did not match the net amount and the VAT above it. They show what the document is worth: net amount, VAT and rounding. `Amount due` of an invoice and `Outstanding balance` of a reminder or a demand stay what is still to be paid.

Fix `remaining` for an allowance or charge of a line given by base amount and percentage of which nothing is left. It stayed with an amount of zero, and `calculate` made a cent of it again, so the partial invoices did not add up to the order. It is removed.

Write a quantity with the decimals it needs in every output. How many zeros followed (`2` or `2.000000`) depended on the system.

Fix a line break or a tab in the name of an item on a packing slip, delivery note and return note. It printed as `?`; it is a blank now.

Fix the validity date of a quotation. `successor` handed it on to the order, and from there it became the due date of the invoice. An order made from a quotation has no due date until you set one.

Print the allowances and charges of the document, the rounding and, for an amount that is open, what is already paid. The lines did not add up to the net amount and the amount due without them. The HTML output also shows the net amount and the VAT, as the PDF and the Word document do.

Build against abap-pdf 0.11.1 and abap-einvoice 0.7.1. Pull these versions with this one.

## 0.7.0

Include the brand profiles, the cross-format checks, the document flow balance and the layout block check: `zabapdoc_cl_adoc_brand`, `zabapdoc_cl_adoc_checks`, `zabapdoc_cl_adoc_flow` and `zabapdoc_cl_adoc_layout` move here unchanged from abap-branding 0.1.0, abap-document-checks 0.1.0, abap-document-flow 0.1.0 and abap-layout 0.2.0. abap-templates is no longer a dependency. Migration: remove those four packages before pulling this release. Calling code needs no change.

Fix the Word document of `render` and `compose`: a text with `&`, `<` or `>` (a buyer `Smith & Sons`) was escaped twice and showed as `Smith &amp; Sons`. The text of a paragraph is passed on as it is; abap-docx escapes it.

Fix the quotation without a validity date: with an empty `due` the PDF and the Word document said `Valid until 0000-00-00`. The line is left out now.

Fix the line of issue date and order reference in the PDF and the Word document: a document without a buyer order ended it with `/`, one without an issue date started it with `0000-00-00`. The line names what the document has, and is left out without both.

`successor` hands the issue date of an invoice on with its number, so a credit note names the date of the invoice it corrects (BT-26).

`from_invoice` takes the type code 261, a self-billed credit note, as `CREDIT`. It became an `INVOICE`, and `compose` wrote it with the type code 380.

The PDF prints the header of a brand that is not a complete valid profile, as the Word document does and as both do with the footer.

`remaining` gives allowances, charges, paid amount and rounding the share of what is left. They stayed whole, so every partial invoice granted the full allowance. What is left is the amount less the rounded share of what is gone: all parts add up to the order.

`compose` without `base` keeps the buyer reference, the paid amount and the exemption reasons: `ty_document` has the new last fields `buyer_ref`, `paid` and `taxes`, and `from_invoice` fills them. A payment reminder without `base` therefore names the balance and no longer the full amount. Empty fields are taken from `base`, as before. Except for a credit note: with a paid invoice as `base` its total was reduced by that payment, down to 0.00.

`successor` leaves the payment reference of the invoice in a reminder and in a payment demand. It was replaced with the number of the reminder, which the seller cannot match with the invoice.

A `<b>` or `<br>` in the data, such as in a name, is text in the Word document. abap-docx took it for markup.

`price_for` returns 0 for a schedule with a negative price or quantity in any tier. It looked only at the tiers up to the matching one.

Declare `ty_document` before the methods that use it.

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
