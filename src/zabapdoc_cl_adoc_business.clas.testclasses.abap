CLASS ltcl_test DEFINITION FINAL FOR TESTING DURATION SHORT RISK LEVEL HARMLESS.
  PRIVATE SECTION.
    METHODS outputs FOR TESTING.
    METHODS word_special_characters FOR TESTING.
    METHODS word_markup_in_data FOR TESTING.
    METHODS quotation_validity FOR TESTING.
    METHODS missing_reference FOR TESTING.
    METHODS header_of_every_brand FOR TESTING.
    METHODS self_billed_credit FOR TESTING.
    METHODS total_of_a_paid_order FOR TESTING.
    METHODS quantity_text FOR TESTING.
ENDCLASS.
CLASS ltcl_test IMPLEMENTATION.
  METHOD word_special_characters.
    " the Word document shows a name as it is: abap-docx escapes the text of a paragraph itself
    DATA invoice TYPE zabapdoc_cl_adoc_einv=>ty_s_invoice.
    invoice = zabapdoc_cl_adoc_einv_demo=>invoice( ).
    invoice-buyer-name = `Smith & Sons <Ltd>`.
    DATA bundle TYPE zabapdoc_cl_adoc_business=>ty_set.
    bundle = zabapdoc_cl_adoc_business=>render( invoice ).
    DATA text TYPE string.
    text = zabapdoc_cl_adoc_docx=>read( bundle-word )->text( ).
    DATA temp1 TYPE xsdboolean.
    temp1 = boolc( text CS `Smith & Sons <Ltd>` ).
    cl_abap_unit_assert=>assert_true( temp1 ).
    DATA temp2 TYPE xsdboolean.
    temp2 = boolc( text CS `&amp;` OR text CS `&lt;` ).
    cl_abap_unit_assert=>assert_false( temp2 ).
  ENDMETHOD.

  METHOD word_markup_in_data.
    " abap-docx reads tags as markup: those of the data are text
    DATA invoice TYPE zabapdoc_cl_adoc_einv=>ty_s_invoice.
    invoice = zabapdoc_cl_adoc_einv_demo=>invoice( ).
    invoice-buyer-name = `A<b>B</b><br>C <<i> < D`.
    DATA bundle TYPE zabapdoc_cl_adoc_business=>ty_set.
    bundle = zabapdoc_cl_adoc_business=>render( invoice ).
    DATA text TYPE string.
    text = zabapdoc_cl_adoc_docx=>read( bundle-word )->text( ).
    DATA temp3 TYPE xsdboolean.
    temp3 = boolc( text CS `A<b>B</b><br>C <<i> < D` ).
    cl_abap_unit_assert=>assert_true( temp3 ).
  ENDMETHOD.

  METHOD quotation_validity.
    " a quotation names its validity date - and no date when it has none
    DATA quote TYPE zabapdoc_cl_adoc_business=>ty_document.
    quote = zabapdoc_cl_adoc_business=>from_invoice( zabapdoc_cl_adoc_einv_demo=>invoice( ) ).
    quote-kind = 'QUOTE'.
    quote-due = `20270214`.
    DATA files TYPE zabapdoc_cl_adoc_business=>ty_set.
    files = zabapdoc_cl_adoc_business=>compose( quote ).
    DATA text TYPE string.
    text = zabapdoc_cl_adoc_docx=>read( files-word )->text( ).
    DATA temp4 TYPE xsdboolean.
    temp4 = boolc( text CS `Valid until 2027-02-14` ).
    cl_abap_unit_assert=>assert_true( temp4 ).
    CLEAR quote-due.
    files = zabapdoc_cl_adoc_business=>compose( quote ).
    text = zabapdoc_cl_adoc_docx=>read( files-word )->text( ).
    DATA temp5 TYPE xsdboolean.
    temp5 = boolc( text CS `Valid until` ).
    cl_abap_unit_assert=>assert_false( temp5 ).
  ENDMETHOD.

  METHOD missing_reference.
    " the line of date and order names what the document has, and no empty part
    DATA order TYPE zabapdoc_cl_adoc_business=>ty_document.
    order = zabapdoc_cl_adoc_business=>from_invoice( zabapdoc_cl_adoc_einv_demo=>invoice( ) ).
    order-kind = 'ORDER'.
    order-issued = `20270214`.
    order-buyer_order = `PO-7`.
    DATA files TYPE zabapdoc_cl_adoc_business=>ty_set.
    files = zabapdoc_cl_adoc_business=>compose( order ).
    DATA text TYPE string.
    text = zabapdoc_cl_adoc_docx=>read( files-word )->text( ).
    DATA temp6 TYPE xsdboolean.
    temp6 = boolc( text CS `2027-02-14 / PO-7` ).
    cl_abap_unit_assert=>assert_true( temp6 ).
    CLEAR order-buyer_order.
    files = zabapdoc_cl_adoc_business=>compose( order ).
    text = zabapdoc_cl_adoc_docx=>read( files-word )->text( ).
    DATA temp7 TYPE xsdboolean.
    temp7 = boolc( text CS `2027-02-14` ).
    cl_abap_unit_assert=>assert_true( temp7 ).
    DATA temp8 TYPE xsdboolean.
    temp8 = boolc( text CS `2027-02-14 /` ).
    cl_abap_unit_assert=>assert_false( temp8 ).
    order-buyer_order = `PO-7`.
    CLEAR order-issued.
    files = zabapdoc_cl_adoc_business=>compose( order ).
    text = zabapdoc_cl_adoc_docx=>read( files-word )->text( ).
    DATA temp9 TYPE xsdboolean.
    temp9 = boolc( text CS `PO-7` ).
    cl_abap_unit_assert=>assert_true( temp9 ).
    DATA temp10 TYPE xsdboolean.
    temp10 = boolc( text CS `0000-00-00` ).
    cl_abap_unit_assert=>assert_false( temp10 ).
  ENDMETHOD.

  METHOD header_of_every_brand.
    " header and footer without a complete profile: the PDF has both, as the Word document
    DATA invoice TYPE zabapdoc_cl_adoc_einv=>ty_s_invoice.
    invoice = zabapdoc_cl_adoc_einv_demo=>invoice( ).
    DATA plain TYPE zabapdoc_cl_adoc_business=>ty_set.
    plain = zabapdoc_cl_adoc_business=>render( invoice ).
    DATA temp1 TYPE zabapdoc_cl_adoc_brand=>ty_profile.
    CLEAR temp1.
    temp1-header = `Example Works`.
    DATA branded TYPE zabapdoc_cl_adoc_business=>ty_set.
    branded = zabapdoc_cl_adoc_business=>render( invoice = invoice brand = temp1 ).
    DATA text TYPE string.
    text = zabapdoc_cl_adoc_docx=>read( branded-word )->text( ).
    DATA temp11 TYPE xsdboolean.
    temp11 = boolc( text CS `Example Works` ).
    cl_abap_unit_assert=>assert_true( temp11 ).
    DATA temp12 TYPE xsdboolean.
    temp12 = boolc( xstrlen( branded-pdf ) > xstrlen( plain-pdf ) ).
    cl_abap_unit_assert=>assert_true( temp12 ).
  ENDMETHOD.

  METHOD total_of_a_paid_order.
    " what the document is worth: net amount, VAT and rounding, whatever was paid in advance
    DATA inv TYPE zabapdoc_cl_adoc_einv=>ty_s_invoice.
    inv = zabapdoc_cl_adoc_einv=>calculate( zabapdoc_cl_adoc_einv_demo=>invoice( ) ).
    inv-totals-paid = 100.
    inv-totals-rounding = `0.02`.
    DATA doc TYPE zabapdoc_cl_adoc_business=>ty_document.
    doc = zabapdoc_cl_adoc_business=>from_invoice( inv ).
    DATA total TYPE string.
    total = |{ inv-totals-gross_total + inv-totals-rounding NUMBER = RAW DECIMALS = 2 } EUR|.
    DATA open TYPE string.
    open = |{ inv-totals-gross_total + inv-totals-rounding - 100 NUMBER = RAW DECIMALS = 2 } EUR|.
    DATA temp1 TYPE string_table.
    CLEAR temp1.
    INSERT `QUOTE` INTO TABLE temp1.
    INSERT `ORDER` INTO TABLE temp1.
    INSERT `PURCHASE` INTO TABLE temp1.
    INSERT `PROFORMA` INTO TABLE temp1.
    INSERT `CREDIT` INTO TABLE temp1.
    DATA temp2 LIKE temp1.
    temp2 = temp1.
    DATA kind LIKE LINE OF temp2.
    LOOP AT temp2 INTO kind.
      doc-kind = kind.
      DATA files TYPE zabapdoc_cl_adoc_business=>ty_set.
      files = zabapdoc_cl_adoc_business=>compose( doc = doc base = inv ).
      DATA temp13 TYPE xsdboolean.
      temp13 = boolc( files-html CS |total { total }| ).
      cl_abap_unit_assert=>assert_true( act = temp13 msg = kind ).
      cl_abap_unit_assert=>assert_equals( act = files-invoice-totals-paid exp = 100 msg = kind ).
    ENDLOOP.
    doc-kind = `INVOICE`.
    files = zabapdoc_cl_adoc_business=>compose( doc = doc base = inv ).
    DATA temp14 TYPE xsdboolean.
    temp14 = boolc( files-html CS |Amount due { open }| ).
    cl_abap_unit_assert=>assert_true( temp14 ).
    doc-kind = `REMINDER`.
    files = zabapdoc_cl_adoc_business=>compose( doc = doc base = inv ).
    DATA temp15 TYPE xsdboolean.
    temp15 = boolc( files-html CS |Outstanding balance { open }| ).
    cl_abap_unit_assert=>assert_true( temp15 ).
  ENDMETHOD.

  METHOD quantity_text.
    " a quantity has 6 decimals, a document shows those it needs
    DATA inv TYPE zabapdoc_cl_adoc_einv=>ty_s_invoice.
    inv = zabapdoc_cl_adoc_einv_demo=>invoice( ).
    FIELD-SYMBOLS <temp3> LIKE LINE OF inv-t_line.
    DATA temp4 LIKE sy-tabix.
    temp4 = sy-tabix.
    READ TABLE inv-t_line INDEX 1 ASSIGNING <temp3>.
    sy-tabix = temp4.
    IF sy-subrc <> 0.
      ASSERT 1 = 0.
    ENDIF.
    <temp3>-quantity = 20.
    FIELD-SYMBOLS <temp5> LIKE LINE OF inv-t_line.
    DATA temp6 LIKE sy-tabix.
    temp6 = sy-tabix.
    READ TABLE inv-t_line INDEX 2 ASSIGNING <temp5>.
    sy-tabix = temp6.
    IF sy-subrc <> 0.
      ASSERT 1 = 0.
    ENDIF.
    <temp5>-quantity = `2.5`.
    DATA files TYPE zabapdoc_cl_adoc_business=>ty_set.
    files = zabapdoc_cl_adoc_business=>render( inv ).
    DATA body TYPE string.
    body = zabapdoc_cl_adoc_docx=>read( files-word )->text( ).
    DATA temp16 TYPE xsdboolean.
    temp16 = boolc( body CS ` x 20  ` ).
    cl_abap_unit_assert=>assert_true( temp16 ).
    DATA temp17 TYPE xsdboolean.
    temp17 = boolc( body CS ` x 2.5  ` ).
    cl_abap_unit_assert=>assert_true( temp17 ).
  ENDMETHOD.

  METHOD self_billed_credit.
    DATA invoice TYPE zabapdoc_cl_adoc_einv=>ty_s_invoice.
    invoice = zabapdoc_cl_adoc_einv_demo=>invoice( ).
    invoice-type_code = `381`.
    cl_abap_unit_assert=>assert_equals( act = zabapdoc_cl_adoc_business=>from_invoice( invoice )-kind exp = `CREDIT` ).
    invoice-type_code = `261`.
    cl_abap_unit_assert=>assert_equals( act = zabapdoc_cl_adoc_business=>from_invoice( invoice )-kind exp = `CREDIT` ).
  ENDMETHOD.

  METHOD outputs.
    DATA invoice TYPE zabapdoc_cl_adoc_einv=>ty_s_invoice.
    invoice = zabapdoc_cl_adoc_einv_demo=>invoice( ).
    invoice-number = `BIZ123`.
    FIELD-SYMBOLS <temp7> LIKE LINE OF invoice-t_line.
    DATA temp8 LIKE sy-tabix.
    temp8 = sy-tabix.
    READ TABLE invoice-t_line INDEX 1 ASSIGNING <temp7>.
    sy-tabix = temp8.
    IF sy-subrc <> 0.
      ASSERT 1 = 0.
    ENDIF.
    <temp7>-quantity = 4.
    DATA bundle TYPE zabapdoc_cl_adoc_business=>ty_set.
    bundle = zabapdoc_cl_adoc_business=>render( invoice ).
    DATA parsed TYPE zabapdoc_cl_adoc_einv=>ty_s_invoice.
    parsed = zabapdoc_cl_adoc_einv=>read( bundle-xml ).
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
    DATA inv TYPE zabapdoc_cl_adoc_einv=>ty_s_invoice.
    inv = zabapdoc_cl_adoc_einv_demo=>invoice( ).
    FIELD-SYMBOLS <temp9> LIKE LINE OF inv-t_line.
    DATA temp10 LIKE sy-tabix.
    temp10 = sy-tabix.
    READ TABLE inv-t_line INDEX 1 ASSIGNING <temp9>.
    sy-tabix = temp10.
    IF sy-subrc <> 0.
      ASSERT 1 = 0.
    ENDIF.
    <temp9>-name = |Pump\r\ncast iron\tDN 50\nblue|.
    DATA slip TYPE xstring.
    slip = zabapdoc_cl_adoc_business=>packing_slip( inv ).
    FIELD-SYMBOLS <temp11> LIKE LINE OF inv-t_line.
    DATA temp12 LIKE sy-tabix.
    temp12 = sy-tabix.
    READ TABLE inv-t_line INDEX 1 ASSIGNING <temp11>.
    sy-tabix = temp12.
    IF sy-subrc <> 0.
      ASSERT 1 = 0.
    ENDIF.
    <temp11>-name = `Pump cast iron DN 50 blue`.
    cl_abap_unit_assert=>assert_equals( act = slip exp = zabapdoc_cl_adoc_business=>packing_slip( inv ) ).
  ENDMETHOD.

  METHOD packing.
    DATA bundle TYPE zabapdoc_cl_adoc_business=>ty_set.
    bundle = zabapdoc_cl_adoc_business=>render( zabapdoc_cl_adoc_einv_demo=>invoice( ) ).
    DATA bytes TYPE xstring.
    bytes = zabapdoc_cl_adoc_business=>print_set( files = bundle stamp = `COPY` ).
    DATA reader TYPE REF TO zabapdoc_cl_adoc_pdf_reader.
    CREATE OBJECT reader TYPE zabapdoc_cl_adoc_pdf_reader EXPORTING CONTENT = bytes.
    cl_abap_unit_assert=>assert_equals( act = reader->page_count( ) exp = 2 ).
    DATA parsed TYPE zabapdoc_cl_adoc_einv=>ty_s_invoice.
    parsed = zabapdoc_cl_adoc_einv=>read( bundle-xml ).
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
    DATA inv TYPE zabapdoc_cl_adoc_einv=>ty_s_invoice.
    inv = zabapdoc_cl_adoc_einv_demo=>invoice( ).
    DATA doc TYPE zabapdoc_cl_adoc_business=>ty_document.
    doc = zabapdoc_cl_adoc_business=>from_invoice( inv ).
    FIELD-SYMBOLS <temp13> LIKE LINE OF doc-items.
    DATA temp14 LIKE sy-tabix.
    temp14 = sy-tabix.
    READ TABLE doc-items INDEX 1 ASSIGNING <temp13>.
    sy-tabix = temp14.
    IF sy-subrc <> 0.
      ASSERT 1 = 0.
    ENDIF.
    <temp13>-quantity = '1.50'.
    DATA files TYPE zabapdoc_cl_adoc_business=>ty_set.
    files = zabapdoc_cl_adoc_business=>compose(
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
    DATA inv TYPE zabapdoc_cl_adoc_einv=>ty_s_invoice.
    inv = zabapdoc_cl_adoc_einv_demo=>invoice( ).
    CLEAR inv-t_allowance_charge.
    FIELD-SYMBOLS <line> LIKE LINE OF inv-t_line.
    LOOP AT inv-t_line ASSIGNING <line>.
      <line>-vat_category = `AE`.
      CLEAR <line>-vat_rate.
    ENDLOOP.
    DATA temp15 TYPE zabapdoc_cl_adoc_einv=>ty_t_vat.
    CLEAR temp15.
    DATA temp16 LIKE LINE OF temp15.
    temp16-category = `AE`.
    temp16-exemption_reason = `Reverse charge`.
    temp16-exemption_code = `VATEX-EU-AE`.
    INSERT temp16 INTO TABLE temp15.
    inv-t_vat = temp15.
    inv-totals-paid = 100.
    DATA files TYPE zabapdoc_cl_adoc_business=>ty_set.
    files = zabapdoc_cl_adoc_business=>compose( zabapdoc_cl_adoc_business=>from_invoice( inv ) ).
    DATA parsed TYPE zabapdoc_cl_adoc_einv=>ty_s_invoice.
    parsed = zabapdoc_cl_adoc_einv=>read( files-xml ).
    cl_abap_unit_assert=>assert_equals( act = parsed-buyer_reference exp = inv-buyer_reference ).
    cl_abap_unit_assert=>assert_equals( act = parsed-totals-paid exp = 100 ).
    cl_abap_unit_assert=>assert_equals( act = parsed-totals-due exp = parsed-totals-gross_total - 100 ).
    FIELD-SYMBOLS <temp17> LIKE LINE OF parsed-t_vat.
    DATA temp18 LIKE sy-tabix.
    temp18 = sy-tabix.
    READ TABLE parsed-t_vat INDEX 1 ASSIGNING <temp17>.
    sy-tabix = temp18.
    IF sy-subrc <> 0.
      ASSERT 1 = 0.
    ENDIF.
    cl_abap_unit_assert=>assert_equals( act = <temp17>-exemption_reason exp = `Reverse charge` ).
    FIELD-SYMBOLS <temp19> LIKE LINE OF parsed-t_vat.
    DATA temp20 LIKE sy-tabix.
    temp20 = sy-tabix.
    READ TABLE parsed-t_vat INDEX 1 ASSIGNING <temp19>.
    sy-tabix = temp20.
    IF sy-subrc <> 0.
      ASSERT 1 = 0.
    ENDIF.
    cl_abap_unit_assert=>assert_equals( act = <temp19>-exemption_code exp = `VATEX-EU-AE` ).
  ENDMETHOD.

  METHOD fields_of_the_base.
    " a document filled by hand leaves them to the base
    DATA inv TYPE zabapdoc_cl_adoc_einv=>ty_s_invoice.
    inv = zabapdoc_cl_adoc_einv_demo=>invoice( ).
    inv-totals-paid = 100.
    DATA doc TYPE zabapdoc_cl_adoc_business=>ty_document.
    doc = zabapdoc_cl_adoc_business=>from_invoice( inv ).
    CLEAR: doc-buyer_ref, doc-paid, doc-taxes.
    DATA files TYPE zabapdoc_cl_adoc_business=>ty_set.
    files = zabapdoc_cl_adoc_business=>compose( doc = doc base = inv ).
    cl_abap_unit_assert=>assert_equals( act = files-invoice-buyer_reference exp = inv-buyer_reference ).
    cl_abap_unit_assert=>assert_equals( act = files-invoice-totals-paid exp = 100 ).
  ENDMETHOD.
ENDCLASS.

CLASS ltcl_successor DEFINITION FINAL FOR TESTING DURATION SHORT RISK LEVEL HARMLESS.
  PRIVATE SECTION.
    METHODS successor FOR TESTING.
    METHODS credit_of_an_invoice FOR TESTING.
    METHODS credit_of_a_paid_invoice FOR TESTING.
    METHODS reference_of_a_reminder FOR TESTING.
ENDCLASS.
CLASS ltcl_successor IMPLEMENTATION.
  METHOD successor.
    DATA src TYPE zabapdoc_cl_adoc_business=>ty_document.
    src = zabapdoc_cl_adoc_business=>from_invoice( zabapdoc_cl_adoc_einv_demo=>invoice( ) ).
    src-kind = 'QUOTE'.
    DATA next_doc TYPE zabapdoc_cl_adoc_business=>ty_document.
    next_doc = zabapdoc_cl_adoc_business=>successor( source = src kind = 'ORDER' number = 'SO-19' ).
    cl_abap_unit_assert=>assert_equals( act = next_doc-reference exp = src-number ).
    cl_abap_unit_assert=>assert_equals( act = next_doc-items exp = src-items ).
    cl_abap_unit_assert=>assert_initial(
      zabapdoc_cl_adoc_business=>successor( source = src kind = 'CREDIT' number = 'C1' ) ).
    DATA out TYPE zabapdoc_cl_adoc_business=>ty_set.
    out = zabapdoc_cl_adoc_business=>compose( src ).
    DATA temp18 TYPE xsdboolean.
    temp18 = boolc( out-html CS 'Quotation total' ).
    cl_abap_unit_assert=>assert_true( temp18 ).
  ENDMETHOD.

  METHOD credit_of_an_invoice.
    " the credit note names the invoice with its date (BT-25, BT-26), in the XML too
    DATA src TYPE zabapdoc_cl_adoc_business=>ty_document.
    src = zabapdoc_cl_adoc_business=>from_invoice( zabapdoc_cl_adoc_einv_demo=>invoice( ) ).
    CLEAR src-preceding.
    src-issued = `20270214`.
    DATA credit TYPE zabapdoc_cl_adoc_business=>ty_document.
    credit = zabapdoc_cl_adoc_business=>successor( source = src kind = `CREDIT` number = `C1` ).
    credit-issued = `20270301`.
    DATA files TYPE zabapdoc_cl_adoc_business=>ty_set.
    files = zabapdoc_cl_adoc_business=>compose( credit ).
    DATA parsed TYPE zabapdoc_cl_adoc_einv=>ty_s_invoice.
    parsed = zabapdoc_cl_adoc_einv=>read( files-xml ).
    cl_abap_unit_assert=>assert_equals( act = lines( parsed-t_preceding ) exp = 1 ).
    FIELD-SYMBOLS <temp21> LIKE LINE OF parsed-t_preceding.
    DATA temp22 LIKE sy-tabix.
    temp22 = sy-tabix.
    READ TABLE parsed-t_preceding INDEX 1 ASSIGNING <temp21>.
    sy-tabix = temp22.
    IF sy-subrc <> 0.
      ASSERT 1 = 0.
    ENDIF.
    cl_abap_unit_assert=>assert_equals( act = <temp21>-number exp = src-number ).
    FIELD-SYMBOLS <temp23> LIKE LINE OF parsed-t_preceding.
    DATA temp24 LIKE sy-tabix.
    temp24 = sy-tabix.
    READ TABLE parsed-t_preceding INDEX 1 ASSIGNING <temp23>.
    sy-tabix = temp24.
    IF sy-subrc <> 0.
      ASSERT 1 = 0.
    ENDIF.
    cl_abap_unit_assert=>assert_equals( act = <temp23>-issue_date exp = `20270214` ).
  ENDMETHOD.

  METHOD credit_of_a_paid_invoice.
    " what the buyer paid for the invoice does not reduce the credit note, with the invoice as base too
    DATA inv TYPE zabapdoc_cl_adoc_einv=>ty_s_invoice.
    inv = zabapdoc_cl_adoc_einv_demo=>invoice( ).
    inv-totals-paid = inv-totals-gross_total.
    DATA credit TYPE zabapdoc_cl_adoc_business=>ty_document.
    credit = zabapdoc_cl_adoc_business=>successor(
      source = zabapdoc_cl_adoc_business=>from_invoice( inv )
      kind   = `CREDIT`
      number = `C1` ).
    DATA files TYPE zabapdoc_cl_adoc_business=>ty_set.
    files = zabapdoc_cl_adoc_business=>compose( credit ).
    cl_abap_unit_assert=>assert_equals( act = files-invoice-totals-due exp = inv-totals-gross_total ).
    files = zabapdoc_cl_adoc_business=>compose( doc = credit base = inv ).
    cl_abap_unit_assert=>assert_equals( act = files-invoice-totals-due exp = inv-totals-gross_total ).
  ENDMETHOD.

  METHOD reference_of_a_reminder.
    " the buyer pays the invoice: its payment reference stays, and what is paid is no longer outstanding
    DATA inv TYPE zabapdoc_cl_adoc_einv=>ty_s_invoice.
    inv = zabapdoc_cl_adoc_einv_demo=>invoice( ).
    inv-payment-remittance = `RF18539007547034`.
    inv-totals-paid = 100.
    DATA reminder TYPE zabapdoc_cl_adoc_business=>ty_document.
    reminder = zabapdoc_cl_adoc_business=>successor(
      source = zabapdoc_cl_adoc_business=>from_invoice( inv )
      kind   = `REMINDER`
      number = `R1` ).
    cl_abap_unit_assert=>assert_equals( act = reminder-payment-remittance exp = `RF18539007547034` ).
    DATA files TYPE zabapdoc_cl_adoc_business=>ty_set.
    files = zabapdoc_cl_adoc_business=>compose( reminder ).
    cl_abap_unit_assert=>assert_equals( act = files-invoice-totals-due exp = inv-totals-gross_total - 100 ).
    DATA demand TYPE zabapdoc_cl_adoc_business=>ty_document.
    demand = zabapdoc_cl_adoc_business=>successor( source = reminder kind = `DUNNING` number = `D1` ).
    cl_abap_unit_assert=>assert_equals( act = demand-payment-remittance exp = `RF18539007547034` ).
    " an invoice without a payment reference is paid under its number
    CLEAR inv-payment-remittance.
    reminder = zabapdoc_cl_adoc_business=>successor(
      source = zabapdoc_cl_adoc_business=>from_invoice( inv )
      kind   = `REMINDER`
      number = `R1` ).
    cl_abap_unit_assert=>assert_equals( act = reminder-payment-remittance exp = inv-number ).
    " every other document has its own number as the reference
    DATA credit TYPE zabapdoc_cl_adoc_business=>ty_document.
    credit = zabapdoc_cl_adoc_business=>successor(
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
    DATA temp25 TYPE zabapdoc_cl_adoc_business=>ty_tiers.
    CLEAR temp25.
    DATA temp26 LIKE LINE OF temp25.
    temp26-minimum = 1.
    temp26-price = 100.
    INSERT temp26 INTO TABLE temp25.
    temp26-minimum = 10.
    temp26-price = 80.
    INSERT temp26 INTO TABLE temp25.
    DATA price TYPE zabapdoc_cl_adoc_einv=>ty_price.
    price = zabapdoc_cl_adoc_business=>price_for(
      quantity = 10
      discount = 5
      tiers    = temp25 ).
    cl_abap_unit_assert=>assert_equals( act = price exp = 76 ).
    DATA balance TYPE zabapdoc_cl_adoc_business=>ty_balance.
    balance = zabapdoc_cl_adoc_business=>settle( total = 100 paid = 90 credited = 15 ).
    cl_abap_unit_assert=>assert_equals( act = balance-credit exp = 5 ).
    DATA temp27 TYPE zabapdoc_cl_adoc_business=>ty_document.
    CLEAR temp27.
    temp27-number = 'S1'.
    DATA temp4 TYPE zabapdoc_cl_adoc_einv=>ty_t_line.
    CLEAR temp4.
    DATA temp5 LIKE LINE OF temp4.
    temp5-id = '1'.
    temp5-quantity = 5.
    temp5-unit = 'C62'.
    INSERT temp5 INTO TABLE temp4.
    temp27-items = temp4.
    DATA src LIKE temp27.
    src = temp27.
    DATA temp28 TYPE zabapdoc_cl_adoc_einv=>ty_t_line.
    CLEAR temp28.
    DATA temp29 LIKE LINE OF temp28.
    temp29-id = '1'.
    temp29-quantity = 2.
    temp29-unit = 'C62'.
    INSERT temp29 INTO TABLE temp28.
    temp29-id = '1'.
    temp29-quantity = 1.
    temp29-unit = 'C62'.
    INSERT temp29 INTO TABLE temp28.
    DATA rest TYPE zabapdoc_cl_adoc_business=>ty_document.
    rest = zabapdoc_cl_adoc_business=>remaining(
      source  = src
      shipped = temp28 ).
    FIELD-SYMBOLS <temp30> LIKE LINE OF rest-items.
    DATA temp31 LIKE sy-tabix.
    temp31 = sy-tabix.
    READ TABLE rest-items INDEX 1 ASSIGNING <temp30>.
    sy-tabix = temp31.
    IF sy-subrc <> 0.
      ASSERT 1 = 0.
    ENDIF.
    cl_abap_unit_assert=>assert_equals( act = <temp30>-quantity exp = 2 ).
    DATA temp32 TYPE zabapdoc_cl_adoc_einv=>ty_t_line.
    CLEAR temp32.
    DATA temp33 LIKE LINE OF temp32.
    temp33-id = '1'.
    temp33-quantity = 6.
    temp33-unit = 'C62'.
    INSERT temp33 INTO TABLE temp32.
    cl_abap_unit_assert=>assert_initial( zabapdoc_cl_adoc_business=>remaining(
      source  = src
      shipped = temp32 ) ).
  ENDMETHOD.

  METHOD setup.
    CLEAR order.
    order-kind = `ORDER`.
    order-number = `S1`.
    order-currency = `EUR`.
    order-rounding = `0.02`.
    order-paid = 30.
    DATA temp6 TYPE zabapdoc_cl_adoc_einv=>ty_t_line.
    CLEAR temp6.
    DATA temp7 LIKE LINE OF temp6.
    CLEAR temp7.
    temp7-id = `1`.
    temp7-quantity = 3.
    temp7-unit = `C62`.
    temp7-net_price = 100.
    temp7-vat_category = `S`.
    temp7-vat_rate = 19.
    DATA temp1 TYPE zabapdoc_cl_adoc_einv=>ty_t_line_allowance_charge.
    CLEAR temp1.
    DATA temp2 LIKE LINE OF temp1.
    temp2-amount = 10.
    temp2-base_amount = 300.
    temp2-reason = `Discount`.
    INSERT temp2 INTO TABLE temp1.
    temp7-t_allowance_charge = temp1.
    INSERT temp7 INTO TABLE temp6.
    CLEAR temp7.
    temp7-id = `2`.
    temp7-quantity = 1.
    temp7-unit = `C62`.
    temp7-net_price = 50.
    temp7-vat_category = `S`.
    temp7-vat_rate = 7.
    INSERT temp7 INTO TABLE temp6.
    order-items = temp6.
    DATA temp8 TYPE zabapdoc_cl_adoc_einv=>ty_t_allowance_charge.
    CLEAR temp8.
    DATA temp9 LIKE LINE OF temp8.
    CLEAR temp9.
    temp9-amount = 29.
    temp9-base_amount = 290.
    temp9-percent = 10.
    temp9-vat_category = `S`.
    temp9-vat_rate = 19.
    INSERT temp9 INTO TABLE temp8.
    CLEAR temp9.
    temp9-charge = abap_true.
    temp9-amount = 5.
    temp9-vat_category = `S`.
    temp9-vat_rate = 7.
    INSERT temp9 INTO TABLE temp8.
    order-adjustments = temp8.
  ENDMETHOD.

  METHOD whole_schedule.
    " a negative price is an error of the schedule, whatever the quantity
    DATA temp34 TYPE zabapdoc_cl_adoc_business=>ty_tiers.
    CLEAR temp34.
    DATA temp35 LIKE LINE OF temp34.
    temp35-minimum = 1.
    temp35-price = 100.
    INSERT temp35 INTO TABLE temp34.
    temp35-minimum = 10.
    temp35-price = -80.
    INSERT temp35 INTO TABLE temp34.
    cl_abap_unit_assert=>assert_initial( zabapdoc_cl_adoc_business=>price_for(
      quantity = 5
      tiers    = temp34 ) ).
  ENDMETHOD.

  METHOD line_allowance.
    " 10.00 on 3 pieces: 6.67 are left after the first, 3.33 after the second - each piece has its part
    DATA temp36 TYPE zabapdoc_cl_adoc_einv=>ty_t_line.
    CLEAR temp36.
    DATA temp37 LIKE LINE OF temp36.
    temp37-id = `1`.
    temp37-quantity = 1.
    temp37-unit = `C62`.
    INSERT temp37 INTO TABLE temp36.
    DATA rest TYPE zabapdoc_cl_adoc_business=>ty_document.
    rest = zabapdoc_cl_adoc_business=>remaining(
      source  = order
      shipped = temp36 ).
    FIELD-SYMBOLS <temp38> LIKE LINE OF rest-items.
    DATA temp39 LIKE sy-tabix.
    temp39 = sy-tabix.
    READ TABLE rest-items INDEX 1 ASSIGNING <temp38>.
    sy-tabix = temp39.
    IF sy-subrc <> 0.
      ASSERT 1 = 0.
    ENDIF.
    FIELD-SYMBOLS <temp10> LIKE LINE OF <temp38>-t_allowance_charge.
    DATA temp11 LIKE sy-tabix.
    temp11 = sy-tabix.
    READ TABLE <temp38>-t_allowance_charge INDEX 1 ASSIGNING <temp10>.
    sy-tabix = temp11.
    IF sy-subrc <> 0.
      ASSERT 1 = 0.
    ENDIF.
    cl_abap_unit_assert=>assert_equals( act = <temp10>-amount exp = `6.67` ).
    FIELD-SYMBOLS <temp40> LIKE LINE OF rest-items.
    DATA temp41 LIKE sy-tabix.
    temp41 = sy-tabix.
    READ TABLE rest-items INDEX 1 ASSIGNING <temp40>.
    sy-tabix = temp41.
    IF sy-subrc <> 0.
      ASSERT 1 = 0.
    ENDIF.
    FIELD-SYMBOLS <temp12> LIKE LINE OF <temp40>-t_allowance_charge.
    DATA temp13 LIKE sy-tabix.
    temp13 = sy-tabix.
    READ TABLE <temp40>-t_allowance_charge INDEX 1 ASSIGNING <temp12>.
    sy-tabix = temp13.
    IF sy-subrc <> 0.
      ASSERT 1 = 0.
    ENDIF.
    cl_abap_unit_assert=>assert_equals( act = <temp12>-base_amount exp = 200 ).
    FIELD-SYMBOLS <temp42> LIKE LINE OF rest-items.
    DATA temp43 LIKE sy-tabix.
    temp43 = sy-tabix.
    READ TABLE rest-items INDEX 1 ASSIGNING <temp42>.
    sy-tabix = temp43.
    IF sy-subrc <> 0.
      ASSERT 1 = 0.
    ENDIF.
    FIELD-SYMBOLS <temp14> LIKE LINE OF <temp42>-t_allowance_charge.
    DATA temp15 LIKE sy-tabix.
    temp15 = sy-tabix.
    READ TABLE <temp42>-t_allowance_charge INDEX 1 ASSIGNING <temp14>.
    sy-tabix = temp15.
    IF sy-subrc <> 0.
      ASSERT 1 = 0.
    ENDIF.
    cl_abap_unit_assert=>assert_equals( act = <temp14>-reason exp = `Discount` ).
    DATA temp44 TYPE zabapdoc_cl_adoc_einv=>ty_t_line.
    CLEAR temp44.
    DATA temp45 LIKE LINE OF temp44.
    temp45-id = `1`.
    temp45-quantity = 1.
    temp45-unit = `C62`.
    INSERT temp45 INTO TABLE temp44.
    temp45-id = `1`.
    temp45-quantity = 1.
    temp45-unit = `C62`.
    INSERT temp45 INTO TABLE temp44.
    rest = zabapdoc_cl_adoc_business=>remaining(
      source  = order
      shipped = temp44 ).
    FIELD-SYMBOLS <temp46> LIKE LINE OF rest-items.
    DATA temp47 LIKE sy-tabix.
    temp47 = sy-tabix.
    READ TABLE rest-items INDEX 1 ASSIGNING <temp46>.
    sy-tabix = temp47.
    IF sy-subrc <> 0.
      ASSERT 1 = 0.
    ENDIF.
    FIELD-SYMBOLS <temp16> LIKE LINE OF <temp46>-t_allowance_charge.
    DATA temp17 LIKE sy-tabix.
    temp17 = sy-tabix.
    READ TABLE <temp46>-t_allowance_charge INDEX 1 ASSIGNING <temp16>.
    sy-tabix = temp17.
    IF sy-subrc <> 0.
      ASSERT 1 = 0.
    ENDIF.
    cl_abap_unit_assert=>assert_equals( act = <temp16>-amount exp = `3.33` ).
    " an allowance given by its percentage follows its base
    FIELD-SYMBOLS <temp48> LIKE LINE OF order-items.
    DATA temp49 LIKE sy-tabix.
    temp49 = sy-tabix.
    READ TABLE order-items INDEX 1 ASSIGNING <temp48>.
    sy-tabix = temp49.
    IF sy-subrc <> 0.
      ASSERT 1 = 0.
    ENDIF.
    DATA temp18 TYPE zabapdoc_cl_adoc_einv=>ty_t_line_allowance_charge.
    CLEAR temp18.
    DATA temp19 LIKE LINE OF temp18.
    temp19-base_amount = 300.
    temp19-percent = 10.
    INSERT temp19 INTO TABLE temp18.
    <temp48>-t_allowance_charge = temp18.
    DATA temp50 TYPE zabapdoc_cl_adoc_einv=>ty_t_line.
    CLEAR temp50.
    DATA temp51 LIKE LINE OF temp50.
    temp51-id = `1`.
    temp51-quantity = 1.
    temp51-unit = `C62`.
    INSERT temp51 INTO TABLE temp50.
    rest = zabapdoc_cl_adoc_business=>remaining(
      source  = order
      shipped = temp50 ).
    FIELD-SYMBOLS <temp52> LIKE LINE OF rest-items.
    DATA temp53 LIKE sy-tabix.
    temp53 = sy-tabix.
    READ TABLE rest-items INDEX 1 ASSIGNING <temp52>.
    sy-tabix = temp53.
    IF sy-subrc <> 0.
      ASSERT 1 = 0.
    ENDIF.
    FIELD-SYMBOLS <temp20> LIKE LINE OF <temp52>-t_allowance_charge.
    DATA temp21 LIKE sy-tabix.
    temp21 = sy-tabix.
    READ TABLE <temp52>-t_allowance_charge INDEX 1 ASSIGNING <temp20>.
    sy-tabix = temp21.
    IF sy-subrc <> 0.
      ASSERT 1 = 0.
    ENDIF.
    cl_abap_unit_assert=>assert_equals( act = <temp20>-amount exp = 20 ).
  ENDMETHOD.

  METHOD small_allowance.
    " nothing is left of an allowance of 0.01: its base and percentage alone would bring it back
    DATA temp54 TYPE zabapdoc_cl_adoc_einv=>ty_t_line.
    CLEAR temp54.
    DATA temp55 LIKE LINE OF temp54.
    temp55-id = `1`.
    temp55-name = `Part`.
    temp55-quantity = 2.
    temp55-unit = `C62`.
    temp55-net_price = 1.
    temp55-vat_category = `S`.
    temp55-vat_rate = 19.
    DATA temp22 TYPE zabapdoc_cl_adoc_einv=>ty_t_line_allowance_charge.
    CLEAR temp22.
    DATA temp23 LIKE LINE OF temp22.
    temp23-base_amount = `0.10`.
    temp23-percent = 10.
    INSERT temp23 INTO TABLE temp22.
    temp55-t_allowance_charge = temp22.
    INSERT temp55 INTO TABLE temp54.
    order-items = temp54.
    CLEAR order-adjustments.
    DATA temp56 TYPE zabapdoc_cl_adoc_einv=>ty_t_line.
    CLEAR temp56.
    DATA temp57 LIKE LINE OF temp56.
    temp57-id = `1`.
    temp57-quantity = 1.
    temp57-unit = `C62`.
    INSERT temp57 INTO TABLE temp56.
    DATA rest TYPE zabapdoc_cl_adoc_business=>ty_document.
    rest = zabapdoc_cl_adoc_business=>remaining(
      source  = order
      shipped = temp56 ).
    DATA temp58 TYPE zabapdoc_cl_adoc_einv=>ty_s_invoice.
    CLEAR temp58.
    temp58-t_line = rest-items.
    DATA inv TYPE zabapdoc_cl_adoc_einv=>ty_s_invoice.
    inv = zabapdoc_cl_adoc_einv=>calculate( temp58 ).
    cl_abap_unit_assert=>assert_equals( act = inv-totals-line_total exp = 1 ).
  ENDMETHOD.

  METHOD document_amounts.
    " an allowance of the document follows the net amount of the lines of its tax rate
    DATA temp59 TYPE zabapdoc_cl_adoc_einv=>ty_t_line.
    CLEAR temp59.
    DATA temp60 LIKE LINE OF temp59.
    temp60-id = `1`.
    temp60-quantity = 1.
    temp60-unit = `C62`.
    INSERT temp60 INTO TABLE temp59.
    temp60-id = `2`.
    temp60-quantity = 1.
    temp60-unit = `C62`.
    INSERT temp60 INTO TABLE temp59.
    DATA rest TYPE zabapdoc_cl_adoc_business=>ty_document.
    rest = zabapdoc_cl_adoc_business=>remaining(
      source  = order
      shipped = temp59 ).
    " the lines at 19 %: 290.00, of which 200.00 - 6.67 = 193.33 are left
    cl_abap_unit_assert=>assert_equals( act = lines( rest-adjustments ) exp = 1 ).
    FIELD-SYMBOLS <temp61> LIKE LINE OF rest-adjustments.
    DATA temp62 LIKE sy-tabix.
    temp62 = sy-tabix.
    READ TABLE rest-adjustments INDEX 1 ASSIGNING <temp61>.
    sy-tabix = temp62.
    IF sy-subrc <> 0.
      ASSERT 1 = 0.
    ENDIF.
    cl_abap_unit_assert=>assert_equals( act = <temp61>-amount exp = `19.33` ).
    FIELD-SYMBOLS <temp63> LIKE LINE OF rest-adjustments.
    DATA temp64 LIKE sy-tabix.
    temp64 = sy-tabix.
    READ TABLE rest-adjustments INDEX 1 ASSIGNING <temp63>.
    sy-tabix = temp64.
    IF sy-subrc <> 0.
      ASSERT 1 = 0.
    ENDIF.
    cl_abap_unit_assert=>assert_equals( act = <temp63>-base_amount exp = `193.33` ).
    " paid amount and rounding follow all lines: 340.00
    cl_abap_unit_assert=>assert_equals( act = rest-paid exp = `17.06` ).
    cl_abap_unit_assert=>assert_equals( act = rest-rounding exp = `0.01` ).
    " nothing is left of a completed order
    DATA temp65 TYPE zabapdoc_cl_adoc_einv=>ty_t_line.
    CLEAR temp65.
    DATA temp66 LIKE LINE OF temp65.
    temp66-id = `1`.
    temp66-quantity = 3.
    temp66-unit = `C62`.
    INSERT temp66 INTO TABLE temp65.
    temp66-id = `2`.
    temp66-quantity = 1.
    temp66-unit = `C62`.
    INSERT temp66 INTO TABLE temp65.
    rest = zabapdoc_cl_adoc_business=>remaining(
      source  = order
      shipped = temp65 ).
    cl_abap_unit_assert=>assert_equals( act = rest-number exp = `S1` ).
    cl_abap_unit_assert=>assert_initial( rest-items ).
    cl_abap_unit_assert=>assert_initial( rest-adjustments ).
    cl_abap_unit_assert=>assert_initial( rest-paid ).
    cl_abap_unit_assert=>assert_initial( rest-rounding ).
  ENDMETHOD.

  METHOD nothing_shipped.
    DATA temp67 TYPE zabapdoc_cl_adoc_einv=>ty_t_line.
    CLEAR temp67.
    DATA rest TYPE zabapdoc_cl_adoc_business=>ty_document.
    rest = zabapdoc_cl_adoc_business=>remaining( source = order shipped = temp67 ).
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
    DATA delivery TYPE zabapdoc_cl_adoc_business=>ty_document.
    delivery = zabapdoc_cl_adoc_business=>successor( source = source kind = `DELIVERY` number = `D` ).
    DATA inv TYPE zabapdoc_cl_adoc_business=>ty_document.
    inv = zabapdoc_cl_adoc_business=>successor( source = delivery kind = `INVOICE` number = `I` ).
    cl_abap_unit_assert=>assert_equals( act = inv-sales_order exp = 'SO' ).
    cl_abap_unit_assert=>assert_equals( act = inv-buyer_order exp = 'PO' ).
    cl_abap_unit_assert=>assert_equals( act = inv-shipment exp = 'D' ).
  ENDMETHOD.
ENDCLASS.
