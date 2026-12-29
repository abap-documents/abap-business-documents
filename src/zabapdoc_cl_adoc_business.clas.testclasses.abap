CLASS ltcl_test DEFINITION FINAL FOR TESTING DURATION SHORT RISK LEVEL HARMLESS.
  PRIVATE SECTION.
    METHODS outputs FOR TESTING.
    METHODS word_special_characters FOR TESTING.
    METHODS word_markup_in_data FOR TESTING.
    METHODS quotation_validity FOR TESTING.
    METHODS amounts_add_up FOR TESTING.
    METHODS missing_reference FOR TESTING.
    METHODS header_of_every_brand FOR TESTING.
    METHODS self_billed_credit FOR TESTING.
    METHODS total_of_a_paid_order FOR TESTING.
    METHODS quantity_text FOR TESTING.
ENDCLASS.
CLASS ltcl_test IMPLEMENTATION.
  METHOD word_special_characters.
    " the Word document shows a name as it is: abap-docx escapes the text of a paragraph itself
    DATA(invoice) = zabapdoc_cl_adoc_einv_demo=>invoice( ).
    invoice-buyer-name = `Smith & Sons <Ltd>`.
    DATA(bundle) = zabapdoc_cl_adoc_business=>render( invoice ).
    DATA(text) = zabapdoc_cl_adoc_docx=>read( bundle-word )->text( ).
    cl_abap_unit_assert=>assert_true( xsdbool( text CS `Smith & Sons <Ltd>` ) ).
    cl_abap_unit_assert=>assert_false( xsdbool( text CS `&amp;` OR text CS `&lt;` ) ).
  ENDMETHOD.

  METHOD word_markup_in_data.
    " abap-docx reads tags as markup: those of the data are text
    DATA(invoice) = zabapdoc_cl_adoc_einv_demo=>invoice( ).
    invoice-buyer-name = `A<b>B</b><br>C <<i> < D`.
    DATA(bundle) = zabapdoc_cl_adoc_business=>render( invoice ).
    DATA(text) = zabapdoc_cl_adoc_docx=>read( bundle-word )->text( ).
    cl_abap_unit_assert=>assert_true( xsdbool( text CS `A<b>B</b><br>C <<i> < D` ) ).
  ENDMETHOD.

  METHOD quotation_validity.
    " a quotation names its validity date - and no date when it has none
    DATA(quote) = zabapdoc_cl_adoc_business=>from_invoice( zabapdoc_cl_adoc_einv_demo=>invoice( ) ).
    quote-kind = 'QUOTE'.
    quote-due = `20270214`.
    DATA(files) = zabapdoc_cl_adoc_business=>compose( quote ).
    DATA(text) = zabapdoc_cl_adoc_docx=>read( files-word )->text( ).
    cl_abap_unit_assert=>assert_true( xsdbool( text CS `Valid until 2027-02-14` ) ).
    CLEAR quote-due.
    files = zabapdoc_cl_adoc_business=>compose( quote ).
    text = zabapdoc_cl_adoc_docx=>read( files-word )->text( ).
    cl_abap_unit_assert=>assert_false( xsdbool( text CS `Valid until` ) ).
  ENDMETHOD.

  METHOD missing_reference.
    " the line of date and order names what the document has, and no empty part
    DATA(order) = zabapdoc_cl_adoc_business=>from_invoice( zabapdoc_cl_adoc_einv_demo=>invoice( ) ).
    order-kind = 'ORDER'.
    order-issued = `20270214`.
    order-buyer_order = `PO-7`.
    DATA(files) = zabapdoc_cl_adoc_business=>compose( order ).
    DATA(text) = zabapdoc_cl_adoc_docx=>read( files-word )->text( ).
    cl_abap_unit_assert=>assert_true( xsdbool( text CS `2027-02-14 / PO-7` ) ).
    CLEAR order-buyer_order.
    files = zabapdoc_cl_adoc_business=>compose( order ).
    text = zabapdoc_cl_adoc_docx=>read( files-word )->text( ).
    cl_abap_unit_assert=>assert_true( xsdbool( text CS `2027-02-14` ) ).
    cl_abap_unit_assert=>assert_false( xsdbool( text CS `2027-02-14 /` ) ).
    order-buyer_order = `PO-7`.
    CLEAR order-issued.
    files = zabapdoc_cl_adoc_business=>compose( order ).
    text = zabapdoc_cl_adoc_docx=>read( files-word )->text( ).
    cl_abap_unit_assert=>assert_true( xsdbool( text CS `PO-7` ) ).
    cl_abap_unit_assert=>assert_false( xsdbool( text CS `0000-00-00` ) ).
  ENDMETHOD.

  METHOD header_of_every_brand.
    " header and footer without a complete profile: the PDF has both, as the Word document
    DATA(invoice) = zabapdoc_cl_adoc_einv_demo=>invoice( ).
    DATA(plain) = zabapdoc_cl_adoc_business=>render( invoice ).
    DATA(branded) = zabapdoc_cl_adoc_business=>render( invoice = invoice brand = VALUE #( header = `Example Works` ) ).
    DATA(text) = zabapdoc_cl_adoc_docx=>read( branded-word )->text( ).
    cl_abap_unit_assert=>assert_true( xsdbool( text CS `Example Works` ) ).
    cl_abap_unit_assert=>assert_true( xsdbool( xstrlen( branded-pdf ) > xstrlen( plain-pdf ) ) ).
  ENDMETHOD.

  METHOD total_of_a_paid_order.
    " what the document is worth: net amount, VAT and rounding, whatever was paid in advance
    DATA(inv) = zabapdoc_cl_adoc_einv=>calculate( zabapdoc_cl_adoc_einv_demo=>invoice( ) ).
    inv-totals-paid = 100.
    inv-totals-rounding = `0.02`.
    DATA(doc) = zabapdoc_cl_adoc_business=>from_invoice( inv ).
    DATA(total) = |{ inv-totals-gross_total + inv-totals-rounding NUMBER = RAW DECIMALS = 2 } EUR|.
    DATA(open) = |{ inv-totals-gross_total + inv-totals-rounding - 100 NUMBER = RAW DECIMALS = 2 } EUR|.
    LOOP AT VALUE string_table( ( `QUOTE` ) ( `ORDER` ) ( `PURCHASE` ) ( `PROFORMA` ) ( `CREDIT` ) ) INTO DATA(kind).
      doc-kind = kind.
      DATA(files) = zabapdoc_cl_adoc_business=>compose( doc = doc base = inv ).
      cl_abap_unit_assert=>assert_true( act = xsdbool( files-html CS |total { total }| ) msg = kind ).
      cl_abap_unit_assert=>assert_equals( act = files-invoice-totals-paid exp = 100 msg = kind ).
    ENDLOOP.
    doc-kind = `INVOICE`.
    files = zabapdoc_cl_adoc_business=>compose( doc = doc base = inv ).
    cl_abap_unit_assert=>assert_true( xsdbool( files-html CS |Amount due { open }| ) ).
    doc-kind = `REMINDER`.
    files = zabapdoc_cl_adoc_business=>compose( doc = doc base = inv ).
    cl_abap_unit_assert=>assert_true( xsdbool( files-html CS |Outstanding balance { open }| ) ).
  ENDMETHOD.

  METHOD amounts_add_up.
    " what stands between the lines, the net amount and the last line is printed too
    DATA(inv) = zabapdoc_cl_adoc_einv_demo=>invoice( ).
    inv-t_allowance_charge = VALUE #(
      vat_category = `S` vat_rate = 19
      ( amount = 10 reason = `Loyalty discount` ) ( amount = 5 ) ( charge = abap_true amount = 7 ) ).
    inv-totals-paid = 100.
    inv-totals-rounding = `0.02`.
    DATA(files) = zabapdoc_cl_adoc_business=>render( invoice = inv heading = `Invoice` ).
    DATA(body) = zabapdoc_cl_adoc_docx=>read( files-word )->text( ).
    LOOP AT VALUE string_table( ( `Loyalty discount  -10.00 EUR` ) ( `Allowance  -5.00 EUR` ) ( `Charge  7.00 EUR` )
                                ( `Rounding  0.02 EUR` ) ( `Paid  -100.00 EUR` ) ) INTO DATA(line).
      cl_abap_unit_assert=>assert_true( act = xsdbool( body CS line ) msg = line ).
    ENDLOOP.
    cl_abap_unit_assert=>assert_char_cp(
      act = files-html
      exp = `*Loyalty discount<*-10.00 EUR<*Allowance<*Charge<*Net<*VAT<*Rounding<*Paid<*-100.00 EUR<*` ).
    " a total is what the document is worth: what is paid does not lead to it
    files = zabapdoc_cl_adoc_business=>render( invoice = inv heading = `Order confirmation` ).
    body = zabapdoc_cl_adoc_docx=>read( files-word )->text( ).
    cl_abap_unit_assert=>assert_true( xsdbool( body CS `Rounding  0.02 EUR` ) ).
    cl_abap_unit_assert=>assert_false( xsdbool( body CS `Paid  ` ) ).
  ENDMETHOD.

  METHOD quantity_text.
    " a quantity has 6 decimals, a document shows those it needs
    DATA(inv) = zabapdoc_cl_adoc_einv_demo=>invoice( ).
    inv-t_line[ 1 ]-quantity = 20.
    inv-t_line[ 2 ]-quantity = `2.5`.
    DATA(files) = zabapdoc_cl_adoc_business=>render( inv ).
    DATA(body) = zabapdoc_cl_adoc_docx=>read( files-word )->text( ).
    cl_abap_unit_assert=>assert_true( xsdbool( body CS ` x 20  ` ) ).
    cl_abap_unit_assert=>assert_true( xsdbool( body CS ` x 2.5  ` ) ).
  ENDMETHOD.

  METHOD self_billed_credit.
    DATA(invoice) = zabapdoc_cl_adoc_einv_demo=>invoice( ).
    invoice-type_code = `381`.
    cl_abap_unit_assert=>assert_equals( act = zabapdoc_cl_adoc_business=>from_invoice( invoice )-kind exp = `CREDIT` ).
    invoice-type_code = `261`.
    cl_abap_unit_assert=>assert_equals( act = zabapdoc_cl_adoc_business=>from_invoice( invoice )-kind exp = `CREDIT` ).
  ENDMETHOD.

  METHOD outputs.
    DATA(invoice) = zabapdoc_cl_adoc_einv_demo=>invoice( ).
    invoice-number = `BIZ123`.
    invoice-t_line[ 1 ]-quantity = 4.
    DATA(bundle) = zabapdoc_cl_adoc_business=>render( invoice ).
    DATA(parsed) = zabapdoc_cl_adoc_einv=>read( bundle-xml ).
    cl_abap_unit_assert=>assert_equals( act = parsed-totals-due exp = bundle-invoice-totals-due ).
    cl_abap_unit_assert=>assert_char_cp( act = bundle-zpl exp = `*BIZ123*` ).
    cl_abap_unit_assert=>assert_char_cp( act = bundle-html exp = `*BIZ123*` ).
    cl_abap_unit_assert=>assert_char_cp( act = bundle-svg exp = `*<svg*` ).
    cl_abap_unit_assert=>assert_not_initial( bundle-pdf ).
    cl_abap_unit_assert=>assert_char_cp( act = zabapdoc_cl_adoc_docx=>read( bundle-word )->text( ) exp = `*BIZ123*` ).
  ENDMETHOD.
ENDCLASS.

CLASS ltcl_packing DEFINITION FINAL FOR TESTING DURATION SHORT RISK LEVEL HARMLESS.
  PRIVATE SECTION.
    METHODS packing FOR TESTING.
    METHODS packing_line_break FOR TESTING.
ENDCLASS.
CLASS ltcl_packing IMPLEMENTATION.
  METHOD packing_line_break.
    " a line break or a tab in a name is a blank in the table, not a character without a glyph
    DATA(inv) = zabapdoc_cl_adoc_einv_demo=>invoice( ).
    inv-t_line[ 1 ]-name = |Pump\r\ncast iron\tDN 50\nblue|.
    DATA(slip) = zabapdoc_cl_adoc_business=>packing_slip( inv ).
    inv-t_line[ 1 ]-name = `Pump cast iron DN 50 blue`.
    cl_abap_unit_assert=>assert_equals( act = slip exp = zabapdoc_cl_adoc_business=>packing_slip( inv ) ).
  ENDMETHOD.

  METHOD packing.
    DATA(bundle) = zabapdoc_cl_adoc_business=>render( zabapdoc_cl_adoc_einv_demo=>invoice( ) ).
    DATA(bytes) = zabapdoc_cl_adoc_business=>print_set( files = bundle stamp = `COPY` ).
    DATA(reader) = NEW zabapdoc_cl_adoc_pdf_reader( bytes ).
    cl_abap_unit_assert=>assert_equals( act = reader->page_count( ) exp = 2 ).
    DATA(parsed) = zabapdoc_cl_adoc_einv=>read( bundle-xml ).
    cl_abap_unit_assert=>assert_initial( zabapdoc_cl_adoc_einv=>compare( expected = bundle-invoice actual = parsed ) ).
  ENDMETHOD.
ENDCLASS.

CLASS ltcl_process DEFINITION FINAL FOR TESTING DURATION SHORT RISK LEVEL HARMLESS.
  PRIVATE SECTION.
    METHODS roundtrip FOR TESTING.
    METHODS without_base FOR TESTING.
    METHODS fields_of_the_base FOR TESTING.
ENDCLASS.
CLASS ltcl_process IMPLEMENTATION.
  METHOD roundtrip.
    DATA(inv) = zabapdoc_cl_adoc_einv_demo=>invoice( ).
    DATA(doc) = zabapdoc_cl_adoc_business=>from_invoice( inv ).
    doc-items[ 1 ]-quantity = '1.50'.
    DATA(files) = zabapdoc_cl_adoc_business=>compose(
      doc   = doc
      base  = inv
      brand = zabapdoc_cl_adoc_brand=>theme( `Modern` ) ).
    cl_abap_unit_assert=>assert_initial( zabapdoc_cl_adoc_business=>verify( files ) ).
    files-invoice-totals-gross_total = 1.
    cl_abap_unit_assert=>assert_not_initial( zabapdoc_cl_adoc_business=>verify( files ) ).
    doc-kind = 'QUOTE'.
    files = zabapdoc_cl_adoc_business=>compose( doc ).
    cl_abap_unit_assert=>assert_initial( files-xml ).
    cl_abap_unit_assert=>assert_char_cp( act = files-html exp = `*Quotation*` ).
    doc-kind = 'DELIVERY'.
    files = zabapdoc_cl_adoc_business=>compose( doc ).
    cl_abap_unit_assert=>assert_initial( files-word ).
    cl_abap_unit_assert=>assert_not_initial( files-pdf ).
  ENDMETHOD.

  METHOD without_base.
    " what from_invoice reads, compose writes: buyer reference, paid amount and exemption reason
    DATA(inv) = zabapdoc_cl_adoc_einv_demo=>invoice( ).
    CLEAR inv-t_allowance_charge.
    LOOP AT inv-t_line ASSIGNING FIELD-SYMBOL(<line>).
      <line>-vat_category = `AE`.
      CLEAR <line>-vat_rate.
    ENDLOOP.
    inv-t_vat = VALUE #( ( category = `AE` exemption_reason = `Reverse charge` exemption_code = `VATEX-EU-AE` ) ).
    inv-totals-paid = 100.
    DATA(files) = zabapdoc_cl_adoc_business=>compose( zabapdoc_cl_adoc_business=>from_invoice( inv ) ).
    DATA(parsed) = zabapdoc_cl_adoc_einv=>read( files-xml ).
    cl_abap_unit_assert=>assert_equals( act = parsed-buyer_reference exp = inv-buyer_reference ).
    cl_abap_unit_assert=>assert_equals( act = parsed-totals-paid exp = 100 ).
    cl_abap_unit_assert=>assert_equals( act = parsed-totals-due exp = parsed-totals-gross_total - 100 ).
    cl_abap_unit_assert=>assert_equals( act = parsed-t_vat[ 1 ]-exemption_reason exp = `Reverse charge` ).
    cl_abap_unit_assert=>assert_equals( act = parsed-t_vat[ 1 ]-exemption_code exp = `VATEX-EU-AE` ).
  ENDMETHOD.

  METHOD fields_of_the_base.
    " a document filled by hand leaves them to the base
    DATA(inv) = zabapdoc_cl_adoc_einv_demo=>invoice( ).
    inv-totals-paid = 100.
    DATA(doc) = zabapdoc_cl_adoc_business=>from_invoice( inv ).
    CLEAR: doc-buyer_ref, doc-paid, doc-taxes.
    DATA(files) = zabapdoc_cl_adoc_business=>compose( doc = doc base = inv ).
    cl_abap_unit_assert=>assert_equals( act = files-invoice-buyer_reference exp = inv-buyer_reference ).
    cl_abap_unit_assert=>assert_equals( act = files-invoice-totals-paid exp = 100 ).
  ENDMETHOD.
ENDCLASS.

CLASS ltcl_successor DEFINITION FINAL FOR TESTING DURATION SHORT RISK LEVEL HARMLESS.
  PRIVATE SECTION.
    METHODS successor FOR TESTING.
    METHODS validity_is_no_due_date FOR TESTING.
    METHODS credit_of_an_invoice FOR TESTING.
    METHODS credit_of_a_paid_invoice FOR TESTING.
    METHODS reference_of_a_reminder FOR TESTING.
ENDCLASS.
CLASS ltcl_successor IMPLEMENTATION.
  METHOD successor.
    DATA(src) = zabapdoc_cl_adoc_business=>from_invoice( zabapdoc_cl_adoc_einv_demo=>invoice( ) ).
    src-kind = 'QUOTE'.
    DATA(next_doc) = zabapdoc_cl_adoc_business=>successor( source = src kind = 'ORDER' number = 'SO-19' ).
    cl_abap_unit_assert=>assert_equals( act = next_doc-reference exp = src-number ).
    cl_abap_unit_assert=>assert_equals( act = next_doc-items exp = src-items ).
    cl_abap_unit_assert=>assert_initial(
      zabapdoc_cl_adoc_business=>successor( source = src kind = 'CREDIT' number = 'C1' ) ).
    DATA(out) = zabapdoc_cl_adoc_business=>compose( src ).
    cl_abap_unit_assert=>assert_true( xsdbool( out-html CS 'Quotation total' ) ).
  ENDMETHOD.

  METHOD validity_is_no_due_date.
    " the date of a quotation is how long it is valid, that of an order goes on to the invoice
    DATA(src) = VALUE zabapdoc_cl_adoc_business=>ty_document( kind = 'QUOTE' number = 'Q-1' due = '20270131' ).
    DATA(order) = zabapdoc_cl_adoc_business=>successor( source = src kind = 'ORDER' number = 'SO-1' ).
    cl_abap_unit_assert=>assert_equals( act = order-number exp = `SO-1` ).
    cl_abap_unit_assert=>assert_initial( order-due ).
    order-due = '20270228'.
    cl_abap_unit_assert=>assert_equals(
      act = zabapdoc_cl_adoc_business=>successor( source = order kind = 'INVOICE' number = 'I-1' )-due
      exp = '20270228' ).
  ENDMETHOD.

  METHOD credit_of_an_invoice.
    " the credit note names the invoice with its date (BT-25, BT-26), in the XML too
    DATA(src) = zabapdoc_cl_adoc_business=>from_invoice( zabapdoc_cl_adoc_einv_demo=>invoice( ) ).
    CLEAR src-preceding.
    src-issued = `20270214`.
    DATA(credit) = zabapdoc_cl_adoc_business=>successor( source = src kind = `CREDIT` number = `C1` ).
    credit-issued = `20270301`.
    DATA(files) = zabapdoc_cl_adoc_business=>compose( credit ).
    DATA(parsed) = zabapdoc_cl_adoc_einv=>read( files-xml ).
    cl_abap_unit_assert=>assert_equals( act = lines( parsed-t_preceding ) exp = 1 ).
    cl_abap_unit_assert=>assert_equals( act = parsed-t_preceding[ 1 ]-number exp = src-number ).
    cl_abap_unit_assert=>assert_equals( act = parsed-t_preceding[ 1 ]-issue_date exp = `20270214` ).
  ENDMETHOD.

  METHOD credit_of_a_paid_invoice.
    " what the buyer paid for the invoice does not reduce the credit note, with the invoice as base too
    DATA(inv) = zabapdoc_cl_adoc_einv_demo=>invoice( ).
    inv-totals-paid = inv-totals-gross_total.
    DATA(credit) = zabapdoc_cl_adoc_business=>successor(
      source = zabapdoc_cl_adoc_business=>from_invoice( inv )
      kind   = `CREDIT`
      number = `C1` ).
    DATA(files) = zabapdoc_cl_adoc_business=>compose( credit ).
    cl_abap_unit_assert=>assert_equals( act = files-invoice-totals-due exp = inv-totals-gross_total ).
    files = zabapdoc_cl_adoc_business=>compose( doc = credit base = inv ).
    cl_abap_unit_assert=>assert_equals( act = files-invoice-totals-due exp = inv-totals-gross_total ).
  ENDMETHOD.

  METHOD reference_of_a_reminder.
    " the buyer pays the invoice: its payment reference stays, and what is paid is no longer outstanding
    DATA(inv) = zabapdoc_cl_adoc_einv_demo=>invoice( ).
    inv-payment-remittance = `RF18539007547034`.
    inv-totals-paid = 100.
    DATA(reminder) = zabapdoc_cl_adoc_business=>successor(
      source = zabapdoc_cl_adoc_business=>from_invoice( inv )
      kind   = `REMINDER`
      number = `R1` ).
    cl_abap_unit_assert=>assert_equals( act = reminder-payment-remittance exp = `RF18539007547034` ).
    DATA(files) = zabapdoc_cl_adoc_business=>compose( reminder ).
    cl_abap_unit_assert=>assert_equals( act = files-invoice-totals-due exp = inv-totals-gross_total - 100 ).
    DATA(demand) = zabapdoc_cl_adoc_business=>successor( source = reminder kind = `DUNNING` number = `D1` ).
    cl_abap_unit_assert=>assert_equals( act = demand-payment-remittance exp = `RF18539007547034` ).
    " an invoice without a payment reference is paid under its number
    CLEAR inv-payment-remittance.
    reminder = zabapdoc_cl_adoc_business=>successor(
      source = zabapdoc_cl_adoc_business=>from_invoice( inv )
      kind   = `REMINDER`
      number = `R1` ).
    cl_abap_unit_assert=>assert_equals( act = reminder-payment-remittance exp = inv-number ).
    " every other document has its own number as the reference
    DATA(credit) = zabapdoc_cl_adoc_business=>successor(
      source = zabapdoc_cl_adoc_business=>from_invoice( inv )
      kind   = `CREDIT`
      number = `C1` ).
    cl_abap_unit_assert=>assert_equals( act = credit-payment-remittance exp = `C1` ).
  ENDMETHOD.
ENDCLASS.

CLASS ltcl_ledger DEFINITION FINAL FOR TESTING DURATION SHORT RISK LEVEL HARMLESS.
  PRIVATE SECTION.
    METHODS setup.
    METHODS ledger FOR TESTING.
    METHODS whole_schedule FOR TESTING.
    METHODS line_allowance FOR TESTING.
    METHODS small_allowance FOR TESTING.
    METHODS document_amounts FOR TESTING.
    METHODS nothing_shipped FOR TESTING.
    DATA order TYPE zabapdoc_cl_adoc_business=>ty_document.
ENDCLASS.
CLASS ltcl_ledger IMPLEMENTATION.
  METHOD ledger.
    DATA(price) = zabapdoc_cl_adoc_business=>price_for(
      quantity = 10
      discount = 5
      tiers    = VALUE #( ( minimum = 1 price = 100 ) ( minimum = 10 price = 80 ) ) ).
    cl_abap_unit_assert=>assert_equals( act = price exp = 76 ).
    DATA(balance) = zabapdoc_cl_adoc_business=>settle( total = 100 paid = 90 credited = 15 ).
    cl_abap_unit_assert=>assert_equals( act = balance-credit exp = 5 ).
    DATA(src) = VALUE zabapdoc_cl_adoc_business=>ty_document(
      number = 'S1'
      items  = VALUE #( ( id = '1' quantity = 5 unit = 'C62' ) ) ).
    DATA(rest) = zabapdoc_cl_adoc_business=>remaining(
      source  = src
      shipped = VALUE #( ( id = '1' quantity = 2 unit = 'C62' ) ( id = '1' quantity = 1 unit = 'C62' ) ) ).
    cl_abap_unit_assert=>assert_equals( act = rest-items[ 1 ]-quantity exp = 2 ).
    cl_abap_unit_assert=>assert_initial( zabapdoc_cl_adoc_business=>remaining(
      source  = src
      shipped = VALUE #( ( id = '1' quantity = 6 unit = 'C62' ) ) ) ).
  ENDMETHOD.

  METHOD setup.
    order = VALUE #(
      kind        = `ORDER`
      number      = `S1`
      currency    = `EUR`
      rounding    = `0.02`
      paid        = 30
      items       = VALUE #(
        ( id = `1` quantity = 3 unit = `C62` net_price = 100 vat_category = `S` vat_rate = 19
          t_allowance_charge = VALUE #( ( amount = 10 base_amount = 300 reason = `Discount` ) ) )
        ( id = `2` quantity = 1 unit = `C62` net_price = 50 vat_category = `S` vat_rate = 7 ) )
      adjustments = VALUE #(
        ( amount = 29 base_amount = 290 percent = 10 vat_category = `S` vat_rate = 19 )
        ( charge = abap_true amount = 5 vat_category = `S` vat_rate = 7 ) ) ).
  ENDMETHOD.

  METHOD whole_schedule.
    " a negative price is an error of the schedule, whatever the quantity
    cl_abap_unit_assert=>assert_initial( zabapdoc_cl_adoc_business=>price_for(
      quantity = 5
      tiers    = VALUE #( ( minimum = 1 price = 100 ) ( minimum = 10 price = -80 ) ) ) ).
  ENDMETHOD.

  METHOD line_allowance.
    " 10.00 on 3 pieces: 6.67 are left after the first, 3.33 after the second - each piece has its part
    DATA(rest) = zabapdoc_cl_adoc_business=>remaining(
      source  = order
      shipped = VALUE #( ( id = `1` quantity = 1 unit = `C62` ) ) ).
    cl_abap_unit_assert=>assert_equals( act = rest-items[ 1 ]-t_allowance_charge[ 1 ]-amount exp = `6.67` ).
    cl_abap_unit_assert=>assert_equals( act = rest-items[ 1 ]-t_allowance_charge[ 1 ]-base_amount exp = 200 ).
    cl_abap_unit_assert=>assert_equals( act = rest-items[ 1 ]-t_allowance_charge[ 1 ]-reason exp = `Discount` ).
    rest = zabapdoc_cl_adoc_business=>remaining(
      source  = order
      shipped = VALUE #( ( id = `1` quantity = 1 unit = `C62` ) ( id = `1` quantity = 1 unit = `C62` ) ) ).
    cl_abap_unit_assert=>assert_equals( act = rest-items[ 1 ]-t_allowance_charge[ 1 ]-amount exp = `3.33` ).
    " an allowance given by its percentage follows its base
    order-items[ 1 ]-t_allowance_charge = VALUE #( ( base_amount = 300 percent = 10 ) ).
    rest = zabapdoc_cl_adoc_business=>remaining(
      source  = order
      shipped = VALUE #( ( id = `1` quantity = 1 unit = `C62` ) ) ).
    cl_abap_unit_assert=>assert_equals( act = rest-items[ 1 ]-t_allowance_charge[ 1 ]-amount exp = 20 ).
  ENDMETHOD.

  METHOD small_allowance.
    " nothing is left of an allowance of 0.01: its base and percentage alone would bring it back
    order-items = VALUE #( ( id = `1` name = `Part` quantity = 2 unit = `C62` net_price = 1
      vat_category = `S` vat_rate = 19 t_allowance_charge = VALUE #( ( base_amount = `0.10` percent = 10 ) ) ) ).
    CLEAR order-adjustments.
    DATA(rest) = zabapdoc_cl_adoc_business=>remaining(
      source  = order
      shipped = VALUE #( ( id = `1` quantity = 1 unit = `C62` ) ) ).
    DATA(inv) = zabapdoc_cl_adoc_einv=>calculate( VALUE #( t_line = rest-items ) ).
    cl_abap_unit_assert=>assert_equals( act = inv-totals-line_total exp = 1 ).
  ENDMETHOD.

  METHOD document_amounts.
    " an allowance of the document follows the net amount of the lines of its tax rate
    DATA(rest) = zabapdoc_cl_adoc_business=>remaining(
      source  = order
      shipped = VALUE #( ( id = `1` quantity = 1 unit = `C62` ) ( id = `2` quantity = 1 unit = `C62` ) ) ).
    " the lines at 19 %: 290.00, of which 200.00 - 6.67 = 193.33 are left
    cl_abap_unit_assert=>assert_equals( act = lines( rest-adjustments ) exp = 1 ).
    cl_abap_unit_assert=>assert_equals( act = rest-adjustments[ 1 ]-amount exp = `19.33` ).
    cl_abap_unit_assert=>assert_equals( act = rest-adjustments[ 1 ]-base_amount exp = `193.33` ).
    " paid amount and rounding follow all lines: 340.00
    cl_abap_unit_assert=>assert_equals( act = rest-paid exp = `17.06` ).
    cl_abap_unit_assert=>assert_equals( act = rest-rounding exp = `0.01` ).
    " nothing is left of a completed order
    rest = zabapdoc_cl_adoc_business=>remaining(
      source  = order
      shipped = VALUE #( ( id = `1` quantity = 3 unit = `C62` ) ( id = `2` quantity = 1 unit = `C62` ) ) ).
    cl_abap_unit_assert=>assert_equals( act = rest-number exp = `S1` ).
    cl_abap_unit_assert=>assert_initial( rest-items ).
    cl_abap_unit_assert=>assert_initial( rest-adjustments ).
    cl_abap_unit_assert=>assert_initial( rest-paid ).
    cl_abap_unit_assert=>assert_initial( rest-rounding ).
  ENDMETHOD.

  METHOD nothing_shipped.
    DATA(rest) = zabapdoc_cl_adoc_business=>remaining( source = order shipped = VALUE #( ) ).
    cl_abap_unit_assert=>assert_equals( act = rest exp = order ).
  ENDMETHOD.
ENDCLASS.

CLASS ltcl_refs DEFINITION FINAL FOR TESTING DURATION SHORT RISK LEVEL HARMLESS.
  PRIVATE SECTION.
    METHODS refs FOR TESTING.
ENDCLASS.
CLASS ltcl_refs IMPLEMENTATION.
  METHOD refs.
    DATA source TYPE zabapdoc_cl_adoc_business=>ty_document.
    source-kind = 'ORDER'.
    source-number = 'SO'.
    source-buyer_order = 'PO'.
    DATA(delivery) = zabapdoc_cl_adoc_business=>successor( source = source kind = `DELIVERY` number = `D` ).
    DATA(inv) = zabapdoc_cl_adoc_business=>successor( source = delivery kind = `INVOICE` number = `I` ).
    cl_abap_unit_assert=>assert_equals( act = inv-sales_order exp = 'SO' ).
    cl_abap_unit_assert=>assert_equals( act = inv-buyer_order exp = 'PO' ).
    cl_abap_unit_assert=>assert_equals( act = inv-shipment exp = 'D' ).
  ENDMETHOD.
ENDCLASS.
