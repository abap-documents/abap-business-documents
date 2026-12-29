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

  METHOD amounts_add_up.
    " what stands between the lines, the net amount and the last line is printed too
    DATA inv TYPE zabapdoc_cl_adoc_einv=>ty_s_invoice.
    inv = zabapdoc_cl_adoc_einv_demo=>invoice( ).
    DATA temp3 TYPE zabapdoc_cl_adoc_einv=>ty_t_allowance_charge.
    CLEAR temp3.
    DATA temp4 LIKE LINE OF temp3.
    CLEAR temp4.
    temp4-vat_category = `S`.
    temp4-vat_rate = 19.
    temp4-amount = 10.
    temp4-reason = `Loyalty discount`.
    INSERT temp4 INTO TABLE temp3.
    CLEAR temp4.
    temp4-vat_category = `S`.
    temp4-vat_rate = 19.
    temp4-amount = 5.
    INSERT temp4 INTO TABLE temp3.
    CLEAR temp4.
    temp4-vat_category = `S`.
    temp4-vat_rate = 19.
    temp4-charge = abap_true.
    temp4-amount = 7.
    INSERT temp4 INTO TABLE temp3.
    inv-t_allowance_charge = temp3.
    inv-totals-paid = 100.
    inv-totals-rounding = `0.02`.
    DATA files TYPE zabapdoc_cl_adoc_business=>ty_set.
    files = zabapdoc_cl_adoc_business=>render( invoice = inv heading = `Invoice` ).
    DATA body TYPE string.
    body = zabapdoc_cl_adoc_docx=>read( files-word )->text( ).
    DATA temp6 TYPE string_table.
    CLEAR temp6.
    INSERT `Loyalty discount  -10.00 EUR` INTO TABLE temp6.
    INSERT `Allowance  -5.00 EUR` INTO TABLE temp6.
    INSERT `Charge  7.00 EUR` INTO TABLE temp6.
    INSERT `Rounding  0.02 EUR` INTO TABLE temp6.
    INSERT `Paid  -100.00 EUR` INTO TABLE temp6.
    DATA temp5 LIKE temp6.
    temp5 = temp6.
    DATA line LIKE LINE OF temp5.
    LOOP AT temp5 INTO line.
      DATA temp16 TYPE xsdboolean.
      temp16 = boolc( body CS line ).
      cl_abap_unit_assert=>assert_true( act = temp16 msg = line ).
    ENDLOOP.
    cl_abap_unit_assert=>assert_char_cp(
      act = files-html
      exp = `*Loyalty discount<*-10.00 EUR<*Allowance<*Charge<*Net<*VAT<*Rounding<*Paid<*-100.00 EUR<*` ).
    " a total is what the document is worth: what is paid does not lead to it
    files = zabapdoc_cl_adoc_business=>render( invoice = inv heading = `Order confirmation` ).
    body = zabapdoc_cl_adoc_docx=>read( files-word )->text( ).
    DATA temp17 TYPE xsdboolean.
    temp17 = boolc( body CS `Rounding  0.02 EUR` ).
    cl_abap_unit_assert=>assert_true( temp17 ).
    DATA temp18 TYPE xsdboolean.
    temp18 = boolc( body CS `Paid  ` ).
    cl_abap_unit_assert=>assert_false( temp18 ).
  ENDMETHOD.

  METHOD quantity_text.
    " a quantity has 6 decimals, a document shows those it needs
    DATA inv TYPE zabapdoc_cl_adoc_einv=>ty_s_invoice.
    inv = zabapdoc_cl_adoc_einv_demo=>invoice( ).
    FIELD-SYMBOLS <temp6> LIKE LINE OF inv-t_line.
    DATA temp7 LIKE sy-tabix.
    temp7 = sy-tabix.
    READ TABLE inv-t_line INDEX 1 ASSIGNING <temp6>.
    sy-tabix = temp7.
    IF sy-subrc <> 0.
      ASSERT 1 = 0.
    ENDIF.
    <temp6>-quantity = 20.
    FIELD-SYMBOLS <temp8> LIKE LINE OF inv-t_line.
    DATA temp9 LIKE sy-tabix.
    temp9 = sy-tabix.
    READ TABLE inv-t_line INDEX 2 ASSIGNING <temp8>.
    sy-tabix = temp9.
    IF sy-subrc <> 0.
      ASSERT 1 = 0.
    ENDIF.
    <temp8>-quantity = `2.5`.
    DATA files TYPE zabapdoc_cl_adoc_business=>ty_set.
    files = zabapdoc_cl_adoc_business=>render( inv ).
    DATA body TYPE string.
    body = zabapdoc_cl_adoc_docx=>read( files-word )->text( ).
    DATA temp19 TYPE xsdboolean.
    temp19 = boolc( body CS ` x 20  ` ).
    cl_abap_unit_assert=>assert_true( temp19 ).
    DATA temp20 TYPE xsdboolean.
    temp20 = boolc( body CS ` x 2.5  ` ).
    cl_abap_unit_assert=>assert_true( temp20 ).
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
    FIELD-SYMBOLS <temp10> LIKE LINE OF invoice-t_line.
    DATA temp11 LIKE sy-tabix.
    temp11 = sy-tabix.
    READ TABLE invoice-t_line INDEX 1 ASSIGNING <temp10>.
    sy-tabix = temp11.
    IF sy-subrc <> 0.
      ASSERT 1 = 0.
    ENDIF.
    <temp10>-quantity = 4.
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
    FIELD-SYMBOLS <temp12> LIKE LINE OF inv-t_line.
    DATA temp13 LIKE sy-tabix.
    temp13 = sy-tabix.
    READ TABLE inv-t_line INDEX 1 ASSIGNING <temp12>.
    sy-tabix = temp13.
    IF sy-subrc <> 0.
      ASSERT 1 = 0.
    ENDIF.
    <temp12>-name = |Pump\r\ncast iron\tDN 50\nblue|.
    DATA slip TYPE xstring.
    slip = zabapdoc_cl_adoc_business=>packing_slip( inv ).
    FIELD-SYMBOLS <temp14> LIKE LINE OF inv-t_line.
    DATA temp15 LIKE sy-tabix.
    temp15 = sy-tabix.
    READ TABLE inv-t_line INDEX 1 ASSIGNING <temp14>.
    sy-tabix = temp15.
    IF sy-subrc <> 0.
      ASSERT 1 = 0.
    ENDIF.
    <temp14>-name = `Pump cast iron DN 50 blue`.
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
    FIELD-SYMBOLS <temp16> LIKE LINE OF doc-items.
    DATA temp17 LIKE sy-tabix.
    temp17 = sy-tabix.
    READ TABLE doc-items INDEX 1 ASSIGNING <temp16>.
    sy-tabix = temp17.
    IF sy-subrc <> 0.
      ASSERT 1 = 0.
    ENDIF.
    <temp16>-quantity = '1.50'.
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
    DATA temp18 TYPE zabapdoc_cl_adoc_einv=>ty_t_vat.
    CLEAR temp18.
    DATA temp19 LIKE LINE OF temp18.
    temp19-category = `AE`.
    temp19-exemption_reason = `Reverse charge`.
    temp19-exemption_code = `VATEX-EU-AE`.
    INSERT temp19 INTO TABLE temp18.
    inv-t_vat = temp18.
    inv-totals-paid = 100.
    DATA files TYPE zabapdoc_cl_adoc_business=>ty_set.
    files = zabapdoc_cl_adoc_business=>compose( zabapdoc_cl_adoc_business=>from_invoice( inv ) ).
    DATA parsed TYPE zabapdoc_cl_adoc_einv=>ty_s_invoice.
    parsed = zabapdoc_cl_adoc_einv=>read( files-xml ).
    cl_abap_unit_assert=>assert_equals( act = parsed-buyer_reference exp = inv-buyer_reference ).
    cl_abap_unit_assert=>assert_equals( act = parsed-totals-paid exp = 100 ).
    cl_abap_unit_assert=>assert_equals( act = parsed-totals-due exp = parsed-totals-gross_total - 100 ).
    FIELD-SYMBOLS <temp20> LIKE LINE OF parsed-t_vat.
    DATA temp21 LIKE sy-tabix.
    temp21 = sy-tabix.
    READ TABLE parsed-t_vat INDEX 1 ASSIGNING <temp20>.
    sy-tabix = temp21.
    IF sy-subrc <> 0.
      ASSERT 1 = 0.
    ENDIF.
    cl_abap_unit_assert=>assert_equals( act = <temp20>-exemption_reason exp = `Reverse charge` ).
    FIELD-SYMBOLS <temp22> LIKE LINE OF parsed-t_vat.
    DATA temp23 LIKE sy-tabix.
    temp23 = sy-tabix.
    READ TABLE parsed-t_vat INDEX 1 ASSIGNING <temp22>.
    sy-tabix = temp23.
    IF sy-subrc <> 0.
      ASSERT 1 = 0.
    ENDIF.
    cl_abap_unit_assert=>assert_equals( act = <temp22>-exemption_code exp = `VATEX-EU-AE` ).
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
    METHODS validity_is_no_due_date FOR TESTING.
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
    DATA temp21 TYPE xsdboolean.
    temp21 = boolc( out-html CS 'Quotation total' ).
    cl_abap_unit_assert=>assert_true( temp21 ).
  ENDMETHOD.

  METHOD validity_is_no_due_date.
    " the date of a quotation is how long it is valid, that of an order goes on to the invoice
    DATA temp24 TYPE zabapdoc_cl_adoc_business=>ty_document.
    CLEAR temp24.
    temp24-kind = 'QUOTE'.
    temp24-number = 'Q-1'.
    temp24-due = '20270131'.
    DATA src LIKE temp24.
    src = temp24.
    DATA order TYPE zabapdoc_cl_adoc_business=>ty_document.
    order = zabapdoc_cl_adoc_business=>successor( source = src kind = 'ORDER' number = 'SO-1' ).
    cl_abap_unit_assert=>assert_equals( act = order-number exp = `SO-1` ).
    cl_abap_unit_assert=>assert_initial( order-due ).
    order-due = '20270228'.
    cl_abap_unit_assert=>assert_equals(
      act = zabapdoc_cl_adoc_business=>successor( source = order kind = 'INVOICE' number = 'I-1' )-due
      exp = '20270228' ).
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
    FIELD-SYMBOLS <temp25> LIKE LINE OF parsed-t_preceding.
    DATA temp26 LIKE sy-tabix.
    temp26 = sy-tabix.
    READ TABLE parsed-t_preceding INDEX 1 ASSIGNING <temp25>.
    sy-tabix = temp26.
    IF sy-subrc <> 0.
      ASSERT 1 = 0.
    ENDIF.
    cl_abap_unit_assert=>assert_equals( act = <temp25>-number exp = src-number ).
    FIELD-SYMBOLS <temp27> LIKE LINE OF parsed-t_preceding.
    DATA temp28 LIKE sy-tabix.
    temp28 = sy-tabix.
    READ TABLE parsed-t_preceding INDEX 1 ASSIGNING <temp27>.
    sy-tabix = temp28.
    IF sy-subrc <> 0.
      ASSERT 1 = 0.
    ENDIF.
    cl_abap_unit_assert=>assert_equals( act = <temp27>-issue_date exp = `20270214` ).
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
    DATA temp29 TYPE zabapdoc_cl_adoc_business=>ty_tiers.
    CLEAR temp29.
    DATA temp30 LIKE LINE OF temp29.
    temp30-minimum = 1.
    temp30-price = 100.
    INSERT temp30 INTO TABLE temp29.
    temp30-minimum = 10.
    temp30-price = 80.
    INSERT temp30 INTO TABLE temp29.
    DATA price TYPE zabapdoc_cl_adoc_einv=>ty_price.
    price = zabapdoc_cl_adoc_business=>price_for(
      quantity = 10
      discount = 5
      tiers    = temp29 ).
    cl_abap_unit_assert=>assert_equals( act = price exp = 76 ).
    DATA balance TYPE zabapdoc_cl_adoc_business=>ty_balance.
    balance = zabapdoc_cl_adoc_business=>settle( total = 100 paid = 90 credited = 15 ).
    cl_abap_unit_assert=>assert_equals( act = balance-credit exp = 5 ).
    DATA temp31 TYPE zabapdoc_cl_adoc_business=>ty_document.
    CLEAR temp31.
    temp31-number = 'S1'.
    DATA temp8 TYPE zabapdoc_cl_adoc_einv=>ty_t_line.
    CLEAR temp8.
    DATA temp9 LIKE LINE OF temp8.
    temp9-id = '1'.
    temp9-quantity = 5.
    temp9-unit = 'C62'.
    INSERT temp9 INTO TABLE temp8.
    temp31-items = temp8.
    DATA src LIKE temp31.
    src = temp31.
    DATA temp32 TYPE zabapdoc_cl_adoc_einv=>ty_t_line.
    CLEAR temp32.
    DATA temp33 LIKE LINE OF temp32.
    temp33-id = '1'.
    temp33-quantity = 2.
    temp33-unit = 'C62'.
    INSERT temp33 INTO TABLE temp32.
    temp33-id = '1'.
    temp33-quantity = 1.
    temp33-unit = 'C62'.
    INSERT temp33 INTO TABLE temp32.
    DATA rest TYPE zabapdoc_cl_adoc_business=>ty_document.
    rest = zabapdoc_cl_adoc_business=>remaining(
      source  = src
      shipped = temp32 ).
    FIELD-SYMBOLS <temp34> LIKE LINE OF rest-items.
    DATA temp35 LIKE sy-tabix.
    temp35 = sy-tabix.
    READ TABLE rest-items INDEX 1 ASSIGNING <temp34>.
    sy-tabix = temp35.
    IF sy-subrc <> 0.
      ASSERT 1 = 0.
    ENDIF.
    cl_abap_unit_assert=>assert_equals( act = <temp34>-quantity exp = 2 ).
    DATA temp36 TYPE zabapdoc_cl_adoc_einv=>ty_t_line.
    CLEAR temp36.
    DATA temp37 LIKE LINE OF temp36.
    temp37-id = '1'.
    temp37-quantity = 6.
    temp37-unit = 'C62'.
    INSERT temp37 INTO TABLE temp36.
    cl_abap_unit_assert=>assert_initial( zabapdoc_cl_adoc_business=>remaining(
      source  = src
      shipped = temp36 ) ).
  ENDMETHOD.

  METHOD setup.
    CLEAR order.
    order-kind = `ORDER`.
    order-number = `S1`.
    order-currency = `EUR`.
    order-rounding = `0.02`.
    order-paid = 30.
    DATA temp10 TYPE zabapdoc_cl_adoc_einv=>ty_t_line.
    CLEAR temp10.
    DATA temp11 LIKE LINE OF temp10.
    CLEAR temp11.
    temp11-id = `1`.
    temp11-quantity = 3.
    temp11-unit = `C62`.
    temp11-net_price = 100.
    temp11-vat_category = `S`.
    temp11-vat_rate = 19.
    DATA temp1 TYPE zabapdoc_cl_adoc_einv=>ty_t_line_allowance_charge.
    CLEAR temp1.
    DATA temp2 LIKE LINE OF temp1.
    temp2-amount = 10.
    temp2-base_amount = 300.
    temp2-reason = `Discount`.
    INSERT temp2 INTO TABLE temp1.
    temp11-t_allowance_charge = temp1.
    INSERT temp11 INTO TABLE temp10.
    CLEAR temp11.
    temp11-id = `2`.
    temp11-quantity = 1.
    temp11-unit = `C62`.
    temp11-net_price = 50.
    temp11-vat_category = `S`.
    temp11-vat_rate = 7.
    INSERT temp11 INTO TABLE temp10.
    order-items = temp10.
    DATA temp12 TYPE zabapdoc_cl_adoc_einv=>ty_t_allowance_charge.
    CLEAR temp12.
    DATA temp13 LIKE LINE OF temp12.
    CLEAR temp13.
    temp13-amount = 29.
    temp13-base_amount = 290.
    temp13-percent = 10.
    temp13-vat_category = `S`.
    temp13-vat_rate = 19.
    INSERT temp13 INTO TABLE temp12.
    CLEAR temp13.
    temp13-charge = abap_true.
    temp13-amount = 5.
    temp13-vat_category = `S`.
    temp13-vat_rate = 7.
    INSERT temp13 INTO TABLE temp12.
    order-adjustments = temp12.
  ENDMETHOD.

  METHOD whole_schedule.
    " a negative price is an error of the schedule, whatever the quantity
    DATA temp38 TYPE zabapdoc_cl_adoc_business=>ty_tiers.
    CLEAR temp38.
    DATA temp39 LIKE LINE OF temp38.
    temp39-minimum = 1.
    temp39-price = 100.
    INSERT temp39 INTO TABLE temp38.
    temp39-minimum = 10.
    temp39-price = -80.
    INSERT temp39 INTO TABLE temp38.
    cl_abap_unit_assert=>assert_initial( zabapdoc_cl_adoc_business=>price_for(
      quantity = 5
      tiers    = temp38 ) ).
  ENDMETHOD.

  METHOD line_allowance.
    " 10.00 on 3 pieces: 6.67 are left after the first, 3.33 after the second - each piece has its part
    DATA temp40 TYPE zabapdoc_cl_adoc_einv=>ty_t_line.
    CLEAR temp40.
    DATA temp41 LIKE LINE OF temp40.
    temp41-id = `1`.
    temp41-quantity = 1.
    temp41-unit = `C62`.
    INSERT temp41 INTO TABLE temp40.
    DATA rest TYPE zabapdoc_cl_adoc_business=>ty_document.
    rest = zabapdoc_cl_adoc_business=>remaining(
      source  = order
      shipped = temp40 ).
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
    cl_abap_unit_assert=>assert_equals( act = <temp14>-amount exp = `6.67` ).
    FIELD-SYMBOLS <temp44> LIKE LINE OF rest-items.
    DATA temp45 LIKE sy-tabix.
    temp45 = sy-tabix.
    READ TABLE rest-items INDEX 1 ASSIGNING <temp44>.
    sy-tabix = temp45.
    IF sy-subrc <> 0.
      ASSERT 1 = 0.
    ENDIF.
    FIELD-SYMBOLS <temp16> LIKE LINE OF <temp44>-t_allowance_charge.
    DATA temp17 LIKE sy-tabix.
    temp17 = sy-tabix.
    READ TABLE <temp44>-t_allowance_charge INDEX 1 ASSIGNING <temp16>.
    sy-tabix = temp17.
    IF sy-subrc <> 0.
      ASSERT 1 = 0.
    ENDIF.
    cl_abap_unit_assert=>assert_equals( act = <temp16>-base_amount exp = 200 ).
    FIELD-SYMBOLS <temp46> LIKE LINE OF rest-items.
    DATA temp47 LIKE sy-tabix.
    temp47 = sy-tabix.
    READ TABLE rest-items INDEX 1 ASSIGNING <temp46>.
    sy-tabix = temp47.
    IF sy-subrc <> 0.
      ASSERT 1 = 0.
    ENDIF.
    FIELD-SYMBOLS <temp18> LIKE LINE OF <temp46>-t_allowance_charge.
    DATA temp19 LIKE sy-tabix.
    temp19 = sy-tabix.
    READ TABLE <temp46>-t_allowance_charge INDEX 1 ASSIGNING <temp18>.
    sy-tabix = temp19.
    IF sy-subrc <> 0.
      ASSERT 1 = 0.
    ENDIF.
    cl_abap_unit_assert=>assert_equals( act = <temp18>-reason exp = `Discount` ).
    DATA temp48 TYPE zabapdoc_cl_adoc_einv=>ty_t_line.
    CLEAR temp48.
    DATA temp49 LIKE LINE OF temp48.
    temp49-id = `1`.
    temp49-quantity = 1.
    temp49-unit = `C62`.
    INSERT temp49 INTO TABLE temp48.
    temp49-id = `1`.
    temp49-quantity = 1.
    temp49-unit = `C62`.
    INSERT temp49 INTO TABLE temp48.
    rest = zabapdoc_cl_adoc_business=>remaining(
      source  = order
      shipped = temp48 ).
    FIELD-SYMBOLS <temp50> LIKE LINE OF rest-items.
    DATA temp51 LIKE sy-tabix.
    temp51 = sy-tabix.
    READ TABLE rest-items INDEX 1 ASSIGNING <temp50>.
    sy-tabix = temp51.
    IF sy-subrc <> 0.
      ASSERT 1 = 0.
    ENDIF.
    FIELD-SYMBOLS <temp20> LIKE LINE OF <temp50>-t_allowance_charge.
    DATA temp21 LIKE sy-tabix.
    temp21 = sy-tabix.
    READ TABLE <temp50>-t_allowance_charge INDEX 1 ASSIGNING <temp20>.
    sy-tabix = temp21.
    IF sy-subrc <> 0.
      ASSERT 1 = 0.
    ENDIF.
    cl_abap_unit_assert=>assert_equals( act = <temp20>-amount exp = `3.33` ).
    " an allowance given by its percentage follows its base
    FIELD-SYMBOLS <temp52> LIKE LINE OF order-items.
    DATA temp53 LIKE sy-tabix.
    temp53 = sy-tabix.
    READ TABLE order-items INDEX 1 ASSIGNING <temp52>.
    sy-tabix = temp53.
    IF sy-subrc <> 0.
      ASSERT 1 = 0.
    ENDIF.
    DATA temp22 TYPE zabapdoc_cl_adoc_einv=>ty_t_line_allowance_charge.
    CLEAR temp22.
    DATA temp23 LIKE LINE OF temp22.
    temp23-base_amount = 300.
    temp23-percent = 10.
    INSERT temp23 INTO TABLE temp22.
    <temp52>-t_allowance_charge = temp22.
    DATA temp54 TYPE zabapdoc_cl_adoc_einv=>ty_t_line.
    CLEAR temp54.
    DATA temp55 LIKE LINE OF temp54.
    temp55-id = `1`.
    temp55-quantity = 1.
    temp55-unit = `C62`.
    INSERT temp55 INTO TABLE temp54.
    rest = zabapdoc_cl_adoc_business=>remaining(
      source  = order
      shipped = temp54 ).
    FIELD-SYMBOLS <temp56> LIKE LINE OF rest-items.
    DATA temp57 LIKE sy-tabix.
    temp57 = sy-tabix.
    READ TABLE rest-items INDEX 1 ASSIGNING <temp56>.
    sy-tabix = temp57.
    IF sy-subrc <> 0.
      ASSERT 1 = 0.
    ENDIF.
    FIELD-SYMBOLS <temp24> LIKE LINE OF <temp56>-t_allowance_charge.
    DATA temp25 LIKE sy-tabix.
    temp25 = sy-tabix.
    READ TABLE <temp56>-t_allowance_charge INDEX 1 ASSIGNING <temp24>.
    sy-tabix = temp25.
    IF sy-subrc <> 0.
      ASSERT 1 = 0.
    ENDIF.
    cl_abap_unit_assert=>assert_equals( act = <temp24>-amount exp = 20 ).
  ENDMETHOD.

  METHOD small_allowance.
    " nothing is left of an allowance of 0.01: its base and percentage alone would bring it back
    DATA temp58 TYPE zabapdoc_cl_adoc_einv=>ty_t_line.
    CLEAR temp58.
    DATA temp59 LIKE LINE OF temp58.
    temp59-id = `1`.
    temp59-name = `Part`.
    temp59-quantity = 2.
    temp59-unit = `C62`.
    temp59-net_price = 1.
    temp59-vat_category = `S`.
    temp59-vat_rate = 19.
    DATA temp26 TYPE zabapdoc_cl_adoc_einv=>ty_t_line_allowance_charge.
    CLEAR temp26.
    DATA temp27 LIKE LINE OF temp26.
    temp27-base_amount = `0.10`.
    temp27-percent = 10.
    INSERT temp27 INTO TABLE temp26.
    temp59-t_allowance_charge = temp26.
    INSERT temp59 INTO TABLE temp58.
    order-items = temp58.
    CLEAR order-adjustments.
    DATA temp60 TYPE zabapdoc_cl_adoc_einv=>ty_t_line.
    CLEAR temp60.
    DATA temp61 LIKE LINE OF temp60.
    temp61-id = `1`.
    temp61-quantity = 1.
    temp61-unit = `C62`.
    INSERT temp61 INTO TABLE temp60.
    DATA rest TYPE zabapdoc_cl_adoc_business=>ty_document.
    rest = zabapdoc_cl_adoc_business=>remaining(
      source  = order
      shipped = temp60 ).
    DATA temp62 TYPE zabapdoc_cl_adoc_einv=>ty_s_invoice.
    CLEAR temp62.
    temp62-t_line = rest-items.
    DATA inv TYPE zabapdoc_cl_adoc_einv=>ty_s_invoice.
    inv = zabapdoc_cl_adoc_einv=>calculate( temp62 ).
    cl_abap_unit_assert=>assert_equals( act = inv-totals-line_total exp = 1 ).
  ENDMETHOD.

  METHOD document_amounts.
    " an allowance of the document follows the net amount of the lines of its tax rate
    DATA temp63 TYPE zabapdoc_cl_adoc_einv=>ty_t_line.
    CLEAR temp63.
    DATA temp64 LIKE LINE OF temp63.
    temp64-id = `1`.
    temp64-quantity = 1.
    temp64-unit = `C62`.
    INSERT temp64 INTO TABLE temp63.
    temp64-id = `2`.
    temp64-quantity = 1.
    temp64-unit = `C62`.
    INSERT temp64 INTO TABLE temp63.
    DATA rest TYPE zabapdoc_cl_adoc_business=>ty_document.
    rest = zabapdoc_cl_adoc_business=>remaining(
      source  = order
      shipped = temp63 ).
    " the lines at 19 %: 290.00, of which 200.00 - 6.67 = 193.33 are left
    cl_abap_unit_assert=>assert_equals( act = lines( rest-adjustments ) exp = 1 ).
    FIELD-SYMBOLS <temp65> LIKE LINE OF rest-adjustments.
    DATA temp66 LIKE sy-tabix.
    temp66 = sy-tabix.
    READ TABLE rest-adjustments INDEX 1 ASSIGNING <temp65>.
    sy-tabix = temp66.
    IF sy-subrc <> 0.
      ASSERT 1 = 0.
    ENDIF.
    cl_abap_unit_assert=>assert_equals( act = <temp65>-amount exp = `19.33` ).
    FIELD-SYMBOLS <temp67> LIKE LINE OF rest-adjustments.
    DATA temp68 LIKE sy-tabix.
    temp68 = sy-tabix.
    READ TABLE rest-adjustments INDEX 1 ASSIGNING <temp67>.
    sy-tabix = temp68.
    IF sy-subrc <> 0.
      ASSERT 1 = 0.
    ENDIF.
    cl_abap_unit_assert=>assert_equals( act = <temp67>-base_amount exp = `193.33` ).
    " paid amount and rounding follow all lines: 340.00
    cl_abap_unit_assert=>assert_equals( act = rest-paid exp = `17.06` ).
    cl_abap_unit_assert=>assert_equals( act = rest-rounding exp = `0.01` ).
    " nothing is left of a completed order
    DATA temp69 TYPE zabapdoc_cl_adoc_einv=>ty_t_line.
    CLEAR temp69.
    DATA temp70 LIKE LINE OF temp69.
    temp70-id = `1`.
    temp70-quantity = 3.
    temp70-unit = `C62`.
    INSERT temp70 INTO TABLE temp69.
    temp70-id = `2`.
    temp70-quantity = 1.
    temp70-unit = `C62`.
    INSERT temp70 INTO TABLE temp69.
    rest = zabapdoc_cl_adoc_business=>remaining(
      source  = order
      shipped = temp69 ).
    cl_abap_unit_assert=>assert_equals( act = rest-number exp = `S1` ).
    cl_abap_unit_assert=>assert_initial( rest-items ).
    cl_abap_unit_assert=>assert_initial( rest-adjustments ).
    cl_abap_unit_assert=>assert_initial( rest-paid ).
    cl_abap_unit_assert=>assert_initial( rest-rounding ).
  ENDMETHOD.

  METHOD nothing_shipped.
    DATA temp71 TYPE zabapdoc_cl_adoc_einv=>ty_t_line.
    CLEAR temp71.
    DATA rest TYPE zabapdoc_cl_adoc_business=>ty_document.
    rest = zabapdoc_cl_adoc_business=>remaining( source = order shipped = temp71 ).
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
