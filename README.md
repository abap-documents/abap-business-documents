# abap-business-documents

Business document set.

## Installation

From 0.7 four small classes are part of this package: the brand profiles (`zabapdoc_cl_adoc_brand`), the cross-format checks (`zabapdoc_cl_adoc_checks`), the remaining-quantity check of the document flow (`zabapdoc_cl_adoc_flow`) and the layout block check (`zabapdoc_cl_adoc_layout`). They came from abap-branding, abap-document-checks, abap-document-flow and abap-layout, which are no longer needed. If any of those is installed in its own package, uninstall it before pulling 0.7, so that each class belongs to one package only. The class names and their methods are unchanged, so calling code stays as it is.

abap-templates is no longer a dependency: this package never called it. Its class moves to [abap-textblocks](https://github.com/abap-documents/abap-textblocks); install that for template resolution.

Install these dependencies with abapGit first. Use matching 702 branches on older systems.

- [abap-einvoice](https://github.com/abap-documents/abap-einvoice/tree/7a7e9f77cb7de1fb05c9c5b2bef984bfc271e27f)
- [abap-pdf](https://github.com/abap-documents/abap-pdf/tree/102bad8a63d760636ab20a647b05bebbac5d7a75)
- [abap-docx](https://github.com/abap-documents/abap-docx/tree/9fb00611c905b375657fa29e17ec20f6143bb24e)
- [abap-html](https://github.com/abap-documents/abap-html/tree/8dd095445caf5674d90ae69b34711754a64bf838)
- [abap-label](https://github.com/abap-documents/abap-label/tree/58401f863e8c5e21f84227b3296f42a7ff56f9e5)
- [abap-chart](https://github.com/abap-documents/abap-chart/tree/4bf5fc94b3b558191d127557776080e7a32ce202)

Install this repository in its own package. Run `npm ci && npm test` for Standard and Cloud syntax and transpiled unit tests. CI also checks a downport. SAP activation, output devices and live services remain unverified.

## One order, six outputs

```abap
DATA(invoice) = zabapdoc_cl_adoc_einv_demo=>invoice( ).
DATA(files) = zabapdoc_cl_adoc_business=>render( invoice ).
DATA(findings) = zabapdoc_cl_adoc_einv=>validate( files-xml ).
```

Supply your own complete invoice, including parties, terms and lines. The result holds the recalculated invoice, XRechnung XML, a PDF summary, Word confirmation, HTML body, QR shipping label and an SVG chart of line amounts. Line amounts are net. The amount due includes adjustments and taxes. The PDF summary is not a tax invoice. Check validation findings before delivery. Use short printable names and identifiers for the label and standard PDF fonts.

## 0.2.0

Create price-free packing slips and printable order sets with the coordinated library releases.

Use `packing_slip( files-invoice )` for a separate list of item IDs, descriptions and quantities. Use `print_set( files = files )` for the visual summary and packing list. Optional stamps are visual. The original XML stays separate. Reconcile parsed output with `zabapdoc_cl_adoc_einv=>compare` before sending.

## 0.3.0

Add typed document composition, optional design profiles and XML reconciliation. Existing render calls are supported.

Use `from_invoice` to project shared fields. Buyer reference, paid amount and the exemption reasons of the tax breakdown are among them (`buyer_ref`, `paid`, `taxes`); a document that leaves them empty takes them from `base`. Pass the original invoice as `base` to preserve the other profile-specific data. A credit note takes the paid amount from the document only, because `base` is the invoice it corrects. The type codes 381 and 261 give the kind CREDIT, every other one INVOICE. `compose` writes the type code 380 for INVOICE and 381 for CREDIT, whatever `base` holds. Set kind to QUOTE, ORDER, PURCHASE, DUNNING, PROFORMA or REMINDER for titled commercial summaries. DELIVERY and RETURN produce a price-free PDF only, and an unknown kind produces nothing. INVOICE and CREDIT also generate invoice XML. Check `verify` and use an independent validator before external use. The printouts are summaries. These examples do not implement customer-specific legal wording or accounting postings.

```abap
DATA(base) = zabapdoc_cl_adoc_einv_demo=>invoice( ).
DATA(doc) = zabapdoc_cl_adoc_business=>from_invoice( base ).
doc-kind = 'ORDER'.
DATA(files) = zabapdoc_cl_adoc_business=>compose(
  doc = doc base = base brand = zabapdoc_cl_adoc_brand=>theme( `Modern` ) ).
```

## Order balances

Pass cumulative posted shipments from one order to `remaining`. Match line IDs and units. An empty number signals invalid data for a numbered order. A valid number with no lines indicates completion. Reprice the remaining quantities before billing.

An allowance or charge of a line keeps the share of the quantity that is left. One of the document keeps the share of the net amount that is left of the lines with its tax category and rate. Paid amount and rounding follow the net amount of all lines. What is gone is rounded and what is left is the rest, so the part of a delivery is the amount before it less the amount after it, the last delivery takes what remains, and all of them add up to the order. A fixed amount that belongs to one delivery, such as freight, is yours to move.

The host owns transaction locking, currency consistency and the posting ledger.

Use `price_for` with a sorted schedule starting at zero. A missing tier or invalid input returns zero, a negative price or quantity anywhere in the schedule too, so validate the schedule separately before accepting a free item. Pass gross amounts in a single currency to `settle`. Check the valid flag before using outstanding or credit.

## Brand profiles

Start a profile with `zabapdoc_cl_adoc_brand=>theme( 'Modern' )`. Choose Classic, Modern, Industrial, Minimal or Corporate. Validate after editing with `valid`. Margins are millimeters, type size is in points. Logo bytes are opaque. Decode and verify the image before layout. Map the profile to the available fonts of your renderer. [Edit a design](https://abap-documents.github.io/app-branding-editor/).

## Cross-format checks

Compare normalized business values extracted independently from each priced document with `zabapdoc_cl_adoc_checks=>compare`. Supply two-decimal net, tax and gross amounts before settlements. Use separate checks for price-free packing slips and labels. E identifies a blocking mismatch and W an unknown byte count. This API consumes extracted records. Use the individual format libraries for parsing and independent validators for conformance.

## Document flow

Check the remaining quantity for each source and line with `zabapdoc_cl_adoc_flow=>balance` before posting. Pass the source document, the line, its capacity and the moves already recorded. The result is invalid when a move repeats a document, exceeds what is left or has no positive quantity. The caller owns locking, persistence and authorization.

## Layout blocks

Validate ordered heading, paragraph, header and row blocks with `zabapdoc_cl_adoc_layout=>valid` before rendering. A header starts a table with one to eight columns, and each following row needs the same number of cells.
